"""Silence the hiss and hum a generated voice leaves in the pauses of a narration. narrate.py does this by itself.

  python3 scripts/voice_clean.py <in.wav> <out.wav>

Only the gaps between words change: they fade to silence. Words and timing stay sample for sample, so words.json still fits.
"""
import sys, wave
import numpy as np

OPEN = -50.0                             # dB: anything louder is voice (Fish's pause noise sits near -67, peaks near -55)
LEAD, HOLD, FADE = 0.02, 0.04, 0.03      # seconds kept before a sound, kept after it, and the length of each fade


def clean(x, sr):
    """x: mono float samples. Returns a copy with the gaps faded to silence."""
    hop = int(sr * 0.005)
    n = -(-len(x) // hop)
    pad = np.pad(x, (0, n * hop - len(x)))
    db = 20 * np.log10(np.sqrt(np.mean(pad.reshape(n, hop) ** 2, axis=1)) + 1e-9)
    voice = np.flatnonzero(db > OPEN)
    if not len(voice):
        return x.copy()
    gain = np.zeros(len(x))
    cuts = np.flatnonzero(np.diff(voice) * hop > (LEAD + HOLD + 2 * FADE) * sr)
    starts = np.r_[voice[0], voice[cuts + 1]] * hop - int(LEAD * sr)
    ends = (np.r_[voice[cuts], voice[-1]] + 1) * hop + int(HOLD * sr)
    f = int(FADE * sr)
    ramp = 0.5 - 0.5 * np.cos(np.pi * np.arange(f) / f)
    for s, e in zip(starts, ends):
        gain[max(s, 0):min(e, len(x))] = 1
        a = max(s - f, 0)
        gain[a:max(s, 0)] = np.maximum(gain[a:max(s, 0)], ramp[f - (max(s, 0) - a):])
        b = min(e + f, len(x))
        if b > e:
            gain[e:b] = np.maximum(gain[e:b], ramp[::-1][:b - e])
    return x * gain


def main(src, dst):
    with wave.open(src) as w:
        p = w.getparams()
        if p.sampwidth != 2 or p.nchannels != 1:
            raise SystemExit("expected a mono 16-bit wav")
        x = np.frombuffer(w.readframes(p.nframes), np.int16)
    y = np.round(clean(x.astype(float) / 32768, p.framerate) * 32768).astype(np.int16)
    with wave.open(dst, "wb") as w:
        w.setparams(p); w.writeframes(y.tobytes())
    print(f"{dst}: {np.mean(y != x) * 100:.0f}% of samples changed (pauses only), length {len(y) / p.framerate:.2f} s")


if __name__ == "__main__":
    main(*sys.argv[1:3])
