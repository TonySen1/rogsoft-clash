#!/bin/sh
source /koolshare/scripts/base.sh
alias echo_date='echo 【$(TZ=UTC-8 date -R +%Y年%m月%d日\ %X)】:'

eval $(dbus export rogclash_)

DNSMASQ_D="/jffs/configs/dnsmasq.d"
CONF_FILE="${DNSMASQ_D}/rogclash.conf"
CONF_ADD="/jffs/configs/dnsmasq.conf.add"
POSTCONF="/jffs/scripts/dnsmasq.postconf"
POSTCONF_BEGIN="# >>> rogclash dnsmasq.postconf >>>"
POSTCONF_END="# <<< rogclash dnsmasq.postconf <<<"

remove_dns_hijack() {
	iptables -t nat -D PREROUTING -i br0 -p udp --dport 53 -j ROGCLASH_DNS >/dev/null 2>&1
	iptables -t nat -D PREROUTING -i br0 -p tcp --dport 53 -j ROGCLASH_DNS >/dev/null 2>&1
	iptables -t nat -F ROGCLASH_DNS >/dev/null 2>&1
	iptables -t nat -X ROGCLASH_DNS >/dev/null 2>&1
}

apply_dns_hijack() {
	# Hijack LAN clients using hardcoded DNS (e.g. 8.8.8.8) to router's dnsmasq (port 53)
	remove_dns_hijack
	iptables -t nat -N ROGCLASH_DNS
	iptables -t nat -A ROGCLASH_DNS -p udp --dport 53 -j REDIRECT --to-ports 53
	iptables -t nat -A ROGCLASH_DNS -p tcp --dport 53 -j REDIRECT --to-ports 53
	iptables -t nat -A PREROUTING -i br0 -p udp --dport 53 -j ROGCLASH_DNS
	iptables -t nat -A PREROUTING -i br0 -p tcp --dport 53 -j ROGCLASH_DNS
}

ensure_dnsmasq_postconf() {
	# Strip ASUS Merlin's servers-file=/tmp/resolv.dnsmasq while RogClash DNS is active,
	# because no-resolv alone does not disable servers-file and causes ISP DNS/IPv6 leaks.
	mkdir -p /jffs/scripts
	if [ ! -f "${POSTCONF}" ]; then
		echo "#!/bin/sh" > "${POSTCONF}"
	fi
	if ! grep -q "${POSTCONF_BEGIN}" "${POSTCONF}" 2>/dev/null; then
		cat >> "${POSTCONF}" <<EOF
${POSTCONF_BEGIN}
if [ -f "${CONF_FILE}" ] && [ -n "\$1" ] && [ -f "\$1" ]; then
	sed -i '/^servers-file=/d' "\$1"
fi
${POSTCONF_END}
EOF
	fi
	chmod 755 "${POSTCONF}" >/dev/null 2>&1
}

start_dns() {
	local dns_port="${rogclash_dns_port:-1053}"
	local dns_mode="${rogclash_dns_mode:-fake-ip}"

	mkdir -p "${DNSMASQ_D}"

	# Ensure dnsmasq loads /jffs/configs/dnsmasq.d
	if [ ! -f "${CONF_ADD}" ] || ! grep -q "conf-dir=${DNSMASQ_D}" "${CONF_ADD}" 2>/dev/null; then
		echo "conf-dir=${DNSMASQ_D}" >> "${CONF_ADD}"
	fi

	cat > "${CONF_FILE}" <<EOF
# RogClash DNS forwarding
no-resolv
server=127.0.0.1#${dns_port}
EOF

	ensure_dnsmasq_postconf

	echo_date "重启 dnsmasq 以接管 DNS 解析 (127.0.0.1#${dns_port})..."
	service restart_dnsmasq >/dev/null 2>&1

	apply_dns_hijack
}

stop_dns() {
	remove_dns_hijack
	if [ -f "${CONF_FILE}" ]; then
		rm -f "${CONF_FILE}"
		echo_date "已移除 RogClash DNS 接管，正在恢复 dnsmasq..."
		service restart_dnsmasq >/dev/null 2>&1
	fi
}

case "$1" in
	start)
		start_dns
		;;
	stop)
		stop_dns
		;;
	hijack)
		apply_dns_hijack
		;;
	*)
		echo "Usage: $0 {start|stop|hijack}"
		exit 1
		;;
esac
