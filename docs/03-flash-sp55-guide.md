# 第 3 步：社区官改 SP5.5 底座刷机核对说明

> [!CAUTION]
> **实机状态（2026-12-05）**：试验机 LX04（`21065/A9NJ92919`，家里 X1 操作）已实机刷入社区官改 **SP5.5**（详见 [`07-field-notes-sp55-20261205.md`](07-field-notes-sp55-20261205.md)）；**其他批次/单机与 SP5.5 Goldloli `logcat` 正则仍尚未实机验证**，请勿跳过核对清单！
> 1. **绝对红线**：仅面向底标严格为 **`LX04`** 的小米小爱触屏音箱。**绝对不要用任何 LX04 固件或刷机工具去刷家里现有的 `X08E`！**
> 2. **不内置固件镜像**：本仓库不包含任何固件包，也不提供绕过核对的一键自动擦写脚本。
> 3. **必须先完成前两步**：未核对底标（[`../scripts/01-check-device.ps1`](../scripts/01-check-device.ps1)）且未记录当前固件版本与完成备份（[`../scripts/02-backup-device.ps1`](../scripts/02-backup-device.ps1)）前，**不要开始刷机**。
> 4. **桌面与合规红线**：保持 HOME 为 `com.xiaomi.micolauncher/.Launcher`，不更换桌面、不装 Nabu。

---

## 1. 固件获取与选包核对（仅引用社区来源，不内置镜像）

固件出处（版本更全、目前最集中的 LX04 资源帖，首选）：恩山无线论坛 [小米小爱触屏音箱 LX04 第三方 APP 安装刷机资源](https://www.right.com.cn/forum/thread-8291836-1-4.html#1)。帖内 123 盘为 [https://www.123pan.com/s/ZNN8Vv-MUwc3](https://www.123pan.com/s/ZNN8Vv-MUwc3)，备用通道为帖内给出的官网/客户端 [https://jinenge.us.kg](https://jinenge.us.kg)。该分享含多个官改包（如 SP6.0、V09 等）。先前引用的资料站 [https://xiaoai.qgmzmy.me/lx04/rom](https://xiaoai.qgmzmy.me/lx04/rom) 仍可对照，但文件日期大约停在 **`2024-03-22`**，收录不如上述帖完整。

**当前仍按社区官改 `SP5.5` 选包刷入**；出处更全不代表改刷 SP6。

下载并核对压缩包时，请逐项确认：

- [x] **首选：社区官改 `SP5.5`**
  - 刷完多显示为 **「2.99.99 开发版」**，通过桌面上的 **「英语绘本」** 入口进入完整 Android 桌面；
  - Nabu 部署文档与 `xiaoai-lx04-agent-screen` 均按 SP5.5 编写；
  - **刷 SP5.5 不等于安装闭源 Nabu**，本项目不反编译也不复用闭源 Nabu 官方签名 APK。
- [ ] **拒绝把 `SP6` 当首选**：目录内为 `Image sp6.zip`（入口改为「更多桌面」），社区验证少，存在锁屏相册、米家控制与个别重启问题。
- [ ] **拒绝把官改文件夹里的 `mi_AS04-rom-user-2.6.8.rar` 当成官改刷**：它其实是**官方包**！
- [ ] **拒绝用正式版（`Lx04-2.30.4` / `2.6.8`）作日常系统**：仅作救命包。**高风险**：2020 年后部分 LX04 换过屏，刷 `2.6.8` 会花屏；2021 年后有变砖报告；从 SP5.5 或高于 2.99 刷回官方也可能先花屏，需配网后走官方更新恢复。
- [ ] **拒绝工程 ROM**：站点写明部分机型花屏且暂无解，且通常保不住原厂「小爱同学」唤醒。

---

## 2. 刷机前逐项核对清单

开始任何线刷/卡刷动作前，请确认全部勾选：

- [ ] 已先在电脑运行 `-DryRun` 演练，确认流程清晰；
- [ ] 机身底标亲眼确认是 **`LX04`**（绝不是 `X08E`）；
- [ ] 桌面已拔除其他无关 Android/小爱设备，避免线刷工具认错端口；
- [ ] 已记录原始固件版本号、屏幕正常显示情况与网络信息；
- [ ] 已运行 [`../scripts/02-backup-device.ps1`](../scripts/02-backup-device.ps1) 保存原机快照，并按社区流程完成必要底层备份（备份保存在本机 `dumps/` 或 `backups/`，绝不提交到仓库）；
- [ ] 本地待刷固件已核对确为 **社区官改 SP5.5**（而非 `SP6`、`工程 ROM` 或 `mi_AS04-rom-user-2.6.8.rar`），且本地暂存目录已被 `.gitignore` 忽略（如 `downloads/`）。

---

## 3. 刷入与刷后验机要点（2026-12-05 试验机已刷 SP5.5；线刷点击路径不编造）

本文不编造未记录的线刷工具点击路径或分区擦写命令；试验机实测经过、USB/ADB 掉线与家里局域网 PC（home X1）操作说明见 [`07-field-notes-sp55-20261205.md`](07-field-notes-sp55-20261205.md)。按社区 SP5.5 标准流程完成刷机后，按以下清单验机：

1. **确认系统特征**：
   - 开机屏幕显示正常（无花屏），系统版本多显示为 **「2.99.99 开发版」**；
   - 通过 **「英语绘本」** 入口可进入完整 Android 桌面；
   - 开启 ADB / 调试权限并再次运行 [`../scripts/01-check-device.ps1`](../scripts/01-check-device.ps1)，记录刷后 `getprop` 差异（特别是 SP5.5 下 `ro.product.model` / `ro.build.display.id` 真实值）。
2. **确认原厂小爱基础功能正常**：
   - 喊「小爱同学」能正常唤醒和识别；
   - 米家控制正常（为 `lx04-onebot` 模式 1「官方原版小爱」保留底线）。
3. **继续下一步**：
   - 从 [`lx04-onebot`](https://github.com/gundamff/lx04-onebot) 构建 Kiosk APK 后，运行 [`../scripts/04-install-app-and-grant.ps1`](../scripts/04-install-app-and-grant.ps1) 安装并授权，然后把音箱上的 UI 地址指向电脑局域网 IP（如 `http://<电脑局域网IP>:8765/orb`）；
   - **必做关键项**——在 SP5.5 上实机抓 `logcat` 核对 `Goldloli` 唤醒/获选/ASR 路径：[`../scripts/05-capture-logcat-sp55.ps1`](../scripts/05-capture-logcat-sp55.ps1)（因为 Goldloli 仅验证过原厂 `2.42.118`，绝不能假定 SP5.5 日志路径原样可用，也不可提前编造正则）。
