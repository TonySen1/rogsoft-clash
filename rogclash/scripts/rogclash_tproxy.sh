#!/bin/sh
source /koolshare/scripts/base.sh
alias echo_date='echo 【$(TZ=UTC-8 date -R +%Y年%m月%d日\ %X)】:'

eval $(dbus export rogclash_)

flush_fc() {
	if [ "${rogclash_fc_flush}" = "1" ] && command -v fc >/dev/null 2>&1; then
		fc flush >/dev/null 2>&1
	fi
}

flush_rules() {
	# NAT table
	iptables -t nat -D PREROUTING -p tcp -j ROGCLASH >/dev/null 2>&1
	iptables -t nat -D OUTPUT -p tcp -j ROGCLASH_OUT >/dev/null 2>&1
	iptables -t nat -F ROGCLASH >/dev/null 2>&1
	iptables -t nat -X ROGCLASH >/dev/null 2>&1
	iptables -t nat -F ROGCLASH_OUT >/dev/null 2>&1
	iptables -t nat -X ROGCLASH_OUT >/dev/null 2>&1

	# Mangle table (TPROXY)
	iptables -t mangle -D PREROUTING -p udp -j ROGCLASH_UDP >/dev/null 2>&1
	iptables -t mangle -D OUTPUT -p udp -j ROGCLASH_UDP_OUT >/dev/null 2>&1
	iptables -t mangle -F ROGCLASH_UDP >/dev/null 2>&1
	iptables -t mangle -X ROGCLASH_UDP >/dev/null 2>&1
	iptables -t mangle -F ROGCLASH_UDP_OUT >/dev/null 2>&1
	iptables -t mangle -X ROGCLASH_UDP_OUT >/dev/null 2>&1

	# TUN forward rules
	iptables -D FORWARD -o Meta -j ACCEPT >/dev/null 2>&1
	iptables -D FORWARD -i Meta -j ACCEPT >/dev/null 2>&1

	# Policy routing for TPROXY
	ip rule del fwmark 0x162 table 100 >/dev/null 2>&1
	ip route del local 0.0.0.0/0 dev lo table 100 >/dev/null 2>&1

	flush_fc
}

add_bypass_cidrs() {
	local table=$1
	local chain=$2
	# Prevent routing loop for Mihomo's own outbound traffic (routing-mark: 255 = 0xff)
	iptables -t "${table}" -A "${chain}" -m mark --mark 0xff -j RETURN

	# Private & reserved IPv4 ranges
	for cidr in 0.0.0.0/8 10.0.0.0/8 100.64.0.0/10 127.0.0.0/8 169.254.0.0/16 172.16.0.0/12 192.168.0.0/16 224.0.0.0/4 240.0.0.0/4; do
		iptables -t "${table}" -A "${chain}" -d "${cidr}" -j RETURN
	done

	local wan_ip=$(nvram get wan0_ipaddr)
	if [ -n "${wan_ip}" -a "${wan_ip}" != "0.0.0.0" ]; then
		iptables -t "${table}" -A "${chain}" -d "${wan_ip}" -j RETURN
	fi
}

apply_lan_acl() {
	local table=$1
	local chain=$2
	local mode="${rogclash_lan_mode:-all}"
	local list="${rogclash_lan_list}"

	[ "${mode}" = "all" -o -z "${list}" ] && return 0

	# Normalize separators (comma/newline/space -> space)
	local items=$(echo "${list}" | tr ',\r\n' '   ')
	if [ "${mode}" = "blacklist" ]; then
		for item in ${items}; do
			[ -z "${item}" ] && continue
			if echo "${item}" | grep -Eq '([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}'; then
				iptables -t "${table}" -A "${chain}" -m mac --mac-source "${item}" -j RETURN
			else
				iptables -t "${table}" -A "${chain}" -s "${item}" -j RETURN
			fi
		done
	elif [ "${mode}" = "whitelist" ]; then
		# Create a pass-through mark or jump; simpler: mark allowed sources, return others
		for item in ${items}; do
			[ -z "${item}" ] && continue
			if echo "${item}" | grep -Eq '([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}'; then
				iptables -t "${table}" -A "${chain}" -m mac --mac-source "${item}" -j MARK --set-mark 0x200
			else
				iptables -t "${table}" -A "${chain}" -s "${item}" -j MARK --set-mark 0x200
			fi
		done
		iptables -t "${table}" -A "${chain}" -m mark ! --mark 0x200 -j RETURN
	fi
}

check_tproxy_support() {
	modprobe xt_TPROXY >/dev/null 2>&1
	modprobe nf_tproxy_core >/dev/null 2>&1
	iptables -t mangle -N ROGCLASH_TEST >/dev/null 2>&1 || return 1
	iptables -t mangle -A ROGCLASH_TEST -p udp -j TPROXY --on-port 7893 --tproxy-mark 0x162 >/dev/null 2>&1
	local rc=$?
	iptables -t mangle -F ROGCLASH_TEST >/dev/null 2>&1
	iptables -t mangle -X ROGCLASH_TEST >/dev/null 2>&1
	return ${rc}
}

start_rules() {
	flush_rules

	local mode="${rogclash_proxy_mode:-redir_tproxy}"
	local redir_port="${rogclash_redir_port:-7892}"
	local tproxy_port="${rogclash_tproxy_port:-7893}"

	if [ "${mode}" = "tun" ]; then
		echo_date "配置 TUN 透明代理防火墙规则..."
		modprobe tun >/dev/null 2>&1
		if [ ! -e /dev/net/tun ]; then
			mkdir -p /dev/net
			mknod /dev/net/tun c 10 200 >/dev/null 2>&1
			chmod 666 /dev/net/tun >/dev/null 2>&1
		fi
		iptables -I FORWARD -o Meta -j ACCEPT >/dev/null 2>&1
		iptables -I FORWARD -i Meta -j ACCEPT >/dev/null 2>&1
		flush_fc
		echo_date "TUN 规则已应用。"
		return 0
	fi

	echo_date "配置 iptables TCP REDIRECT 规则 (端口: ${redir_port})..."
	iptables -t nat -N ROGCLASH
	add_bypass_cidrs nat ROGCLASH
	apply_lan_acl nat ROGCLASH
	iptables -t nat -A ROGCLASH -p tcp -j REDIRECT --to-ports "${redir_port}"
	iptables -t nat -A PREROUTING -p tcp -j ROGCLASH

	# Also proxy router's own outbound TCP (respecting 0xff mark)
	iptables -t nat -N ROGCLASH_OUT
	add_bypass_cidrs nat ROGCLASH_OUT
	iptables -t nat -A ROGCLASH_OUT -p tcp -j REDIRECT --to-ports "${redir_port}"
	iptables -t nat -A OUTPUT -p tcp -j ROGCLASH_OUT

	if [ "${mode}" = "redir_tproxy" ]; then
		if check_tproxy_support; then
			echo_date "配置 iptables UDP TPROXY 规则 (端口: ${tproxy_port})..."
			ip rule add fwmark 0x162 table 100
			ip route add local 0.0.0.0/0 dev lo table 100
			iptables -t mangle -N ROGCLASH_UDP
			add_bypass_cidrs mangle ROGCLASH_UDP
			apply_lan_acl mangle ROGCLASH_UDP
			# Do not TPROXY port 53 (handled by dnsmasq/DNS hijack)
			iptables -t mangle -A ROGCLASH_UDP -p udp --dport 53 -j RETURN
			iptables -t mangle -A ROGCLASH_UDP -p udp -j TPROXY --on-port "${tproxy_port}" --tproxy-mark 0x162
			iptables -t mangle -A PREROUTING -p udp -j ROGCLASH_UDP
		else
			echo_date "提示：当前内核不支持 xt_TPROXY，已自动降级为纯 TCP REDIRECT 模式！"
		fi
	fi

	flush_fc
	echo_date "透明代理防火墙规则应用完成！"
}

case "$1" in
	start)
		start_rules
		;;
	stop)
		flush_rules
		;;
	nat-start|start_nat)
		if [ "${rogclash_enable}" = "1" ] && [ -n "$(pidof mihomo)" ]; then
			logger "[RogClash]: NAT 重启，重新应用透明代理与 DNS 劫持规则..."
			start_rules >/dev/null 2>&1
			sh /koolshare/scripts/rogclash_dns.sh hijack >/dev/null 2>&1
		fi
		;;
	*)
		echo "Usage: $0 {start|stop|nat-start|start_nat}"
		exit 1
		;;
esac
