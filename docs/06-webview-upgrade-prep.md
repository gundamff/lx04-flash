# 可选准备：LX04 系统 WebView 探测、备份与升级（PhoneBox / 现代面板）

> **验证状态**：已在 **LX04 真机、社区官改 SP5.5 上验证** System WebView 探测、备份及升级路径（从早期系统 Chromium `61.x` 升级至 PhoneBox 可接受的更高版本，实测可达 `138.x`），并成功运行官方 PhoneBox（`net.oxog.phonebox.deskpanel`）。
> 本步骤属于 [`lx04-flash`](../README.md) 的**可选准备**（仅在设备当前 WebView 低于 Chromium 83 且需要运行官方 PhoneBox 时考虑；替换前必须先备份系统分区/原包），**不要写进 App，也绝不把拉取的 APK 提交进仓库**。
> 官方 PhoneBox 要求 **Chromium 83+**（完整缩放建议 **105+**）；官方 APK 往往不能直接覆盖系统包。

## 与本仓库其他步骤的关系

1. 必须先通过 `01-check-device.ps1` / 底标核对确认机身是 **LX04**（**禁止**用于 `X08E` 或其他非 LX04 机型）。
2. 建议已刷社区官改 **SP5.5**，并在与设备直连 USB / 同局域网的主机上确认 ADB 连接正常。
3. **改系统分区前必须备份**原 WebView / 相关 APK（见下方备份点）。
4. 升级完成后，再用户态安装官方 PhoneBox 客户端（[`ersinkoc/phonebox`](https://github.com/ersinkoc/phonebox) / 常见包名 `net.oxog.phonebox.deskpanel`，不反编译/不 fork/不内置）；优先官方 USB 配对，必要时用 ADB 打开 `phonebox://pair` deep link 并在音箱确认校验码（见 [`../scripts/07-phonebox-pair-hint.ps1`](../scripts/07-phonebox-pair-hint.ps1)）。
5. 升级完成前，`lx04-onebot` Kiosk + 老 WebView CSS 降级界面可继续作为兜底使用。

## 常见现状与升级原则

- **升级前常见版本**：LX04 原厂/官改默认常带旧版 `com.android.webview`（如 Chromium `61.x`），低于官方 PhoneBox 要求的 Chromium 83+，会导致 PhoneBox 客户端无法正常启动或渲染。
- **目标版本**：至少达到 PhoneBox 要求的 **Chromium 83+**（完整缩放建议 **105+**；社区与真机验证路径可达 **138.x**）。
- **可选原则**：若你的 LX04 当前 WebView 低于 Chromium 83 且计划使用官方 PhoneBox，先用 [`../scripts/06-webview-upgrade-prep.ps1`](../scripts/06-webview-upgrade-prep.ps1) 探测与备份（拉取的 APK 只留在本机 `.gitignore` 忽略的 `backups/` 目录）；若仅运行 `lx04-onebot` 降级 UI，可不执行本升级。

## 社区经验与注意事项

社区在 LX04 / 同类 Android 8.1 设备上升级系统 WebView 的常见要点：

1. 原系统 WebView 61 时 PhoneBox 客户端通常无法正常渲染。
2. 需要把系统 WebView 升到更高版本（官方下限为 **83+**；若使用社区已验证可行的 **138.x** 适配包，可按该目标准备）。
3. 公开通用 APK 往往不能直接覆盖系统包：实践中通常涉及 **保持系统包名 `com.android.webview`（或设备要求的系统名）**、**匹配 ROM 签名（test-keys 社区 ROM 常为 testkey 重签）** 以及 **补齐旧系统缺失类**。
4. 公开资料中较为接近的参考是「小爱老师」社区文档（[docs.midrai.cn](https://docs.midrai.cn/)），但设备不同，**不要直接照抄当保证成功的标准**；务必以本机 `-DryRun` + 完整备份 + 实机核对为准。
5. PhoneBox 配对：优先官方 USB 配对；因 LX04 无摄像头不能扫码，如需用 deep link 可通过 `adb shell am start -a android.intent.action.VIEW -d "phonebox://pair?..."` 触发，并在音箱 4 寸横屏上确认校验码。

## 备份点（执行替换前必做）

在可写工作目录（例如本机忽略目录 `backups/webview-<serial>-<timestamp>/`）至少保留：

| 备份项 | 建议命令意图（由脚本 DryRun 打印） |
| :--- | :--- |
| 当前 WebView 包名与版本 | `dumpsys package com.android.webview` / `pm path` |
| 当前 WebView APK 文件 | `adb pull` 从 `pm path` 得到的路径 |
| （若存在）WebView Google / 备用实现 | 一并 `pm path` + pull |
| 分区 / 刷机前总备份 | 复用 `02-backup-device.ps1` 产出 |
| 校验和 | SHA256 of pulled APKs |

**没有上述备份，禁止继续替换。**

## 建议验证顺序（本脚本不自动改写系统分区）

1. `.\scripts\06-webview-upgrade-prep.ps1 -DryRun`：只打印探测与备份命令。
2. 无 `-DryRun` 运行：仅执行**探测 + 备份**（默认行为），写入本机 `backups/` 目录。
3. 人工确认备份文件与 `MANIFEST.txt` 中的 SHA256 完整后，再在确认底标为 `LX04` 的设备上按社区适配方案人工执行替换。
4. 替换后通过 `dumpsys package com.android.webview` 确认版本 ≥ 83（理想 ≥ 105，实测验证路径为 138.x）。
5. 用户态安装官方 PhoneBox release APK 验证能否正常启动；并确认系统 HOME 仍为 `com.xiaomi.micolauncher/.Launcher`、未装 Nabu。
6. 配对 PC 端 PhoneBox Agent：优先官方 USB 配对，必要时用 ADB `phonebox://pair` deep link（见 [`../scripts/07-phonebox-pair-hint.ps1`](../scripts/07-phonebox-pair-hint.ps1)）。

## 风险

- 改系统 WebView 可能导致开机循环、WebView 提供方丢失或其它系统 Web UI 崩溃。
- testkey 重签仅适用于 test-keys 签名的社区 ROM；正式签名设备会失败。
- 补类 / 改包名步骤因 ROM 构建而异，**在本机核对前不能视为保证成功**。
- 在小内存设备上运行新版 Chromium WebView 与语音唤醒同时常驻时，需注意观察内存占用与稳定性。

## 与老爱桌面（`lx04-onebot`）的关系

- **升级后推荐路线**：安装官方 PhoneBox 作为日常待机桌面，在 PhoneBox 中注册 `lx04-onebot` 的自定义 HTML 表情球页（`laoai-orb`），保持系统 HOME 为原厂 `MicoLauncher`。
- **升级前降级路线**：若暂不升级 WebView，仍可使用 `lx04-onebot` 提供的老 WebView CSS 降级界面与 Kiosk 壳。
