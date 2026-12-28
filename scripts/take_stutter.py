"""Longest run of repeated frames per second of a 60 fps clip (something should move in every shot)."""
import subprocess, sys
import numpy as np

W, H = 270, 360
p = subprocess.Popen(["ffmpeg", "-v", "error", "-i", sys.argv[1], "-vf", f"scale={W}:{H}", "-f", "rawvideo", "-pix_fmt", "gray", "-"], stdout=subprocess.PIPE)
prev, i, run, runs = None, 0, 0, []
while True:
    b = p.stdout.read(W * H)
    if len(b) < W * H:
        break
    a = np.frombuffer(b, np.uint8).astype(np.int16)
    if prev is not None and (np.abs(a - prev) > 6).sum() < 8:
        run += 1
    else:
        if run >= 6:  # 0.1 s or more without change
            runs.append((round((i - run) / 60, 2), round(run / 60, 2)))
        run = 0
    prev, i = a, i + 1
print(f"{sys.argv[1]}: {len(runs)} pauses of 0.1 s+ (start, length):", runs)
