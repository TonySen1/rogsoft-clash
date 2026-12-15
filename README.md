# RogClash — 华硕 RT-AX86U (`官改固件`) Clash / Mihomo 软件中心插件

专为 **ASUS RT-AX86U** 配合 **Koolshare 官改/梅林 386 固件**（`koolshare/rogsoft` 1.5 代软件中心）设计的 Clash (Mihomo) 透明代理插件，兼顾稳定性、丰富功能与开箱即用的易用性。

## 离线安装包说明

| 安装包 | 体积 / JFFS 占用 | 适用场景 | 包含内容 |
|---|---|---|---|
| `dist/rogclash_full.tar.gz` | 压缩包 `32.44 MiB` / 解压约 `38.73 MiB` | JFFS 可用空间 ≥ `41 MiB`（或已挂载 USB 扩展 JFFS） | 插件本体 + Mihomo `linux-arm64` 压缩内核 (`mihomo.gz`) + Zashboard 面板 + `country.mmdb` |
| `dist/rogclash_lite.tar.gz` | 压缩包 `0.02 MiB` / 解压约 `0.07 MiB` | **原厂 JFFS（约 35MB 可用）推荐**，或配合外接 U 盘存储 | 仅插件脚本与界面，安装后可在【内核与更新】一键在线下载，或把存储路径设为 `/mnt/sda1/rogclash` |

> **内存运行优化**：`mihomo.gz` 在 JFFS 闪存中保持 gzip 压缩存储，启动时自动解压到 RT-AX86U 的 1GB 内存 (`/tmp/rogclash/mihomo`) 中运行，既节省约 35MB 闪存空间，又减少闪存磨损。`install.sh` 内置空间保护，若 `/jffs` 空间不足会安全退出并提示改用轻量包。

---

## 核心特性

1. **三模式透明代理 + 自动降级**
   - `REDIRECT (TCP) + TPROXY (UDP)`（默认推荐）：若内核缺少 `xt_TPROXY` 模块，自动降级为纯 TCP REDIRECT，不会报错中断。
   - `纯 TCP REDIRECT`：最高兼容性。
   - `TUN` 模式：支持自动探测/加载 `tun.ko` 与 `/dev/net/tun`。
2. **智能覆写（零门槛接入机场订阅）**
   - 开启后自动接管并注入路由器透明代理端口、`routing-mark: 255` 防环路、Fake-IP / Redir-Host 防泄漏 DNS、局域网绕过规则及 Zashboard 面板配置。
   - 支持**多订阅管理**、**定时自动更新**、**自定义优先规则**及**本地 YAML 编辑**。
3. **RT-AX86U 稳定性增强**
   - 启动前自动执行 `mihomo -t` 语法校验，失败时自动回退上一次可用配置，避免断网。
   - 启停时自动刷新博通 Flow Cache (`fc flush`)，减少偶发断流。
   - 2 分钟定时守护 (`watchdog`) + `nat-start` 防火墙重载自动恢复。
4. **局域网设备分流**
   - 支持全部设备代理、黑名单直连、白名单代理，支持 IPv4 / CIDR / MAC 地址。

---

## 安装与快速上手

1. （可选）SSH 登录路由器执行一行环境检测，确认 JFFS 空间与内核模块：
   ```sh
   echo "Model:$(nvram get productid) FW:$(nvram get buildno)_$(nvram get extendno) Arch:$(uname -m) Kernel:$(uname -r)"; df -h /jffs; lsmod | grep -E "TPROXY|tun"
   ```
2. 打开路由器后台 → **软件中心** → **离线安装**，选择 `dist/rogclash_full.tar.gz` 上传安装。
3. 进入 **RogClash** 插件页面 → **订阅与配置** → 添加你的机场订阅链接。
4. 回到 **基本设置**，勾选 **开机自启 / 总开关**，点击 **保存并应用**。
5. 点击顶部 **打开 Zashboard 面板** 即可切换节点与查看实时流量。

---

## 常见问题

- **JFFS 空间不足**：可在【基本设置】中将「数据与内核存储路径」改为外接 U 盘路径（如 `/mnt/sda1/rogclash`），再安装 `rogclash_lite.tar.gz` 并在线下载内核。
- **GitHub 下载慢**：可在【内核与更新】中保留或修改 GitHub 加速镜像前缀（默认 `https://gh-proxy.com/`）。
- **彻底卸载**：在软件中心点击卸载，或 SSH 执行 `/koolshare/scripts/uninstall_rogclash.sh`，会自动清理所有防火墙规则、dnsmasq 配置与插件文件。

---

## 开源协议

本项目采用 **[GPL-3.0-only](LICENSE)**（GNU General Public License v3.0 only）开源协议发布。
