#!/bin/sh
source /koolshare/scripts/base.sh
eval $(dbus export rogclash_)

DATA_DIR="${rogclash_data_dir:-/koolshare/rogclash}"
SEL_FILE="${DATA_DIR}/data/selected.conf"
TMP_FILE="/tmp/rogclash/selected.tmp"
CTRL_PORT="${rogclash_ctrl_port:-9090}"
CTRL_SECRET="${rogclash_ctrl_secret:-rogclash}"

url_encode() {
	printf '%s' "$1" | awk '
	BEGIN {
		for (i = 0; i < 256; i++) ord[sprintf("%c", i)] = i
	}
	{
		out = ""
		len = length($0)
		for (i = 1; i <= len; i++) {
			c = substr($0, i, 1)
			if (c ~ /[A-Za-z0-9_.~-]/) {
				out = out c
			} else {
				out = out sprintf("%%%02X", ord[c])
			}
		}
		printf "%s", out
	}'
}

save_selected() {
	[ -z "$(pidof mihomo)" ] && return 0
	mkdir -p /tmp/rogclash "${DATA_DIR}/data"
	local raw
	raw=$(curl -s --max-time 3 -H "Authorization: Bearer ${CTRL_SECRET}" "http://127.0.0.1:${CTRL_PORT}/proxies" 2>/dev/null)
	[ -z "${raw}" ] && return 0

	printf '%s\n' "${raw}" | awk '
	{
		s = $0
		while (match(s, /"name":"[^"]+"[^}]*"now":"[^"]+"[^}]*"type":"Selector"/)) {
			chunk = substr(s, RSTART, RLENGTH)
			s = substr(s, RSTART + RLENGTH)
			now = ""
			nm = ""
			if (match(chunk, /"now":"[^"]+"/)) {
				now = substr(chunk, RSTART + 7, RLENGTH - 8)
			}
			if (match(chunk, /"name":"[^"]+"/)) {
				nm = substr(chunk, RSTART + 8, RLENGTH - 9)
			}
			if (nm != "" && now != "" && nm != "GLOBAL") {
				print nm "\t" now
			}
		}
	}' | sort > "${TMP_FILE}"

	if [ -s "${TMP_FILE}" ]; then
		if [ ! -f "${SEL_FILE}" ] || ! cmp -s "${TMP_FILE}" "${SEL_FILE}"; then
			cp -f "${TMP_FILE}" "${SEL_FILE}"
		fi
	fi
	rm -f "${TMP_FILE}"
}

restore_selected() {
	[ ! -s "${SEL_FILE}" ] && return 0
	[ -z "$(pidof mihomo)" ] && return 0
	local group node enc_group payload
	while IFS="$(printf '\t')" read -r group node; do
		[ -z "${group}" -o -z "${node}" ] && continue
		enc_group=$(url_encode "${group}")
		payload="{\"name\":\"${node}\"}"
		curl -s --max-time 3 -X PUT \
			-H "Authorization: Bearer ${CTRL_SECRET}" \
			-H "Content-Type: application/json" \
			-d "${payload}" \
			"http://127.0.0.1:${CTRL_PORT}/proxies/${enc_group}" >/dev/null 2>&1
	done < "${SEL_FILE}"
}

case "$1" in
	save)
		save_selected
		;;
	restore)
		restore_selected
		;;
	*)
		echo "Usage: $0 {save|restore}"
		exit 1
		;;
esac
