# 可选准备：LX04 系统 WebView 升级（PhoneBox / 现代面板）

> **状态**：准备文档与 DryRun 脚本。**尚未在本台 LX04（序列号以实机为准）上执行分区替换。**
> 本步骤属于 [`lx04-flash`](../README.md) 的**可选准备**，**不要写进 App**。
> 官方 PhoneBox 要求 **Chromium 83+**（完整缩放建议 **105+**）。社区有人在原系统 WebView **61** 上升到 **138** 后 PhoneBox 才能启动；官方 APK 往往不能直接覆盖系统包。

## 与本仓库其他步骤的关系

1. 必须先通过 `01-check-device.ps1` / 底标核对确认机身是 **LX04**（**禁止**用于 X08E）。
2. 建议已刷社区官改 **SP5.5**，并已能 ADB。
3. **改系统分区前必须备份**原 WebView / 相关 APK（见下方备份点）。
4. 升级完成后，再考虑安装官方 PhoneBox 客户端与 Agent；配对无摄像头时用 ADB / `phonebox://pair` deep link，在音箱上确认校验码。
5. 升级完成前，`lx04-onebot` Kiosk + WebView 61 CSS 降级界面应继续可用。

## 实机现状（本台已测）

- 2026-12-05：LX04 `21065/A9NJ92919` 测得 System WebView **`61.0.3163.98`**（低于 83）。
- 因此若要跑官方 PhoneBox 客户端，需要本可选升级；若只跑 `lx04-onebot` 降级 UI，可不升级。

## 社区成功经验（口径，非本机已完成事实）

张鹏 2026-12-04 对齐、社区曾成功的大致路径：

1. 原系统 WebView 61 时 PhoneBox 客户端启动不了。
2. 需要把系统 WebView 升到更高版本（社区成功案例目标为 **138**；官方下限是 **83+**，不必教条地非 138 不可，但若手头可信包是 138，可按该目标准备）。
3. 官方包往往不能直接装进系统：实践中涉及 **改包名保持 `com.android.webview`（或设备要求的系统名）**、**用 testkey 重签**、**补一个系统缺的类**。
4. 公开材料里最接近的参考是「小爱老师」文档（[docs.midrai.cn](https://docs.midrai.cn/)），但设备不同，**不要直接照抄当保证成功的标准**；以本机 DryRun + 备份 + 实机核对为准。
5. PhoneBox 配对：音箱无摄像头，不能扫码；可用 Agent Wi-Fi 配对，或 `adb shell am start -a android.intent.action.VIEW -d "phonebox://pair?..."`，在音箱上确认校验码（deep link 见于社区讨论，官方 SETUP 未必写明）。

## 备份点（执行替换前必做）

在可写工作目录（例如 `backups/webview-<serial>-<timestamp>/`）至少保留：

| 备份项 | 建议命令意图（由脚本 DryRun 打印） |
| :--- | :--- |
| 当前 WebView 包名与版本 | `dumpsys package com.android.webview` / `pm path` |
| 当前 WebView APK 文件 | `adb pull` 从 `pm path` 得到的路径 |
| （若存在）WebView Google / 备用实现 | 一并 `pm path` + pull |
| 分区 / 刷机前总备份 | 复用 `02-backup-device.ps1` 产出 |
| 校验和 | SHA256 of pulled APKs |

**没有上述备份，禁止继续替换。**

## 建议验证顺序（由家里 X1 实机执行，本文件不自动改分区）

1. `06-webview-upgrade-prep.ps1 -DryRun`：只打印探测与备份命令。
2. 无 DryRun：仅执行**探测 + 备份**（默认），写入备份目录。
3. 人工确认备份完整后，再单独启用显式开关（例如 `-ApplyCommunityReplace`，默认关闭）才允许尝试社区替换流程；首次在本机核对前应保持关闭。
4. 替换后：`dumpsys` / 设置里确认版本 ≥83（理想 ≥105；社区包可能是 138）。
5. 安装 PhoneBox 官方 release APK（用户态）验证能否启动；再测 Kiosk `lx04-onebot` 是否仍正常。
6. 配对 PC Agent；无摄像头时用 ADB deep link。

## 风险

- 改系统 WebView 可能导致开机循环、WebView 提供方丢失、其它系统 Web UI 崩溃。
- testkey 重签仅适用于 test-keys 的社区 ROM；正式签名设备会失败。
- 补类 / 改包名步骤因 ROM 而异，**本机未核对前不能写成“保证成功”**。
- 512MB RAM 上跑 Chromium 138 + 语音唤醒的内存压力未知，需实机观察。

## 与产品方案的关系

- **短期**：`lx04-onebot` Path A（WebView 61 安全 UI + 薄壳 + reopen 看门狗）继续作为可立即验证路径。
- **可选增强**：本升级成功并核实后，可并行安装官方 PhoneBox 作伴随屏参考，或再评估把更多 PhoneBox 面板能力接到本终端（仍保持产品名 LX04-OneBot，不整仓合并）。