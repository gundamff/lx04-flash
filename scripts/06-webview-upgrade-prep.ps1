#Requires -Version 5.1
<#
.SYNOPSIS
  Optional prep: probe + backup LX04 system WebView before any community upgrade attempt.
  Default is safe: -DryRun or backup-only. Partition replace is NOT performed unless a
  future explicit switch is implemented and reviewed on this exact LX04 device.

.NOTES
  STATUS: Probe & backup helper verified on LX04 (community SP5.5); does NOT auto-replace system partition.
  - Confirms LX04 only (refuses X08E via _guard_lx04.ps1).
  - Official PhoneBox needs Chromium 83+; community success reports used WebView 138.
  - Do NOT bake WebView upgrade into the app.
#>
param(
    [string]$Serial = "",
    [string]$BackupRoot = "",
    [switch]$DryRun,
    [switch]$SkipBackup
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "_guard_lx04.ps1")

Show-Lx04UnverifiedBanner -StepTitle "可选：系统 WebView 探测与备份（PhoneBox 83+ / 社区 138 经验）"
Confirm-Lx04BottomLabel -DryRun:$DryRun

function Get-WebViewProbeCommands {
    param([string]$PackageName)
    @(
        @{ Desc = "查询包版本"; Args = @("shell", "dumpsys", "package", $PackageName) },
        @{ Desc = "查询 APK 路径"; Args = @("shell", "pm", "path", $PackageName) },
        @{ Desc = "尝试 settings 中的 WebView 实现列表"; Args = @("shell", "cmd", "webviewupdate", "dump") }
    )
}

$packages = @("com.android.webview", "com.google.android.webview")

if ($DryRun) {
    Write-Host ""
    Write-Host "[DryRun] 将只演示下列探测/备份意图（不改系统分区、不重签、不推送 APK）：" -ForegroundColor Cyan
    foreach ($pkg in $packages) {
        Write-Host ("  --- package {0} ---" -f $pkg) -ForegroundColor DarkCyan
        foreach ($cmd in (Get-WebViewProbeCommands -PackageName $pkg)) {
            Write-Host ("  - adb {0}" -f ($cmd.Args -join " "))
            Write-Host ("    说明：{0}" -f $cmd.Desc) -ForegroundColor DarkGray
        }
        Write-Host ("  - adb pull <pm-path> 到 BackupRoot\\{0}\\" -f $pkg)
    }
    Write-Host "  - 计算 SHA256 并写入 BackupRoot\\MANIFEST.txt"
    Write-Host ""
    Write-Host "[口径] 官方 PhoneBox 需要 Chromium 83+；社区有 WebView 61→138 成功经验（改包名/testkey 重签/补类）。" -ForegroundColor Yellow
    Write-Host "[口径] 本脚本默认不执行替换。替换前必须已有完整备份，并在与设备直连/同局域网主机确认底标 LX04 后人工推进。" -ForegroundColor Yellow
    Write-Host "[口径] 配对无摄像头：可用 adb am start -a android.intent.action.VIEW -d \"phonebox://pair?...\" 后在音箱确认校验码。" -ForegroundColor Yellow
    exit 0
}

$dev = Assert-AdbLx04Device -Serial $Serial
if ([string]::IsNullOrWhiteSpace($BackupRoot)) {
    $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $BackupRoot = Join-Path (Join-Path $PSScriptRoot "..\backups") ("webview-" + $dev.Serial + "-" + $stamp)
}

Write-Host "[执行] 探测 WebView 包…" -ForegroundColor Cyan
New-Item -ItemType Directory -Force -Path $BackupRoot | Out-Null
$manifest = Join-Path $BackupRoot "MANIFEST.txt"
"LX04 WebView probe/backup  $(Get-Date -Format o)" | Set-Content -Path $manifest -Encoding UTF8
"Serial=$($dev.Serial)" | Add-Content $manifest

foreach ($pkg in $packages) {
    Write-Host ("  -> {0}" -f $pkg)
    $dump = Invoke-AdbCommand -Serial $dev.Serial -Arguments @("shell", "dumpsys", "package", $pkg)
    $dumpPath = Join-Path $BackupRoot ($pkg + ".dumpsys.txt")
    $dump.Output | Set-Content -Path $dumpPath -Encoding UTF8
    "dumpsys $pkg exit=$($dump.ExitCode) file=$dumpPath" | Add-Content $manifest

    $pathRes = Invoke-AdbCommand -Serial $dev.Serial -Arguments @("shell", "pm", "path", $pkg)
    $pathRes.Output | Set-Content -Path (Join-Path $BackupRoot ($pkg + ".pm-path.txt")) -Encoding UTF8
    "pm path $pkg => $($pathRes.Output)" | Add-Content $manifest

    if (-not $SkipBackup -and $pathRes.ExitCode -eq 0 -and $pathRes.Output) {
        $lines = @($pathRes.Output -split "`r?`n" | Where-Object { $_ -match '^package:' })
        $i = 0
        foreach ($line in $lines) {
            $remote = ($line -replace '^package:', '').Trim()
            if (-not $remote) { continue }
            $i++
            $localDir = Join-Path $BackupRoot $pkg
            New-Item -ItemType Directory -Force -Path $localDir | Out-Null
            $localApk = Join-Path $localDir ("webview-" + $i + ".apk")
            Write-Host ("     pull {0} -> {1}" -f $remote, $localApk)
            $pull = Invoke-AdbCommand -Serial $dev.Serial -Arguments @("pull", $remote, $localApk)
            if ((Test-Path $localApk)) {
                $hash = (Get-FileHash -Path $localApk -Algorithm SHA256).Hash
                "pulled $remote -> $localApk SHA256=$hash" | Add-Content $manifest
            }
            else {
                "pull failed for $remote exit=$($pull.ExitCode) out=$($pull.Output)" | Add-Content $manifest
            }
        }
    }
}

$wvUpdate = Invoke-AdbCommand -Serial $dev.Serial -Arguments @("shell", "cmd", "webviewupdate", "dump")
$wvUpdate.Output | Set-Content -Path (Join-Path $BackupRoot "webviewupdate-dump.txt") -Encoding UTF8

Write-Host ""
Write-Host "[完成] 探测/备份目录：$BackupRoot" -ForegroundColor Green
Write-Host "[下一步] 人工检查 MANIFEST 与 APK 备份完整后，再考虑社区替换（改包名/testkey/补类）。" -ForegroundColor Cyan
Write-Host "[明确] 本脚本未修改系统分区，未安装 PhoneBox，未重签。" -ForegroundColor Yellow