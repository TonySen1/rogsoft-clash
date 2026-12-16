#!/bin/sh
source /koolshare/scripts/base.sh
alias echo_date='echo 【$(TZ=UTC-8 date -R +%Y年%m月%d日\ %X)】:'

MODEL=
UI_TYPE=ASUSWRT
FW_TYPE_CODE=
FW_TYPE_NAME=
DIR=$(cd "$(dirname "$0")"; pwd)
module=${DIR##*/}

get_model() {
	local ODMPID=$(nvram get odmpid)
	local PRODUCTID=$(nvram get productid)
	if [ -n "${ODMPID}" ]; then
		MODEL="${ODMPID}"
	else
		MODEL="${PRODUCTID}"
	fi
}

get_fw_type() {
	local KS_TAG=$(nvram get extendno | grep koolshare)
	if [ -d "/koolshare" ]; then
		if [ -n "${KS_TAG}" ]; then
			FW_TYPE_CODE="2"
			FW_TYPE_NAME="koolshare官改固件"
		else
			FW_TYPE_CODE="4"
			FW_TYPE_NAME="koolshare梅林改版固件"
		fi
	else
		if [ "$(uname -o | grep Merlin)" ]; then
			FW_TYPE_CODE="3"
			FW_TYPE_NAME="梅林原版固件"
		else
			FW_TYPE_CODE="1"
			FW_TYPE_NAME="华硕官方固件"
		fi
	fi
}

platform_test() {
	local LINUX_VER=$(uname -r | awk -F"." '{print $1$2}')
	if [ -d "/koolshare" -a -f "/usr/bin/skipd" -a "${LINUX_VER}" -ge "41" ]; then
		echo_date "机型：${MODEL} (${FW_TYPE_NAME}) 符合安装要求，开始安装插件！"
	else
		exit_install 1
	fi
}

get_ui_type() {
	[ "${MODEL}" = "RT-AC86U" ] && local ROG_RTAC86U=0
	[ "${MODEL}" = "GT-AC2900" ] && local ROG_GTAC2900=1
	[ "${MODEL}" = "GT-AC5300" ] && local ROG_GTAC5300=1
	[ "${MODEL}" = "GT-AX11000" ] && local ROG_GTAX11000=1
	[ "${MODEL}" = "GT-AXE11000" ] && local ROG_GTAXE11000=1
	[ "${MODEL}" = "GT-AX6000" ] && local ROG_GTAX6000=1
	local KS_TAG=$(nvram get extendno | grep koolshare)
	local EXT_NU=$(nvram get extendno)
	EXT_NU=$(echo "${EXT_NU%_*}" | grep -Eo "^[0-9]{1,10}$")
	local BUILDNO=$(nvram get buildno)
	[ -z "${EXT_NU}" ] && EXT_NU="0"

	if [ -n "${KS_TAG}" -a "${MODEL}" = "RT-AC86U" -a "${EXT_NU}" -lt "81918" -a "${BUILDNO}" != "386" ]; then
		ROG_RTAC86U=1
	fi
	if [ "${MODEL}" = "GT-AC2900" ] && [ "${FW_TYPE_CODE}" = "3" -o "${FW_TYPE_CODE}" = "4" ]; then
		ROG_GTAC2900=0
	fi
	if [ "${MODEL}" = "GT-AX11000" -o "${MODEL}" = "GT-AX11000_BO4" ] && [ "${FW_TYPE_CODE}" = "3" -o "${FW_TYPE_CODE}" = "4" ]; then
		ROG_GTAX11000=0
	fi
	if [ "${MODEL}" = "GT-AXE11000" ] && [ "${FW_TYPE_CODE}" = "3" -o "${FW_TYPE_CODE}" = "4" ]; then
		ROG_GTAXE11000=0
	fi
	if [ "${ROG_GTAC5300}" = "1" -o "${ROG_RTAC86U}" = "1" -o "${ROG_GTAC2900}" = "1" -o "${ROG_GTAX11000}" = "1" -o "${ROG_GTAXE11000}" = "1" -o "${ROG_GTAX6000}" = "1" ]; then
		UI_TYPE="ROG"
	fi
	if [ "${MODEL}" = "TUF-AX3000" ]; then
		UI_TYPE="TUF"
	fi
}

install_ui() {
	get_ui_type
	if [ "${UI_TYPE}" = "ROG" ]; then
		echo_date "安装ROG皮肤！"
		sed -i '/asuscss/d' "/koolshare/webs/Module_${module}.asp" >/dev/null 2>&1
	elif [ "${UI_TYPE}" = "TUF" ]; then
		echo_date "安装TUF皮肤！"
		sed -i '/asuscss/d' "/koolshare/webs/Module_${module}.asp" >/dev/null 2>&1
		sed -i 's/3e030d/3e2902/g;s/91071f/92650F/g;s/680516/D0982C/g;s/cf0a2c/c58813/g;s/700618/74500b/g;s/530412/92650F/g' "/koolshare/webs/Module_${module}.asp" >/dev/null 2>&1
	else
		echo_date "安装ASUSWRT皮肤！"
		sed -i '/rogcss/d' "/koolshare/webs/Module_${module}.asp" >/dev/null 2>&1
	fi
}

exit_install() {
	local state=$1
	case $state in
		1)
			echo_date "本插件适用于【koolshare 梅林改/官改 hnd/axhnd/axhnd.675x】固件平台！"
			echo_date "你的固件平台不能安装！退出安装！"
			rm -rf /tmp/rogclash_upd* >/dev/null 2>&1
			exit 1
			;;
		0|*)
			rm -rf /tmp/rogclash_upd* >/dev/null 2>&1
			exit 0
			;;
	esac
}

set_default_dbus() {
	local key=$1
	local val=$2
	if [ -z "$(dbus get "${key}")" ]; then
		dbus set "${key}=${val}"
	fi
}

install_now() {
	local TITLE="RogClash"
	local DESCR="基于 Mihomo 内核的高稳定 Clash 科学上网插件"
	local PLVER=$(cat "${DIR}/version" 2>/dev/null)
	[ -z "${PLVER}" ] && PLVER="1.0.0"

	# Stop running service before upgrade
	local ENABLE=$(dbus get "${module}_enable")
	if [ "${ENABLE}" = "1" -a -f "/koolshare/scripts/${module}_config.sh" ]; then
		echo_date "安装前先关闭 ${TITLE} 服务，以保证平滑升级..."
		sh "/koolshare/scripts/${module}_config.sh" stop >/dev/null 2>&1
	fi

	# Check JFFS free space before copying files (account for existing upgrade footprint)
	local DATA_DIR=$(dbus get "${module}_data_dir")
	[ -z "${DATA_DIR}" ] && DATA_DIR="/koolshare/rogclash"
	local NEED_KB=$(du -sk "${DIR}" | awk '{print $1}')
	local EXIST_KB=0
	if [ -d "${DATA_DIR}" ]; then
		EXIST_KB=$(du -sk "${DATA_DIR}" 2>/dev/null | awk '{print $1}')
		[ -z "${EXIST_KB}" ] && EXIST_KB=0
	fi
	local DELTA_KB=$((NEED_KB - EXIST_KB + 1536))
	local FREE_KB=$(df -k /jffs | awk 'NR==2{print $4}')
	if [ -n "${FREE_KB}" -a "${DELTA_KB}" -gt "0" ]; then
		if [ "${FREE_KB}" -lt "${DELTA_KB}" ]; then
			echo_date "错误：/jffs 分区剩余空间不足！需要约 ${DELTA_KB} KB，当前仅剩 ${FREE_KB} KB。"
			echo_date "建议改用轻量包 rogclash_lite.tar.gz，或将存储路径配置为外接 U 盘 (/mnt/sda1/rogclash)。"
			rm -rf "/tmp/${module}"* >/dev/null 2>&1
			exit 1
		fi
	fi

	# Clean old init links
	rm -f /koolshare/init.d/*rogclash*.sh >/dev/null 2>&1

	# Prepare persistent data dir
	mkdir -p "${DATA_DIR}/bin" "${DATA_DIR}/data" "${DATA_DIR}/subs" "${DATA_DIR}/config" "${DATA_DIR}/ui"

	echo_date "安装插件脚本与前端页面..."
	cp -rf "${DIR}/scripts/"* /koolshare/scripts/
	cp -rf "${DIR}/webs/"* /koolshare/webs/
	cp -rf "${DIR}/res/icon-rogclash.png" /koolshare/res/
	cp -rf "${DIR}/uninstall.sh" "/koolshare/scripts/uninstall_${module}.sh"

	# Optional bundled MetaCubeXD UI (compressed on JFFS, unpacked to /tmp RAM)
	if [ -f "${DIR}/res/rogclash_ui.tgz" ]; then
		echo_date "安装内置 MetaCubeXD 管理面板 (压缩存储于 ${DATA_DIR}/ui/rogclash_ui.tgz)..."
		cp -f "${DIR}/res/rogclash_ui.tgz" "${DATA_DIR}/ui/rogclash_ui.tgz"
		rm -rf /tmp/rc_ui /koolshare/res/rogclash_ui >/dev/null 2>&1
		mkdir -p /tmp/rc_ui
		tar -xzf "${DATA_DIR}/ui/rogclash_ui.tgz" -C /tmp/rc_ui >/dev/null 2>&1
		ln -sf /tmp/rc_ui /koolshare/res/rogclash_ui
	elif [ -d "${DIR}/res/rogclash_ui" ]; then
		echo_date "安装内置管理面板..."
		rm -rf /koolshare/res/rogclash_ui
		cp -rf "${DIR}/res/rogclash_ui" /koolshare/res/
	fi

	# Optional bundled Mihomo binary (Full package: prefer compressed mihomo.gz)
	if [ -f "${DIR}/bin/mihomo.gz" ]; then
		echo_date "安装内置 Mihomo 压缩内核 (${DATA_DIR}/bin/mihomo.gz)..."
		rm -f "${DATA_DIR}/bin/mihomo" /koolshare/bin/mihomo >/dev/null 2>&1
		cp -f "${DIR}/bin/mihomo.gz" "${DATA_DIR}/bin/mihomo.gz"
	elif [ -f "${DIR}/bin/mihomo" ]; then
		echo_date "安装内置 Mihomo 内核 (${DATA_DIR}/bin/mihomo)..."
		cp -f "${DIR}/bin/mihomo" "${DATA_DIR}/bin/mihomo"
		chmod 755 "${DATA_DIR}/bin/mihomo"
		ln -sf "${DATA_DIR}/bin/mihomo" /koolshare/bin/mihomo
	fi

	# Optional bundled GeoIP data (Full package)
	if [ -f "${DIR}/data/country.mmdb" ]; then
		echo_date "安装内置 GeoIP 数据库 (country.mmdb)..."
		cp -f "${DIR}/data/country.mmdb" "${DATA_DIR}/data/country.mmdb"
	fi

	# Permissions
	chmod 755 /koolshare/scripts/${module}_*.sh >/dev/null 2>&1
	chmod 755 "/koolshare/scripts/uninstall_${module}.sh" >/dev/null 2>&1

	# Startup & NAT hooks
	ln -sf "/koolshare/scripts/${module}_config.sh" /koolshare/init.d/S98rogclash.sh
	ln -sf "/koolshare/scripts/${module}_tproxy.sh" /koolshare/init.d/N98rogclash.sh

	# Adapt UI skin
	install_ui

	# Default dbus settings (preserve existing values on upgrade)
	echo_date "初始化插件默认参数..."
	set_default_dbus "${module}_enable" "0"
	set_default_dbus "${module}_proxy_mode" "redir_tproxy"
	set_default_dbus "${module}_dns_mode" "fake-ip"
	set_default_dbus "${module}_rule_mode" "rule"
	set_default_dbus "${module}_ipv6" "0"
	set_default_dbus "${module}_bypass_cn" "1"
	set_default_dbus "${module}_redir_port" "7892"
	set_default_dbus "${module}_tproxy_port" "7893"
	set_default_dbus "${module}_mixed_port" "7890"
	set_default_dbus "${module}_dns_port" "1053"
	set_default_dbus "${module}_ctrl_port" "9090"
	set_default_dbus "${module}_ctrl_secret" "rogclash"
	set_default_dbus "${module}_override_enable" "1"
	set_default_dbus "${module}_lan_mode" "all"
	set_default_dbus "${module}_lan_list" ""
	set_default_dbus "${module}_watchdog" "1"
	set_default_dbus "${module}_fc_flush" "1"
	set_default_dbus "${module}_gh_proxy" "https://gh-proxy.com/"
	set_default_dbus "${module}_data_dir" "${DATA_DIR}"
	set_default_dbus "${module}_sub_auto" "1"
	set_default_dbus "${module}_sub_cron_hour" "4"
	set_default_dbus "${module}_active_sub" ""

	# Register module in software center
	dbus set "${module}_version=${PLVER}"
	dbus set "softcenter_module_${module}_version=${PLVER}"
	dbus set "softcenter_module_${module}_install=1"
	dbus set "softcenter_module_${module}_name=${module}"
	dbus set "softcenter_module_${module}_title=${TITLE}"
	dbus set "softcenter_module_${module}_description=${DESCR}"

	# Clean extracted installer dir before starting service (preserve /tmp/rogclash runtime dir)
	case "${DIR}" in
		/tmp/rogclash_upd/*|/tmp/rogclash_upd)
			rm -rf "${DIR}" >/dev/null 2>&1
			;;
		/tmp/rogclash)
			rm -rf "${DIR}/install.sh" "${DIR}/uninstall.sh" "${DIR}/scripts" "${DIR}/webs" "${DIR}/res" "${DIR}/bin" "${DIR}/data" "${DIR}/.valid" "${DIR}/version" >/dev/null 2>&1
			;;
	esac

	# Re-enable if it was running before upgrade
	if [ "${ENABLE}" = "1" -a -f "/koolshare/scripts/${module}_config.sh" ]; then
		echo_date "升级完成，正在重新启动 ${TITLE}..."
		sh "/koolshare/scripts/${module}_config.sh" start >/dev/null 2>&1
	fi

	echo_date "${TITLE} v${PLVER} 安装完成！"
	exit_install 0
}

get_model
get_fw_type
platform_test
install_now
