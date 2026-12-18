#!/bin/sh
source /koolshare/scripts/base.sh

eval $(dbus export rogclash_)

FORCE="$2"
CACHE_FILE="/tmp/rogclash/latest_ver.cache"
mkdir -p /tmp/rogclash

LOCAL_VER="${rogclash_version:-0.0.0}"
GH_PROXY="${rogclash_gh_proxy}"
REPO="TonySen1/rogsoft-clash"
URL="https://github.com/${REPO}/releases/latest"

REMOTE_TAG=""
NOW=$(date +%s)

if [ "${FORCE}" != "1" -a -s "${CACHE_FILE}" ]; then
	CACHE_TS=$(awk -F'|' '{print $1}' "${CACHE_FILE}" 2>/dev/null)
	CACHE_TAG=$(awk -F'|' '{print $2}' "${CACHE_FILE}" 2>/dev/null)
	if [ -n "${CACHE_TS}" -a -n "${CACHE_TAG}" ] && [ "$((NOW - CACHE_TS))" -lt "600" ]; then
		REMOTE_TAG="${CACHE_TAG}"
	fi
fi

if [ -z "${REMOTE_TAG}" ]; then
	LOC=$(curl -fsSI --connect-timeout 6 --max-time 10 "${URL}" 2>/dev/null | grep -i "^location:" | tail -n 1 | tr -d '\r' | awk '{print $2}')
	REMOTE_TAG="${LOC##*/}"
	if [ -z "${REMOTE_TAG}" -o "${REMOTE_TAG}" = "latest" ] && [ -n "${GH_PROXY}" ]; then
		EFF=$(curl -fsSLI -o /dev/null -w '%{url_effective}' --connect-timeout 6 --max-time 10 "${GH_PROXY}${URL}" 2>/dev/null)
		REMOTE_TAG="${EFF##*/}"
	fi
	if [ -z "${REMOTE_TAG}" -o "${REMOTE_TAG}" = "latest" ]; then
		REMOTE_TAG=$(curl -fsSL --connect-timeout 6 --max-time 10 "https://api.github.com/repos/${REPO}/releases/latest" 2>/dev/null | grep -o '"tag_name":[ \t]*"[^"]*"' | head -n 1 | cut -d'"' -f4)
	fi
	[ "${REMOTE_TAG}" = "latest" ] && REMOTE_TAG=""
	if [ -n "${REMOTE_TAG}" ]; then
		echo "${NOW}|${REMOTE_TAG}" > "${CACHE_FILE}"
	fi
fi

REMOTE_VER="${REMOTE_TAG#v}"
HAS_UPDATE=0
RELEASE_URL=""

if [ -n "${REMOTE_VER}" ]; then
	RELEASE_URL="https://github.com/${REPO}/releases/tag/${REMOTE_TAG}"
	HAS_UPDATE=$(awk -v l="${LOCAL_VER}" -v r="${REMOTE_VER}" '
	BEGIN {
		nl = split(l, a, ".")
		nr = split(r, b, ".")
		m = (nl > nr) ? nl : nr
		for (i = 1; i <= m; i++) {
			va = (i <= nl) ? int(a[i]) : 0
			vb = (i <= nr) ? int(b[i]) : 0
			if (vb > va) { print 1; exit }
			if (vb < va) { print 0; exit }
		}
		print 0
	}')
fi

JSON=$(printf '{"local":"%s","remote":"%s","has_update":%s,"url":"%s"}' "${LOCAL_VER}" "${REMOTE_VER}" "${HAS_UPDATE}" "${RELEASE_URL}")
B64=$(printf '%s' "${JSON}" | base64 | tr -d '\r\n')
http_response "${B64}"
