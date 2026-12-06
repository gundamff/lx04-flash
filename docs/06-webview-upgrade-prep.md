# 可选准备：LX04 系统 WebView 升级（PhoneBox / 现代面板）

> **状态（2026-12-05 已更新）**：试验机 LX04（`21065/A9NJ92919`，家里 X1 操作）已由原系统 WebView **`61.0.3163.98`** 成功升级至可用的 **`138.0.7204.63`**，并已安装官方 PhoneBox（`net.oxog.phonebox.deskpanel`）；详见 [`07-field-notes-sp55-20261205.md`](07-field-notes-sp55-20261205.md)。
> 对**其他 LX04 机器**而言，本步骤仍属于 [`lx04-flash`](../README.md) 的**可选准备**（仅在低于 Chromium 83 时考虑，替换前必须先备份系统分区/原包），**不要写进 App，也绝不把拉取的 APK 提交进仓库**。
> 官方 PhoneBox 要求 **Chromium 83+**（完整缩放建议 **105+**）；官方 APK 往往不能直接覆盖系统包。

## 与本仓库其他步骤的关系

1. 必须先通过 `01-check-device.ps1` / 底标核对确认机身是 **LX04**（**禁止**用于 X08E）。
2. 建议已刷社区官改 **SP5.5**，并已能 ADB。
3. **改系统分区前必须备份**原 WebView / 相关 APK（见下方备份点）。
4. 升级完成后，再安装官方 PhoneBox 客户端（[`ersinkoc/phonebox`](https://github.com/ersinkoc/phonebox) / `net.oxog.phonebox.deskpanel`，不反编译/不 fork/不内置）；优先官方 USB 配对，必要时用 ADB 打开 `phonebox://pair` deep link 并在音箱确认校验码（见 [`../scripts/07-phonebox-pair-hint.ps1`](../scripts/07-phonebox-pair-hint.ps1)）。
5. 升级完成前，`lx04-onebot` Kiosk + WebView 61 CSS 降级界面应继续可用。

## 实机现状（2026-12-05 试验机实测结果）

- **升级前**：LX04 `21065/A9NJ92919` 测得 `com.android.webview` 为 Chromium **`61.0.3163.98`**（低于 83）。
- **升级后**：经家里 X1 先备份原包再替换后，已升级至可用的 **`138.0.7204.63`**，并已成功安装官方 PhoneBox（`net.oxog.phonebox.deskpanel`）。
- **后续原则**：若其他 LX04 低于 Chromium 83 且需跑官方 PhoneBox，可将本步作为可选升级（先用 [`../scripts/06-webview-upgrade-prep.ps1`](../scripts/06-webview-upgrade-prep.ps1) 探测与备份，拉取的 APK 只留在本机忽略目录 `backups/`）；若只跑 `lx04-onebot` 降级 UI，可不升级。完整现场记录见 [`07-field-notes-sp55-20261205.md`](07-field-notes-sp55-20261205.md)。

## 社区经验与注意事项（适用于其他 LX04 实机核对）

张鹏 2026-12-04 对齐、社区曾成功的大致路径：

1. 原系统 WebView 61 时 PhoneBox 客户端启动不了。
2. 需要把系统 WebView 升到更高版本（社区成功案例目标为 **138**；官方下限是 **83+**，不必教条地非 138 不可，但若手头可信包是 138，可按该目标准备）。
3. 官方包往往不能直接装进系统：实践中涉及 **改包名保持 `com.android.webview`（或设备要求的系统名）**、**用 testkey 重签**、**补一个系统缺的类**。
4. 公开材料里最接近的参考是「小爱老师」文档（[docs.midrai.cn](https://docs.midrai.cn/)），但设备不同，**不要直接照抄当保证成功的标准**；以本机 DryRun + 备份 + 实机核对为准。
5. PhoneBox 配对：优先官方 USB 配对；因音箱无摄像头不能扫码，如需用 deep link 可通过 `adb shell am start -a android.intent.action.VIEW -d "phonebox://pair?..."` 触发，并在音箱上确认校验码。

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
6. 配对 PC Agent：优先官方 USB 配对，必要时用 ADB `phonebox://pair` deep link（见 [`../scripts/07-phonebox-pair-hint.ps1`](../scripts/07-phonebox-pair-hint.ps1)）。

## 风险

- 改系统 WebView 可能导致开机循环、WebView 提供方丢失、其它系统 Web UI 崩溃。
- testkey 重签仅适用于 test-keys 的社区 ROM；正式签名设备会失败。
- 补类 / 改包名步骤因 ROM 而异，**本机未核对前不能写成“保证成功”**。
- 512MB RAM 上跑 Chromium 138 + 语音唤醒的内存压力未知，需实机观察。

## 与产品方案的关系

- **短期**：`lx04-onebot` Path A（WebView 61 安全 UI + 薄壳 + reopen 看门狗）继续作为可立即验证路径。
- **可选增强**：本升级成功并核实后，可并行安装官方 PhoneBox 作伴随屏参考，或再评估把更多 PhoneBox 面板能力接到本终端（仍保持产品名 LX04-OneBot，不整仓合并）。