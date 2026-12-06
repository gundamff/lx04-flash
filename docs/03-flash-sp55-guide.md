# 第 3 步：社区官改 SP5.5 底座刷机核对说明

> [!CAUTION]
> **验证状态**：社区官改 **SP5.5** 刷机流程已在 **LX04 真机、社区官改 SP5.5 上验证**；但不同生产批次（如换屏批次）的兼容性及各自设备上的 `logcat` 路径仍须按本清单逐项核对，请勿跳步！
> 1. **绝对红线**：仅面向底标严格为 **`LX04`** 的小米小爱触屏音箱。**绝对不要用任何 LX04 固件或刷机工具去刷 `X08E` 或其他任何非 `LX04` 机型！**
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
  - 多数社区 LX04 指南均按 SP5.5 编写；
  - **刷 SP5.5 不等于安装闭源 Nabu**，本项目不反编译也不复用闭源 Nabu 官方签名 APK。
- [ ] **拒绝把 `SP6` 当首选**：目录内为 `Image sp6.zip`（入口改为「更多桌面」），社区验证少，存在锁屏相册、米家控制与个别重启问题。
- [ ] **拒绝把官改文件夹里的 `mi_AS04-rom-user-2.6.8.rar` 当成官改刷**：它其实是**官方包**！
- [ ] **拒绝用正式版（`Lx04-2.30.4` / `2.6.8`）作日常系统**：仅作救命包。**高风险**：2020 年后部分 LX04 换过屏，刷 `2.6.8` 会花屏；2021 年后有变砖报告；从 SP5.5 或高于 2.99 刷回官方也可能先花屏，需配网后走官方更新恢复。
- [ ] **拒绝工程 ROM**：站点写明部分机型花屏且暂无解，且通常保不住原厂「小爱同学」唤醒。

---

## 2. 刷机前逐项核对清单

开始任何线刷/卡刷动作前，请确认全部勾选：

- [ ] 已先在电脑运行 `-DryRun` 演练，确认流程清晰；
- [ ] 在与音箱直连 USB 且处于同一局域网的主机上操作（部分 USB 线缆偶发断连，建议使用可靠数据线）；
- [ ] 机身底标亲眼确认是 **`LX04`**（绝不是 `X08E`）；
- [ ] 桌面已拔除其他无关 Android/小爱设备，避免线刷工具认错端口；
- [ ] 已记录原始固件版本号、屏幕正常显示情况与网络信息；
- [ ] 已运行 [`../scripts/02-backup-device.ps1`](../scripts/02-backup-device.ps1) 保存原机快照，并按社区流程完成必要底层备份（备份保存在本机 `dumps/` 或 `backups/`，绝不提交到仓库）；
- [ ] 本地待刷固件已核对确为 **社区官改 SP5.5**（而非 `SP6`、`工程 ROM` 或 `mi_AS04-rom-user-2.6.8.rar`），且本地暂存目录已被 `.gitignore` 忽略（如 `downloads/`）。

---

## 3. 刷入与刷后验机要点

本文不编造未核对的线刷工具点击路径或分区擦写命令；请按社区 SP5.5 标准刷机教程完成刷机，并按以下清单验机：

1. **确认系统特征**：
   - 开机屏幕显示正常（无花屏），系统版本多显示为 **「2.99.99 开发版」**；
   - 保持原厂 HOME 为 `com.xiaomi.micolauncher/.Launcher`，通过 **「英语绘本」** 入口可进入完整 Android 桌面；
   - 开启 ADB / 调试权限并再次运行 [`../scripts/01-check-device.ps1`](../scripts/01-check-device.ps1)，记录刷后 `getprop` 差异（特别是 SP5.5 下 `ro.product.model` / `ro.build.display.id` 真实值）。
2. **确认原厂小爱基础功能正常**：
   - 喊「小爱同学」能正常唤醒和识别；
   - 若开机出现「米家停止运行」弹窗且无需音箱端米家，可使用 [`../scripts/08-disable-mijia-user.ps1`](../scripts/08-disable-mijia-user.ps1) 执行**用户态停用（非卸载）**；若需保留原版小爱与米家控制，请不要停用米家。
3. **继续下一步**：
   - 如需安装官方 PhoneBox 作桌面待机屏，先查看 [`06-webview-upgrade-prep.md`](06-webview-upgrade-prep.md) 检查 System WebView 版本（需 Chromium 83+）并按需备份升级，再用 [`../scripts/07-phonebox-pair-hint.ps1`](../scripts/07-phonebox-pair-hint.ps1) 完成官方配对；
   - 从 [`lx04-onebot`](https://github.com/gundamff/lx04-onebot) 构建 APK 后，运行 [`../scripts/04-install-app-and-grant.ps1`](../scripts/04-install-app-and-grant.ps1) 安装并授权，宿主机服务运行在局域网 `:8875`（避开 PhoneBox `:8765`）；
   - 运行 [`../scripts/05-capture-logcat-sp55.ps1`](../scripts/05-capture-logcat-sp55.ps1) 实机抓取 `logcat`，核对本机 SP5.5 上的唤醒与 ASR 日志路径（绝不凭空编造正则）。
