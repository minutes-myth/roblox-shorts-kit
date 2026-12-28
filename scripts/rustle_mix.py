"""Lay clothes rustles under a sound track, for close shots where someone moves.
    python3 scripts/rustle_mix.py <in.wav> <cues.json> <out.wav>
cues.json: [[time, strength 0..1, who], ...] from `stage:rustles(length)` in Studio (FilmKit).
The cloth sound is made here from soft noise: small moves are short, big moves longer and a little louder."""
import json, subprocess, sys
from pathlib import Path

import numpy as np

SR = 48000


def load(f):
    raw = subprocess.check_output(["ffmpeg", "-v", "error", "-i", str(f), "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"])
    return np.frombuffer(raw, np.float32).reshape(-1, 2).copy()


def rustle(strength, seed):
    """Folds of cloth rubbing: a few soft overlapping strokes of hiss between about 700 and 6000 Hz, loudest = 1"""
    r = np.random.default_rng(seed)
    n = int(SR * (0.16 + 0.26 * strength))
    f = np.fft.rfftfreq(n, 1 / SR)
    band = 1 / (1 + (700 / np.maximum(f, 1)) ** 4) / (1 + (f / 4200) ** 3)
    hiss = np.stack([np.fft.irfft(np.fft.rfft(r.standard_normal(n)) * band, n) for _ in range(2)], 1)
    hiss += hiss.mean(1, keepdims=True)                    # mostly in the middle
    x, env = np.linspace(0, 1, n), np.zeros(n)
    for c in np.sort(r.uniform(0.2, 0.75, 2 + round(2 * strength))):
        env += r.uniform(0.5, 1) * np.exp(-((x - c) / r.uniform(0.06, 0.13)) ** 2)
    clip = hiss * (env * np.sin(np.pi * x) ** 0.7)[:, None]
    return (clip / np.abs(clip).max()).astype(np.float32)


def lay(track, cues):
    for i, (t, strength, _who) in enumerate(cues):
        seg = track[int(t * SR):]
        clip = rustle(strength, i) * (0.055 + 0.065 * strength)
        seg[: len(clip)] += clip[: len(seg)]


def main(inp, cues, out):
    track, cues = load(inp), json.loads(Path(cues).read_text())
    lay(track, cues)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", str(out)], input=track.tobytes(), check=True)
    print("rustles laid:", len(cues), "->", out)


if __name__ == "__main__":
    main(*sys.argv[1:4])
