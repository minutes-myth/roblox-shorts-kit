#!/usr/bin/env python3
"""Get a freshly cloned PC ready to make videos, then prove it.

    python3 scripts/setup_pc.py --install    installs what is missing (Python packages, recorder), makes .env, then checks
    python3 scripts/setup_pc.py              only checks, changes nothing

Never prints a key. Sign-ins, Studio and anything with sudo stay with the person: the list says exactly what to do."""
import hashlib
import importlib.metadata
import io
import os
import shutil
import subprocess
import sys
import urllib.request
import zipfile
from pathlib import Path

import pc

ROOT = pc.ROOT
FFMPEG = "https://github.com/GyanD/codexffmpeg/releases/download/9.0.2/ffmpeg-9.0.2-essentials_build.zip"
FFMPEG_SHA = "60f467265b1e312373dbcd92200c2618a74850f98d3d078e94296bb3fa2047ba"
VOICE_KEYS = ["FISH_API_KEY"]
UPLOAD_KEYS = ["YOUTUBE_CLIENT_ID", "YOUTUBE_CLIENT_SECRET", "YOUTUBE_REFRESH_TOKEN"]


def run(*cmd, timeout=60):
    """(worked, output)"""
    try:
        r = subprocess.run(cmd, stdin=subprocess.DEVNULL, capture_output=True, text=True, errors="replace", timeout=timeout)
        return r.returncode == 0, r.stdout + r.stderr
    except (OSError, subprocess.TimeoutExpired) as e:
        return False, str(e)


def unpack_ffmpeg(data, sha, root=ROOT):
    if hashlib.sha256(data).hexdigest() != sha:
        sys.exit("The ffmpeg download is not the file we know: nothing was installed.")
    out = root / "tools/ffmpeg/ffmpeg.exe"
    with zipfile.ZipFile(io.BytesIO(data)) as z:
        exe = z.read(next(n for n in z.namelist() if n.endswith("/bin/ffmpeg.exe")))
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_bytes(exe)
    out.chmod(0o755)
    return out


def make_env(root=ROOT):
    env = root / ".env"
    if not env.exists():
        shutil.copy(root / ".env.example", env)
        env.chmod(0o600)


def missing_packages():
    out = []
    for l in (ROOT / "requirements.txt").read_text().split():
        name, want = l.split("==")
        try:
            if importlib.metadata.version(name) != want:
                out.append(l)
        except importlib.metadata.PackageNotFoundError:
            out.append(l)
    return out


def install():
    make_env()
    if missing_packages():
        print("Installing Python packages...")
        ok, text = run(sys.executable, "-m", "pip", "install", "--user", "--break-system-packages", "-r", str(ROOT / "requirements.txt"), timeout=1800)
        print("  done" if ok else "  failed: " + text.strip()[-400:])
    if not pc.ffmpeg_win():
        print("Downloading the recorder (ffmpeg for Windows, 115 MB) into tools/ffmpeg ...")
        with urllib.request.urlopen(FFMPEG, timeout=120) as r:
            unpack_ffmpeg(r.read(), FFMPEG_SHA)


def checks():
    """[(what, ok, what to do when not, needed)]"""
    ff = pc.ffmpeg_win()
    bad = missing_packages()
    yield "Python 3.12 or newer", sys.version_info >= (3, 12), "use Ubuntu 24.04 or newer in WSL", True
    yield "Python packages", not bad, "sudo apt install -y python3-pip, then this script with --install. Missing: " + ", ".join(bad), True
    ok, text = run("ffmpeg", "-hide_banner", "-filters")
    yield "ffmpeg in WSL, with captions", ok and " subtitles " in text, "sudo apt install -y ffmpeg", True
    ok, text = run(str(ff), "-hide_banner", "-filters") if ff else (False, "")
    yield "recorder (ffmpeg for Windows)", ok and " gfxcapture " in text, "run this script with --install", True
    if ok:
        e = pc.encoder()
        yield f"video encoder: {e}", e != "x264", "no graphics card encoder found: x264 works, record at half speed", False
    ok, text = run("powershell.exe", "-NoProfile", "-Command", "Add-Type -AssemblyName System.Windows.Forms; [System.Windows.Forms.Screen]::AllScreens.Count")
    yield "second monitor", ok and text.strip().isdigit() and int(text) > 1, "connect one: recording turns it to portrait", True
    yield "Roblox Studio's Claude connection", any(Path("/mnt/c/Users").glob("*/AppData/Local/Roblox/mcp.bat")), \
        "install Roblox Studio, sign in, turn on its MCP server (Assistant settings), then restart Claude Code", True
    links = [p for p in (ROOT / ".claude/skills").iterdir() if not (p / "SKILL.md").exists()]
    yield "skills", not links, "clone again inside WSL, not in a Windows folder", True
    yield "voice key (Fish Audio)", not pc.missing_keys(ROOT / ".env", VOICE_KEYS), "put FISH_API_KEY in .env (or record the voice yourself: narrate.py --audio)", False
    gone = pc.missing_keys(ROOT / ".env", UPLOAD_KEYS)
    yield "YouTube upload", not gone, "put in .env: " + ", ".join(gone) + " (the token: python3 scripts/youtube_auth.py)", False
    if not bad:
        ok, text = run(sys.executable, "-m", "unittest", "discover", "-s", str(ROOT / "tests"), timeout=900)
        yield "the tests of this kit", ok, "python3 -m unittest discover -s tests, and show Claude the result", True


def report(rows, out=print):
    bad = 0
    for what, ok, todo, needed in rows:
        bad += needed and not ok
        out(f"{'OK   ' if ok else 'TO DO' if needed else 'later'}  {what}" + ("" if ok else f"\n         -> {todo}"))
    out("\nThis PC is ready. Next: the Studio part of docs/start-here.md." if not bad else f"\n{bad} thing(s) to do, then run this again.")
    return 1 if bad else 0


if __name__ == "__main__":
    if "--install" in sys.argv:
        install()
        sys.stdout.flush()
        os.execv(sys.executable, [sys.executable, __file__])   # a fresh start: Python only sees a brand-new package folder after a restart
    sys.exit(report(checks()))
