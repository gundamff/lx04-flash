# LX04 刷机路线、固件风险与 SP5.5 实机核对清单

> [!CAUTION]
> **硬件安全红线（任何时候不可违反）**
> 1. **第一步：先跑 `-DryRun` 演练，再翻看机身底部铭牌确认型号严格为 `LX04`**。
> 2. **绝对禁止**用任何 LX04 固件、分区镜像或刷机流程去刷 **`X08E`**（或任何非 `LX04` 设备）。
> 3. **本仓库不内置任何固件镜像或 APK**，脚本检测到非 `LX04` 或 `X08E` 必须立即退出。
> 4. **实机验证范围**：已在 **LX04 真机、社区官改 SP5.5 上验证** SP5.5 刷机、System WebView 探测/备份与升级（`61.x` -> `83+` / `138.x`）、官方 PhoneBox（`net.oxog.phonebox.deskpanel`）安装配对以及米家用户态停用；**不同批次 LX04 的换屏兼容性、Kiosk 全链路保活与各设备上的 `logcat` 字段仍需按本清单实机核对**。
> 5. **桌面边界**：保持 HOME 为 `com.xiaomi.micolauncher/.Launcher`，不更换桌面、不装 Nabu。

---

## 1. 实机操作顺序

1. **先做电脑演练**（加 `-DryRun`，不接任何设备）；
2. **核对底标确为 `LX04` 并记录当前固件版本**（运行 [`../scripts/01-check-device.ps1`](../scripts/01-check-device.ps1)，绝不误触 `X08E`）；
3. **做好刷前完整备份**（运行 [`../scripts/02-backup-device.ps1`](../scripts/02-backup-device.ps1) 保存系统快照并按社区流程备份关键分区；备份文件只放本机忽略目录 `dumps/` / `backups/`，绝不提交到仓库）；
4. **刷入社区官改 SP5.5**（按 [`03-flash-sp55-guide.md`](03-flash-sp55-guide.md) 核对 ROM 与步骤；不等于安装闭源 Nabu）；
5. **可选准备（推荐用于 PhoneBox 待机）**：
   - 使用 [`../scripts/06-webview-upgrade-prep.ps1`](../scripts/06-webview-upgrade-prep.ps1) 探测并备份系统 WebView，低于 Chromium 83 时按 [`06-webview-upgrade-prep.md`](06-webview-upgrade-prep.md) 升级；
   - 用户态安装官方 PhoneBox（`net.oxog.phonebox.deskpanel`），优先官方 USB 配对，无摄像头扫码时可用 [`../scripts/07-phonebox-pair-hint.ps1`](../scripts/07-phonebox-pair-hint.ps1) 触发 `phonebox://pair`；
   - 若开机出现「米家停止运行」弹窗且无需音箱端米家，用 [`../scripts/08-disable-mijia-user.ps1`](../scripts/08-disable-mijia-user.ps1) 执行用户态停用（非卸载）；
6. **安装音箱主体 APK、授权并接入宿主机**：从 [`lx04-onebot`](https://github.com/gundamff/lx04-onebot) 的 `device/android-webview-kiosk/` 构建 APK，用 [`../scripts/04-install-app-and-grant.ps1`](../scripts/04-install-app-and-grant.ps1) 安装授权；宿主机服务运行在局域网 `:8875`（避开 PhoneBox `:8765`）；
7. **实机核对 SP5.5 `logcat` 旁路路径**：运行 [`../scripts/05-capture-logcat-sp55.ps1`](../scripts/05-capture-logcat-sp55.ps1) 并按第 3 节逐项核对，不凭空编造正则。

---

## 2. 固件出处与三类 ROM 说明

固件出处（版本更全、目前最集中的 LX04 资源帖，首选）：

- 恩山无线论坛：[小米小爱触屏音箱 LX04 第三方 APP 安装刷机资源](https://www.right.com.cn/forum/thread-8291836-1-4.html#1)
- 帖内 123 盘：[https://www.123pan.com/s/ZNN8Vv-MUwc3](https://www.123pan.com/s/ZNN8Vv-MUwc3)
- 帖内备用通道：作者写的官网/客户端 [https://jinenge.us.kg](https://jinenge.us.kg)

该分享含多个官改包（如 SP6.0、V09 等）。先前引用的资料站 [https://xiaoai.qgmzmy.me/lx04/rom](https://xiaoai.qgmzmy.me/lx04/rom) 仍可对照，但文件日期大约停在 **`2024-03-22`**，部分文件名里的「最新」只是当年上传标签，收录也不如上述帖完整。

**当前推荐设备底座仍是社区官改 SP5.5**；出处更全不代表改刷 SP6。

### 2.1 官改（推荐首选 SP5.5）

| 版本 | 特征与入口 | 使用建议与注意点 |
| :--- | :--- | :--- |
| **SP2** | 早期包（基于 `2.31.16` 等） | 过旧，不推荐 |
| **SP4** | `2.99.99` | 早期迭代版本，不如 SP5.5 成熟 |
| **SP5** | `2.34.5` | 历史版本 |
| **SP5.5（当前主流首选）** | 刷完多显示为 **「2.99.99 开发版」**，从 **「英语绘本」** 进入安卓桌面 | **本项目推荐设备底座**；社区主流教程多按 SP5.5 编写。注意：**刷 SP5.5 不等于安装或复用闭源 Nabu APK**。 |
| **SP6** | 目录里有 `Image sp6.zip`，入口改成 **「更多桌面」** | **不要当首选**：社区验证少，存在锁屏相册、米家控制及个别重启反馈。 |
| **`mi_AS04-rom-user-2.6.8.rar`** | 虽然放在官改文件夹内，但**其实是官方包** | **千万不要当官改刷**！另见下方 2.6.8 换屏花屏/变砖风险。 |

### 2.2 正式版（仅作救命包，不作日常系统）

- 目录里目前主要是 **`Lx04-2.30.4`**；社区教程里「恢复官方」常用 **`2.6.8`**。
- **高风险警示**：
  1. **2020 年后部分 LX04 换过屏幕批次**，直接刷 `2.6.8` 会导致**花屏**；
  2. **2021 年后生产的机器刷旧官方包有变砖报告**；
  3. 从 **SP5.5** 或版本号高于 `2.99` 的固件刷回官方版本时，也可能先出现花屏，需完成配网后走官方在线更新恢复。

### 2.3 工程 ROM（不要用）

- 更接近工程机 / AOSP 形态。
- 站点明确写明**部分机型花屏且暂无解决方法**，并且通常**保不住原厂「小爱同学」唤醒**。
- **结论：不要刷工程 ROM**。

---

## 3. 刷完 SP5.5 后的通用核对清单

> [!WARNING]
> **必须按本机实测核对**：[`Goldloli/xiaoai-deepseek-lx04`](https://github.com/Goldloli/xiaoai-deepseek-lx04) 早期仅在原厂 `2.42.118` 上验证过。刷到 **SP5.5（2.99.99 开发版）** 后，日志 Tag、输出格式、权限路径与原厂播报抑制机制都可能有变化，请用本仓库脚本抓取样本脱敏核对后再填写入本地配置。

请在与音箱同局域网、USB/ADB 连接稳定的主机上逐项核对（日志样本脱敏保存在被 `.gitignore` 忽略的 `captures/`，严禁提交账号、Token、Cookie、SN）：

- [ ] **确认底标为 `LX04`** 并记录本机原始固件版本与刷前备份位置；
- [ ] **确认 SP5.5 入口与系统状态**：刷完显示「2.99.99 开发版」，能从「英语绘本」进入安卓桌面，保持 HOME 为 `com.xiaomi.micolauncher/.Launcher`；ADB / 调试与 `READ_LOGS` 权限状态明确（如开机出现「米家停止运行」弹窗，可参考 [`../scripts/08-disable-mijia-user.ps1`](../scripts/08-disable-mijia-user.ps1) 用户态停用而非卸载）；
- [ ] **核对多设备唤醒与仲裁日志**：区分「附近其他小爱获选（仅本机听到唤醒，应忽略）」与「本机 LX04 获选并完成语音识别」；
- [ ] **核对 SP5.5 下的原厂 ASR 最终识别文本日志路径**（如 `MICO.cap` / `MICO.speech`），确认准确后再填入 `lx04-onebot` 本机未提交的 `config/config.local.toml` 并用离线回放验证；
- [ ] **核对 4 寸横屏（`800×480`）显示**：验证 PhoneBox 待机 + 自定义 HTML 表情球页面（`laoai-orb`），或在未升级 WebView 时验证 Kiosk 降级页（`http://<宿主机局域网IP>:8875/orb`）；
- [ ] **核对设备层与管道边界**：确认原版小爱（`stock`）下米家/闹钟正常可用，以及当前主交付链路 **原生唤醒 + 轮次对话（Path B + OneBot + TTS）** 的静音门控与播报通道正常（AstrBot 伴随插件见 [`lx04-astrbot-plugin`](https://github.com/gundamff/lx04-astrbot-plugin)）。

---

## 4. 备用验通路（若主路径尚未就绪）

若 SP5.5 上 logcat 旁路核对耗时超出预期，可临时用 [`yihong0618/xiaogpt`](https://github.com/yihong0618/xiaogpt)（不用 root、走小米云接口；LX04 实机通常需要加 `--use_command` 参数）先跑一次端到端发声验通测试。`xiaogpt` 依赖小米云账号轮询，**仅作临时备用验通路，不是主架构**。
