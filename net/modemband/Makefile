include $(TOPDIR)/rules.mk

PKG_NAME:=modemband
PKG_VERSION:=20261230
PKG_RELEASE:=1

PKG_MAINTAINER:=Andrea Pesaresi
PKG_LICENSE:=MIT

include $(INCLUDE_DIR)/package.mk

define Package/modemband
  SECTION:=net
  CATEGORY:=Network
  TITLE:=LTE bands and status of the Quectel EC200A-EU
  PKGARCH:=all
  DEPENDS:=+sms-tool
endef

define Package/modemband/description
  Script that shows the status of a Quectel EC200A-EU modem, as found in the
  KuWFi WR181, and selects the LTE bands it may use.
endef

define Build/Compile
endef

define Package/modemband/install
	$(INSTALL_DIR) $(1)/usr/bin
	$(INSTALL_BIN) ./files/modemband.sh $(1)/usr/bin/modemband.sh
endef

$(eval $(call BuildPackage,modemband))
