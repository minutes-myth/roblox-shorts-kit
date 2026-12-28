#!/usr/bin/env python3
"""Free space after a video is uploaded. YOU run this with --go (Claude only makes the list).

    python3 scripts/cleanup_pc.py                    only shows what would go
    python3 scripts/cleanup_pc.py --go               deletes it
    python3 scripts/cleanup_pc.py --old-takes [--go] also video.mp4 (picture without captions and sound) of uploaded videos

Kept, always: final.mp4, thumbnails, voices, stories, scripts, every story that is not uploaded yet (upload.json "done"),
and the voice takes of stories that are not finished."""
import json
import re
import sys
from pathlib import Path

import pc

ROOT = Path(__file__).resolve().parent.parent
CAPTURES = pc.captures()
LEFTOVER = ("raw_sfx.wav", "leveled.wav", "story_sfx_raw.wav")
OUTBOX = ("raw", "chk", "ref", "thumb-*")


def uploaded(story):
    try:
        return json.loads((story / "upload.json").read_text()).get("state") == "done"
    except (OSError, ValueError):
        return False


def plan(root=ROOT, captures=CAPTURES, old_takes=False):
    """{group: [files]}"""
    out = {"test files in outbox": [], "voice takes of uploaded videos": [], "sound leftovers of uploaded videos": [], "Studio captures": []}
    for pat in OUTBOX:
        for d in (root / "outbox").glob(pat):
            out["test files in outbox"] += [f for f in d.rglob("*") if f.is_file()]
    if old_takes:
        out["old takes (video.mp4) of uploaded videos"] = []
    for s in sorted(p for p in (root / "stories").glob("*") if p.is_dir()):
        if not uploaded(s) or not (s / "final.mp4").exists():
            continue
        takes = root / "outbox/takes" / s.name
        if (s / "voice.wav").exists() and takes.is_dir():
            out["voice takes of uploaded videos"] += [f for f in takes.rglob("*") if f.is_file()]
        used = (s / "sfx.json").read_text() if (s / "sfx.json").exists() else None
        if used is not None:
            out["sound leftovers of uploaded videos"] += [s / "sfx" / n for n in LEFTOVER if (s / "sfx" / n).exists() and n not in used]
        if old_takes and (s / "video.mp4").exists():
            out["old takes (video.mp4) of uploaded videos"].append(s / "video.mp4")
    if captures.is_dir():   # what Claude's Studio tools write there; your own screenshots (.png) stay
        out["Studio captures"] = [f for f in captures.iterdir() if f.is_file() and re.fullmatch(r"wob-\d+", f.name)]
        out["Studio captures"] += [f for f in (captures / "mcp").glob("*/*") if f.is_file()]
    return out


def main(args):
    go, total = "--go" in args, 0
    for group, files in plan(old_takes="--old-takes" in args).items():
        size = sum(f.stat().st_size for f in files)
        total += size
        print(f"{size / 1e6:7.0f} MB  {len(files):4d} files  {group}")
        if go:
            for f in files:
                try:
                    f.unlink()
                except OSError as e:
                    print("  not deleted:", f, e.strerror)
    print(f"{total / 1e6:7.0f} MB  {'deleted' if go else 'would go: run again with --go'}")


if __name__ == "__main__":
    main(sys.argv[1:])
