#!/bin/sh
source /koolshare/scripts/base.sh

eval $(dbus export rogclash_)

DATA_DIR="${rogclash_data_dir:-/koolshare/rogclash}"

MIHOMO_BIN=""
if [ -x "${DATA_DIR}/bin/mihomo" ]; then
	MIHOMO_BIN="${DATA_DIR}/bin/mihomo"
elif [ -x "/tmp/rogclash/mihomo" ]; then
	MIHOMO_BIN="/tmp/rogclash/mihomo"
elif [ -x "/koolshare/rogclash/bin/mihomo" ]; then
	MIHOMO_BIN="/koolshare/rogclash/bin/mihomo"
elif [ -x "/koolshare/bin/mihomo" ]; then
	MIHOMO_BIN="/koolshare/bin/mihomo"
fi

PID=$(pidof mihomo | awk '{print $1}')
RUNNING=0
MEM_KB=0
if [ -n "${PID}" ]; then
	RUNNING=1
	MEM_KB=$(awk '/VmRSS/{print $2}' "/proc/${PID}/status" 2>/dev/null)
	[ -z "${MEM_KB}" ] && MEM_KB=0
fi

# 运行中优先查询控制端口，避免低内存设备同时启动第二个内核。
MIHOMO_VER=""
if [ -n "${PID}" ] && response=$(curl -q -s --max-time 3 -w '\n%{http_code}' \
	-H "Authorization: Bearer ${rogclash_ctrl_secret:-rogclash}" \
	"http://127.0.0.1:${rogclash_ctrl_port:-9090}/version" 2>/dev/null); then
	if [ "$(printf '%s\n' "$response" | tail -n 1)" = 200 ]; then
		MIHOMO_VER=$(printf '%s\n' "$response" | sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([a-zA-Z0-9._+-]*\)".*/\1/p' | head -n 1)
	fi
fi
if [ -z "${MIHOMO_VER}" ]; then
	if [ -n "${MIHOMO_BIN}" ]; then
		MIHOMO_VER=$("${MIHOMO_BIN}" -v 2>/dev/null | head -n 1 | awk '{print $3}')
		[ -z "${MIHOMO_VER}" ] && MIHOMO_VER="已安装"
	elif [ -s "${DATA_DIR}/bin/mihomo.gz" ]; then
		MIHOMO_VER="已内置 (待启动解压)"
	else
		MIHOMO_VER="未安装"
	fi
fi

UI_OK=0
if [ -f "/koolshare/res/rogclash_ui/index.html" ] || [ -s "${DATA_DIR}/ui/rogclash_ui.tgz" ]; then
	UI_OK=1
fi

GEO_OK=0
[ -s "${DATA_DIR}/data/country.mmdb" ] && GEO_OK=1

JFFS_FREE_KB=$(df /jffs 2>/dev/null | awk 'NR==2{print $4}')
[ -z "${JFFS_FREE_KB}" ] && JFFS_FREE_KB=0

TPROXY_OK=0
if lsmod 2>/dev/null | grep -q "xt_TPROXY" || modprobe -n xt_TPROXY >/dev/null 2>&1; then
	TPROXY_OK=1
fi

TUN_OK=0
if [ -e /dev/net/tun ] || modprobe -n tun >/dev/null 2>&1; then
	TUN_OK=1
fi

SUBS_JSON="[]"
SUBS_LIST="${DATA_DIR}/subs.list"
if [ -s "${SUBS_LIST}" ]; then
	SUBS_JSON=$(awk -F'|' '
	BEGIN { printf "[" }
	NF >= 3 {
		if (c > 0) printf ","
		c++
		gsub(/"/, "\\\"", $1)
		gsub(/"/, "\\\"", $2)
		gsub(/"/, "\\\"", $3)
		gsub(/"/, "\\\"", $4)
		printf "{\"id\":\"%s\",\"name\":\"%s\",\"url\":\"%s\",\"updated\":\"%s\"}", $1, $2, $3, $4
	}
	END { printf "]" }
	' "${SUBS_LIST}")
fi

ACTIVE_NAME="本地 YAML 配置"
if [ -n "${rogclash_active_sub}" -a -s "${SUBS_LIST}" ]; then
	FOUND_NAME=$(grep "^${rogclash_active_sub}|" "${SUBS_LIST}" | head -n 1 | awk -F'|' '{print $2}')
	[ -n "${FOUND_NAME}" ] && ACTIVE_NAME="${FOUND_NAME}"
fi

CUSTOM_RULES_B64=""
if [ -s "${DATA_DIR}/config/custom_rules.txt" ]; then
	CUSTOM_RULES_B64=$(base64 "${DATA_DIR}/config/custom_rules.txt" 2>/dev/null | tr -d '\r\n')
fi

JSON=$(printf '{"running":%s,"pid":"%s","mem_kb":%s,"mihomo_ver":"%s","ui_ok":%s,"geo_ok":%s,"jffs_free_kb":%s,"tproxy_ok":%s,"tun_ok":%s,"active_sub":"%s","active_name":"%s","subs":%s,"custom_rules_b64":"%s"}' \
	"${RUNNING}" "${PID}" "${MEM_KB}" "${MIHOMO_VER}" "${UI_OK}" "${GEO_OK}" "${JFFS_FREE_KB}" "${TPROXY_OK}" "${TUN_OK}" "${rogclash_active_sub}" "${ACTIVE_NAME}" "${SUBS_JSON}" "${CUSTOM_RULES_B64}")

B64=$(printf '%s' "${JSON}" | base64 | tr -d '\r\n')
http_response "${B64}"
