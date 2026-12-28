#!/usr/bin/env python3
"""Late jumps after a cut: a frame right after a cut that still shows the old room, or a body part that arrives late.
    python3 scripts/cut_jumps.py <video.mp4> <shots.json | t,t,t...> [frames]
In a clean cut the picture changes once and then moves smoothly. A second big change within `frames` (8) is listed: look at those frames."""
import json
import subprocess
import sys
from pathlib import Path

import numpy as np

W, H, FPS = 90, 120, 60


def cuts(arg):
    if not arg.endswith(".json"):
        return [float(x) for x in arg.split(",")]
    d = json.loads(Path(arg).read_text())
    return [float(s["t"]) for s in (d["shots"] if isinstance(d, dict) else d)][1:]


def jumps(diffs, big=9.0, times=4.0):
    """diffs = mean change between neighbouring frames round one cut -> indexes of every big change but the cut itself."""
    quiet = float(np.median(diffs))
    hot = [i for i, v in enumerate(diffs) if v > big and v > times * quiet]
    return [i for i in hot if i != int(np.argmax(diffs))]


def main(video, arg, n=8):
    bad = 0
    for t in cuts(arg):
        a = max(0, round(t * FPS) - 3)
        raw = subprocess.run(["ffmpeg", "-v", "error", "-ss", f"{a / FPS:.4f}", "-i", video, "-frames:v", str(n + 4), "-vf", f"scale={W}:{H}:flags=area",
                              "-pix_fmt", "gray", "-f", "rawvideo", "-"], stdout=subprocess.PIPE, check=True).stdout
        f = np.frombuffer(raw, np.uint8).reshape(-1, H, W).astype(float)
        late = jumps(np.abs(np.diff(f, axis=0)).mean((1, 2)))
        if late:
            bad += 1
            print(f"LOOK {t:.2f}: more than one jump, frames {[a + i + 1 for i in late]}")
    print("PASS" if not bad else f"{bad} cuts to look at")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2], *(int(x) for x in sys.argv[3:4]))
