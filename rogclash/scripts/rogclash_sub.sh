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
SUBS_DIR="${DATA_DIR}/subs"
SUBS_LIST="${DATA_DIR}/subs.list"
mkdir -p "${SUBS_DIR}" "${DATA_DIR}/config"

download_yaml() (
	local url="$1"
	local out="$2"
	local tmp="${out}.tmp"
	rm -f "${tmp}"

	local proxy_arg=""
	if [ -n "$(pidof mihomo)" ] && [ "${rogclash_sub_use_proxy}" = "1" ]; then
		local mp="${rogclash_mixed_port:-7890}"
		proxy_arg="-x http://127.0.0.1:${mp}"
	fi

	echo_date "正在下载订阅..."
	if printf '%s\n' "${url%%#*}" | grep -Eq '[?&]neo=[01](&|$)'; then
		umask 077
		. /koolshare/scripts/rogclash_neo.sh
		# ash 在 EXIT trap 前释放 local 变量，stage 由 download_yaml 子壳隔离。
		stage=$(neo_temp_dir "$out" 2>/dev/null) || return 1
		trap 'rm -rf "$stage"' EXIT
		trap 'exit 1' HUP INT TERM
		tmp="$stage/sub.yaml"
		{
			if [ -n "${proxy_arg}" ]; then
				neo_download "$url" "$tmp" -x "http://127.0.0.1:${mp}"
			else
				neo_download "$url" "$tmp"
			fi
		} 2>/dev/null
	elif command -v curl >/dev/null 2>&1; then
		curl -fsSL ${proxy_arg} --connect-timeout 15 --max-time 60 -A "clash-verge/v1.7.7" "${url}" -o "${tmp}"
	else
		wget -q --timeout=30 -O "${tmp}" "${url}"
	fi

	if [ "$?" != "0" -o ! -s "${tmp}" ]; then
		rm -f "${tmp}"
		echo_date "错误：订阅下载失败！请检查网络或订阅链接。"
		return 1
	fi

	sed -i 's/\r$//' "${tmp}"
	if ! grep -Eq "^(proxies|proxy-providers):" "${tmp}"; then
		rm -f "${tmp}"
		echo_date "错误：下载内容不是有效的 Clash YAML 配置（缺少 proxies 或 proxy-providers 字段）！"
		return 1
	fi

	mv -f "${tmp}" "${out}"
)

add_sub() {
	local name=$(echo "${rogclash_sub_new_name}" | tr -d '|\r\n')
	local url=$(echo "${rogclash_sub_new_url}" | tr -d '|\r\n ')
	if [ -z "${name}" -o -z "${url}" ]; then
		echo_date "错误：订阅名称和订阅链接不能为空！"
		return 1
	fi
	local id="sub_$(date +%s)"
	if download_yaml "${url}" "${SUBS_DIR}/${id}.yaml"; then
		local now=$(TZ=UTC-8 date "+%Y-%m-%d %H:%M")
		touch "${SUBS_LIST}"
		echo "${id}|${name}|${url}|${now}" >> "${SUBS_LIST}"
		if [ -z "$(dbus get rogclash_active_sub)" ]; then
			dbus set rogclash_active_sub="${id}"
		fi
		dbus remove rogclash_sub_new_name
		dbus remove rogclash_sub_new_url
		echo_date "订阅【${name}】添加成功！"
	fi
}

update_one() {
	local target_id="$1"
	[ ! -f "${SUBS_LIST}" ] && return 1
	local line=$(grep "^${target_id}|" "${SUBS_LIST}" | head -n 1)
	if [ -z "${line}" ]; then
		echo_date "未找到订阅 ID: ${target_id}"
		return 1
	fi
	local name=$(echo "${line}" | awk -F'|' '{print $2}')
	local url=$(echo "${line}" | awk -F'|' '{print $3}')
	if download_yaml "${url}" "${SUBS_DIR}/${target_id}.yaml"; then
		local now=$(TZ=UTC-8 date "+%Y-%m-%d %H:%M")
		awk -F'|' -v OFS='|' -v tid="${target_id}" -v tm="${now}" '{if($1==tid){$4=tm} print}' "${SUBS_LIST}" > "${SUBS_LIST}.tmp"
		mv -f "${SUBS_LIST}.tmp" "${SUBS_LIST}"
		echo_date "订阅【${name}】更新成功！"
		return 0
	fi
	return 1
}

update_sub() {
	local target_id="${rogclash_sub_op_id}"
	if [ -z "${target_id}" ]; then
		target_id="${rogclash_active_sub}"
	fi
	if [ -z "${target_id}" -o "${target_id}" = "all" ]; then
		update_all
		return $?
	fi
	if update_one "${target_id}"; then
		if [ "${target_id}" = "$(dbus get rogclash_active_sub)" -a "$(dbus get rogclash_enable)" = "1" ]; then
			echo_date "当前启用订阅已更新，正在平滑重启 RogClash..."
			sh /koolshare/scripts/rogclash_core.sh restart
		fi
	fi
}

update_all() {
	if [ ! -s "${SUBS_LIST}" ]; then
		echo_date "订阅列表为空，无需更新。"
		return 0
	fi
	local updated_active=0
	local active=$(dbus get rogclash_active_sub)
	for tid in $(cut -d'|' -f1 "${SUBS_LIST}"); do
		[ -z "${tid}" ] && continue
		if update_one "${tid}"; then
			[ "${tid}" = "${active}" ] && updated_active=1
		fi
	done
	if [ "${updated_active}" = "1" -a "$(dbus get rogclash_enable)" = "1" ]; then
		echo_date "当前启用订阅已更新，正在重启 RogClash..."
		sh /koolshare/scripts/rogclash_core.sh restart
	fi
}

delete_sub() {
	local target_id="${rogclash_sub_op_id}"
	[ -z "${target_id}" -o ! -f "${SUBS_LIST}" ] && return 1
	grep -v "^${target_id}|" "${SUBS_LIST}" > "${SUBS_LIST}.tmp"
	mv -f "${SUBS_LIST}.tmp" "${SUBS_LIST}"
	rm -f "${SUBS_DIR}/${target_id}.yaml"
	if [ "$(dbus get rogclash_active_sub)" = "${target_id}" ]; then
		local next_id=$(head -n 1 "${SUBS_LIST}" | cut -d'|' -f1)
		dbus set rogclash_active_sub="${next_id}"
	fi
	echo_date "订阅已删除。"
}

select_sub() {
	local target_id="${rogclash_sub_op_id}"
	if [ -z "${target_id}" ]; then
		dbus set rogclash_active_sub=""
		echo_date "已切换为【本地 YAML 配置】！"
	elif [ -f "${SUBS_DIR}/${target_id}.yaml" ]; then
		dbus set rogclash_active_sub="${target_id}"
		local name=$(grep "^${target_id}|" "${SUBS_LIST}" | head -n 1 | awk -F'|' '{print $2}')
		echo_date "已切换启用订阅为【${name}】！"
	else
		echo_date "错误：订阅文件不存在！"
		return 1
	fi
	if [ "$(dbus get rogclash_enable)" = "1" ]; then
		sh /koolshare/scripts/rogclash_core.sh restart
	fi
}

save_local() {
	local b64="${rogclash_local_yaml_b64}"
	if [ -n "${b64}" ]; then
		echo "${b64}" | base64 -d > "${DATA_DIR}/config/local.yaml" 2>/dev/null
		dbus remove rogclash_local_yaml_b64
	elif [ -n "${rogclash_local_yaml}" ]; then
		printf "%s\n" "${rogclash_local_yaml}" > "${DATA_DIR}/config/local.yaml"
		dbus remove rogclash_local_yaml
	fi
	sed -i 's/\r$//' "${DATA_DIR}/config/local.yaml" 2>/dev/null
	if [ -s "${DATA_DIR}/config/local.yaml" ]; then
		dbus set rogclash_active_sub=""
		echo_date "本地 YAML 配置已保存并设为当前激活配置！"
		if [ "$(dbus get rogclash_enable)" = "1" ]; then
			sh /koolshare/scripts/rogclash_core.sh restart
		fi
	else
		echo_date "错误：本地 YAML 内容为空！"
	fi
}

save_custom_rules() {
	local b64="${rogclash_custom_rules_b64}"
	if [ -n "${b64}" ]; then
		if echo "${b64}" | base64 -d > "${DATA_DIR}/config/custom_rules.txt"; then
			dbus remove rogclash_custom_rules_b64
			echo_date "自定义分流规则已保存！"
		else
			echo_date "错误：写入自定义分流规则失败，请检查存储空间！"
			return 1
		fi
	fi
}

case "$1" in
	add) add_sub ;;
	update) update_sub ;;
	update_all) update_all ;;
	delete) delete_sub ;;
	select) select_sub ;;
	save_local) save_local ;;
	save_custom_rules) save_custom_rules ;;
	*) echo "Usage: $0 {add|update|update_all|delete|select|save_local|save_custom_rules}" ;;
esac
