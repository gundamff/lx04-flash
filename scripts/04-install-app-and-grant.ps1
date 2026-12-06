#Requires -Version 5.1
<#
.SYNOPSIS
    Step 4: Install the LX04 speaker kiosk/main app APK (built from lx04-onebot)
    onto a verified LX04 (SP5.5) device and grant required runtime/system permissions
    (e.g. READ_LOGS, overlay, battery whitelist).

.NOTES
    STATUS: NOT VERIFIED ON REAL HARDWARE.
    - Thin WebView/kiosk scaffold lives in the sibling repository:
        https://github.com/gundamff/lx04-onebot (device/android-webview-kiosk/)
    - Suggested local artifact after running assembleDebug in lx04-onebot:
        ..\lx04-onebot\device\android-webview-kiosk\app\build\outputs\apk\debug\app-debug.apk
    - Requires Step 1 bottom-label confirmation ("LX04") and ADB LX04 identity verification.
    - Explicitly refuses X08E and any non-LX04 device.
    - After install, configure the host service on LAN port :8875 (avoiding PhoneBox :8765):
        http://<PC-LAN-IP>:8875/orb (or register PhoneBox page via /phonebox/settings)
#>

param(
    [string]$Serial = "",
    [string]$ApkPath = "",
    [string]$PackageName = "io.github.gundamff.lx04onebot",
    [switch]$SkipInstall,
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "_guard_lx04.ps1")

Show-Lx04UnverifiedBanner -StepTitle "第 4 步：安装音箱主体应用 APK 与授权（LX04 + SP5.5）"
Confirm-Lx04BottomLabel -DryRun:$DryRun

$grantCommands = @(
    @{
        Desc = "授予 READ_LOGS（供 Goldloli 思路 logcat 旁路读取唤醒与 ASR 日志；SP5.5 实机待核对）"
        Args = @("shell", "pm", "grant", $PackageName, "android.permission.READ_LOGS")
    },
    @{
        Desc = "允许悬浮窗显示（供 4 寸屏表情球常驻界面；SP5.5 实机待核对）"
        Args = @("shell", "appops", "set", $PackageName, "SYSTEM_ALERT_WINDOW", "allow")
    },
    @{
        Desc = "加入 Doze 电池优化白名单（提升音箱端后台保活；SP5.5 实机待核对）"
        Args = @("shell", "dumpsys", "deviceidle", "whitelist", "+$PackageName")
    }
)

if ($DryRun) {
    Write-Host ""
    Write-Host "[DryRun] 实机运行时预计执行的安装与授权命令（尚未在 LX04 SP5.5 实机验证）：" -ForegroundColor Cyan
    if (-not $SkipInstall) {
        $shownApk = if ([string]::IsNullOrWhiteSpace($ApkPath)) {
            "..\lx04-onebot\device\android-webview-kiosk\app\build\outputs\apk\debug\app-debug.apk"
        } else {
            $ApkPath
        }
        Write-Host "  - adb install -r `"$shownApk`""
    }
    foreach ($cmd in $grantCommands) {
        Write-Host ("  - adb {0}" -f ($cmd.Args -join " "))
        Write-Host ("    说明：{0}" -f $cmd.Desc) -ForegroundColor DarkGray
    }
    Write-Host ""
    Write-Host "[安装后配置] 在宿主机启动 lx04-onebot Web 服务（--serve --host 0.0.0.0 --port 8875，避开 PhoneBox :8765），" -ForegroundColor Cyan
    Write-Host "             主路线通过电脑端 /phonebox/settings 注册表情球页；过渡 Kiosk 壳可指向 http://<电脑局域网IP>:8875/orb。" -ForegroundColor Cyan
    Write-Host "[说明] Kiosk 工程位于独立仓库 https://github.com/gundamff/lx04-onebot 的 device/android-webview-kiosk/，需本机 Android SDK 自行 assembleDebug；仓库不提交 APK。" -ForegroundColor Yellow
    Write-Host "[说明] AstrBot 插件已拆分至独立仓库 https://github.com/gundamff/lx04-astrbot-plugin，不混入本安装脚本。" -ForegroundColor Yellow
    exit 0
}

$dev = Assert-AdbLx04Device -Serial $Serial

if (-not $SkipInstall) {
    if ([string]::IsNullOrWhiteSpace($ApkPath)) {
        Write-Error "[缺少参数] 请通过 -ApkPath 指定本地构建的音箱主体应用 APK 路径（或传 -SkipInstall 仅执行授权）。本仓库不内置任何 APK。"
        exit 40
    }
    if (-not (Test-Path -LiteralPath $ApkPath -PathType Leaf)) {
        Write-Error "[文件不存在] 找不到指定的 APK：$ApkPath"
        exit 41
    }

    Write-Host "[执行] 正在安装音箱主体应用：$ApkPath ..." -ForegroundColor Cyan
    $installRes = Invoke-AdbCommand -Serial $dev.Serial -Arguments @("install", "-r", $ApkPath)
    Write-Host $installRes.Output
    if ($installRes.ExitCode -ne 0) {
        Write-Error "[安装失败] adb install 返回退出码 $($installRes.ExitCode)。"
        exit 42
    }
    Write-Host "[完成] APK 安装命令执行完毕。" -ForegroundColor Green
}

Write-Host ""
Write-Host "[执行] 正在尝试授予主体应用所需权限（包名：$PackageName）..." -ForegroundColor Cyan
foreach ($cmd in $grantCommands) {
    Write-Host ("  -> {0}" -f $cmd.Desc)
    $res = Invoke-AdbCommand -Serial $dev.Serial -Arguments $cmd.Args
    if ($res.ExitCode -eq 0) {
        Write-Host ("     [OK] {0}" -f $(if ($res.Output) { $res.Output } else { "已执行" })) -ForegroundColor Green
    }
    else {
        Write-Host ("     [待实机核对] 退出码={0}，输出：{1}" -f $res.ExitCode, $res.Output) -ForegroundColor Yellow
    }
}

Write-Host ""
Write-Host "[下一步 1] 在宿主机运行 lx04-onebot --serve --host 0.0.0.0 --port 8875（避开 PhoneBox :8765），通过 /phonebox/settings 同步表情球页或将 Kiosk 指向 http://<电脑局域网IP>:8875/orb。" -ForegroundColor Cyan
Write-Host "[下一步 2] 务必运行 .\scripts\05-capture-logcat-sp55.ps1 抓取 SP5.5 真实 logcat，核对 Goldloli 唤醒与 ASR 路径！" -ForegroundColor Yellow
