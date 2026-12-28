"""One-word-at-a-time captions: each word pops in at its time, white with a thick dark outline,
top centre of the 1080x1440 frame, held until the next word (never longer than MAX_HOLD).
    python3 scripts/captions.py words.json out.ass [end_seconds]
words.json = [{"w": "My", "t": 0.05}, ...]  (or [["My", 0.05], ...])"""
import json
import sys
from pathlib import Path

FONT_DIR = Path(__file__).resolve().parent.parent / "assets/fonts"
FONT = "Luckiest Guy"
MAX_HOLD = 0.7
SIZE, OUTLINE, TOP = 112, 8, 200   # px in the 1080x1440 frame; TOP = caption centre from the top edge


def ass_time(t):
    cs = round(t * 100)
    return f"{cs // 360000}:{cs // 6000 % 60:02d}:{cs // 100 % 60:02d}.{cs % 100:02d}"


def events(words, end):
    out = []
    for i, (w, t) in enumerate(words):
        nxt = words[i + 1][1] if i + 1 < len(words) else min(end, t + MAX_HOLD)
        out.append({"text": w.upper(), "start": t, "end": min(nxt, t + MAX_HOLD)})
    return out


def to_ass(words, end):
    head = (
        "[Script Info]\nScriptType: v4.00+\nPlayResX: 1080\nPlayResY: 1440\nWrapStyle: 2\n\n"
        "[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, "
        "Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding\n"
        f"Style: Word,{FONT},{SIZE},&H00FFFFFF,&H00FFFFFF,&H00201418,&H64000000,0,0,0,0,100,100,2,0,1,{OUTLINE},3,5,40,40,0,1\n\n"
        "[Events]\nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\n"
    )
    lines = []
    for e in events(words, end):
        pop = r"{\pos(540," + str(TOP) + r")\fscx70\fscy70\t(0,90,\fscx112\fscy112)\t(90,160,\fscx100\fscy100)}"
        lines.append(f"Dialogue: 0,{ass_time(e['start'])},{ass_time(e['end'])},Word,,0,0,0,,{pop}{e['text']}")
    return head + "\n".join(lines) + "\n"


def load_words(p):
    raw = json.loads(Path(p).read_text())
    # narration.py words.json = {w, s (start), e (end)}; older files used {w, t}
    return [(w["w"], float(w["t"] if "t" in w else w["s"])) if isinstance(w, dict) else (w[0], float(w[1])) for w in raw]


if __name__ == "__main__":
    words = load_words(sys.argv[1])
    end = float(sys.argv[3]) if len(sys.argv) > 3 else words[-1][1] + MAX_HOLD
    Path(sys.argv[2]).write_text(to_ass(words, end))
    print(f"{len(words)} words -> {sys.argv[2]}")
