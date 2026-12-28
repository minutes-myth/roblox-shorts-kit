#!/usr/bin/env python3
"""Your channel's settings: channel.json in the repo root. Every script reads them from here, nothing is written into the scripts.

    python3 scripts/channel.py      shows them

name               the channel's name
voice              Fish Audio voice id of the narrator (the last part of the voice's page address). Empty = you give your own recording
fish_model         s2.1-pro-free, s2.1-pro, s2-pro or s1
seconds            [shortest, longest] a video may be; the story checker turns this into a word budget
words_per_minute   how fast your narrator reads (narrate.py measures it: copy the number here after the first good take)
watermark          a transparent PNG, e.g. "brand/watermark.png". Empty = none
subscribe          the button over the Roblox menu buttons in the top left corner. Empty = none
music              the background track. Empty = none (one video: stories/<slug>/music.json)
music_credit       goes into every upload description; must fit the track you use
tags               for the upload"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FILE = ROOT / "channel.json"
DEFAULTS = dict(name="My Channel", voice="", fish_model="s2.1-pro-free", seconds=[45, 100], words_per_minute=196, watermark="",
                subscribe="", music="", music_credit="", tags=["roblox"])


def load(path=FILE):
    mine = json.loads(Path(path).read_text()) if Path(path).exists() else {}
    odd = sorted(set(mine) - set(DEFAULTS))
    if odd:
        sys.exit(f"channel.json: unknown setting {', '.join(odd)} (known: {', '.join(DEFAULTS)})")
    return {**DEFAULTS, **mine}


def path_of(settings, key):
    return ROOT / settings[key] if settings.get(key) else None


def word_budget(settings):
    return tuple(round(s * settings["words_per_minute"] / 60) for s in settings["seconds"])


if __name__ == "__main__":
    print(json.dumps(load(), indent=2, ensure_ascii=False))
