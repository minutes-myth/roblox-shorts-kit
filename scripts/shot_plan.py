"""The shot list of a long video: stories/<slug>/shots.json, planned before anything is built in Studio.

    python3 scripts/shot_plan.py draft stories/<slug>   # timed empty shots from lines.json + words.json
    python3 scripts/shot_plan.py check stories/<slug>   # FAIL = the plan breaks the shot style or the story's scene list
    python3 scripts/shot_plan.py runs  stories/<slug>   # the shots where the narration says somebody runs, for HitCheck.runs in Studio

One shot per sentence. The numbers below are a good start for fast story Shorts: change them for your own pace. One shot =
{t, d, line, says, place, kind, frame, see, event, anim, face, refs, move, tone}. anim = every body movement
the line needs, face = the expression changes, refs = the movements to find a real-life reference for before animating."""
import json
import math
import re
import statistics
import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import story_check
import story_format

TAIL = 0.5          # picture held after the last word
HOOK = (1.5, 4.0)   # the hook line owns one shot
MAX_SHOT, MIN_SHOT = 3.0, 1.2
MIN_SHORT = 0.5     # reactions and inserts may be this short
MEDIAN = (1.5, 2.5)
FIRST_10 = (5, 7)   # shots starting in the first 10 s
MAX_CLOSE = 0.30
FRAMES = ("wide", "mid", "close", "insert")
MAX_TALK, MIN_INSERT = 0.25, 0.12
MAX_STILL, MIN_PULL = 0.05, 0.08
MAX_PAN = 0.08
KINDS = ("action", "reaction", "insert", "flashback", "scale", "talk")
MOVES = ("push", "pull", "track", "pan", "still")
TONES = ("normal", "flashback", "sad", "night")
# the narration says somebody runs: the shot must show a RUN, never a walk
SAYS_RUN = re.compile(r"\b(ran|runs?|running|chas(?:e|es|ed|ing)|sprint\w*|rush(?:ed|es|ing)|dash(?:ed|es|ing)|fled|flee(?:s|ing)?|raced|racing|"
                      r"bolted)\b(?!\s+(?:out of|into|late|low)\b)", re.I)
SHOWS_RUN = re.compile(r"\b(run|runs|running|sprint\w*)\b", re.I)


def _pause(word):
    """How good a cut after this word is: end of a sentence, then a comma."""
    last = word.rstrip("\"'")[-1:]
    return 1.0 if last and last in ".?!" else 0.5 if last and last in ",:;" else 0.0


def _split(words, s, e, limit):
    """Cut [s, e] into as few pieces of at most ~limit as it takes, at word starts, preferring sentence ends."""
    n = max(1, min(len(words), math.ceil(round((e - s) / limit, 6))))
    cuts = [0]
    for k in range(1, n):
        ideal = s + (e - s) * k / n
        best = min(range(cuts[-1] + 1, len(words) - (n - k - 1)),
                   key=lambda i: abs(words[i]["s"] - ideal) - _pause(words[i - 1]["w"]))
        cuts.append(best)
    cuts.append(len(words))
    times = [s] + [words[i]["s"] for i in cuts[1:-1]] + [e]
    return [(times[k], times[k + 1], words[cuts[k]:cuts[k + 1]]) for k in range(n)]


def draft(lines, words):
    shots = []
    for i, line in enumerate(lines):
        s = 0.0 if i == 0 else line["s"]
        e = lines[i + 1]["s"] if i + 1 < len(lines) else line["e"] + TAIL
        mine = [w for w in words if line["s"] - 0.001 <= w["s"] < (e if i + 1 < len(lines) else e + 1)]
        for a, b, said in _split(mine, s, e, HOOK[1] if i == 0 else MAX_SHOT):
            shots.append(dict(t=round(a, 2), d=round(round(b, 2) - round(a, 2), 2), line=line["n"],
                              says=" ".join(w["w"] for w in said), place="", kind="", frame="", see="",
                              event="", anim="", face="", refs=[], move="push", tone="normal"))
    return shots


def scene_fails(shots, scenes):
    """The shots may only show the story's scenes, in order, each one from the line that takes us there. A shot's place starts with its scene name ("library table")."""
    if not scenes:
        return [("FAIL", "no scene list: add 'scenes:' to story.md (story-writing skill, Scene logic)")]
    unknown, early, order, at = [], [], [], 0
    for i, sh in enumerate(shots):
        place = sh.get("place", "").lower()
        if not place:
            continue
        names = [n.lower() for n, _ in scenes]
        hits = [k for k, n in enumerate(names) if place == n or place.startswith(n + " ")]
        if not hits:
            unknown.append(i)
            continue
        longest = max(len(names[k]) for k in hits)
        hits = [k for k in hits if len(names[k]) == longest]
        if at in hits:
            k = at
        elif at + 1 in hits:
            k = at = at + 1
        else:
            order.append(i)
            continue
        if sh.get("line", 0) < scenes[k][1]:
            early.append(i)
    out = []
    for bad, msg in ((unknown, "places not in the scene list"), (order, "places out of the scene list's order"),
                     (early, "a new place shown before the narration takes us there")):
        if bad:
            out.append(("FAIL", f"{msg}: " + ", ".join(f"#{i}" for i in bad[:8]) + (" ..." if len(bad) > 8 else "")))
    return out


def check(shots, lines, scenes=None):
    out = []

    def fail(msg):
        out.append(("FAIL", msg))

    if not shots:
        fail("no shots")
        return out
    n = len(shots)

    def where(bad):
        return ", ".join(f"#{i}" for i in bad[:8]) + (" ..." if len(bad) > 8 else "")

    bad = [i for i, s in enumerate(shots) if not (all(s.get(k) for k in ("place", "see", "event", "anim", "face", "refs"))
           and s.get("kind") in KINDS and s.get("frame") in FRAMES and s.get("move") in MOVES and s.get("tone") in TONES)]
    if bad:
        fail(f"{len(bad)} shots not filled in (place, kind, frame, see, event, anim, face, refs, move, tone): {where(bad)}")
    if sum(s.get("line") == lines[0]["n"] for s in shots) != 1 or not HOOK[0] <= shots[0]["d"] <= HOOK[1]:
        fail(f"the hook line needs exactly one shot of {HOOK[0]}-{HOOK[1]} s")
    bad = [i for i, s in enumerate(shots) if i and s["d"] > MAX_SHOT]
    if bad:
        fail(f"shots longer than {MAX_SHOT} s: {where(bad)}")
    bad = [i for i, s in enumerate(shots)
           if i and s["d"] < (MIN_SHORT if s.get("kind") in ("reaction", "insert") else MIN_SHOT)]
    if bad:
        fail(f"shots shorter than {MIN_SHOT} s (reactions and inserts {MIN_SHORT} s): {where(bad)}")
    med = statistics.median(s["d"] for s in shots)
    if not MEDIAN[0] <= med <= MEDIAN[1]:
        fail(f"median shot {med:.2f} s, must be {MEDIAN[0]}-{MEDIAN[1]} s")
    bad = [i for i in range(1, n) if abs(shots[i - 1]["t"] + shots[i - 1]["d"] - shots[i]["t"]) > 0.05]
    if shots[0]["t"] > 0.05:
        bad.insert(0, 0)
    if bad:
        fail(f"gap or overlap in the timeline before: {where(bad)}")
    end, spoken = shots[-1]["t"] + shots[-1]["d"], lines[-1]["e"]
    if end < spoken - 0.05:
        fail(f"the plan ends at {end:.1f} s but the narration ends at {spoken:.1f} s (re-draft after a new read)")
    early = sum(s["t"] < 10 for s in shots)
    if end > 10 and not FIRST_10[0] <= early <= FIRST_10[1]:
        fail(f"{early} shots in the first 10 s, need {FIRST_10[0]}-{FIRST_10[1]}")
    close = sum(s.get("frame") == "close" for s in shots)
    if close > MAX_CLOSE * n:
        fail(f"{close}/{n} close-up shots, max {MAX_CLOSE:.0%} (medium is the default)")
    bad = [i for i, s in enumerate(shots) if SAYS_RUN.search(s.get("says") or "") and not SHOWS_RUN.search(s.get("anim") or "")]
    if bad:
        fail(f"the narration says running or chasing but 'anim' does not say run (a walk is wrong there): {where(bad)}")
    missing = sorted({l["n"] for l in lines} - {s.get("line") for s in shots})
    if missing:
        fail(f"narration lines with no shot: {missing[:8]}")

    bad = [i for i in range(1, n) if shots[i]["see"] and all(shots[i][k] == shots[i - 1][k] for k in ("place", "see", "kind"))]
    if bad:
        fail(f"neighbouring shots look alike (same place, see and kind): {where(bad)}")

    kinds, moves = Counter(s["kind"] for s in shots), Counter(s["move"] for s in shots)
    if kinds["talk"] > MAX_TALK * n:
        fail(f"{kinds['talk']}/{n} stand-and-talk shots, max {MAX_TALK:.0%}")
    if kinds["insert"] < MIN_INSERT * n:
        fail(f"{kinds['insert']}/{n} insert shots (object close-ups), need {MIN_INSERT:.0%}")
    if moves["still"] > MAX_STILL * n:
        fail(f"{moves['still']}/{n} still shots, max {MAX_STILL:.0%}")
    if moves["pull"] < MIN_PULL * n:
        fail(f"{moves['pull']}/{n} pull-out shots, need {MIN_PULL:.0%}")
    if moves["pan"] > MAX_PAN * n:
        fail(f"{moves['pan']}/{n} pan shots, max {MAX_PAN:.0%}")
    bad = [i for i, s in enumerate(shots) if s["kind"] == "flashback" and s.get("tone") == "normal"]
    if bad:
        fail(f"flashback shots need another colour tone: {where(bad)}")
    lost = {l["n"] for l in lines if l.get("marker") == "all-lost"}
    if lost and not any(s["line"] in lost and s.get("tone") != "normal" for s in shots):
        fail("the all-lost moment needs a colour change (tone sad or night)")
    if scenes is not None:
        out += scene_fails(shots, scenes)
    return out


def runs(shots):
    """Shots whose words say running or chasing, as the Luau list HitCheck.runs(S, list) takes."""
    hit = [s for s in shots if SAYS_RUN.search(s.get("says") or "")]
    return "{" + ", ".join(f"{{{s['t']}, {round(s['t'] + s['d'], 2)}}}" for s in hit) + "}"


def main(argv):
    if len(argv) != 2 or argv[0] not in ("draft", "check", "runs"):
        print(__doc__)
        return 2
    folder = Path(argv[1])
    lines = json.loads((folder / "lines.json").read_text())
    path = folder / "shots.json"
    if argv[0] == "draft":
        if path.exists():
            print(f"{path} exists; move it away first (planned shots are never overwritten)")
            return 1
        shots = draft(lines, json.loads((folder / "words.json").read_text()))
        path.write_text("[\n" + ",\n".join(json.dumps(s, ensure_ascii=False) for s in shots) + "\n]\n")
        print(f"{len(shots)} shots -> {path}")
        return 0
    shots = json.loads(path.read_text())
    if argv[0] == "runs":
        print(runs(shots))
        return 0
    story_md = folder / "story.md"
    scenes, problems = story_check.scene_list(story_format.parse(story_md.read_text())) if story_md.exists() else ([], [])
    res = [("FAIL", f"story.md: {m}") for m in problems if story_md.exists() and scenes] + check(shots, lines, scenes)
    for level, msg in res:
        print(f"{level}  {msg}")
    if not res:
        print(f"PASS  {len(shots)} shots, {len({s['place'] for s in shots})} places")
    return 1 if res else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
