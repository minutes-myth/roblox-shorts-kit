#!/usr/bin/env python3
"""What differs from PC to PC, found instead of written down: Windows ffmpeg, the video encoder, Studio's capture folder.

    python3 scripts/pc.py ffmpeg     path of the Windows ffmpeg the recorder uses
    python3 scripts/pc.py encoder    amf (AMD) | nvenc (NVIDIA) | qsv (Intel) | x264 (none of them: record at half speed)
    python3 scripts/pc.py captures   the folder where Studio's screen and video captures land"""
import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ENCODERS = (("amf", "h264_amf"), ("nvenc", "h264_nvenc"), ("qsv", "h264_qsv"))


def missing_keys(env, names):
    """The names that have no value in this .env (values are never shown)."""
    rows = env.read_text().splitlines() if env.is_file() else []
    have = {l.split("=", 1)[0].strip() for l in rows if "=" in l and not l.startswith("#") and l.split("=", 1)[1].strip()}
    return [n for n in names if n not in have]


def ffmpeg_win(root=ROOT, env=os.environ):
    if env.get("FFMPEG_WIN"):
        return Path(env["FFMPEG_WIN"])
    mine = root / "tools/ffmpeg/ffmpeg.exe"
    return mine if mine.exists() else None


def encodes(name):
    """True when this PC's graphics card really encodes half a second with it."""
    ff = ffmpeg_win()
    try:
        return ff is not None and subprocess.run(
            [str(ff), "-hide_banner", "-loglevel", "error", "-f", "lavfi", "-i", "color=s=640x480:r=60", "-t", "0.5",
             "-c:v", name, "-pix_fmt", "yuv420p", "-f", "null", "-"],
            stdin=subprocess.DEVNULL, capture_output=True, timeout=40).returncode == 0
    except (OSError, subprocess.TimeoutExpired):
        return False


def encoder(works=encodes):
    return next((short for short, name in ENCODERS if works(name)), "x264")


def captures(users=Path("/mnt/c/Users")):
    """Where Studio's capture tools leave files, for whichever Windows user has it."""
    return next(iter(sorted(users.glob("*/AppData/Local/Roblox/tmp-capture-storage"))), users / "none")


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else ""
    if what == "ffmpeg":
        found = ffmpeg_win()
        print(found) if found else sys.exit("no Windows ffmpeg: run python3 scripts/setup_pc.py --install")
    elif what == "encoder":
        print(encoder())
    elif what == "captures":
        print(captures())
    else:
        sys.exit(__doc__)
