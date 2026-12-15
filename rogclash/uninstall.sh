#!/bin/sh
source /koolshare/scripts/base.sh

DATA_DIR=$(dbus get rogclash_data_dir)
[ -z "${DATA_DIR}" ] && DATA_DIR="/koolshare/rogclash"

# Stop service & clean firewall/dnsmasq
sh /koolshare/scripts/rogclash_config.sh stop >/dev/null 2>&1

# Remove files
rm -rf /koolshare/res/icon-rogclash.png >/dev/null 2>&1
rm -rf /koolshare/res/rogclash_ui >/dev/null 2>&1
rm -rf /koolshare/scripts/rogclash*.sh >/dev/null 2>&1
rm -rf /koolshare/webs/Module_rogclash.asp >/dev/null 2>&1
rm -rf /koolshare/init.d/*rogclash*.sh >/dev/null 2>&1
rm -rf /koolshare/bin/mihomo >/dev/null 2>&1
rm -rf "${DATA_DIR}" >/dev/null 2>&1
rm -rf /koolshare/rogclash >/dev/null 2>&1
rm -rf /tmp/rogclash /tmp/rc_ui /tmp/rc_data >/dev/null 2>&1
rm -rf /tmp/upload/rogclash* >/dev/null 2>&1

# Remove dbus keys
for key in $(dbus list rogclash_ | cut -d'=' -f1); do
	dbus remove "${key}" >/dev/null 2>&1
done
dbus remove softcenter_module_rogclash_install >/dev/null 2>&1
dbus remove softcenter_module_rogclash_version >/dev/null 2>&1
dbus remove softcenter_module_rogclash_name >/dev/null 2>&1
dbus remove softcenter_module_rogclash_title >/dev/null 2>&1
dbus remove softcenter_module_rogclash_description >/dev/null 2>&1

# Remove myself
rm -rf /koolshare/scripts/uninstall_rogclash.sh >/dev/null 2>&1
