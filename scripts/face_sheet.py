"""Face sharpness check after every take: one row per face change, head cropped at +0.15 s and +0.6 s.

python3 scripts/face_sheet.py <video.mp4> <swaps.json> <out.png>
swaps.json = Stage:faceSwaps() from FilmKit as JSON. Look at every row: a soft or smeared face means fix and re-record.
"""
import functools
import json
import subprocess
import sys

import numpy as np

W, H, TILE, ROWS = 1080, 1440, 260, 8


@functools.lru_cache
def length(video):
    return float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", video]))


def frame(video, t):
    t = min(t, length(video) - 0.05)   # a face change near the very end: use the last frame
    raw = subprocess.check_output(["ffmpeg", "-v", "error", "-ss", f"{t:.3f}", "-i", video, "-frames:v", "1",
                                   "-f", "rawvideo", "-pix_fmt", "rgb24", "-"])
    return np.frombuffer(raw, np.uint8).reshape(H, W, 3)


def crop(img, x, y, h):
    r = int(h * H * 0.6)
    c = img[max(0, int(y * H) - r):int(y * H) + r, max(0, int(x * W) - r):int(x * W) + r]
    rows = np.linspace(0, c.shape[0] - 1, TILE).astype(int)
    cols = np.linspace(0, c.shape[1] - 1, TILE).astype(int)
    return c[rows][:, cols]


def main(video, swaps_path, out):
    swaps = [s for s in json.load(open(swaps_path)) if s.get("seen")]
    rows = []
    for n, s in enumerate(swaps, 1):
        rows.append(np.hstack([crop(frame(video, s["t"] + o), s["x"], s["y"], s["h"]) for o in (0.15, 0.6)]))
        print(f"{n:3d}  {s['t']:6.2f}  {s['who']:8s} {s['face']}")
    while len(rows) % ROWS:
        rows.append(np.zeros_like(rows[0]))
    columns = [np.vstack(rows[i:i + ROWS]) for i in range(0, len(rows), ROWS)]
    gap = np.full((columns[0].shape[0], 12, 3), 255, np.uint8)
    sheet = np.hstack([part for c in columns for part in (c, gap)][:-1])
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s",
                    f"{sheet.shape[1]}x{sheet.shape[0]}", "-i", "-", out], input=sheet.tobytes(), check=True)
    print(f"{len(swaps)} face changes -> {out} (read down each column)")


if __name__ == "__main__":
    main(*sys.argv[1:4])
