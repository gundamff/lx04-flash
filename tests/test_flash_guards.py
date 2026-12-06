"""Tests for standalone lx04-flash safety guardrails, DryRun flow, and compliance."""

from __future__ import annotations

import json
import shutil
import subprocess
import sys
from pathlib import Path

import pytest

REPO_ROOT = Path(__file__).resolve().parents[1]
SCRIPTS_DIR = REPO_ROOT / "scripts"
DOCS_DIR = REPO_ROOT / "docs"


def test_repo_structure_no_binaries_and_no_root_license() -> None:
    # License remains TBD: no root LICENSE or NOTICE
    assert not (REPO_ROOT / "LICENSE").exists()
    assert not (REPO_ROOT / "LICENSE.txt").exists()
    assert not (REPO_ROOT / "NOTICE").exists()

    # Required files exist
    assert (REPO_ROOT / "README.md").is_file()
    assert (REPO_ROOT / ".gitignore").is_file()
    assert (SCRIPTS_DIR / "_guard_lx04.ps1").is_file()
    assert (SCRIPTS_DIR / "check-lx04-adb.sh").is_file()
    assert (SCRIPTS_DIR / "01-check-device.ps1").is_file()
    assert (SCRIPTS_DIR / "02-backup-device.ps1").is_file()
    assert (SCRIPTS_DIR / "04-install-app-and-grant.ps1").is_file()
    assert (SCRIPTS_DIR / "05-capture-logcat-sp55.ps1").is_file()
    assert (SCRIPTS_DIR / "06-webview-upgrade-prep.ps1").is_file()
    assert (SCRIPTS_DIR / "07-phonebox-pair-hint.ps1").is_file()
    assert (SCRIPTS_DIR / "08-disable-mijia-user.ps1").is_file()
    assert (DOCS_DIR / "03-flash-sp55-guide.md").is_file()
    assert (DOCS_DIR / "06-webview-upgrade-prep.md").is_file()
    assert not (DOCS_DIR / "07-field-notes-sp55-20261205.md").exists()
    assert (DOCS_DIR / "hardware-notes.md").is_file()

    # No bundled firmware images, archives, APKs, or jars
    forbidden_exts = {".img", ".bin", ".zip", ".rar", ".7z", ".apk", ".apks", ".jar"}
    for f in REPO_ROOT.rglob("*"):
        if ".git" in f.parts:
            continue
        if f.is_file():
            assert f.suffix.lower() not in forbidden_exts, f"Forbidden binary in lx04-flash: {f}"


def test_docs_include_required_warnings_cross_links_and_rom_reference() -> None:
    readme = (REPO_ROOT / "README.md").read_text(encoding="utf-8")
    flash_guide = (DOCS_DIR / "03-flash-sp55-guide.md").read_text(encoding="utf-8")
    webview_doc = (DOCS_DIR / "06-webview-upgrade-prep.md").read_text(encoding="utf-8")
    hw_notes = (DOCS_DIR / "hardware-notes.md").read_text(encoding="utf-8")

    # Public OSS docs must not leak personal lab diaries, serials, or private workstation names
    forbidden_private_tokens = (
        "21065/A9NJ92919",
        "07-field-notes-sp55-20261205.md",
        "家里 X1",
        "home X1",
        "张鹏",
        "免二次询问",
        "C:\\Users\\zhang",
        "D:\\gits",
    )
    for text in (readme, flash_guide, webview_doc, hw_notes):
        for token in forbidden_private_tokens:
            assert token not in text, f"Forbidden private token {token!r} found in public docs"

    for script_file in SCRIPTS_DIR.glob("*.ps1"):
        script_text = script_file.read_text(encoding="utf-8")
        for token in forbidden_private_tokens:
            assert token not in script_text, f"Forbidden private token {token!r} in {script_file.name}"

    for text in (readme, flash_guide, hw_notes):
        assert "LX04" in text
        assert "X08E" in text
        assert "SP5.5" in text
        assert "https://www.right.com.cn/forum/thread-8291836-1-4.html#1" in text
        assert "https://www.123pan.com/s/ZNN8Vv-MUwc3" in text
        assert "https://jinenge.us.kg" in text
        assert "https://xiaoai.qgmzmy.me/lx04/rom" in text
        assert "mi_AS04-rom-user-2.6.8.rar" in text

    # Public OSS how-to essentials preserved across README and WebView prep guide
    for text in (readme, webview_doc):
        assert "138.x" in text
        assert "net.oxog.phonebox.deskpanel" in text
        assert "phonebox://pair" in text

    assert "已在 LX04 真机、社区官改 SP5.5 上验证" in readme
    assert "Goldloli" in readme
    assert "com.xiaomi.micolauncher/.Launcher" in readme
    assert "米家停止运行" in readme
    assert "pm disable-user" in readme
    assert "额度状态采集器" not in readme
    assert "Mode 3 本地回环" not in readme

    # README covers DryRun, kiosk APK, PC LAN IP (:8875 avoiding PhoneBox :8765), and cross-links
    assert "-DryRun" in readme
    assert "app-debug.apk" in readme
    assert ":8875/orb" in readme
    assert "https://github.com/gundamff/lx04-onebot" in readme
    assert "https://github.com/gundamff/lx04-astrbot-plugin" in readme


def test_guard_invoke_adb_uses_safe_stderr_capture() -> None:
    guard_text = (SCRIPTS_DIR / "_guard_lx04.ps1").read_text(encoding="utf-8")
    assert "$prevEap = $ErrorActionPreference" in guard_text
    assert "$ErrorActionPreference = 'Continue'" in guard_text
    assert '& $adbCmd.Source @fullArgs 2>&1 | ForEach-Object { "$_" }' in guard_text
    assert "$ErrorActionPreference = $prevEap" in guard_text


def test_flash04_points_at_kiosk_artifact_and_stays_unverified() -> None:
    text = (SCRIPTS_DIR / "04-install-app-and-grant.ps1").read_text(encoding="utf-8")
    assert "io.github.gundamff.lx04onebot" in text
    assert "android-webview-kiosk" in text
    assert "app-debug.apk" in text
    assert "NOT VERIFIED" in text or "尚未" in text
    assert "DryRun" in text
    assert "X08E" in text
    assert ":8875/orb" in text
    assert "https://github.com/gundamff/lx04-onebot" in text


def _run_ps_identity_check(props: dict[str, str]) -> dict[str, object]:
    guard = (SCRIPTS_DIR / "_guard_lx04.ps1").resolve()
    pairs = "; ".join(f"'{k}' = '{v}'" for k, v in props.items())
    cmd = (
        f". '{guard}'; "
        f"$r = Test-Lx04DeviceIdentity -Props @{{ {pairs} }}; "
        f"$r | ConvertTo-Json -Compress"
    )
    proc = subprocess.run(
        ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-Command", cmd],
        capture_output=True,
        text=True,
        encoding="utf-8",
        check=True,
    )
    return json.loads(proc.stdout.strip())


@pytest.mark.skipif(
    sys.platform != "win32" or shutil.which("powershell") is None,
    reason="PowerShell 5.1 guard verification runs on Windows",
)
def test_powershell_guard_rejects_x08e_and_unknown_and_accepts_lx04() -> None:
    # Must REJECT X08E
    x08e = _run_ps_identity_check(
        {
            "ro.product.model": "X08E",
            "ro.product.device": "x08e",
            "ro.build.fingerprint": "xiaomi/x08e/x08e:8.1.0/OPM1/1:user/release-keys",
        }
    )
    assert x08e["Allowed"] is False

    # Must REJECT even if LX04 appears alongside X08E (safety wins)
    mixed = _run_ps_identity_check(
        {
            "ro.product.model": "LX04",
            "ro.product.device": "x08e",
        }
    )
    assert mixed["Allowed"] is False

    # Must REJECT unknown / empty non-LX04 devices
    unknown = _run_ps_identity_check(
        {
            "ro.product.model": "Pixel 7",
            "ro.product.device": "panther",
        }
    )
    assert unknown["Allowed"] is False

    # Must ACCEPT verified LX04 props
    lx04 = _run_ps_identity_check(
        {
            "ro.product.model": "LX04",
            "ro.product.device": "lx04",
            "ro.build.fingerprint": "xiaomi/lx04/lx04:8.1.0/OPM1/2.99.99:userdebug/test-keys",
        }
    )
    assert lx04["Allowed"] is True


@pytest.mark.skipif(
    sys.platform != "win32" or shutil.which("powershell") is None,
    reason="PowerShell 5.1 dry-run verification runs on Windows",
)
def test_powershell_flash_scripts_dry_run_cleanly() -> None:
    for script_name in (
        "01-check-device.ps1",
        "02-backup-device.ps1",
        "04-install-app-and-grant.ps1",
        "05-capture-logcat-sp55.ps1",
        "07-phonebox-pair-hint.ps1",
        "08-disable-mijia-user.ps1",
    ):
        proc = subprocess.run(
            [
                "powershell",
                "-NoProfile",
                "-ExecutionPolicy",
                "Bypass",
                "-File",
                str(SCRIPTS_DIR / script_name),
                "-DryRun",
            ],
            capture_output=True,
            text=True,
            encoding="utf-8",
        )
        assert proc.returncode == 0, f"{script_name} failed: {proc.stderr}"
        assert "LX04" in proc.stdout
        assert "X08E" in proc.stdout
        assert "SP5.5" in proc.stdout
        assert "尚未" in proc.stdout


@pytest.mark.skipif(
    sys.platform != "win32" or shutil.which("powershell") is None,
    reason="PowerShell 5.1 helper guard verification runs on Windows",
)
def test_helper_scripts_enforce_safety_boundaries() -> None:
    # 07-phonebox-pair-hint.ps1 rejects non-phonebox://pair URIs
    bad_uri = subprocess.run(
        [
            "powershell",
            "-NoProfile",
            "-ExecutionPolicy",
            "Bypass",
            "-File",
            str(SCRIPTS_DIR / "07-phonebox-pair-hint.ps1"),
            "-DryRun",
            "-PairUri",
            "https://example.com/not-phonebox",
        ],
        capture_output=True,
        text=True,
        encoding="utf-8",
    )
    assert bad_uri.returncode != 0

    good_uri = subprocess.run(
        [
            "powershell",
            "-NoProfile",
            "-ExecutionPolicy",
            "Bypass",
            "-File",
            str(SCRIPTS_DIR / "07-phonebox-pair-hint.ps1"),
            "-DryRun",
            "-PairUri",
            "phonebox://pair?code=123456",
        ],
        capture_output=True,
        text=True,
        encoding="utf-8",
    )
    assert good_uri.returncode == 0, good_uri.stderr
    assert "phonebox://pair?code=123456" in good_uri.stdout
    assert "com.xiaomi.micolauncher/.Launcher" in good_uri.stdout

    # 08-disable-mijia-user.ps1 refuses to disable HOME launcher
    bad_pkg = subprocess.run(
        [
            "powershell",
            "-NoProfile",
            "-ExecutionPolicy",
            "Bypass",
            "-File",
            str(SCRIPTS_DIR / "08-disable-mijia-user.ps1"),
            "-DryRun",
            "-PackageName",
            "com.xiaomi.micolauncher",
        ],
        capture_output=True,
        text=True,
        encoding="utf-8",
    )
    assert bad_pkg.returncode != 0

    good_pkg = subprocess.run(
        [
            "powershell",
            "-NoProfile",
            "-ExecutionPolicy",
            "Bypass",
            "-File",
            str(SCRIPTS_DIR / "08-disable-mijia-user.ps1"),
            "-DryRun",
            "-PackageName",
            "com.xiaomi.smarthome",
        ],
        capture_output=True,
        text=True,
        encoding="utf-8",
    )
    assert good_pkg.returncode == 0, good_pkg.stderr
    assert "pm disable-user --user 0 com.xiaomi.smarthome" in good_pkg.stdout
    assert "pm enable com.xiaomi.smarthome" in good_pkg.stdout
