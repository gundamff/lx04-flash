# lx04-flash

面向 **小米小爱触屏音箱 LX04** 的独立刷机、刷前备份、底座核对、Kiosk APK 安装授权与 SP5.5 `logcat` 采样工具仓库（已从 [`lx04-onebot`](https://github.com/gundamff/lx04-onebot) 拆出）。

> [!CAUTION]
> **当前验证状态（如实区分已验证与未验证）**
> - **已在 LX04 真机、社区官改 SP5.5 上验证**：社区官改 **SP5.5** 刷机、System WebView 探测/备份及升级路径（从早期 Chromium `61.x` 升级至 PhoneBox 可用的 `83+`，实测可达 `138.x`）、官方 PhoneBox（`net.oxog.phonebox.deskpanel`）安装与配对流程、以及在开机出现「米家停止运行」弹窗时通过用户态停用（非卸载）处理。
> - **仍需高度警惕 / 按机型复核项**：不同生产批次（如换屏批次）的兼容性、**SP6（不推荐作首选）**、以及 `lx04-onebot` Kiosk 壳保活/开机自启/音频焦点与特定固件上的 `logcat` 日志格式，均需在各自设备上先用 `-DryRun` 演练并按清单实机核对，绝不提前编造未经实测的正则或线刷点击路径。
>
> **绝对硬件安全红线（任何时候不得违反）**：
> 1. **先跑 `-DryRun` 演练**：不接任何设备，先在电脑上预览流程与命令。
> 2. **第一步必须亲眼核对机身底标，确认型号严格为 `LX04`**。
> 3. **绝对禁止将本仓库任何脚本、步骤或 LX04 固件用于 `X08E`（或任何非 `LX04` 机型）**！脚本一旦在人工确认或 ADB `getprop` 中检测到 `X08E` 或未确认 `LX04`，会立即非零退出。
> 4. **先查版本并做好本地备份，再刷社区官改 SP5.5**；不要跳过备份步骤。
> 5. **本仓库严禁内置任何固件镜像、分区备份或 APK**（音箱主体 APK 由 `lx04-onebot` 构建，本仓库仅通过 `04-install-app-and-grant.ps1 -ApkPath` 安装）。固件请自行前往下面「固件出处」核对下载，不要把镜像提交进仓库。
> 6. **保持原厂 HOME（`com.xiaomi.micolauncher/.Launcher`），不装闭源 Nabu，不反编译/fork/内置 PhoneBox**；刷 SP5.5 不等于安装闭源 Nabu。

---

## 相关仓库（三仓联动）

| 仓库 | 职责边界 | 地址 |
| :--- | :--- | :--- |
| **lx04-flash（本仓库）** | LX04 底标与型号红线校验、刷前只读快照备份、社区官改 SP5.5 刷机核对清单、可选 WebView/PhoneBox/米家停用辅助、APK 安装与授权、SP5.5 `logcat` 采样脚本 | [gundamff/lx04-flash](https://github.com/gundamff/lx04-flash) |
| **lx04-onebot** | **老爱桌面** 音箱主体应用与宿主机运行时：官方 PhoneBox 待机 + 唤醒切入自定义 HTML 表情球、当前交付 **原生唤醒 + 轮次对话（Path B 官方 ASR 截流 + OneBot v11 + TTS）**，含薄 Android Kiosk 后台服务/过渡降级壳 | [gundamff/lx04-onebot](https://github.com/gundamff/lx04-onebot) |
| **lx04-astrbot-plugin** | 面向 AstrBot 的独立伴随插件（内置 4 寸音箱提示词与技能、音箱 APK `:8876` 主动播报客户端、指令入口与连通探测） | [gundamff/lx04-astrbot-plugin](https://github.com/gundamff/lx04-astrbot-plugin) |

---

## 推荐操作顺序（严禁跳步）

> **环境前提**：刷机、ADB 调试、WebView 升级与局域网联调都必须在**与 LX04 直连 USB 或处于同一局域网的主机**上执行。部分 USB 线缆或端口下 ADB 偶发断连，执行长操作或连续命令前请先用 `adb devices` 确认连接稳定。

### 第 0 步：先在电脑上跑 `-DryRun` 演练与单测（不接任何设备）

在连接真实 LX04 之前，**切勿拿 `X08E` 或其他非 `LX04` 设备做试验**。先在 Windows PowerShell 中用 `-DryRun` 演练全部脚本，并运行安全红线单测：

```powershell
# 1. 运行安全红线自动化单测（验证拒绝 X08E / 未知机型、仅允许 LX04、DryRun 正常）
python -m pytest

# 2. 逐个演练脚本流程（不会调用 ADB，也不会修改任何设备）
powershell -ExecutionPolicy Bypass -File .\scripts\01-check-device.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File .\scripts\02-backup-device.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File .\scripts\04-install-app-and-grant.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File .\scripts\05-capture-logcat-sp55.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File .\scripts\06-webview-upgrade-prep.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File .\scripts\07-phonebox-pair-hint.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File .\scripts\08-disable-mijia-user.ps1 -DryRun
```

Linux / macOS 用户可先演练 POSIX 安全检查伴随脚本：

```sh
sh ./scripts/check-lx04-adb.sh --dry-run
```

---

### 第 1 步：确认底标为 `LX04` 并读取当前固件版本（每台设备必查）

- 翻看机身底部铭牌，亲眼确认型号为 **`LX04`**（绝不是 `X08E`）。
- 拔除电脑上其他无关 Android / 小爱设备，仅连接待操作的 LX04（多设备在线时务必显式传入 `-Serial <device-serial>`）。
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

### 第 3 步：刷入社区官改 `SP5.5` 底座（已在 LX04 真机、社区官改 SP5.5 上验证）

逐项阅读并勾选 [`docs/03-flash-sp55-guide.md`](docs/03-flash-sp55-guide.md) 与 [`docs/hardware-notes.md`](docs/hardware-notes.md)：

- 固件出处（版本更全、目前最集中的 LX04 资源帖，首选）：恩山无线论坛 [小米小爱触屏音箱 LX04 第三方 APP 安装刷机资源](https://www.right.com.cn/forum/thread-8291836-1-4.html#1)。帖内 123 盘为 [https://www.123pan.com/s/ZNN8Vv-MUwc3](https://www.123pan.com/s/ZNN8Vv-MUwc3)，备用通道为帖内给出的官网/客户端 [https://jinenge.us.kg](https://jinenge.us.kg)。该分享含多个官改包（如 SP6.0、V09 等）。先前引用的资料站 [https://xiaoai.qgmzmy.me/lx04/rom](https://xiaoai.qgmzmy.me/lx04/rom) 仍可对照，但文件日期约停在 `2024-03-22`，收录不如上述帖完整。
- **当前推荐设备底座仍是社区官改 `SP5.5`**（刷完多显示为 **「2.99.99 开发版」**，从桌面 **「英语绘本」** 入口进入完整 Android 桌面）。出处更全不代表改刷 SP6。
- 刷完后重新运行 `.\scripts\01-check-device.ps1` 记录刷后 `getprop`，并确认原厂「小爱同学」唤醒与基础功能正常。

#### 固件分类与避坑速查

| 类别 | 包含版本与特征 | 建议与风险红线 |
| :--- | :--- | :--- |
| **官改** | **SP2**（2.31.16 等早期包）、**SP4**（2.99.99）、**SP5**（2.34.5）、**SP5.5（推荐首选）**（多显示「2.99.99 开发版」，从「英语绘本」进安卓桌面）、**SP6**（`Image sp6.zip`，入口改为「更多桌面」） | **首选社区官改 SP5.5**（刷 SP5.5 不等于安装闭源 Nabu）。<br>**不要把 SP6 当首选**（社区验证少，有锁屏相册、米家及个别重启反馈）。<br>**特别避坑**：官改目录里的 **`mi_AS04-rom-user-2.6.8.rar` 其实是官方包**，千万不要当成官改刷！ |
| **正式版** | 主要是 `Lx04-2.30.4`；教程「恢复官方」常用 `2.6.8` | 仅作救命包，不作日常系统。**高风险**：2020 年后部分 LX04 换过屏，刷 `2.6.8` 会花屏；2021 年后有变砖报告；从 SP5.5 或高于 2.99 刷回官方也可能先花屏，需配网后走官方在线更新恢复。 |
| **工程 ROM** | 更接近工程机 / AOSP | **不要用**：站点明确标注部分机型花屏且暂无解，且通常保不住原厂「小爱同学」唤醒。 |

---

### 第 4 步：安装音箱主体 APK、授予权限并接入宿主机（端口 `:8875`，避开 PhoneBox `:8765`）

1. 在 [`lx04-onebot`](https://github.com/gundamff/lx04-onebot) 仓库的 `device/android-webview-kiosk/` 目录用本机 Android SDK 构建 Debug APK（或从其 GitHub Actions 下载调试产物；本仓库与 `lx04-onebot` 均不提交 `*.apk`）：
   - 默认构建产物路径：`..\lx04-onebot\device\android-webview-kiosk\app\build\outputs\apk\debug\app-debug.apk`
2. 使用 [`scripts/04-install-app-and-grant.ps1`](scripts/04-install-app-and-grant.ps1) 安装 APK 并尝试授予 `READ_LOGS`、悬浮窗与电池优化白名单（包名默认 `io.github.gundamff.lx04onebot`）：

```powershell
# 先演练确认命令
powershell -ExecutionPolicy Bypass -File .\scripts\04-install-app-and-grant.ps1 -DryRun

# 实机安装与授权（确认底标为 LX04 后再执行）
powershell -ExecutionPolicy Bypass -File .\scripts\04-install-app-and-grant.ps1 `
  -ApkPath ..\lx04-onebot\device\android-webview-kiosk\app\build\outputs\apk\debug\app-debug.apk
```

3. 在与音箱处于同一局域网的宿主机上启动 `lx04-onebot` 服务（默认端口 **`:8875`**，避开 PhoneBox 电脑管理页占用的 `:8765`）：

```powershell
# 在 lx04-onebot 仓库中执行
$env:PYTHONPATH = "src"
python -m lx04_onebot --serve --host 0.0.0.0 --port 8875
```

4. 推荐显示与交互路线（详见 `lx04-onebot`）：
   - **主路线（PhoneBox 待机 + 表情球页）**：升级 WebView 并配对官方 PhoneBox 后，在电脑端 `http://127.0.0.1:8875/phonebox/settings` 或运行 `python scripts/phonebox_sync.py --install --custom-html-only` 将 `laoai-orb` 注册为 PhoneBox 页面（唤醒切到表情球，播完回 PhoneBox 待机）；
   - **过渡 / 降级路线（Kiosk 壳）**：未装 PhoneBox 或 WebView 未升级时，可打开 **老爱桌面** Kiosk 应用，将地址指向 `http://<宿主机局域网IP>:8875/orb`（表情引擎 Powered by [Aora Bot](https://github.com/sam70361/aora-bot) MIT，老 WebView 自动触发 CSS 降级）。

> **未完全验证提醒**：不同批次 LX04 / SP5.5 上的 Kiosk 后台保活、开机自启与音频焦点行为仍建议按本机实测确认；请务必在与音箱同局域网且 USB/ADB 稳定的主机上操作。

---

### 第 5 步：在 SP5.5 上抓取实机 `logcat` 核对唤醒与 ASR 路径

[`Goldloli/xiaoai-deepseek-lx04`](https://github.com/Goldloli/xiaoai-deepseek-lx04)（Apache 2.0）早期仅在原厂 **`2.42.118`** 固件上验证过；不同固件版本或 SP5.5 构建下，日志 Tag、多设备仲裁字段与 ASR 最终文本路径均可能存在差异，建议在各自设备上先实机抓取核对，绝不凭空编造正则：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\05-capture-logcat-sp55.ps1 -Scenario arbitration_won -ClearBuffer
```

抓到的日志保存在已被 `.gitignore` 忽略的本机 `captures/` 目录中；分享或调试前请务必脱敏（去除 SN、账号、Cookie、Token），再按实际观察结果配置 `lx04-onebot` 本机未提交的 `config/config.local.toml`。

---

## 可选进阶操作指南（WebView 升级准备 / PhoneBox 配对 / 米家弹窗处理）

### 1. System WebView 探测、备份与升级准备（可选）

- LX04 原厂常见 System WebView 为旧版 Chromium（如 `61.x`），低于官方 PhoneBox 要求的 **Chromium 83+**（完整缩放建议 105+）。
- 已在 LX04 真机、社区官改 SP5.5 上验证过从旧版 Chromium 升级至 PhoneBox 可用版本（实测可达 `138.x`）。
- 仅在需要运行官方 PhoneBox 或现代 Web 面板且当前版本低于 83 时执行此步骤；**替换系统包前必须先完整探测与备份原包**：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\06-webview-upgrade-prep.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File .\scripts\06-webview-upgrade-prep.ps1
```

拉取的备份 APK 仅保存在本机 `.gitignore` 忽略的 `backups/` 目录，**绝不提交进仓库**。完整步骤、风险与注意事项详见 [`docs/06-webview-upgrade-prep.md`](docs/06-webview-upgrade-prep.md)。

### 2. 官方 PhoneBox 安装与配对（可选）

- 仅使用官方发布版 [`ersinkoc/phonebox`](https://github.com/ersinkoc/phonebox)（常见包名 `net.oxog.phonebox.deskpanel`，部分构建可能为 `com.ersinkoc.phonebox`）。**严禁反编译、fork 或内置 PhoneBox APK**，并保持系统 HOME 为 `com.xiaomi.micolauncher/.Launcher`、不装 Nabu。
- **推荐配对方式**：优先使用**官方 USB 配对**。
- **无摄像头扫码替代方案**：LX04 无前置扫码摄像头，若需使用 `phonebox://pair` deep link，可用辅助脚本通过 ADB 触发并在音箱 4 寸横屏上确认校验码：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\07-phonebox-pair-hint.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File .\scripts\07-phonebox-pair-hint.ps1 -PairUri "phonebox://pair?<配对参数>"
```

更多与 **老爱桌面** 的协同说明见 [lx04-onebot/docs/phonebox-companion.md](https://github.com/gundamff/lx04-onebot/blob/main/docs/phonebox-companion.md)（另可参考不依赖 WebView 的社区伴随屏项目 [DroidDeck-LX04](https://github.com/EtherealX2/DroidDeck-LX04)）。

### 3. 用户态停用米家以抑制「米家停止运行」弹窗（可选，绝不卸载）

- 部分 LX04 设备在开机时会反复弹出「米家停止运行」（刷入 SP5.5 前也可能已存在）。
- 如不需要在音箱端使用米家 App，推荐使用**用户态停用**（`pm disable-user --user 0 <包名>`）而非 `pm uninstall`，以便随时通过 `pm enable <包名>` 无损恢复：

```powershell
# 演练并探测疑似米家包名（只读）
powershell -ExecutionPolicy Bypass -File .\scripts\08-disable-mijia-user.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File .\scripts\08-disable-mijia-user.ps1

# 确认准确包名后用户态停用（随时可加 -ReEnable 恢复）
powershell -ExecutionPolicy Bypass -File .\scripts\08-disable-mijia-user.ps1 -PackageName <准确包名>
```

> 若计划使用 `lx04-onebot` 的原版小爱模式（`stock_xiaoai`）并保留米家智能家居控制，请勿停用米家。脚本同时禁止停用 `com.xiaomi.micolauncher` 等核心桌面/系统包。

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
│   ├── 04-install-app-and-grant.ps1 # 第 4 步：安装 lx04-onebot APK 与授权（支持 -DryRun）
│   ├── 05-capture-logcat-sp55.ps1   # 第 5 步：SP5.5 实机 logcat 采样至 captures/（支持 -DryRun）
│   ├── 06-webview-upgrade-prep.ps1  # 可选：System WebView 探测与原包备份至 backups/（支持 -DryRun）
│   ├── 07-phonebox-pair-hint.ps1    # 可选：官方 PhoneBox USB / phonebox://pair 配对指引（支持 -DryRun）
│   └── 08-disable-mijia-user.ps1    # 可选：用户态停用米家（非卸载，抑制「米家停止运行」弹窗，支持 -DryRun）
├── docs/
│   ├── 03-flash-sp55-guide.md       # 第 3 步：社区官改 SP5.5 底座刷机核对清单（不内置镜像）
│   ├── 06-webview-upgrade-prep.md   # 可选：System WebView 探测、备份与升级准备指南
│   └── hardware-notes.md            # LX04 ROM 分类风险详解、SP5.5 实机核对清单与 xiaogpt 备用说明
└── tests/
    └── test_flash_guards.py         # 安全红线、-DryRun 与仓库合规单测
```

---

## 许可证状态

- **许可待定（License TBD）**：当前阶段暂不添加根目录 `LICENSE` 文件。
