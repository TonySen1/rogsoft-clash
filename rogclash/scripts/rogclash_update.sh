#!/bin/sh
source /koolshare/scripts/base.sh
alias echo_date='echo 【$(TZ=UTC-8 date -R +%Y年%m月%d日\ %X)】:'

eval $(dbus export rogclash_)

get_data_dir() {
	local d="${rogclash_data_dir}"
	[ -z "${d}" ] && d="/koolshare/rogclash"
	echo "${d}"
}

DATA_DIR=$(get_data_dir)
GH_PROXY="${rogclash_gh_proxy}"
mkdir -p "${DATA_DIR}/bin" "${DATA_DIR}/data" /tmp/rogclash

# Resolve latest release tag via HTTP redirect (avoids GitHub API rate limits)
get_latest_tag() {
	local repo="$1"
	local url="https://github.com/${repo}/releases/latest"
	local loc=$(curl -fsSI --connect-timeout 10 --max-time 20 "${url}" 2>/dev/null | grep -i "^location:" | tail -n 1 | tr -d '\r' | awk '{print $2}')
	local tag="${loc##*/}"
	if [ -z "${tag}" -o "${tag}" = "latest" ]; then
		local eff=$(curl -fsSLI -o /dev/null -w '%{url_effective}' --connect-timeout 10 --max-time 20 "${GH_PROXY}${url}" 2>/dev/null)
		tag="${eff##*/}"
	fi
	if [ -z "${tag}" -o "${tag}" = "latest" ]; then
		tag=$(curl -fsSL --connect-timeout 10 --max-time 20 "https://api.github.com/repos/${repo}/releases/latest" 2>/dev/null | grep -o '"tag_name":[ \t]*"[^"]*"' | head -n 1 | cut -d'"' -f4)
	fi
	[ "${tag}" = "latest" ] && tag=""
	echo "${tag}"
}

update_core() {
	echo_date "正在检测 Mihomo 最新版本..."
	local tag=$(get_latest_tag "MetaCubeX/mihomo")
	if [ -z "${tag}" ]; then
		echo_date "错误：无法获取 Mihomo 最新版本号，请检查网络或 GitHub 加速镜像设置！"
		return 1
	fi
	echo_date "检测到 Mihomo 最新版本：${tag}"

	local dl_url="${GH_PROXY}https://github.com/MetaCubeX/mihomo/releases/download/${tag}/mihomo-linux-arm64-${tag}.gz"
	echo_date "正在下载: ${dl_url}"
	curl -fSL --connect-timeout 15 --max-time 180 "${dl_url}" -o /tmp/rogclash/mihomo.gz.new
	if [ "$?" != "0" -o ! -s /tmp/rogclash/mihomo.gz.new ]; then
		rm -f /tmp/rogclash/mihomo.gz.new
		echo_date "错误：Mihomo 内核下载失败！"
		return 1
	fi

	echo_date "正在解压并校验内核二进制..."
	gzip -dc /tmp/rogclash/mihomo.gz.new > /tmp/rogclash/mihomo.new
	chmod 755 /tmp/rogclash/mihomo.new

	local ver_out=$(/tmp/rogclash/mihomo.new -v 2>/dev/null | head -n 1)
	if [ -z "${ver_out}" ]; then
		rm -f /tmp/rogclash/mihomo.new /tmp/rogclash/mihomo.gz.new
		echo_date "错误：下载的内核无法在当前架构运行或已损坏！"
		return 1
	fi
	echo_date "校验成功：${ver_out}"

	local was_running=0
	if [ -n "$(pidof mihomo)" ]; then
		was_running=1
		sh /koolshare/scripts/rogclash_core.sh stop
	fi

	rm -f "${DATA_DIR}/bin/mihomo" /koolshare/bin/mihomo >/dev/null 2>&1
	mv -f /tmp/rogclash/mihomo.gz.new "${DATA_DIR}/bin/mihomo.gz"
	mv -f /tmp/rogclash/mihomo.new /tmp/rogclash/mihomo
	chmod 755 /tmp/rogclash/mihomo
	echo_date "Mihomo 内核更新完成 (已压缩存储于 ${DATA_DIR}/bin/mihomo.gz)！"

	if [ "${was_running}" = "1" -o "${rogclash_enable}" = "1" ]; then
		sh /koolshare/scripts/rogclash_core.sh start
	fi
}

update_ui() {
	echo_date "正在检测 MetaCubeXD 面板最新版本..."
	local tag=$(get_latest_tag "MetaCubeX/metacubexd")
	if [ -z "${tag}" ]; then
		echo_date "错误：无法获取 MetaCubeXD 最新版本号！"
		return 1
	fi
	echo_date "检测到 MetaCubeXD 最新版本：${tag}"

	local dl_url="${GH_PROXY}https://github.com/MetaCubeX/metacubexd/releases/download/${tag}/compressed-dist.tgz"
	echo_date "正在下载: ${dl_url}"
	curl -fSL --connect-timeout 15 --max-time 120 "${dl_url}" -o /tmp/rogclash/rogclash_ui.tgz.new
	if [ "$?" != "0" -o ! -s /tmp/rogclash/rogclash_ui.tgz.new ]; then
		rm -f /tmp/rogclash/rogclash_ui.tgz.new
		echo_date "错误：MetaCubeXD 面板下载失败！"
		return 1
	fi

	mkdir -p "${DATA_DIR}/ui" /tmp/rogclash/ui_tmp
	if ! tar -xzf /tmp/rogclash/rogclash_ui.tgz.new -C /tmp/rogclash/ui_tmp >/dev/null 2>&1 || [ ! -f /tmp/rogclash/ui_tmp/index.html ]; then
		rm -rf /tmp/rogclash/ui_tmp /tmp/rogclash/rogclash_ui.tgz.new
		echo_date "错误：面板压缩包校验失败！"
		return 1
	fi

	mv -f /tmp/rogclash/rogclash_ui.tgz.new "${DATA_DIR}/ui/rogclash_ui.tgz"
	rm -rf /tmp/rc_ui /koolshare/res/rogclash_ui
	mv -f /tmp/rogclash/ui_tmp /tmp/rc_ui
	ln -sf /tmp/rc_ui /koolshare/res/rogclash_ui
	echo_date "MetaCubeXD 管理面板更新完成 (已压缩存储于 ${DATA_DIR}/ui/rogclash_ui.tgz)！"
}

update_geodata() {
	echo_date "正在更新 GeoIP 数据库 (Loyalsoldier Country-only-cn-private.mmdb)..."
	local raw_url="https://github.com/Loyalsoldier/geoip/releases/latest/download/Country-only-cn-private.mmdb"
	curl -fSL --connect-timeout 15 --max-time 120 "${GH_PROXY}${raw_url}" -o /tmp/rogclash/country.mmdb.new 2>/dev/null
	if [ "$?" != "0" -o ! -s /tmp/rogclash/country.mmdb.new ] && [ -n "${GH_PROXY}" ]; then
		echo_date "加速镜像下载失败，尝试直连 GitHub..."
		curl -fSL --connect-timeout 15 --max-time 120 "${raw_url}" -o /tmp/rogclash/country.mmdb.new
	fi
	if [ "$?" != "0" -o ! -s /tmp/rogclash/country.mmdb.new ]; then
		rm -f /tmp/rogclash/country.mmdb.new
		echo_date "错误：country.mmdb 下载失败！"
		return 1
	fi
	mv -f /tmp/rogclash/country.mmdb.new "${DATA_DIR}/data/country.mmdb"
	mkdir -p /tmp/rc_data
	ln -sf "${DATA_DIR}/data/country.mmdb" /tmp/rc_data/country.mmdb
	echo_date "GeoIP 数据库更新完成！若服务正在运行，请重启生效。"
}

update_plugin() {
	echo_date "正在检测 RogClash 插件最新版本..."
	local tag=$(get_latest_tag "TonySen1/rogsoft-clash")
	if [ -z "${tag}" ]; then
		echo_date "错误：无法获取 RogClash 最新版本号，请检查网络或 GitHub 加速镜像设置！"
		return 1
	fi
	local remote_ver="${tag#v}"
	local local_ver=$(dbus get rogclash_version)
	[ -z "${local_ver}" ] && local_ver="0.0.0"
	echo_date "当前版本: v${local_ver} | 最新版本: v${remote_ver}"
	if [ "${remote_ver}" = "${local_ver}" ]; then
		echo_date "当前已是最新版本 (v${local_ver})，无需更新！"
		return 0
	fi

	local raw_url="https://github.com/TonySen1/rogsoft-clash/releases/download/${tag}/rogclash_lite.tar.gz"
	echo_date "正在下载更新包 (${tag}/rogclash_lite.tar.gz)..."
	rm -rf /tmp/rogclash_upd /tmp/rogclash_upd.tar.gz
	curl -fSL --connect-timeout 15 --max-time 60 "${GH_PROXY}${raw_url}" -o /tmp/rogclash_upd.tar.gz 2>/dev/null
	if [ "$?" != "0" -o ! -s /tmp/rogclash_upd.tar.gz ] && [ -n "${GH_PROXY}" ]; then
		echo_date "加速镜像下载失败，尝试直连 GitHub..."
		curl -fSL --connect-timeout 15 --max-time 60 "${raw_url}" -o /tmp/rogclash_upd.tar.gz
	fi
	if [ "$?" != "0" -o ! -s /tmp/rogclash_upd.tar.gz ]; then
		rm -f /tmp/rogclash_upd.tar.gz
		echo_date "错误：RogClash 更新包下载失败！"
		return 1
	fi

	mkdir -p /tmp/rogclash_upd
	if ! tar -zxf /tmp/rogclash_upd.tar.gz -C /tmp/rogclash_upd >/dev/null 2>&1; then
		rm -rf /tmp/rogclash_upd /tmp/rogclash_upd.tar.gz
		echo_date "错误：更新包解压失败！"
		return 1
	fi
	if [ ! -f /tmp/rogclash_upd/rogclash/install.sh ] || [ ! -f /tmp/rogclash_upd/rogclash/webs/Module_rogclash.asp ]; then
		rm -rf /tmp/rogclash_upd /tmp/rogclash_upd.tar.gz
		echo_date "错误：更新包结构校验失败！"
		return 1
	fi

	echo_date "校验通过，正在平滑升级插件到 v${remote_ver}..."
	sh /tmp/rogclash_upd/rogclash/install.sh
	local rc=$?
	rm -rf /tmp/rogclash_upd /tmp/rogclash_upd.tar.gz
	return ${rc}
}

case "$1" in
	plugin) update_plugin ;;
	core) update_core ;;
	ui) update_ui ;;
	geodata) update_geodata ;;
	*) echo "Usage: $0 {plugin|core|ui|geodata}" ;;
esac
