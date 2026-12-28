"""Reader for stories/<slug>/story.md. The checker, the narration and the shot plan all use it. Any niche: nothing here knows what
your stories are about.

    # Title = the hook
    kind: comedy                         (your niche, free words)
    logline: the whole story in one sentence
    mc: Name | who they are | tag: what you recognise them by
    cast: Name | description; Name | description
    scenes: hallway; bus stop @ "ran to the bus stop"      (every place in order, each with the narration words that take us there)
    props: the umbrella, a tiny bell                       (things that get a close shot)
    shape / ending: backfire / his                         (rotate both, see the story-writing skill)
    want / belief / gag / debate: ...                      (the spine, same skill)
    plants: what (plant L3 -> payoff L13); ...
    ## Narration
    {hook} One sentence per line. A leading {name} marks a jolt (names: the skill's references/jolts.md).
Problems never raise: they land in Story.errors."""
import re
from dataclasses import dataclass, field
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
JOLTS = ROOT / ".claude/skills/story-writing/references/jolts.md"
REQUIRED = ("logline", "mc")
TEXT = ("kind", "logline", "shape", "ending", "want", "belief", "gag", "debate")
MARK = re.compile(r"^\{([a-z][a-z-]*)\}\s*")
SPEAKER = re.compile(r"^([A-Z][A-Za-z]+):\s+")   # MIRA: "line"  (the tag is not spoken)
PLANT = re.compile(r"^(.*?)\s*\(\s*plant\s+L(\d+)\s*->\s*payoff\s+L(\d+)\s*\)$", re.I)


def load_jolts(path=JOLTS):
    return [m.group(1).strip() for m in re.finditer(r"^## +(\S+)\s*$", Path(path).read_text(), re.M)]


@dataclass
class Line:
    n: int
    text: str
    marker: str | None
    words: int
    start_word: int
    speaker: str | None = None


@dataclass
class Story:
    title: str = ""
    kind: str = ""
    logline: str = ""
    shape: str = ""
    ending: str = ""
    want: str = ""
    belief: str = ""
    gag: str = ""
    debate: str = ""
    mc: dict = field(default_factory=dict)
    cast: list = field(default_factory=list)
    scenes: list = field(default_factory=list)   # dict(place, move): the narration words that take us to that place
    props: list = field(default_factory=list)
    plants: list = field(default_factory=list)
    lines: list = field(default_factory=list)
    errors: list = field(default_factory=list)


def _person(s):
    parts = [p.strip() for p in s.split("|")]
    d = dict(name=parts[0], desc=parts[1] if len(parts) > 1 else "")
    tag = next((p for p in parts[2:] if p.lower().startswith("tag:")), "")
    if tag:
        d["tag"] = tag[4:].strip()
    return d


def _header(s, k, v):
    if k in TEXT:
        setattr(s, k, v.lower() if k in ("shape", "ending") else v)
    elif k == "mc":
        s.mc = _person(v)
    elif k == "cast":
        s.cast = [_person(c) for c in v.split(";") if c.strip()]
    elif k == "props":
        s.props = [p.strip() for p in v.split(",") if p.strip()]
    elif k == "scenes":
        for part in v.split(";"):
            place, _, move = part.partition("@")
            if place.strip():
                s.scenes.append(dict(place=place.strip(), move=move.strip().strip('"')))
    elif k == "plants":
        for p in (p.strip() for p in v.split(";")):
            m = PLANT.match(p)
            if m:
                s.plants.append(dict(what=m.group(1), plant_line=int(m.group(2)), payoff_line=int(m.group(3))))
            elif p:
                s.errors.append(f"plant not understood: '{p}' (write: what (plant L4 -> payoff L28))")


def parse(text, jolts=None):
    jolts = load_jolts() if jolts is None else jolts
    s = Story()
    head, sep, body = text.partition("## Narration")
    for raw in head.splitlines():
        l = raw.strip()
        if l.startswith("# ") and not s.title:
            s.title = l[2:].strip()
            continue
        k, colon, v = l.partition(":")
        if colon and v.strip():
            _header(s, k.strip().lower(), v.strip())
    if not s.title:
        s.errors.append("missing '# Title' line")
    s.errors += [f"missing '{k}:' line" for k in REQUIRED if not getattr(s, k)]
    if not sep:
        s.errors.append("missing '## Narration' section")
        return s
    names = {p["name"].lower() for p in [s.mc, *s.cast] if p.get("name")}
    w = 0
    for l in (raw.strip() for raw in body.splitlines()):
        if not l:
            continue
        n = len(s.lines) + 1
        m = MARK.match(l)
        marker = m.group(1) if m else None
        if marker and marker not in jolts:
            s.errors.append(f"line {n}: unknown jolt '{{{marker}}}' (add it to references/jolts.md first)")
        t = l[m.end():] if m else l
        sp = SPEAKER.match(t)
        if sp and sp.group(1).lower() in names:
            t = t[sp.end():]
        else:
            sp = None
        s.lines.append(Line(n, t, marker, len(t.split()), w, sp.group(1) if sp else None))
        w += len(t.split())
    if not s.lines:
        s.errors.append("the narration is empty")
    return s


def spoken(story):
    return " ".join(l.text for l in story.lines)
