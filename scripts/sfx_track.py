#!/usr/bin/env python3
"""The sound effects of a video as one track, every sound at its exact time.

    python3 scripts/sfx_track.py <out.wav> <capture 1> <tape 1.json> [<capture 2> <tape 2.json> ...]

Studio's sound is not recorded with the picture. Each sound is captured ONCE on its own and placed here:
  1. in Play, in the client: `SfxKit` module -> M.tape(S, part) plays a smack (the sync mark) and then the video's sounds one by one,
     and returns the tape as JSON: {seconds, ceil, order: [[name, slot seconds, measured peak]], cues: [M.list(S)...], parts}
  2. capture Studio's audio while it plays, one capture per part (docs/recording.md, "Sound")
Same times, volumes, sides and pitches as in Studio. Nothing gets louder than the ceiling, also where sounds overlap."""
import json
import subprocess
import sys
from pathlib import Path

import numpy as np

SR, SYNC = 48000, 1.5   # seconds from the smack to the first slot


def load(path):
    raw = subprocess.check_output(["ffmpeg", "-v", "error", "-i", str(path), "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"])
    return np.frombuffer(raw, np.float32).reshape(-1, 2).copy()


def clips(capture, order):
    """{name: samples from its first sound on}"""
    env = np.abs(capture).max(axis=1)
    smack = int(np.argmax(env > 0.3 * env[:SR * 8].max()))
    out, t = {}, SYNC
    for name, slot, _ in order:
        seg = capture[max(0, smack + int((t - 0.15) * SR)): smack + int((t + slot - 0.15) * SR)]
        t += slot
        level = np.abs(seg).max(axis=1) if len(seg) else np.zeros(1)
        if level.max() < 0.004:
            raise SystemExit(f"{name}: silent in the capture. Wait until every sound is loaded and let the capture run to its end.")
        out[name] = seg[max(0, int(np.argmax(level > 0.06 * level.max())) - int(0.005 * SR)):]
    return out


def build(captures, tapes):
    bank, peak, cues = {}, {}, []
    for cap, tape in zip(captures, tapes):
        bank.update(clips(cap, tape["order"]))
        peak.update({n: p for n, _, p in tape["order"]})
        cues += tape["cues"]
    ceil, track = tapes[0]["ceil"], np.zeros((int(tapes[0]["seconds"] * SR), 2), np.float32)
    first = {}
    for c in cues:
        first[c["name"]] = min(first.get(c["name"], 99), c["at"])
    for c in cues:
        clip = bank[c["name"]][int((c["at"] - first[c["name"]]) * SR):]   # a long sound goes on where the last shot left it
        if c["pitch"] != 1:
            x = np.arange(0, len(clip) - 1, c["pitch"])
            clip = np.stack([np.interp(x, np.arange(len(clip)), clip[:, k]) for k in (0, 1)], axis=1).astype(np.float32)
        clip = clip[:int(c["dur"] * SR)].copy()
        fin, fout = int(0.004 * SR), min(int(0.06 * SR), len(clip) // 2)
        clip[:fin] *= np.linspace(0, 1, fin)[:, None][:len(clip)]
        clip[len(clip) - fout:] *= np.linspace(1, 0, fout)[:, None]
        want = min(c["vol"] * peak[c["name"]], ceil)
        clip *= want / max(float(np.abs(clip).max()), 1e-6)
        clip *= np.array([min(1, 1 - c["pan"]), min(1, 1 + c["pan"])], np.float32)   # the far ear gets a little less
        a = int(c["t"] * SR)
        seg = track[a:a + len(clip)]
        seg += clip[:len(seg)]
    over = np.abs(track).max(axis=1)
    if over.max() > ceil:
        n = int(0.01 * SR)
        env = np.lib.stride_tricks.sliding_window_view(np.pad(np.maximum(over, ceil), n, mode="edge"), 2 * n + 1).max(axis=1)
        track *= (ceil / env)[:, None]
    return track


def main(out, *pairs):
    tapes = [json.loads(Path(p).read_text()) for p in pairs[1::2]]
    track = build([load(p) for p in pairs[::2]], tapes)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", str(out)], input=track.tobytes(), check=True)
    for c in sorted((c for t in tapes for c in t["cues"]), key=lambda c: c["t"]):
        a = int(c["t"] * SR)
        print(f"{c['t']:6.2f} {c['name']:12s} {np.abs(track[a:a + int(c['dur'] * SR)]).max():.3f}")
    print(f"{out}: {sum(len(t['cues']) for t in tapes)} sounds")


if __name__ == "__main__":
    if len(sys.argv) < 4 or len(sys.argv) % 2:
        sys.exit(__doc__)
    main(*sys.argv[1:])
