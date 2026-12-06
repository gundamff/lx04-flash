# lx04-flash

面向 **小米小爱触屏音箱 LX04** 的独立刷机、刷前备份、底座核对、Kiosk APK 安装授权与 SP5.5 `logcat` 采样工具仓库（已从 [`lx04-onebot`](https://github.com/gundamff/lx04-onebot) 拆出）。

> [!CAUTION]
> **当前状态（截至 2026-12-05 Asia/Shanghai · 如实区分已验证与未验证）**
> - **已在试验机 LX04 实机验证（`21065/A9NJ92919`，家里 X1 操作）**：社区官改 **SP5.5** 刷机、System WebView 探测/备份及升级（`61.0.3163.98` -> `138.0.7204.63`）、官方 PhoneBox（`net.oxog.phonebox.deskpanel`）安装配对路径记录、米家用户态停用思路。详见 [`docs/07-field-notes-sp55-20261205.md`](docs/07-field-notes-sp55-20261205.md)。
> - **仍需高度警惕 / 尚未验证项**：SP5.5 上的 **Goldloli `logcat` 正则**、其他批次/单台 LX04、**SP6（不推荐作首选）**、以及 `lx04-onebot` Kiosk 全链路运行与音频焦点均**尚未完全验证**，绝不提前编造未经实测的正则或线刷点击路径。
>
> **绝对硬件安全红线（任何时候不得违反）**：
> 1. **先跑 `-DryRun` 演练**：不接任何设备，先在电脑上预览流程与命令。
> 2. **第一步必须亲眼核对机身底标，确认型号严格为 `LX04`**。
> 3. **绝对禁止将本仓库任何脚本、步骤或 LX04 固件用于 `X08E`（或任何非 `LX04` 机型）**！脚本一旦在人工确认或 ADB `getprop` 中检测到 `X08E` 或未确认 `LX04`，会立即非零退出。
> 4. **先查版本并做好本地备份，再刷社区官改 SP5.5**；不要跳过备份步骤（试验机 `21065/A9NJ92919` 允许免二次询问清机，但对其他设备脚本仍强制执行底标确认与拒绝 `X08E`）。
> 5. **本仓库严禁内置任何固件镜像、分区备份或 APK**（音箱主体 APK 由 `lx04-onebot` 构建，本仓库仅通过 `04-install-app-and-grant.ps1 -ApkPath` 安装）。固件请自行前往下面「固件出处」核对下载，不要把镜像提交进仓库。
> 6. **保持原厂 HOME（`com.xiaomi.micolauncher/.Launcher`），不装闭源 Nabu，不反编译/fork/内置 PhoneBox**；刷 SP5.5 不等于安装闭源 Nabu。

---

## 相关仓库（三仓联动）

| 仓库 | 职责边界 | 地址 |
| :--- | :--- | :--- |
| **lx04-flash（本仓库）** | LX04 底标与型号红线校验、刷前只读快照备份、社区官改 SP5.5 刷机核对清单、Kiosk APK 安装与授权、SP5.5 `logcat` 采样脚本 | [gundamff/lx04-flash](https://github.com/gundamff/lx04-flash) |
| **lx04-onebot** | 音箱主体应用（Android WebView/Kiosk 壳、统一 Web UI `/orb` / `/settings` / `/status`、OneBot v11 通信、真实 TTS、Mode 3 本地回环、额度状态采集器与 DSH/Hermes 原型插件） | [gundamff/lx04-onebot](https://github.com/gundamff/lx04-onebot) |
| **lx04-astrbot-plugin** | 面向 AstrBot 的独立伴随插件（插件元数据、指令入口、表情提示、TTS 分段与连通探测） | [gundamff/lx04-astrbot-plugin](https://github.com/gundamff/lx04-astrbot-plugin) |

---

## 推荐操作顺序（严禁跳步）

### 第 0 步：先在电脑上跑 `-DryRun` 演练与单测（不接任何设备）

在连接真实 LX04 之前，**切勿拿家里现有的 `X08E` 做试验**。先在 Windows PowerShell 中用 `-DryRun` 演练全部脚本，并运行安全红线单测：

```powershell
# 1. 运行安全红线自动化单测（验证拒绝 X08E / 未知机型、仅允许 LX04、DryRun 正常）
python -m pytest

# 2. 逐个演练脚本流程（不会调用 ADB，也不会修改任何设备）
powershell -ExecutionPolicy Bypass -File .\scripts\01-check-device.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File .\scripts\02-backup-device.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File .\scripts\04-install-app-and-grant.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File .\scripts\05-capture-logcat-sp55.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File .\scripts\07-phonebox-pair-hint.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File .\scripts\08-disable-mijia-user.ps1 -DryRun
```

Linux / macOS 用户可先演练 POSIX 安全检查伴随脚本：

```sh
sh ./scripts/check-lx04-adb.sh --dry-run
```

---

### 第 1 步：确认底标为 `LX04` 并读取当前固件版本（其他单机必查）

- 翻看机身底部铭牌，亲眼确认型号为 **`LX04`**（绝不是 `X08E`）。
- 拔除电脑上其他无关 Android / 小爱设备，仅连接待操作的 LX04。
- 运行 [`scripts/01-check-device.ps1`](scripts/01-check-device.ps1)（或 [`scripts/check-lx04-adb.sh`](scripts/check-lx04-adb.sh)），手输精确字符 `LX04` 并通过 ADB `getprop` 校验后，记录原始固件版本号与屏幕信息：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\01-check-device.ps1
```

---

### 第 2 步：保存刷前快照与必要本地备份（刷机前必做）

在刷任何 ROM 之前，先运行 [`scripts/02-backup-device.ps1`](scripts/02-backup-device.ps1) 将 `getprop`、已装包清单、分区表与挂载点只读快照保存到已被 `.gitignore` 忽略的本机 `dumps/` 目录，并按社区流程完成必要底层分区备份（本地暂存可放 `backups/`，绝不提交到仓库）：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\02-backup-device.ps1
```

---

### 第 3 步：刷入社区官改 `SP5.5` 底座（试验机 2026-12-05 已刷通，其他单机仍须人工核对）

逐项阅读并勾选 [`docs/03-flash-sp55-guide.md`](docs/03-flash-sp55-guide.md)、[`docs/hardware-notes.md`](docs/hardware-notes.md) 与 [`docs/07-field-notes-sp55-20261205.md`](docs/07-field-notes-sp55-20261205.md)：

- 固件出处（版本更全、目前最集中的 LX04 资源帖，首选）：恩山无线论坛 [小米小爱触屏音箱 LX04 第三方 APP 安装刷机资源](https://www.right.com.cn/forum/thread-8291836-1-4.html#1)。帖内 123 盘为 [https://www.123pan.com/s/ZNN8Vv-MUwc3](https://www.123pan.com/s/ZNN8Vv-MUwc3)，备用通道为帖内给出的官网/客户端 [https://jinenge.us.kg](https://jinenge.us.kg)。该分享含多个官改包（如 SP6.0、V09 等）。先前引用的资料站 [https://xiaoai.qgmzmy.me/lx04/rom](https://xiaoai.qgmzmy.me/lx04/rom) 仍可对照，但文件日期约停在 `2024-03-22`，收录不如上述帖完整。
- **当前推荐设备底座仍是社区官改 `SP5.5`**（刷完多显示为 **「2.99.99 开发版」**，从桌面 **「英语绘本」** 入口进入完整 Android 桌面）。出处更全不代表改刷 SP6。
- 刷完后重新运行 `.\scripts\01-check-device.ps1` 记录刷后 `getprop`，并确认原厂「小爱同学」唤醒与米家控制正常。

#### 固件分类与避坑速查

| 类别 | 包含版本与特征 | 建议与风险红线 |
| :--- | :--- | :--- |
| **官改** | **SP2**（2.31.16 等早期包）、**SP4**（2.99.99）、**SP5**（2.34.5）、**SP5.5（推荐首选）**（多显示「2.99.99 开发版」，从「英语绘本」进安卓桌面）、**SP6**（`Image sp6.zip`，入口改为「更多桌面」） | **首选社区官改 SP5.5**（刷 SP5.5 不等于安装闭源 Nabu）。<br>**不要把 SP6 当首选**（社区验证少，有锁屏相册、米家及个别重启反馈）。<br>**特别避坑**：官改目录里的 **`mi_AS04-rom-user-2.6.8.rar` 其实是官方包**，千万不要当成官改刷！ |
| **正式版** | 主要是 `Lx04-2.30.4`；教程「恢复官方」常用 `2.6.8` | 仅作救命包，不作日常系统。**高风险**：2020 年后部分 LX04 换过屏，刷 `2.6.8` 会花屏；2021 年后有变砖报告；从 SP5.5 或高于 2.99 刷回官方也可能先花屏，需配网后走官方在线更新恢复。 |
| **工程 ROM** | 更接近工程机 / AOSP | **不要用**：站点明确标注部分机型花屏且暂无解，且通常保不住原厂「小爱同学」唤醒。 |

---

### 第 4 步：安装 Kiosk APK、授予权限并将 UI 指向电脑局域网 IP（全链路待验证）

1. 在 [`lx04-onebot`](https://github.com/gundamff/lx04-onebot) 仓库的 `device/android-webview-kiosk/` 目录用本机 Android SDK 构建 Debug APK（本仓库与 `lx04-onebot` 均不提交 `*.apk`）：
   - 默认构建产物路径：`..\lx04-onebot\device\android-webview-kiosk\app\build\outputs\apk\debug\app-debug.apk`
2. 使用 [`scripts/04-install-app-and-grant.ps1`](scripts/04-install-app-and-grant.ps1) 安装 APK 并尝试授予 `READ_LOGS`、悬浮窗与电池优化白名单（包名默认 `io.github.gundamff.lx04onebot`）：

```powershell
# 先演练确认命令
powershell -ExecutionPolicy Bypass -File .\scripts\04-install-app-and-grant.ps1 -DryRun

# 实机安装与授权（确认底标为 LX04 后再执行）
powershell -ExecutionPolicy Bypass -File .\scripts\04-install-app-and-grant.ps1 `
  -ApkPath ..\lx04-onebot\device\android-webview-kiosk\app\build\outputs\apk\debug\app-debug.apk
```

3. 在电脑 / 局域网宿主机上启动 `lx04-onebot` Web 服务（绑定局域网可访问地址，如 `0.0.0.0:8765`）：

```powershell
# 在 lx04-onebot 仓库中执行
$env:PYTHONPATH = "src"
python -m lx04_onebot --serve --host 0.0.0.0 --port 8765
```

4. 在已刷 SP5.5 的 LX04 上打开 **LX04-OneBot** Kiosk 应用，将顶部地址栏指向电脑的局域网 IP，例如：
   - 表情角色与对话：`http://<电脑局域网IP>:8765/orb`（表情引擎 Powered by [Aora Bot](https://github.com/sam70361/aora-bot) MIT，老 WebView 自动触发 CSS 降级）
   - 基础设置：`http://<电脑局域网IP>:8765/settings`
   - 额度与编码状态看板：`http://<电脑局域网IP>:8765/status`

> **未验证提醒**：Kiosk 安装授权、保活服务、开机自启与音频焦点均**尚未在 LX04 / SP5.5 实机完成全链路验证**；同时请注意在**家里局域网主机（如 home X1）**执行联调（USB/ADB 偶有断连）。

---

### 第 5 步：在 SP5.5 上抓取实机 `logcat` 核对 Goldloli 路径（必做 · 尚未实机核对正则）

[`Goldloli/xiaoai-deepseek-lx04`](https://github.com/Goldloli/xiaoai-deepseek-lx04)（Apache 2.0）仅在原厂 **`2.42.118`** 固件上验证过；刷到 SP5.5 后，日志 Tag、多设备仲裁字段与 ASR 最终文本路径均可能不同，**必须实机抓取核对，绝不提前编造正则**：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\05-capture-logcat-sp55.ps1 -Scenario arbitration_won -ClearBuffer
```

抓到的日志保存在已被 `.gitignore` 忽略的本机 `captures/` 目录中；请务必先脱敏（去除 SN、账号、Cookie、Token），再把核对后的正则填入 `lx04-onebot` 本机的 `config/config.local.toml`。

---

## 仓库目录结构

```text
lx04-flash/
├── .gitignore
├── README.md
├── scripts/
│   ├── _guard_lx04.ps1              # 公共 LX04 底标与 ADB getprop 红线校验（拒绝 X08E / 非 LX04）
│   ├── check-lx04-adb.sh            # POSIX Shell 版型号安全检查伴随脚本
│   ├── 01-check-device.ps1          # 第 1 步：确认底标 LX04 + 查看当前固件版本（支持 -DryRun）
│   ├── 02-backup-device.ps1         # 第 2 步：刷前只读系统快照备份至 dumps/（支持 -DryRun）
│   ├── 04-install-app-and-grant.ps1 # 第 4 步：安装 lx04-onebot Kiosk APK 与授权（支持 -DryRun）
│   ├── 05-capture-logcat-sp55.ps1   # 第 5 步：SP5.5 实机 logcat 采样至 captures/（支持 -DryRun）
│   ├── 06-webview-upgrade-prep.ps1  # 可选：System WebView 探测与原包备份至 backups/（支持 -DryRun）
│   ├── 07-phonebox-pair-hint.ps1    # 可选：官方 PhoneBox USB / phonebox://pair 配对指引（支持 -DryRun）
│   └── 08-disable-mijia-user.ps1    # 可选：用户态停用米家（非卸载，抑制「米家停止运行」弹窗，支持 -DryRun）
├── docs/
│   ├── 03-flash-sp55-guide.md       # 第 3 步：社区官改 SP5.5 底座刷机核对清单（不内置镜像）
│   ├── 06-webview-upgrade-prep.md   # 可选：System WebView 升级准备与 61->138 实机结果记录
│   ├── 07-field-notes-sp55-20261205.md # 2026-12-05 试验机 SP5.5 实机记录与现场避坑清单
│   └── hardware-notes.md            # LX04 ROM 分类风险详解、SP5.5 实机验机清单与 xiaogpt 备用说明
└── tests/
    └── test_flash_guards.py         # 安全红线、-DryRun 与仓库合规单测
```

---

## 可选伴随屏与现场调优（2026-12-05 试验机记录）

- **System WebView（可选升级）**：试验机 `21065/A9NJ92919` 原带 Chromium `61.0.3163.98`（低于官方 PhoneBox 要求的 Chromium 83+），2026-12-05 已备份并升级至可用的 **`138.0.7204.63`**。若其他 LX04 低于 83，可将其作为可选步骤并先用 [`scripts/06-webview-upgrade-prep.ps1`](scripts/06-webview-upgrade-prep.ps1) 探测/备份原包（详见 [`docs/06-webview-upgrade-prep.md`](docs/06-webview-upgrade-prep.md)）；不提交任何拉取的 APK。
- **官方 PhoneBox**：已在试验机安装官方 [`ersinkoc/phonebox`](https://github.com/ersinkoc/phonebox)（`net.oxog.phonebox.deskpanel`）。优先使用**官方 USB 配对**；如无摄像头扫码可用 [`scripts/07-phonebox-pair-hint.ps1`](scripts/07-phonebox-pair-hint.ps1) 通过 ADB 打开 `phonebox://pair` 并在音箱确认校验码。**严禁反编译、fork 或内置 PhoneBox**，并保持 HOME 为 `com.xiaomi.micolauncher/.Launcher`、不装 Nabu。
- **米家弹窗处理**：试验机开机「米家停止运行」弹窗在刷 SP5.5 前已存在，现采用**用户态停用而非卸载**（[`scripts/08-disable-mijia-user.ps1`](scripts/08-disable-mijia-user.ps1)）。
- **伴随屏路线**：[DroidDeck-LX04](https://github.com/EtherealX2/DroidDeck-LX04) 不依赖 WebView 也可作参考；完整口径见 [`docs/07-field-notes-sp55-20261205.md`](docs/07-field-notes-sp55-20261205.md) 与 [lx04-onebot/docs/phonebox-companion.md](https://github.com/gundamff/lx04-onebot/blob/main/docs/phonebox-companion.md)。

---

## 许可证状态

- **许可待定（License TBD）**：当前阶段暂不添加根目录 `LICENSE` 文件。
