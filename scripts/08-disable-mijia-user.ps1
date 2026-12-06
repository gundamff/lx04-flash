#Requires -Version 5.1
<#
.SYNOPSIS
    Optional helper: User-level disable (NOT uninstall) Mi Home / 米家 on a verified LX04
    to suppress the pre-existing "米家停止运行" boot popup, with easy pm enable rollback.

.NOTES
    STATUS: Field-noted on trial LX04 (21065/A9NJ92919) on 2026-12-05; helper script DryRun-tested.
    - Boot popup "米家停止运行" already existed BEFORE flashing SP5.5.
    - Uses user-level disable (`pm disable-user --user 0`), NEVER `pm uninstall`.
    - Explicitly refuses to disable HOME launcher (`com.xiaomi.micolauncher`) or core system packages.
    - Requires Step 1 bottom-label confirmation ("LX04") and refuses X08E / non-LX04.
    - Note: Trial unit 21065/A9NJ92919 may wipe without re-asking owner, but scripts for other
      devices MUST still enforce LX04 confirmation and X08E refusal.
#>

param(
    [string]$Serial = "",
    [string]$PackageName = "",
    [switch]$ReEnable,
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "_guard_lx04.ps1")

function Test-SafeUserDisablePackage {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Pkg
    )

    $trimmed = $Pkg.Trim()
    if ([string]::IsNullOrWhiteSpace($trimmed)) {
        return [PSCustomObject]@{ Allowed = $false; Reason = "包名为空。" }
    }
    if ($trimmed -notmatch "^[a-zA-Z0-9._]+$") {
        return [PSCustomObject]@{ Allowed = $false; Reason = "包名格式非法：$trimmed" }
    }

    $protected = @(
        "com.xiaomi.micolauncher",
        "android",
        "com.android.systemui",
        "com.android.webview",
        "com.google.android.webview"
    )
    if ($protected -contains $trimmed.ToLowerInvariant()) {
        return [PSCustomObject]@{
            Allowed = $false
            Reason  = "受保护核心/桌面包禁止停用（必须保持 HOME 为 com.xiaomi.micolauncher/.Launcher）：$trimmed"
        }
    }

    return [PSCustomObject]@{ Allowed = $true; Reason = "允许对 $trimmed 执行用户态停用/恢复（非卸载）。" }
}

Show-Lx04UnverifiedBanner -StepTitle "可选：用户态停用米家（抑制「米家停止运行」弹窗，绝不卸载）"
Confirm-Lx04BottomLabel -DryRun:$DryRun

if (-not [string]::IsNullOrWhiteSpace($PackageName)) {
    $pkgCheck = Test-SafeUserDisablePackage -Pkg $PackageName
    if (-not $pkgCheck.Allowed) {
        Write-Error "[安全中止] $($pkgCheck.Reason)"
        exit 60
    }
}

$shownPkg = if ([string]::IsNullOrWhiteSpace($PackageName)) { "<先探测确认的米家包名>" } else { $PackageName.Trim() }

if ($DryRun) {
    Write-Host ""
    Write-Host "[DryRun] 背景与推荐做法（2026-12-05 LX04 实机记录）：" -ForegroundColor Cyan
    Write-Host "  - 「米家停止运行」开机弹窗在刷 SP5.5 之前就已存在。"
    Write-Host "  - 仅采用用户态停用（pm disable-user），绝不卸载（绝不执行 pm uninstall），随时可恢复。"
    Write-Host "  - 绝不修改 HOME 桌面（保持 com.xiaomi.micolauncher/.Launcher），不安装 Nabu。"
    Write-Host ""
    Write-Host "[DryRun] 实机运行时预计执行的命令：" -ForegroundColor Cyan
    Write-Host "  1. 先只读探测已装米家相关包名："
    Write-Host "     - adb shell pm list packages"
    if ($ReEnable) {
        Write-Host "  2. 恢复启用指定包："
        Write-Host ("     - adb shell pm enable {0}" -f $shownPkg)
    }
    else {
        Write-Host "  2. 用户态停用（非卸载）："
        Write-Host ("     - adb shell pm disable-user --user 0 {0}" -f $shownPkg)
        Write-Host "  3. 如需随时回滚恢复："
        Write-Host ("     - adb shell pm enable {0}" -f $shownPkg)
    }
    exit 0
}

$dev = Assert-AdbLx04Device -Serial $Serial

if ([string]::IsNullOrWhiteSpace($PackageName)) {
    Write-Host "[探测] 未指定 -PackageName，先只读列出疑似米家相关包名：" -ForegroundColor Cyan
    $listRes = Invoke-AdbCommand -Serial $dev.Serial -Arguments @("shell", "pm", "list", "packages")
    if ($listRes.ExitCode -ne 0) {
        Write-Error "[ADB 失败] 无法读取包列表：$($listRes.Output)"
        exit 61
    }
    $matches = @($listRes.Output -split "`r?`n" | Where-Object { $_ -match "(?i)(smarthome|mijia|miot)" })
    if ($matches.Count -eq 0) {
        Write-Host "  未匹配到 smarthome/mijia/miot 包名，请运行 adb shell pm list packages 人工确认。" -ForegroundColor Yellow
    }
    else {
        foreach ($m in $matches) {
            Write-Host "  $m"
        }
    }
    Write-Host ""
    Write-Host "[下一步] 确认准确包名后，再显式传入 -PackageName 执行用户态停用：" -ForegroundColor Yellow
    Write-Host '  powershell -ExecutionPolicy Bypass -File .\scripts\08-disable-mijia-user.ps1 -PackageName <准确包名>'
    exit 0
}

$targetPkg = $PackageName.Trim()
if ($ReEnable) {
    Write-Host ("[执行] 正在恢复启用 {0}（serial={1}）..." -f $targetPkg, $dev.Serial) -ForegroundColor Cyan
    $res = Invoke-AdbCommand -Serial $dev.Serial -Arguments @("shell", "pm", "enable", $targetPkg)
}
else {
    Write-Host ("[执行] 正在用户态停用（非卸载）{0}（serial={1}）..." -f $targetPkg, $dev.Serial) -ForegroundColor Cyan
    $res = Invoke-AdbCommand -Serial $dev.Serial -Arguments @("shell", "pm", "disable-user", "--user", "0", $targetPkg)
}

Write-Host $res.Output
if ($res.ExitCode -ne 0) {
    Write-Error "[执行失败] pm 命令返回退出码 $($res.ExitCode)。"
    exit 62
}
Write-Host "[完成] 如需回滚恢复，随时可执行：adb shell pm enable $targetPkg" -ForegroundColor Green
