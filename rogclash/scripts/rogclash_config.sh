#!/bin/sh
source /koolshare/scripts/base.sh
alias echo_date='echo 【$(TZ=UTC-8 date -R +%Y年%m月%d日\ %X)】:'

eval $(dbus export rogclash_)
LOG_FILE=/tmp/upload/rogclash_log.txt
mkdir -p /tmp/upload /tmp/rogclash

log_header() {
	echo_date "==================================================================="
}

finish_log() {
	echo_date "==================================================================="
	echo "XU6J03M6"
}

# CLI / init.d invocations
case "$1" in
	start)
		if [ "${rogclash_enable}" = "1" ]; then
			logger "[软件中心]: 启动 RogClash..."
			{
				log_header
				echo_date "RogClash：开机/触发启动..."
				sh /koolshare/scripts/rogclash_core.sh start
				finish_log
			} >"${LOG_FILE}" 2>&1
		else
			logger "[软件中心]: RogClash 未开启，跳过启动！"
		fi
		exit 0
		;;
	stop)
		logger "[软件中心]: 停止 RogClash..."
		{
			log_header
			echo_date "RogClash：正在停止服务..."
			sh /koolshare/scripts/rogclash_core.sh stop
			finish_log
		} >"${LOG_FILE}" 2>&1
		exit 0
		;;
	restart)
		{
			log_header
			echo_date "RogClash：正在重启服务..."
			sh /koolshare/scripts/rogclash_core.sh stop
			sleep 1
			sh /koolshare/scripts/rogclash_core.sh start
			finish_log
		} >"${LOG_FILE}" 2>&1
		exit 0
		;;
	watchdog)
		sh /koolshare/scripts/rogclash_core.sh watchdog
		exit 0
		;;
	sub_cron)
		{
			log_header
			echo_date "RogClash：定时更新所有订阅..."
			sh /koolshare/scripts/rogclash_sub.sh update_all
			finish_log
		} >>"${LOG_FILE}" 2>&1
		exit 0
		;;
esac

# Web UI (httpdb) invocations: $1 = request id, $2 = action code
http_response "$1"

case "$2" in
	1)
		# Save & Apply (start if enabled, stop if disabled)
		true > "${LOG_FILE}"
		{
			log_header
			if [ "${rogclash_enable}" = "1" ]; then
				echo_date "RogClash：应用配置并启动服务..."
				sh /koolshare/scripts/rogclash_core.sh restart
			else
				echo_date "RogClash：关闭服务..."
				sh /koolshare/scripts/rogclash_core.sh stop
			fi
			finish_log
		} >>"${LOG_FILE}" 2>&1
		;;
	2)
		# Stop immediately
		true > "${LOG_FILE}"
		dbus set rogclash_enable="0"
		{
			log_header
			echo_date "RogClash：手动停止服务..."
			sh /koolshare/scripts/rogclash_core.sh stop
			finish_log
		} >>"${LOG_FILE}" 2>&1
		;;
	3)
		# Restart immediately
		true > "${LOG_FILE}"
		dbus set rogclash_enable="1"
		{
			log_header
			echo_date "RogClash：手动重启服务..."
			sh /koolshare/scripts/rogclash_core.sh restart
			finish_log
		} >>"${LOG_FILE}" 2>&1
		;;
	4)
		# Clear log
		true > "${LOG_FILE}"
		echo "日志已清空。" > "${LOG_FILE}"
		echo "XU6J03M6" >> "${LOG_FILE}"
		;;
	5)
		# Add subscription
		true > "${LOG_FILE}"
		{
			log_header
			sh /koolshare/scripts/rogclash_sub.sh add
			finish_log
		} >>"${LOG_FILE}" 2>&1
		;;
	6)
		# Update subscription (target id in rogclash_sub_op_id or all)
		true > "${LOG_FILE}"
		{
			log_header
			sh /koolshare/scripts/rogclash_sub.sh update
			finish_log
		} >>"${LOG_FILE}" 2>&1
		;;
	7)
		# Delete subscription
		true > "${LOG_FILE}"
		{
			log_header
			sh /koolshare/scripts/rogclash_sub.sh delete
			finish_log
		} >>"${LOG_FILE}" 2>&1
		;;
	8)
		# Select active subscription
		true > "${LOG_FILE}"
		{
			log_header
			sh /koolshare/scripts/rogclash_sub.sh select
			finish_log
		} >>"${LOG_FILE}" 2>&1
		;;
	9)
		# Save local YAML
		true > "${LOG_FILE}"
		{
			log_header
			sh /koolshare/scripts/rogclash_sub.sh save_local
			finish_log
		} >>"${LOG_FILE}" 2>&1
		;;
	10)
		# Update Mihomo core
		true > "${LOG_FILE}"
		{
			log_header
			sh /koolshare/scripts/rogclash_update.sh core
			finish_log
		} >>"${LOG_FILE}" 2>&1
		;;
	11)
		# Update Zashboard UI
		true > "${LOG_FILE}"
		{
			log_header
			sh /koolshare/scripts/rogclash_update.sh ui
			finish_log
		} >>"${LOG_FILE}" 2>&1
		;;
	12)
		# Update GeoData
		true > "${LOG_FILE}"
		{
			log_header
			sh /koolshare/scripts/rogclash_update.sh geodata
			finish_log
		} >>"${LOG_FILE}" 2>&1
		;;
	13)
		# Diagnostics
		true > "${LOG_FILE}"
		{
			log_header
			sh /koolshare/scripts/rogclash_core.sh diag
			finish_log
		} >>"${LOG_FILE}" 2>&1
		;;
	14)
		# Save custom rules & reload firewall/config if running
		true > "${LOG_FILE}"
		{
			log_header
			sh /koolshare/scripts/rogclash_sub.sh save_custom_rules
			if [ "$(dbus get rogclash_enable)" = "1" ]; then
				sh /koolshare/scripts/rogclash_core.sh restart
			fi
			finish_log
		} >>"${LOG_FILE}" 2>&1
		;;
	15)
		# Update RogClash plugin itself
		true > "${LOG_FILE}"
		{
			log_header
			sh /koolshare/scripts/rogclash_update.sh plugin
			finish_log
		} >>"${LOG_FILE}" 2>&1
		;;
	*)
		true > "${LOG_FILE}"
		echo_date "未知操作指令: $2" > "${LOG_FILE}"
		echo "XU6J03M6" >> "${LOG_FILE}"
		;;
esac
