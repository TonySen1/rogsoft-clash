#!/bin/sh
# Sourced inside the subscription download subshell. Keep binary data in files.
NEO_VERSION=0.48.2.6
NEO_UA="clash-neo/openwrt/v$NEO_VERSION"
NEO_API_ENC=4f33fced0a4fda183ff7dafa213298d86c6095621ace17fba6f5ed04759337cf
NEO_API_MAC=5f995f552937ff859a4f9410bab095d1d3d4f2d1a4598fc5c976eae10e229f57
NEO_FIELD_ENC=0102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f20
NEO_FIELD_MAC=2122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f40

neo_sha256() {
	openssl dgst -sha256 | awk 'length($NF)==64 {print $NF; ok=1} END {exit !ok}'
}

neo_tag() {
	openssl dgst -sha256 -mac HMAC -macopt "hexkey:$1" -binary \
		< "$work/payload" > "$work/mac" || return 1
	head -c 8 "$work/mac" > "$work/tag" && [ "$(wc -c < "$work/tag")" -eq 8 ]
}

# stdin -> padded base64url. Optional third argument fixes the nonce for tests.
neo_encrypt() (
	nonce_hex=${3:-}
	if [ -z "$nonce_hex" ]; then
		nonce_hex=$(openssl rand -hex 8) || exit 1
	fi
	printf '%s\n' "$nonce_hex" | grep -Eq '^[0-9a-f]{16}$' || exit 1
	# POSIX printf understands octal escapes, including embedded zero bytes.
	rest=$nonce_hex
	while [ -n "$rest" ]; do
		byte=$(printf '%.2s' "$rest")
		printf "\\$(printf '%03o' "0x$byte")" || exit 1
		rest=${rest#??}
	done > "$work/payload"
	openssl enc -aes-256-ctr -K "$1" -iv "${nonce_hex}0000000000000000" >> "$work/payload" || exit 1
	neo_tag "$2" && cat "$work/tag" >> "$work/payload" || exit 1
	openssl base64 -A -in "$work/payload" -out "$work/encoded" || exit 1
	tr '+/' '-_' < "$work/encoded"
)

# Only a single nonblank base64url line is an encrypted response.
neo_token() {
	awk '
		{ sub(/^[[:space:]]+/, ""); sub(/[[:space:]]+$/, "") }
		length($0) {
			if (seen++ || $0 !~ /^[A-Za-z0-9_-]+=?=?$/) exit 1
			printf "%s", $0
		}
		END { if (!seen) exit 1 }
	' "$1" > "$work/token"
}

neo_decrypt() (
	if ! neo_token "$1"; then
		[ "${4:-}" = auto ] || exit 1
		cat "$1"
		exit $?
	fi
	shift
	size=$(wc -c < "$work/token")
	[ $((size % 4)) -eq 0 ] || exit 1
	tr '_-' '/+' < "$work/token" | openssl base64 -d -A > "$work/raw" || exit 1
	size=$(wc -c < "$work/raw")
	[ "$size" -gt 16 ] || exit 1
	head -c "$((size - 8))" "$work/raw" > "$work/payload" || exit 1
	neo_tag "$2" || exit 1
	actual=$(tail -c 8 "$work/raw" | hexdump -ve '1/1 "%02x"')
	[ "${#actual}" -eq 16 ] && [ "$actual" = "$(hexdump -ve '1/1 "%02x"' "$work/tag")" ] || exit 1
	nonce_hex=$(head -c 8 "$work/payload" | hexdump -ve '1/1 "%02x"')
	[ "${#nonce_hex}" -eq 16 ] || exit 1
	tail -c +9 "$work/payload" | openssl enc -d -aes-256-ctr -K "$1" -iv "${nonce_hex}0000000000000000"
)

neo_decode_subscription() {
	neo_decrypt "$1" "$NEO_FIELD_ENC" "$NEO_FIELD_MAC" auto
}

# Only return a path we created. A collision must never arm a cleanup trap.
neo_temp_dir() (
	umask 077
	suffix=$(openssl rand -hex 6) || exit 1
	[ "${#suffix}" -eq 12 ] || exit 1
	dir="$1.$suffix"
	mkdir -m 700 "$dir" && printf '%s\n' "$dir"
)

neo_instance_id() (
	umask 077
	file="$DATA_DIR/config/neo_instance_id"
	if [ -f "$file" ] && [ "$(wc -c < "$file")" -le 33 ] &&
		[ "$(awk 'END {print NR}' "$file")" -eq 1 ] &&
		grep -Eq '^[0-9a-f]{32}$' "$file"; then
		chmod 600 "$file" && cat "$file"
	else
		value=$(openssl rand -hex 16) || exit 1
		dir=$(neo_temp_dir "$file") || exit 1
		trap 'rm -rf "$dir"' EXIT
		trap 'exit 1' HUP INT TERM
		stage="$dir/id"
		printf '%s\n' "$value" > "$stage" && chmod 600 "$stage" &&
			mv -f "$stage" "$file" && printf '%s' "$value"
	fi
)

neo_uid() (
	uid=$(id -u 2>/dev/null) || uid=
	case "$uid" in
		''|*[!0-9]*)
			# Uid columns are real, effective, saved and filesystem UID.
			uid=$(awk '$1 == "Uid:" && $3 ~ /^[0-9]+$/ {print $3; exit}' /proc/self/status 2>/dev/null) || uid=
			;;
	esac
	printf '%s' "${uid:-0}"
)

neo_hostname() {
	(hostname 2>/dev/null || uname -n) | awk '
		BEGIN { for(i=1;i<32;i++) escape[sprintf("%c",i)]=sprintf("\\u%04x",i) }
		NR>1 { printf "\\n" }
		{
			for(i=1;i<=length($0);i++) {
				c=substr($0,i,1)
				if (c=="\\" || c=="\"") printf "\\"
				printf "%s", (c in escape ? escape[c] : c)
			}
		}'
}

neo_proof() (
	url=${1%%#*}
	scheme=$(printf '%s' "${url%%:*}" | tr 'A-Z' 'a-z')
	case "$scheme" in http|https) ;; *) exit 1 ;; esac
	rest=${url#*://}
	authority=${rest%%[/?]*}
	uri=${rest#"$authority"}
	case "$uri" in /*) ;; *) uri="/$uri" ;; esac
	host=$(printf '%s' "${authority##*@}" | tr 'A-Z' 'a-z')
	case "$scheme:$host" in http:*:80|https:*:443) host=${host%:*} ;; esac
	origin_hash=$(printf '%s' "$scheme://$host" | neo_sha256) || exit 1
	scope_hash=$(printf '%s' "$uri" | neo_sha256) || exit 1

	instance=$(neo_instance_id) || exit 1
	machine=$(tr -d '[:space:]' 2>/dev/null < /etc/machine-id | tr 'A-Z' 'a-z')
	if printf '%s\n' "$machine" | grep -Eq '^[0-9a-f]{32}$'; then
		source=machine-id
		errors='[]'
	else
		machine=$instance
		source=instance-fallback
		errors='["machine_identity_unavailable_or_invalid"]'
	fi
	machine_hash=$(printf '%s\0%s\0%s\0' clash-neo-machine-v2 linux "$machine" | neo_sha256) || exit 1
	name=$(neo_hostname) || exit 1
	uid=$(neo_uid) || exit 1
	now=${NEO_NOW:-$(date +%s)}
	nonce=${NEO_NONCE:-$(openssl rand -base64 18 | tr '+/' '-_')}
	[ "${#nonce}" -eq 24 ] || exit 1
	printf '{"version":2,"identity":{"hostname":"%s","username":"root","app_version":"%s","platform":"linux","machine_source":"%s","user_source":"uid","user_id":"%s","instance_id":"%s","machine_hash":"%s","collection_errors":%s,"version":3},"generated_at":%s,"expires_at":%s,"nonce":"%s","api_origin_hash":"%s","scope_hash":"%s","platform":"linux","device_name":"%s","app_version":"%s"}' \
		"$name" "$NEO_VERSION" "$source" "$uid" "$instance" "$machine_hash" "$errors" \
		"$now" "$((now + 180))" "$nonce" "$origin_hash" "$scope_hash" "$name" "$NEO_VERSION"
)

neo_request() (
	neo_proof "$1" > "$work/proof" || exit 1
	data=$(neo_encrypt "$NEO_API_ENC" "$NEO_API_MAC" < "$work/proof") || exit 1
	[ -n "$data" ] || exit 1
	printf '{"data":"%s","md5":""}' "$data"
)

neo_download() (
	umask 077
	export LC_ALL=C
	work=$(neo_temp_dir /tmp/rogclash-neo) || exit 1
	trap 'rm -rf "$work"' EXIT
	trap 'exit 1' HUP INT TERM
	neo_request "$1" > "$work/request" || exit 1
	url=${1%%#*}
	dest=$2
	shift 2
	# Ignore curlrc, disable URL globbing and reject redirects even with a YAML body.
	status=$(curl -q -fsS -g "$@" --connect-timeout 15 --max-time 60 \
		-A "$NEO_UA" -H "Content-Type: application/json" \
		-X POST --data-binary "@$work/request" -o "$work/response" -w '%{http_code}' -- "$url") || exit 1
	case "$status" in 2??) ;; *) exit 1 ;; esac
	neo_decode_subscription "$work/response" > "$dest"
)
