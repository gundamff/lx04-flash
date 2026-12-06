#Requires -Version 5.1
<#
.SYNOPSIS
    Optional helper: Official PhoneBox pairing guidance and ADB deep-link launcher
    for a verified LX04 (SP5.5 + WebView 83+/138) speaker.

.NOTES
    STATUS: Field-noted on trial LX04 (21065/A9NJ92919) on 2026-12-05; helper script DryRun-tested.
    - Official PhoneBox only (ersinkoc/phonebox, package net.oxog.phonebox.deskpanel).
    - Do NOT decompile, fork, or vendor PhoneBox, and NEVER commit APKs into lx04-flash.
    - Prefer official USB pairing; use phonebox://pair via ADB when needed and confirm code on speaker.
    - Keep HOME launcher as com.xiaomi.micolauncher/.Launcher; do NOT install Nabu.
    - Requires Step 1 bottom-label confirmation ("LX04") and refuses X08E / non-LX04.
#>

param(
    [string]$Serial = "",
    [string]$PairUri = "",
    [string]$PhoneBoxPackage = "net.oxog.phonebox.deskpanel",
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "_guard_lx04.ps1")

function Test-PhoneBoxPairUri {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Uri
    )

    $trimmed = $Uri.Trim()
    if ([string]::IsNullOrWhiteSpace($trimmed)) {
        return [PSCustomObject]@{ Valid = $false; Reason = "PairUri 为空。" }
    }
    if ($trimmed -match "\s") {
        return [PSCustomObject]@{ Valid = $false; Reason = "PairUri 包含空白字符，拒绝传入 ADB。" }
    }
    if ($trimmed -notmatch "^(?i)phonebox://pair(\?|/|$)") {
        return [PSCustomObject]@{ Valid = $false; Reason = "仅允许 phonebox://pair 协议链接（收到：$trimmed）。" }
    }
    return [PSCustomObject]@{ Valid = $true; Reason = "PhoneBox 配对链接格式有效。" }
}

Show-Lx04UnverifiedBanner -StepTitle "可选：官方 PhoneBox 配对指引（优先 USB 配对 / 备用 phonebox://pair）"
Confirm-Lx04BottomLabel -DryRun:$DryRun

if (-not [string]::IsNullOrWhiteSpace($PairUri)) {
    $uriCheck = Test-PhoneBoxPairUri -Uri $PairUri
    if (-not $uriCheck.Valid) {
        Write-Error "[参数校验失败] $($uriCheck.Reason)"
        exit 50
    }
}

$sampleUri = if ([string]::IsNullOrWhiteSpace($PairUri)) {
    "phonebox://pair?<从PC端PhoneBox获取的配对参数>"
} else {
    $PairUri.Trim()
}

if ($DryRun) {
    Write-Host ""
    Write-Host "[DryRun] 官方 PhoneBox（ersinkoc/phonebox / $PhoneBoxPackage）配对建议：" -ForegroundColor Cyan
    Write-Host "  1. 前置要求：已刷 SP5.5 且系统 WebView >= Chromium 83（试验机 2026-12-05 已由 61.0.3163.98 升至 138.0.7204.63）。"
    Write-Host "  2. 推荐优先使用官方 USB 配对流程（家里局域网 PC 如 home X1 操作；注意 USB/ADB 偶发断连）。"
    Write-Host "  3. 若需跳过扫码（LX04 无摄像头），可用 ADB 拉起配对 deep link 并在音箱屏幕确认校验码："
    Write-Host ("     - adb shell pm path {0}" -f $PhoneBoxPackage)
    Write-Host ("     - adb shell am start -a android.intent.action.VIEW -d `"{0}`"" -f $sampleUri)
    Write-Host ""
    Write-Host "[安全边界] 仅使用官方 PhoneBox 发布包，不反编译/不 fork/不内置 APK；保持 HOME 为 com.xiaomi.micolauncher/.Launcher，不装 Nabu。" -ForegroundColor Yellow
    exit 0
}

$dev = Assert-AdbLx04Device -Serial $Serial

$pkgRes = Invoke-AdbCommand -Serial $dev.Serial -Arguments @("shell", "pm", "path", $PhoneBoxPackage)
if ($pkgRes.ExitCode -ne 0 -or [string]::IsNullOrWhiteSpace($pkgRes.Output)) {
    Write-Host "[提示] 当前 LX04 上未检测到已安装的官方 PhoneBox（$PhoneBoxPackage）。" -ForegroundColor Yellow
    Write-Host "       请先自行获取官方 release APK 并用 adb install 安装（本仓库不内置 APK）。" -ForegroundColor Yellow
}
else {
    Write-Host ("[检测到] {0} -> {1}" -f $PhoneBoxPackage, $pkgRes.Output) -ForegroundColor Green
}

if ([string]::IsNullOrWhiteSpace($PairUri)) {
    Write-Host ""
    Write-Host "[配对指引] 优先使用官方 USB 配对；如需通过 ADB 触发配对链接，请带上 -PairUri 重新运行：" -ForegroundColor Cyan
    Write-Host '  powershell -ExecutionPolicy Bypass -File .\scripts\07-phonebox-pair-hint.ps1 -PairUri "phonebox://pair?..."'
    Write-Host "执行后请在 LX04 屏幕上确认配对校验码。" -ForegroundColor Yellow
    exit 0
}

Write-Host ("[执行] 正在通过 ADB 拉起 PhoneBox 配对链接（serial={0}）..." -f $dev.Serial) -ForegroundColor Cyan
$startRes = Invoke-AdbCommand -Serial $dev.Serial -Arguments @("shell", "am", "start", "-a", "android.intent.action.VIEW", "-d", $PairUri.Trim())
Write-Host $startRes.Output
if ($startRes.ExitCode -ne 0) {
    Write-Error "[拉起失败] am start 返回退出码 $($startRes.ExitCode)。"
    exit 51
}
Write-Host "[下一步] 请在 LX04 4 寸横屏上核对并确认配对校验码。" -ForegroundColor Green
