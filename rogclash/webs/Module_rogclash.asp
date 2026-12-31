<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">
<html xmlns="http://www.w3.org/1999/xhtml">
<head>
<meta http-equiv="X-UA-Compatible" content="IE=Edge"/>
<meta http-equiv="Content-Type" content="text/html; charset=utf-8" />
<meta HTTP-EQUIV="Pragma" CONTENT="no-cache">
<meta HTTP-EQUIV="Expires" CONTENT="-1">
<link rel="shortcut icon" href="images/favicon.png">
<link rel="icon" href="images/favicon.png">
<title>软件中心 - RogClash</title>
<link rel="stylesheet" type="text/css" href="index_style.css"/>
<link rel="stylesheet" type="text/css" href="form_style.css"/>
<link rel="stylesheet" type="text/css" href="usp_style.css"/>
<link rel="stylesheet" type="text/css" href="css/element.css">
<link rel="stylesheet" type="text/css" href="res/softcenter.css">
<script language="JavaScript" type="text/javascript" src="/js/jquery.js"></script>
<script language="JavaScript" type="text/javascript" src="/state.js"></script>
<script language="JavaScript" type="text/javascript" src="/popup.js"></script>
<script language="JavaScript" type="text/javascript" src="/help.js"></script>
<script language="JavaScript" type="text/javascript" src="/general.js"></script>
<script language="JavaScript" type="text/javascript" src="/js/table/table.js"></script>
<script language="JavaScript" type="text/javascript" src="/res/softcenter.js"></script>
<style>
	.rc-tabs {
		display: flex;
		gap: 4px;
		margin: 10px 0 0 0;
		border-bottom: 2px solid #2f3a3e; /* W3C asuscss */
		border-bottom: 2px solid #91071f; /* W3C rogcss */
	}
	.rc-tab-btn {
		font-size: 10pt;
		color: #ddd;
		padding: 8px 14px;
		border-radius: 5px 5px 0 0;
		border: 1px solid #67767d; /* W3C asuscss */
		background: #67767d; /* W3C asuscss */
		border: 1px solid #91071f; /* W3C rogcss */
		background: transparent; /* W3C rogcss */
		border-bottom: none;
		cursor: pointer;
	}
	.rc-tab-btn:hover, .rc-tab-btn.active {
		color: #fff;
		border-color: #2f3a3e; /* W3C asuscss */
		background: #2f3a3e; /* W3C asuscss */
		border-color: #91071f; /* W3C rogcss */
		background: #91071f; /* W3C rogcss */
	}
	.rc-update-banner {
		display: none;
		background: linear-gradient(90deg, rgba(22, 163, 74, 0.22), rgba(37, 99, 235, 0.22));
		border: 1px solid #22c55e;
		border-radius: 4px;
		padding: 8px 12px;
		margin: 8px 0;
		font-size: 12px;
		color: #f8fafc;
		align-items: center;
		justify-content: space-between;
		gap: 10px;
	}
	.rc-update-banner.show {
		display: flex;
	}
	.rc-card {
		background: rgba(0, 0, 0, 0.25);
		border: 1px solid #4d595f; /* W3C asuscss */
		border: 1px solid #91071f; /* W3C rogcss */
		border-radius: 4px;
		padding: 12px 14px;
		margin: 10px 0;
	}
	.rc-status-grid {
		display: grid;
		grid-template-columns: repeat(3, 1fr);
		gap: 8px 14px;
		font-size: 12px;
	}
	.rc-stat-item {
		display: flex;
		align-items: center;
		gap: 6px;
	}
	.rc-dot {
		display: inline-block;
		width: 9px;
		height: 9px;
		border-radius: 50%;
		background: #888;
	}
	.rc-dot.on { background: #22c55e; box-shadow: 0 0 6px #22c55e; }
	.rc-dot.off { background: #ef4444; }
	.rc-actions {
		margin-top: 10px;
		display: flex;
		flex-wrap: wrap;
		gap: 8px;
	}
	.rc-btn {
		border: 1px solid #222;
		font-size: 10pt;
		color: #fff;
		padding: 5px 12px;
		border-radius: 4px;
		cursor: pointer;
		width: auto !important;
		min-width: 0 !important;
		height: auto !important;
		line-height: 1.4;
		white-space: nowrap;
		display: inline-block;
		background: linear-gradient(to bottom, #003333 0%, #000000 100%); /* W3C asuscss */
		background: linear-gradient(to bottom, #91071f 0%, #700618 100%); /* W3C rogcss */
	}
	.rc-btn:hover {
		background: linear-gradient(to bottom, #27c9c9 0%, #279fd9 100%); /* W3C asuscss */
		background: linear-gradient(to bottom, #cf0a2c 0%, #91071f 100%); /* W3C rogcss */
	}
	.rc-btn-danger {
		background: linear-gradient(to bottom, #991b1b 0%, #450a0a 100%) !important;
	}
	.rc-panel {
		display: none;
		border: 1px solid #4d595f; /* W3C asuscss */
		border: 1px solid #91071f; /* W3C rogcss */
		border-top: none;
	}
	.rc-panel.active { display: block; }
	#log_content_text {
		width: 98%;
		height: 340px;
		padding: 8px;
		font-family: 'Lucida Console', monospace;
		font-size: 11px;
		line-height: 1.5;
		color: #e2e8f0;
		background: #1e293b; /* W3C asuscss */
		background: rgba(0, 0, 0, 0.35); /* W3C rogcss */
		border: none;
		outline: none;
		resize: vertical;
	}
	.FormTable .rc-sub-table {
		width: 100% !important;
		table-layout: fixed;
		border-collapse: collapse;
		font-size: 12px;
		margin-top: 6px;
	}
	.FormTable .rc-sub-table th, .FormTable .rc-sub-table td {
		border: 1px solid #4d595f;
		padding: 6px 6px !important;
		text-align: left !important;
		width: auto !important;
		height: auto !important;
		line-height: 1.4;
		background: transparent !important;
		overflow: hidden;
		text-overflow: ellipsis;
		white-space: nowrap;
	}
	.FormTable .rc-sub-table th {
		background: rgba(0, 0, 0, 0.25) !important;
	}
	.rc-badge {
		display: inline-block;
		padding: 1px 6px;
		border-radius: 3px;
		font-size: 11px;
		background: #2563eb;
		color: #fff;
	}
	.rc-hint {
		color: #94a3b8;
		font-size: 11px;
		margin-top: 3px;
	}
	.rc-textarea {
		width: 96%;
		font-family: 'Lucida Console', monospace;
		font-size: 11px;
		background: #1e293b;
		color: #f1f5f9;
		border: 1px solid #475569;
		padding: 6px;
	}
	input[type=button]:focus { outline: none; }
</style>
<script>
var dbus = {};
var _responseLen = 0;
var noChange = 0;
var logTimer = null;
var actionSequence = 0;

var params_inp = [
	'rogclash_proxy_mode', 'rogclash_dns_mode', 'rogclash_rule_mode',
	'rogclash_redir_port', 'rogclash_tproxy_port', 'rogclash_mixed_port',
	'rogclash_dns_port', 'rogclash_ctrl_port', 'rogclash_ctrl_secret',
	'rogclash_lan_mode', 'rogclash_lan_list', 'rogclash_gh_proxy',
	'rogclash_data_dir', 'rogclash_sub_cron_hour'
];
var params_chk = [
	'rogclash_enable', 'rogclash_ipv6', 'rogclash_bypass_cn',
	'rogclash_override_enable', 'rogclash_watchdog', 'rogclash_fc_flush',
	'rogclash_sub_auto', 'rogclash_sub_use_proxy'
];

function menu_hook(title, tab) {
	tabtitle[tabtitle.length - 1] = new Array("", "RogClash");
	tablink[tablink.length - 1] = new Array("", "Module_rogclash.asp");
}

function b64EncodeUnicode(str) {
	return btoa(unescape(encodeURIComponent(str)));
}

function b64DecodeUnicode(str) {
	if (!str) return "";
	try {
		return decodeURIComponent(escape(atob(str)));
	} catch (e) {
		return "";
	}
}

function init() {
	show_menu(menu_hook);
	init_tabs();
	get_dbus_data();
	get_run_status();
	check_plugin_update(false);
}

function init_tabs() {
	var btns = document.querySelectorAll('.rc-tab-btn');
	for (var i = 0; i < btns.length; i++) {
		btns[i].onclick = function() {
			switch_tab(this.getAttribute('data-tab'));
		};
	}
}

function switch_tab(tabId) {
	var btns = document.querySelectorAll('.rc-tab-btn');
	var panels = document.querySelectorAll('.rc-panel');
	for (var i = 0; i < btns.length; i++) {
		if (btns[i].getAttribute('data-tab') === tabId) {
			btns[i].classList.add('active');
		} else {
			btns[i].classList.remove('active');
		}
	}
	for (var j = 0; j < panels.length; j++) {
		if (panels[j].id === tabId) {
			panels[j].classList.add('active');
		} else {
			panels[j].classList.remove('active');
		}
	}
}

function conf2obj() {
	for (var i = 0; i < params_inp.length; i++) {
		var k = params_inp[i];
		if (dbus[k] !== undefined && E(k)) {
			E(k).value = dbus[k];
		}
	}
	for (var j = 0; j < params_chk.length; j++) {
		var c = params_chk[j];
		if (dbus[c] !== undefined && E(c)) {
			E(c).checked = (dbus[c] === "1");
		}
	}
	if (dbus["rogclash_version"]) {
		E("rc_version").innerHTML = "v" + dbus["rogclash_version"];
		if (E("upd_plugin_st")) E("upd_plugin_st").innerHTML = "v" + dbus["rogclash_version"];
	}
}

function get_dbus_data() {
	$.ajax({
		type: "GET",
		url: "/_api/rogclash",
		dataType: "json",
		cache: false,
		async: false,
		success: function(data) {
			if (data && data.result && data.result[0]) {
				dbus = data.result[0];
				conf2obj();
			}
		},
		error: function() {
			console.log("Failed to load dbus rogclash_*");
		}
	});
}

function get_run_status() {
	var id = parseInt(Math.random() * 100000000);
	var postData = {"id": id, "method": "rogclash_status.sh", "params": []};
	$.ajax({
		type: "POST",
		url: "/_api/",
		data: JSON.stringify(postData),
		dataType: "json",
		cache: false,
		success: function(resp) {
			if (!resp || !resp.result) return;
			var st = null;
			if (typeof resp.result === "object") {
				st = resp.result;
			} else {
				try {
					st = JSON.parse(b64DecodeUnicode(resp.result));
				} catch (e1) {
					try { st = JSON.parse(resp.result); } catch (e2) { return; }
				}
			}
			if (st.running == 1) {
				E("st_dot").className = "rc-dot on";
				E("st_state").innerHTML = "运行中 (PID: " + st.pid + ")";
			} else {
				E("st_dot").className = "rc-dot off";
				E("st_state").innerHTML = "未运行";
			}
			E("st_ver").innerHTML = st.mihomo_ver || "未安装";
			E("st_mem").innerHTML = st.running == 1 ? (Math.round(st.mem_kb / 1024 * 10) / 10 + " MB") : "-";
			E("st_jffs").innerHTML = Math.round(st.jffs_free_kb / 1024 * 10) / 10 + " MB";
			E("st_sub").innerHTML = st.active_name || "未选择";
			E("st_cap").innerHTML = "TPROXY:" + (st.tproxy_ok ? "支持" : "降级") + " / TUN:" + (st.tun_ok ? "支持" : "无");

			E("upd_core_st").innerHTML = st.mihomo_ver || "未安装";
			E("upd_ui_st").innerHTML = st.ui_ok ? "已安装 (/koolshare/res/rogclash_ui)" : "未安装";
			E("upd_geo_st").innerHTML = st.geo_ok ? "已安装 (country.mmdb)" : "未安装";

			if (st.custom_rules_b64 && !E("rc_custom_rules").value) {
				E("rc_custom_rules").value = b64DecodeUnicode(st.custom_rules_b64);
			}
			render_subs(st.subs || [], st.active_sub || "");
		}
	});
}

function render_subs(subs, activeId) {
	var tbody = E("rc_subs_tbody");
	if (!subs || subs.length === 0) {
		tbody.innerHTML = '<tr><td colspan="4" style="text-align:center;color:#94a3b8;">暂无订阅，请在下方添加机场订阅或使用本地 YAML</td></tr>';
		return;
	}
	var html = "";
	for (var i = 0; i < subs.length; i++) {
		var s = subs[i];
		var isAct = (s.id === activeId);
		html += '<tr>';
		html += '<td>' + (isAct ? '<span class="rc-badge">当前</span> ' : '') + escapeHtml(s.name) + '</td>';
		html += '<td style="max-width:200px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;" title="' + escapeHtml(s.url) + '">' + escapeHtml(s.url) + '</td>';
		html += '<td>' + escapeHtml(s.updated || '-') + '</td>';
		html += '<td>';
		if (!isAct) {
			html += '<input type="button" class="rc-btn" style="padding:2px 6px;font-size:11px;" value="启用" onclick="sub_op(8, \'' + s.id + '\')"> ';
		}
		html += '<input type="button" class="rc-btn" style="padding:2px 6px;font-size:11px;" value="更新" onclick="sub_op(6, \'' + s.id + '\')"> ';
		html += '<input type="button" class="rc-btn rc-btn-danger" style="padding:2px 6px;font-size:11px;" value="删除" onclick="sub_op(7, \'' + s.id + '\')">';
		html += '</td></tr>';
	}
	tbody.innerHTML = html;
}

function escapeHtml(str) {
	return String(str).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");
}

function collect_dbus() {
	var d = {};
	for (var i = 0; i < params_inp.length; i++) {
		var k = params_inp[i];
		if (E(k)) d[k] = E(k).value;
	}
	for (var j = 0; j < params_chk.length; j++) {
		var c = params_chk[j];
		if (E(c)) d[c] = E(c).checked ? "1" : "0";
	}
	return d;
}

function post_action(flag, extraFields, showLogTab) {
	if (showLogTab !== false) {
		switch_tab("tab_log");
	}
	var fields = collect_dbus();
	if (extraFields) {
		for (var k in extraFields) {
			fields[k] = extraFields[k];
		}
	}
	_responseLen = 0;
	noChange = 0;
	if (logTimer) clearTimeout(logTimer);
	var sequence = ++actionSequence;
	var logArea = E("log_content_text");
	logArea.value = "正在提交指令，请稍候...";
	function submitFailed(reason) {
		if (sequence !== actionSequence) return;
		pendingReloadAfterUpdate = false;
		logArea.value = reason + "登录会话可能已超时，请刷新页面重新登录后再试。";
		if (showLogTab === false) switch_tab("tab_log");
	}

	var id = parseInt(Math.random() * 100000000);
	var postData = {"id": id, "method": "rogclash_config.sh", "params": [flag], "fields": fields};
	$.ajax({
		url: "/_api/",
		cache: false,
		type: "POST",
		dataType: "json",
		data: JSON.stringify(postData),
		success: function(response) {
			if (sequence !== actionSequence) return;
			if (response && (response.result === id || response.result === String(id))) {
				get_log();
			} else {
				submitFailed("指令提交返回异常。");
			}
		},
		error: function() {
			submitFailed("指令提交失败。");
		}
	});
}

function sub_op(flag, subId) {
	if (flag === 7 && !confirm("确定删除该订阅吗？")) return;
	post_action(flag, {"rogclash_sub_op_id": subId}, true);
}

function add_sub() {
	var name = E("rc_new_sub_name").value.trim();
	var url = E("rc_new_sub_url").value.trim();
	if (!name || !url) {
		alert("请填写订阅名称和订阅链接！");
		return;
	}
	post_action(5, {"rogclash_sub_new_name": name, "rogclash_sub_new_url": url}, true);
	E("rc_new_sub_name").value = "";
	E("rc_new_sub_url").value = "";
}

function save_local_yaml() {
	var txt = E("rc_local_yaml").value;
	if (!txt.trim()) {
		alert("请先粘贴或输入 YAML 配置内容！");
		return;
	}
	post_action(9, {"rogclash_local_yaml_b64": b64EncodeUnicode(txt)}, true);
}

function save_custom_rules() {
	var txt = E("rc_custom_rules").value;
	post_action(14, {"rogclash_custom_rules_b64": b64EncodeUnicode(txt)}, true);
}

function open_dashboard() {
	var host = window.location.hostname;
	var port = E("rogclash_ctrl_port").value || "9090";
	var secret = E("rogclash_ctrl_secret").value || "";
	var url = "http://" + host + ":" + port + "/ui/";
	if (secret) {
		url += "?hostname=" + encodeURIComponent(host) + "&port=" + encodeURIComponent(port) + "&secret=" + encodeURIComponent(secret);
	}
	window.open(url, "_blank");
}

var pendingReloadAfterUpdate = false;

function check_plugin_update(force) {
	if (E("upd_plugin_latest")) {
		E("upd_plugin_latest").innerHTML = "检测中...";
	}
	var id = parseInt(Math.random() * 100000000);
	var postData = {"id": id, "method": "rogclash_check_update.sh", "params": [force ? "1" : "0"]};
	$.ajax({
		type: "POST",
		url: "/_api/",
		data: JSON.stringify(postData),
		dataType: "json",
		cache: false,
		success: function(resp) {
			if (!resp || !resp.result) return;
			var info = null;
			try {
				info = (typeof resp.result === "object") ? resp.result : JSON.parse(b64DecodeUnicode(resp.result));
			} catch (e) {
				if (E("upd_plugin_latest")) E("upd_plugin_latest").innerHTML = "检测失败";
				return;
			}
			var banner = E("rc_update_banner");
			if (info.has_update == 1 && info.remote) {
				E("rc_upd_text").innerHTML = "发现 RogClash 新版本 <strong>v" + escapeHtml(info.remote) + "</strong>（当前 v" + escapeHtml(info.local) + "）";
				E("rc_upd_link").href = info.url || "https://github.com/TonySen1/rogsoft-clash/releases";
				banner.classList.add("show");
				if (E("upd_plugin_latest")) {
					E("upd_plugin_latest").innerHTML = '<span style="color:#4ade80;font-weight:bold;">发现新版 v' + escapeHtml(info.remote) + '</span>';
				}
			} else if (info.remote) {
				banner.classList.remove("show");
				if (E("upd_plugin_latest")) {
					E("upd_plugin_latest").innerHTML = "已是最新 (v" + escapeHtml(info.remote) + ")";
				}
			} else {
				if (E("upd_plugin_latest")) E("upd_plugin_latest").innerHTML = "无法连接 GitHub";
			}
		},
		error: function() {
			if (E("upd_plugin_latest")) E("upd_plugin_latest").innerHTML = "检测失败";
		}
	});
}

function do_plugin_update() {
	pendingReloadAfterUpdate = true;
	post_action(15, null, true);
}

function get_log() {
	var sequence = actionSequence;
	$.ajax({
		url: "/_temp/rogclash_log.txt",
		type: "GET",
		dataType: "html",
		cache: false,
		success: function(response) {
			if (sequence !== actionSequence) return;
			var retArea = E("log_content_text");
			retArea.value = response;
			retArea.scrollTop = retArea.scrollHeight;
			if (response.indexOf("XU6J03M6") !== -1) {
				get_run_status();
				if (pendingReloadAfterUpdate) {
					pendingReloadAfterUpdate = false;
					if (response.indexOf("安装完成") !== -1) {
						setTimeout(function() { location.reload(); }, 1500);
					} else {
						check_plugin_update(true);
					}
				}
				return;
			}
			if (_responseLen === response.length) {
				noChange++;
			} else {
				noChange = 0;
			}
			_responseLen = response.length;
			if (noChange < 120) {
				logTimer = setTimeout(get_log, 1000);
			}
		},
		error: function() {
			if (sequence !== actionSequence) return;
			logTimer = setTimeout(get_log, 1500);
		}
	});
}
</script>
</head>
<body onload="init();">
<div id="TopBanner"></div>
<div id="Loading" class="popup_bg"></div>
<iframe name="hidden_frame" id="hidden_frame" src="" width="0" height="0" frameborder="0"></iframe>
<form method="post" name="form" action="/applydb.cgi?p=rogclash_" target="hidden_frame">
<input type="hidden" name="current_page" value="Module_rogclash.asp"/>
<input type="hidden" name="next_page" value="Module_rogclash.asp"/>
<input type="hidden" name="group_id" value=""/>
<input type="hidden" name="modified" value="0"/>
<input type="hidden" name="action_mode" value=""/>
<input type="hidden" name="action_script" value=""/>
<input type="hidden" name="action_wait" value="5"/>
<input type="hidden" name="first_time" value=""/>
<input type="hidden" name="preferred_lang" id="preferred_lang" value="<% nvram_get("preferred_lang"); %>"/>
<input type="hidden" name="SystemCmd" value=""/>
<input type="hidden" name="firmver" value="<% nvram_get("firmver"); %>"/>

<table class="content" align="center" cellpadding="0" cellspacing="0">
	<tr>
		<td width="17">&nbsp;</td>
		<td valign="top" width="202">
			<div id="mainMenu"></div>
			<div id="subMenu"></div>
		</td>
		<td valign="top">
			<div id="tabMenu" class="submenuBlock"></div>
			<table width="98%" border="0" align="left" cellpadding="0" cellspacing="0">
				<tr>
					<td align="left" valign="top">
						<table width="760px" border="0" cellpadding="5" cellspacing="0" bordercolor="#6b8fa3" class="FormTitle" id="FormTitle">
							<tr>
								<td bgcolor="#4D595D" colspan="3" valign="top">
									<div>&nbsp;</div>
									<div class="formfonttitle">RogClash - Mihomo 科学上网 <span id="rc_version" style="font-size:12px;color:#94a3b8;"></span></div>
									<div style="float:right; width:15px; height:25px; margin-top:-20px">
										<img id="return_btn" onclick="reload_Soft_Center();" align="right" style="cursor:pointer;position:absolute;margin-left:-30px;margin-top:-25px;" title="返回软件中心" src="/images/backprev.png" onMouseOver="this.src='/images/backprevclick.png'" onMouseOut="this.src='/images/backprev.png'"/>
									</div>
									<div style="margin:10px 0 10px 5px;" class="splitLine"></div>
									<div class="SimpleNote">
										<span>专为华硕 RT-AX86U (386 Koolshare) 打造的稳定、全能、开箱即用 Clash (Mihomo) 透明代理插件。</span>
									</div>

									<!-- Update Banner (auto-shown when new release detected) -->
									<div id="rc_update_banner" class="rc-update-banner">
										<div>
											<span id="rc_upd_text">发现新版本</span>
											&nbsp;<a id="rc_upd_link" href="#" target="_blank" style="color:#93c5fd;text-decoration:underline;">查看更新说明</a>
										</div>
										<div>
											<input type="button" class="rc-btn" value="立即自动安装" onclick="do_plugin_update();">
										</div>
									</div>

									<!-- Status Card -->
									<div class="rc-card">
										<div class="rc-status-grid">
											<div class="rc-stat-item"><span id="st_dot" class="rc-dot"></span> 状态：<strong id="st_state">检测中...</strong></div>
											<div class="rc-stat-item">内核：<strong id="st_ver">-</strong></div>
											<div class="rc-stat-item">内存：<strong id="st_mem">-</strong></div>
											<div class="rc-stat-item">JFFS 可用：<strong id="st_jffs">-</strong></div>
											<div class="rc-stat-item">当前配置：<strong id="st_sub">-</strong></div>
											<div class="rc-stat-item">转发能力：<strong id="st_cap">-</strong></div>
										</div>
										<div class="rc-actions">
											<input type="button" class="rc-btn" value="应用并启动" onclick="E('rogclash_enable').checked=true;post_action(1,null,true);">
											<input type="button" class="rc-btn rc-btn-danger" value="停止服务" onclick="E('rogclash_enable').checked=false;post_action(2,null,true);">
											<input type="button" class="rc-btn" value="重启服务" onclick="post_action(3,null,true);">
											<input type="button" class="rc-btn" value="打开 MetaCubeXD 面板" onclick="open_dashboard();">
											<input type="button" class="rc-btn" value="一键环境诊断" onclick="post_action(13,null,true);">
											<input type="button" class="rc-btn" value="刷新状态" onclick="get_run_status();">
										</div>
									</div>

									<!-- Navigation Tabs -->
									<div class="rc-tabs">
										<button type="button" class="rc-tab-btn active" data-tab="tab_base">基本设置</button>
										<button type="button" class="rc-tab-btn" data-tab="tab_sub">订阅与配置</button>
										<button type="button" class="rc-tab-btn" data-tab="tab_acl">设备分流</button>
										<button type="button" class="rc-tab-btn" data-tab="tab_upd">内核与更新</button>
										<button type="button" class="rc-tab-btn" data-tab="tab_log">日志与诊断</button>
									</div>

									<!-- Tab 1: Base Settings -->
									<div id="tab_base" class="rc-panel active">
										<table width="100%" border="1" align="center" cellpadding="4" cellspacing="0" bordercolor="#6b8fa3" class="FormTable">
											<tr>
												<th width="30%">开机自启 / 总开关</th>
												<td>
													<input type="checkbox" id="rogclash_enable" style="vertical-align:middle;">
													<span class="rc-hint">开启后将在路由器启动及 WAN 重连时自动运行</span>
												</td>
											</tr>
											<tr>
												<th>透明代理模式</th>
												<td>
													<select id="rogclash_proxy_mode" class="input_option">
														<option value="redir_tproxy">REDIRECT (TCP) + TPROXY (UDP) [推荐]</option>
														<option value="redir_only">纯 TCP REDIRECT (最高兼容性)</option>
														<option value="tun">TUN 虚拟网卡模式 (需固件支持 tun.ko)</option>
													</select>
													<div class="rc-hint">若内核不支持 TPROXY，插件会自动降级为纯 TCP REDIRECT，不会报错中断</div>
												</td>
											</tr>
											<tr>
												<th>DNS 工作模式</th>
												<td>
													<select id="rogclash_dns_mode" class="input_option">
														<option value="fake-ip">Fake-IP (响应最快、防 DNS 泄漏，推荐)</option>
														<option value="redir-host">Redir-Host (传统真实 IP 模式)</option>
													</select>
												</td>
											</tr>
											<tr>
												<th>分流规则模式</th>
												<td>
													<select id="rogclash_rule_mode" class="input_option">
														<option value="rule">Rule (按规则分流)</option>
														<option value="global">Global (全局代理)</option>
														<option value="direct">Direct (全部直连)</option>
													</select>
												</td>
											</tr>
											<tr>
												<th>IPv6 代理支持</th>
												<td>
													<input type="checkbox" id="rogclash_ipv6" style="vertical-align:middle;">
													<span class="rc-hint">若国内宽带无特殊需求建议关闭，避免 IPv6 分流漏网</span>
												</td>
											</tr>
											<tr>
												<th>端口配置</th>
												<td>
													混合端口(HTTP/SOCKS5): <input type="text" id="rogclash_mixed_port" class="input_ss_table" style="width:52px;" value="7890">
													&nbsp;Redir: <input type="text" id="rogclash_redir_port" class="input_ss_table" style="width:52px;" value="7892">
													&nbsp;TProxy: <input type="text" id="rogclash_tproxy_port" class="input_ss_table" style="width:52px;" value="7893">
													&nbsp;DNS: <input type="text" id="rogclash_dns_port" class="input_ss_table" style="width:52px;" value="1053">
												</td>
											</tr>
											<tr>
												<th>面板端口与密钥</th>
												<td>
													端口: <input type="text" id="rogclash_ctrl_port" class="input_ss_table" style="width:60px;" value="9090">
													&nbsp;密钥 (Secret): <input type="text" id="rogclash_ctrl_secret" class="input_ss_table" style="width:140px;" value="rogclash">
												</td>
											</tr>
											<tr>
												<th>稳定性增强</th>
												<td>
													<label><input type="checkbox" id="rogclash_watchdog"> 进程与防火墙守护 (每2分钟巡检)</label><br>
													<label><input type="checkbox" id="rogclash_fc_flush"> 启停时刷新博通 Flow Cache (解决偶发断流)</label>
												</td>
											</tr>
											<tr>
												<th>数据与内核存储路径</th>
												<td>
													<input type="text" id="rogclash_data_dir" class="input_ss_table" style="width:260px;" value="/koolshare/rogclash">
													<div class="rc-hint">默认 /koolshare/rogclash；若外接 U 盘可设为 /mnt/sda1/rogclash 节省 JFFS</div>
												</td>
											</tr>
										</table>
										<div class="apply_gen">
											<input class="button_gen" type="button" onclick="post_action(1,null,true);" value="保存并应用">
										</div>
									</div>

									<!-- Tab 2: Subscriptions & Config -->
									<div id="tab_sub" class="rc-panel">
										<table width="100%" border="1" align="center" cellpadding="4" cellspacing="0" bordercolor="#6b8fa3" class="FormTable">
											<tr>
												<th width="20%">订阅列表</th>
												<td>
													<table class="rc-sub-table">
														<thead>
															<tr><th style="width:20%;">名称</th><th style="width:34%;">订阅地址</th><th style="width:21%;">更新时间</th><th style="width:25%;">操作</th></tr>
														</thead>
														<tbody id="rc_subs_tbody">
															<tr><td colspan="4">加载中...</td></tr>
														</tbody>
													</table>
													<div style="margin-top:8px;">
														<input type="button" class="rc-btn" value="更新全部订阅" onclick="sub_op(6, 'all');">
														<input type="button" class="rc-btn" value="切换为本地 YAML" onclick="sub_op(8, '');">
													</div>
												</td>
											</tr>
											<tr>
												<th>添加新订阅</th>
												<td>
													名称: <input type="text" id="rc_new_sub_name" class="input_ss_table" style="width:110px;" placeholder="例如: 主力机场">
													&nbsp;URL: <input type="text" id="rc_new_sub_url" class="input_ss_table" style="width:270px;" placeholder="https://...">
													&nbsp;<input type="button" class="rc-btn" value="添加" onclick="add_sub();">
												</td>
											</tr>
											<tr>
												<th>定时自动更新</th>
												<td>
													<label><input type="checkbox" id="rogclash_sub_auto"> 每天自动更新订阅</label>
													&nbsp;时间: <input type="text" id="rogclash_sub_cron_hour" class="input_ss_table" style="width:36px;" value="4"> 点 15 分
													&nbsp;<label><input type="checkbox" id="rogclash_sub_use_proxy"> 通过代理下载订阅</label>
												</td>
											</tr>
											<tr>
												<th>智能覆写 (强烈建议开启)</th>
												<td>
													<label><input type="checkbox" id="rogclash_override_enable"> 自动注入路由器透明代理端口、DNS 防泄漏与控制面板配置</label>
													<div class="rc-hint">开启后，任意标准 Clash 机场订阅无需手工修改即可直接在路由器上透明代理</div>
												</td>
											</tr>
											<tr>
												<th>自定义优先规则</th>
												<td>
													<textarea id="rc_custom_rules" rows="4" class="rc-textarea" placeholder="每行一条 Clash 规则，将插入到 rules 最顶部，例如：&#10;DOMAIN-SUFFIX,openai.com,PROXY&#10;IP-CIDR,192.168.50.0/24,DIRECT,no-resolve"></textarea>
													<div style="margin-top:6px;">
														<input type="button" class="rc-btn" value="保存自定义规则并重载" onclick="save_custom_rules();">
													</div>
												</td>
											</tr>
											<tr>
												<th>本地 YAML 配置</th>
												<td>
													<textarea id="rc_local_yaml" rows="6" class="rc-textarea" placeholder="在此粘贴完整的 Clash YAML 配置（若使用上方订阅列表则无需填写）"></textarea>
													<div style="margin-top:6px;">
														<input type="button" class="rc-btn" value="保存本地 YAML 并启用" onclick="save_local_yaml();">
													</div>
												</td>
											</tr>
										</table>
									</div>

									<!-- Tab 3: LAN ACL -->
									<div id="tab_acl" class="rc-panel">
										<table width="100%" border="1" align="center" cellpadding="4" cellspacing="0" bordercolor="#6b8fa3" class="FormTable">
											<tr>
												<th width="30%">局域网设备代理策略</th>
												<td>
													<select id="rogclash_lan_mode" class="input_option">
														<option value="all">全部局域网设备走代理 (默认)</option>
														<option value="blacklist">黑名单模式 (列表内设备直连，其余代理)</option>
														<option value="whitelist">白名单模式 (仅列表内设备代理，其余直连)</option>
													</select>
												</td>
											</tr>
											<tr>
												<th>设备 IP / MAC 列表</th>
												<td>
													<textarea id="rogclash_lan_list" rows="6" class="rc-textarea" placeholder="每行或用逗号分隔一个 IPv4 地址、CIDR 网段或 MAC 地址，例如：&#10;192.168.50.100&#10;192.168.50.200/32&#10;AA:BB:CC:DD:EE:FF"></textarea>
												</td>
											</tr>
										</table>
										<div class="apply_gen">
											<input class="button_gen" type="button" onclick="post_action(1,null,true);" value="保存并应用分流规则">
										</div>
									</div>

									<!-- Tab 4: Core & Updates -->
									<div id="tab_upd" class="rc-panel">
										<table width="100%" border="1" align="center" cellpadding="4" cellspacing="0" bordercolor="#6b8fa3" class="FormTable">
											<tr>
												<th width="30%">RogClash 插件本体</th>
												<td>
													当前：<strong id="upd_plugin_st">-</strong> &nbsp;|&nbsp; 最新：<span id="upd_plugin_latest">检测中...</span>
													<div style="margin-top:6px;">
														<input type="button" class="rc-btn" value="检测更新" onclick="check_plugin_update(true);">
														<input type="button" class="rc-btn" value="立即自动更新" onclick="do_plugin_update();">
													</div>
													<div class="rc-hint">自动检测 GitHub 最新版本，点击即可下载 ~23KB 轻量包平滑安装，保留全部订阅与规则</div>
												</td>
											</tr>
											<tr>
												<th>GitHub 下载加速镜像</th>
												<td>
													<input type="text" id="rogclash_gh_proxy" class="input_ss_table" style="width:280px;" value="https://gh-proxy.com/">
													<div class="rc-hint">留空则直连 GitHub；若路由器直连较慢可填写镜像前缀（以 / 结尾）</div>
												</td>
											</tr>
											<tr>
												<th>Mihomo 内核 (arm64)</th>
												<td>
													当前：<strong id="upd_core_st">检测中...</strong>
													&nbsp;<input type="button" class="rc-btn" value="在线下载 / 更新内核" onclick="post_action(10,null,true);">
												</td>
											</tr>
											<tr>
												<th>MetaCubeXD 管理面板</th>
												<td>
													当前：<strong id="upd_ui_st">检测中...</strong>
													&nbsp;<input type="button" class="rc-btn" value="在线下载 / 更新面板" onclick="post_action(11,null,true);">
												</td>
											</tr>
											<tr>
												<th>GeoIP 数据库 (country.mmdb)</th>
												<td>
													当前：<strong id="upd_geo_st">检测中...</strong>
													&nbsp;<input type="button" class="rc-btn" value="在线下载 / 更新 GeoData" onclick="post_action(12,null,true);">
												</td>
											</tr>
										</table>
										<div class="apply_gen">
											<input class="button_gen" type="button" onclick="post_action(1,null,false);" value="保存镜像设置">
										</div>
									</div>

									<!-- Tab 5: Logs & Diagnostics -->
									<div id="tab_log" class="rc-panel">
										<div style="padding:6px;display:flex;gap:8px;">
											<input type="button" class="rc-btn" value="刷新日志" onclick="get_log();">
											<input type="button" class="rc-btn" value="运行环境诊断" onclick="post_action(13,null,true);">
											<input type="button" class="rc-btn rc-btn-danger" value="清空日志" onclick="post_action(4,null,true);">
										</div>
										<textarea id="log_content_text" readonly="readonly" wrap="off" spellcheck="false"></textarea>
									</div>

									<div class="KoolshareBottom" style="margin-top:24px;">
										RogClash for Koolshare Rogsoft (RT-AX86U 386) &nbsp;|&nbsp; Powered by Mihomo &amp; MetaCubeXD
									</div>
								</td>
							</tr>
						</table>
					</td>
				</tr>
			</table>
		</td>
		<td width="10" align="center" valign="top"></td>
	</tr>
</table>
</form>
<div id="footer"></div>
</body>
</html>
