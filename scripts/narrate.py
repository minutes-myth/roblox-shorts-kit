#!/usr/bin/env python3
"""The narration of a story: one voice reads the whole script, then every word gets its time. Those times drive everything built later.

    python3 scripts/narrate.py stories/<slug>                      Fish Audio reads it (voice id in channel.json, FISH_API_KEY in .env)
    python3 scripts/narrate.py stories/<slug> --audio me.m4a       your own recording, or audio from any other tool
    options: --plain (ignore delivery.json)   --name take-2 (also keeps this take in outbox/takes/<slug>/)

Emotion per line, only where it is needed: stories/<slug>/delivery.json, e.g. {"1": "[shocked]", "9": "[whispering]"}.
Writes voice.wav, words.json, lines.json and narration.json. A new take replaces the last one: --name keeps the ones you like.
Commas, full stops and "..." in the script make the pauses. Never prints a key."""
import argparse
import difflib
import json
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import channel as CH
import story_format as SF
import voice_clean

ROOT = Path(__file__).resolve().parent.parent
ONES = "zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen".split()
TENS = "_ _ twenty thirty forty fifty sixty seventy eighty ninety".split()


# ---- what the voice is sent

def request_text(story, tags):
    odd = set(tags) - {str(l.n) for l in story.lines}
    if odd:
        raise ValueError(f"delivery.json names lines that don't exist: {sorted(odd)}")
    return " ".join((tags.get(str(l.n), "") + " " + l.text).strip() for l in story.lines)


def speakable(text):
    """Words Fish misreads, respelled for the voice only (the captions keep the script's spelling)."""
    text = re.sub(r"\b(?:MON|TUES|WEDNES|THURS|FRI|SATUR|SUN)DAYS?\b", lambda m: m[0].capitalize(), text)
    return re.sub(r"\bshh+\b", lambda m: "SHUSHHH" if m[0].isupper() else m[0][0] + "hushhh", text, flags=re.I)


def fish_keys(env=ROOT / ".env"):
    rows = env.read_text().splitlines() if env.exists() else []
    return [l.split("=", 1)[1].strip() for l in rows if l.startswith("FISH_API_KEY") and "=" in l and l.split("=", 1)[1].strip()]


def fish(text, settings, keys=None, post=None):
    """The audio Fish Audio returns. Tries the next key when one has no credit (402) or is busy (429)."""
    if not settings["voice"]:
        sys.exit('No narrator chosen: put a Fish Audio voice id in channel.json ("voice"), or use --audio with your own recording.')
    keys = fish_keys() if keys is None else keys
    if not keys:
        sys.exit("FISH_API_KEY is empty in .env (get one at https://fish.audio/app/api-keys), or use --audio with your own recording.")
    if post is None:
        import requests
        post = requests.post
    for k in keys:
        r = post("https://api.fish.audio/v1/tts", headers={"Authorization": f"Bearer {k}", "model": settings["fish_model"]},
                 json={"text": speakable(text), "reference_id": settings["voice"], "format": "wav"}, timeout=600)
        if r.status_code == 200:
            return r.content
        if r.status_code not in (402, 429):
            break
    sys.exit(f"Fish Audio answered {r.status_code}: {r.text[:200]}")


# ---- the time of every word

def norm(w):
    return re.sub(r"[^a-z0-9]", "", w.lower())


def num_words(n):
    if n < 20:
        return [ONES[n]]
    if n < 100:
        return [TENS[n // 10]] + ([ONES[n % 10]] if n % 10 else [])
    if 1100 <= n <= 1999 or 2010 <= n <= 2099:   # years
        hi, lo = divmod(n, 100)
        return num_words(hi) + (["hundred"] if lo == 0 else ["oh"] + num_words(lo) if lo < 10 else num_words(lo))
    big, unit = (1000, "thousand") if n >= 1000 else (100, "hundred")
    a, b = divmod(n, big)
    return num_words(a) + [unit] + (num_words(b) if b else [])


def as_said(word):
    """The written form -> the words a narrator says ("$4" -> four dollars, "20" -> twenty)"""
    m = re.fullmatch(r"\$(\d{1,4})", re.sub(r"[^\w$]", "", word))
    if m:
        return num_words(int(m.group(1))) + ["dollars"]
    d = norm(word)
    return num_words(int(d)) if d.isdigit() and len(d) <= 4 else [d]


def align(script, heard):
    """heard = [(word, start, end)] -> (words.json rows, script words not heard, heard words that are not in the script).
    A word split or joined differently still matches; a word nobody heard gets a time between its neighbours."""
    want = [(p, k) for k, w in enumerate(script) for p in as_said(w)]
    got = []
    for k, (w, a, b) in enumerate(heard):
        parts = as_said(w)
        step = (b - a) / len(parts)
        got += [(p, k, a + step * q, a + step * (q + 1)) for q, p in enumerate(parts)]
    A, B = [x[0] for x in want], [x[0] for x in got]
    span, used = [None] * len(A), set()
    for op, i, i2, j, j2 in difflib.SequenceMatcher(None, A, B, autojunk=False).get_opcodes():
        while op in ("equal", "replace") and i < i2 and j < j2:
            if A[i] == B[j]:
                span[i] = got[j][2:]; used.add(j); i += 1; j += 1
            elif j + 1 < j2 and A[i] == B[j] + B[j + 1]:
                span[i] = (got[j][2], got[j + 1][3]); used |= {j, j + 1}; i += 1; j += 2
            elif i + 1 < i2 and A[i] + A[i + 1] == B[j]:
                mid = (got[j][2] + got[j][3]) / 2
                span[i], span[i + 1] = (got[j][2], mid), (mid, got[j][3]); used.add(j); i += 2; j += 1
            else:
                break
    t = [None] * len(script)
    for (_, k), x in zip(want, span):
        if x:
            t[k] = (min(t[k][0], x[0]), max(t[k][1], x[1])) if t[k] else tuple(x)
    missing = [script[k] for k, x in enumerate(t) if x is None]
    extra = [heard[k][0] for k in sorted({x[1] for j, x in enumerate(got) if j not in used and x[0]} - {got[j][1] for j in used})]
    i = 0
    while i < len(t):
        if t[i] is None:
            j = next((q for q in range(i, len(t)) if t[q]), len(t))
            a = t[i - 1][1] if i else 0.0
            b = t[j][0] if j < len(t) else (heard[-1][2] if heard else a + 0.3 * (j - i))
            step = max(b - a, 0.0) / (j - i + 1)
            for k in range(i, j):
                t[k] = (a + step * (k - i + 0.2), a + step * (k - i + 1))
            i = j
        i += 1
    return [dict(w=w, s=round(t[k][0], 3), e=round(t[k][1], 3), i=k) for k, w in enumerate(script)], missing, extra


def line_spans(story, rows):
    out, k = [], 0
    for l in story.lines:
        w = rows[k:k + l.words]
        k += l.words
        out.append(dict(n=l.n, text=l.text, marker=l.marker, s=w[0]["s"], e=w[-1]["e"]))
    return out


def whisper(wav):
    import numpy as np
    from faster_whisper import WhisperModel
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(wav), "-ac", "1", "-ar", "16000", "-f", "f32le", "-"], capture_output=True, check=True).stdout
    segs, _ = WhisperModel("small.en", device="cpu", compute_type="int8").transcribe(np.frombuffer(raw, np.float32), word_timestamps=True, language="en")
    return [(w.word.strip(), w.start, w.end) for s in segs for w in s.words]


# ---- any audio -> the story's voice

def finish(folder, story, audio, settings, transcribe=whisper):
    trim = "silenceremove=start_periods=1:start_threshold=-50dB:start_silence=0.05"
    voice = folder / "voice.wav"
    with tempfile.TemporaryDirectory() as tmp:
        loud = Path(tmp) / "a.wav"
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(audio), "-af", f"{trim},areverse,{trim},areverse,loudnorm=I=-16:TP=-1.5:LRA=7",
                        "-ar", "44100", "-ac", "1", "-c:a", "pcm_s16le", str(loud)], check=True)
        voice_clean.main(str(loud), str(voice))   # the hiss in the pauses
    script = SF.spoken(story).split()
    rows, missing, extra = align(script, transcribe(voice))
    secs = float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(voice)]))
    lo, hi = settings["seconds"]
    info = dict(seconds=round(secs, 1), words=len(script), words_per_minute=round(len(script) / secs * 60), voice=settings["voice"] or "own recording",
                length="OK" if lo <= secs <= hi else f"outside {lo}-{hi} s", not_heard=missing, extra=extra)
    for name, data in (("words", rows), ("lines", line_spans(story, rows)), ("narration", info)):
        (folder / f"{name}.json").write_text(json.dumps(data, indent=1, ensure_ascii=False))
    return info


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("story")
    ap.add_argument("--audio")
    ap.add_argument("--plain", action="store_true")
    ap.add_argument("--name")
    a = ap.parse_args(argv)
    folder, settings = Path(a.story), CH.load()
    story = SF.parse((folder / "story.md").read_text())
    if story.errors:
        sys.exit("story.md: " + "; ".join(story.errors))
    tags = folder / "delivery.json"
    with tempfile.TemporaryDirectory() as tmp:
        src = Path(a.audio) if a.audio else Path(tmp) / "fish.wav"
        if not a.audio:
            src.write_bytes(fish(request_text(story, json.loads(tags.read_text()) if tags.exists() and not a.plain else {}), settings))
        info = finish(folder, story, src, settings)
    print(json.dumps(info, indent=1, ensure_ascii=False))
    if a.name:
        keep = ROOT / "outbox/takes" / folder.resolve().name
        keep.mkdir(parents=True, exist_ok=True)
        for f in ("voice.wav", "words.json", "lines.json", "narration.json"):
            shutil.copy(folder / f, keep / f"{a.name}.{f}")
        print("kept in", keep)


if __name__ == "__main__":
    main()
