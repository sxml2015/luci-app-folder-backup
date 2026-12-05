#
# luci-app-folder-backup - 定时备份指定文件夹 (默认 Obsidian vault)
# Lede 25.12 / OpenWrt 25.12, 经典 LuCI (CBI) 界面
#
include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-folder-backup
PKG_VERSION:=1.0.0
PKG_RELEASE:=2

PKG_MAINTAINER:=sxml2015 <sxml2015@users.noreply.github.com>
PKG_LICENSE:=MIT
PKG_LICENSE_FILES:=LICENSE

LUCI_TITLE:=LuCI support for Folder Backup
LUCI_DESCRIPTION:=Scheduled backup of a folder (default: Obsidian vault) to tar.gz, with download/export in LuCI.
LUCI_DEPENDS:=+luci-base +tar +gzip
LUCI_PKGARCH:=all

include $(TOPDIR)/feeds/luci/luci.mk

# call to BuildPackage - the default is okay for this package.
# No extra install steps needed: luci.mk installs luasrc/ and root/ automatically.
$(eval $(call BuildPackage,$(PKG_NAME)))
