#!/bin/sh
#
# LTE bands and status of the Quectel EC200A-EU
#

DEVICE=/dev/ttyUSB2
SUPPORTED="1:2100 3:1800 5:850 7:2600 8:900 20:800 28:700"

# One command at a time: both LuCI pages may want the port at the same moment
at() {
	flock /var/lock/kuwfi-modem.lock sms_tool -d "$DEVICE" at "$1"
}

# Read the 2G/3G mask into GW and the LTE mask into LTE, both like 0xd3
read_masks() {
	local reply

	reply=$(at 'at+qcfg="band"' | sed -n 's/^+QCFG: "band",\(0x[0-9a-fA-F]*\),\(0x[0-9a-fA-F]*\).*/\1 \2/p')
	GW=${reply% *}
	LTE=${reply#* }
	[ -n "$reply" ]
}

get_bands() {
	local entry band list

	read_masks || return 1
	for entry in $SUPPORTED; do
		band=${entry%:*}
		[ $((LTE >> (band - 1) & 1)) -eq 1 ] && list="$list $band"
	done
	echo ${list}
}

set_bands() {
	local entry band mask=0

	for entry in $SUPPORTED; do
		band=${entry%:*}
		case " $1 " in
		*" $band "*|" default ") mask=$((mask | 1 << (band - 1))) ;;
		esac
	done
	[ "$mask" -ne 0 ] || return 1

	# The modem wants hex without 0x and rejects 0 as "keep the 2G/3G bands"
	read_masks || return 1
	at "at+qcfg=\"band\",${GW#0x},$(printf %x "$mask")"

	# "exec" and not a plain redirection: the shell would keep a copy of
	# stdout and LuCI would wait until reconnect ends
	( exec </dev/null >/dev/null 2>&1; reconnect ) &
}

# Changing the bands ends the data session but usb0 keeps its carrier, so
# netifd does not notice. Restart the ncm interfaces that were up.
reconnect() {
	local iface

	sleep 10
	for iface in $(uci -q show network | sed -n "s/^network\.\([^.]*\)\.proto='ncm'$/\1/p"); do
		[ "$(ifstatus "$iface" | jsonfilter -e '@.up')" = "true" ] && ifup "$iface"
	done
}

print_json() {
	local enabled supported

	enabled=$(get_bands) || return 1
	supported=$(for entry in $SUPPORTED; do printf '{"band":%d,"mhz":%d},' "${entry%:*}" "${entry#*:}"; done)
	echo "{\"supported\":[${supported%,}],\"enabled\":[$(echo "$enabled" | tr ' ' ',')]}"
}

# Print the AT replies as they are, nothing if the modem does not answer
print_status() {
	local info cmd

	info=$(at 'ati')
	[ -n "$info" ] || return 1
	echo "$info"

	for cmd in 'at+cpin?' 'at+creg?' 'at+cereg?' 'at+cops?' 'at+qnwinfo' 'at+csq' \
		'at+qeng="servingcell"' 'at+cgcontrdp' 'at+cgpaddr=1' 'at+qtemp'; do
		at "$cmd"
	done
}

case "$1" in
getbands) get_bands ;;
setbands) set_bands "$2" ;;
json) print_json ;;
status) print_status ;;
*)
	echo "Usage: $0 getbands | setbands \"<band list>\" | setbands default | json | status" >&2
	exit 1
	;;
esac
