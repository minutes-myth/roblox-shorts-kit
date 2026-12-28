#!/usr/bin/env python3
"""Cut one take out of a raw rotated-monitor Studio recording and encode the clean 3:4 picture.

Before the take the screen shows a solid MAGENTA card for ~1 s (TakeKit, docs/recording.md). This script
  1. finds the first frames with a big magenta area and takes their bounding box = the exact 3:4 device frame,
  2. finds the LAST magenta frame (60 fps scan) = take start,
  3. crops that box (made exactly 3:4, even), scales to 1080x1440 (lanczos), 60 fps, trims <duration> s from the take start.
Works whatever Studio's panels, margins or window size are. Usage:
  python3 scripts/crop_take.py <raw.mp4> <duration_s> <out.mp4> [search_from_s]
Prints JSON {box, take_start, ...}; exit 1 if no calibration card is found."""
import json, subprocess, sys
import numpy as np

raw, dur, out = sys.argv[1], float(sys.argv[2]), sys.argv[3]
after = float(sys.argv[4]) if len(sys.argv) > 4 else 0.0  # several takes in one recording: look for the card from here on
info = subprocess.check_output(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=width,height,r_frame_rate", "-of", "json", raw])
st = json.loads(info)["streams"][0]
W, H = st["width"], st["height"]
SC = 4  # scan at 1/4 size
sw, sh = W // SC, H // SC
p = subprocess.Popen(["ffmpeg", "-v", "error", "-ss", f"{after:.3f}", "-i", raw, "-vf", f"scale={sw}:{sh},fps=60", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], stdout=subprocess.PIPE)
fsz = sw * sh * 3
i, first, last, box = 0, None, None, None
min_area = sw * sh * 0.15
while True:
    buf = p.stdout.read(fsz)
    if len(buf) < fsz:
        break
    a = np.frombuffer(buf, np.uint8).reshape(sh, sw, 3).astype(np.int16)
    mask = (a[..., 0] > 170) & (a[..., 2] > 170) & (a[..., 1] < 110)
    if mask.sum() > min_area:
        if first is None:
            ys, xs = np.where(mask)
            box = (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)
            first = i
        last = i
    elif last is not None and i - last > 30:
        break  # card is over and we are well past it
    i += 1
p.stdout.close(); p.terminate()
if first is None:
    print("no magenta calibration card found (show the magenta card before the take, docs/recording.md)"); sys.exit(1)
x0, y0, x1, y1 = [v * SC for v in box]
bw, bh = x1 - x0, y1 - y0
# the card fills the 3:4 device frame; make it exactly 3:4 inside what was measured (trim 2 px of edge blur)
x0 += 2; y0 += 2; bw -= 4; bh -= 4
if bw * 4 > bh * 3:
    nw = bh * 3 // 4; x0 += (bw - nw) // 2; bw = nw
else:
    nh = bw * 4 // 3; y0 += (bh - nh) // 2; bh = nh
bw -= bw % 2; bh -= bh % 2
start = after + (last + 1) / 60.0
print(json.dumps({"raw": [W, H], "box": [x0, y0, bw, bh], "card_frames": [first, last], "take_start": round(start, 3)}))
subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", f"{start:.3f}", "-i", raw, "-t", f"{dur:.3f}",
                "-vf", f"crop={bw}:{bh}:{x0}:{y0},scale=1080:1440:flags=lanczos,fps=60", "-an", "-c:v", "libx264", "-preset", "veryfast", "-crf", "17", "-pix_fmt", "yuv420p", out], check=True)
print("wrote", out)
