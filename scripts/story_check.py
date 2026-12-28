#!/usr/bin/env python3
"""Checks a story before it is voiced. Works for every niche; the word budget comes from channel.json. The checks are the minimum:
your own read decides whether a story is good.

    python3 scripts/story_check.py stories/<slug>/story.md

FAIL = fix it. WARN = look at it, then decide. What each check means: the story-writing skill."""
import argparse
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import channel as CH
import ideas
import story_format as SF

HOOK_WORDS, LINE_WORDS, GAP, FIRST_JOLT, ASK_WORDS = 12, 16, 35, 25, 8
SOUNDS = set("""clack kaboom pow wham whoosh swoosh beep boop vroom splat thud kerplunk achoo zzz haha hahaha hehe lol brrr bzz pew zap
boing ribbit woof meow oink quack ding-dong""".split())
LOOP = re.compile(r"\b(until|but then|or so i thought|i had no idea|little did|that was (when|the moment)|then i (saw|noticed)|i should have|"
                  r"wait|one problem|except)\b", re.I)
TURN = re.compile(r"\b(but|until|instead|only|except|actually|turned out|suddenly|wrong|unless|however|somehow|never|so)\b", re.I)
INTRO = re.compile(r"^(my name is|i'm [A-Z]\w+\.|i am [A-Z]\w+\.|this is [A-Z]\w+\.|meet )", re.I)
GOING = set("""walk walked walking go goes going went run ran running follow followed headed leave left leaving drive drove ride rode carried
dragged led took climbed came come moved raced chased sneaked slid flew fell jumped""".split())
FILLER = set("the a an her his my our their at on in of to".split())


def toks(t):
    return re.findall(r"[a-z0-9']+", t.lower().replace("’", "'"))


def keys(t):
    return {w[:-2] if w.endswith("'s") else w.rstrip("s") for w in toks(t) if w not in ideas.STOP and len(w) > 3}


def scene_list(story):
    """(scenes, problems): scenes = [(place, line that takes us there)]. The first is line 1, every later one quotes the narration."""
    if not story.scenes:
        return [], ["add 'scenes:' (every place in order, e.g. scenes: library; library steps @ \"words that take us there\")"]
    scenes, problems, at = [], [], 1
    for i, sc in enumerate(story.scenes):
        if i:
            want = toks(sc["move"])
            said = lambda l: any(toks(l.text)[k:k + len(want)] == want for k in range(len(toks(l.text))))
            line = next((l for l in story.lines if want and said(l)), None)
            if not want:
                problems.append(f"'{sc['place']}' has no move words: write {sc['place']} @ \"the words that take us there\"")
            elif line is None:
                problems.append(f"'{sc['place']}': \"{sc['move']}\" is not in the narration")
            elif line.n < at:
                problems.append(f"'{sc['place']}' (line {line.n}) is out of order: list the scenes as the narration goes")
            else:
                at = line.n
        scenes.append((sc["place"], at))
    return scenes, problems


def implied_moves(story, scenes):
    """Places whose line does not both name them and say somebody goes there: fine if a listener can still tell."""
    out = []
    for place, n in scenes[1:]:
        said = set(toks(story.lines[n - 1].text))
        if not ({w for w in toks(place) if w not in FILLER} & said and GOING & said):
            out.append((place, n))
    return out


def recent_shapes(ledger, self_id=None, n=2, root=ideas.ROOT / "stories"):
    """shape + ending of the last n other stories, oldest first"""
    out = []
    for e in ledger or []:
        p = root / e["id"] / "story.md"
        if e["id"] != self_id and e.get("status") != "rejected" and p.exists():
            s = SF.parse(p.read_text())
            if s.shape and s.ending:
                out.append(dict(id=e["id"], shape=s.shape, ending=s.ending))
    return out[-n:]


def check(s, channel=None, ledger=None, self_id=None, recent=()):
    channel = channel or CH.load()
    out = []

    def add(name, ok, good, bad, level="fail"):
        out.append(dict(id=name, level="pass" if ok else level, msg=good if ok else bad))

    add("parse", not s.errors, "story.md reads fine", "; ".join(s.errors))
    if not s.lines:
        return out
    asks = [l for l in s.lines if l.marker == "ask"]
    lines = [l for l in s.lines if l.marker != "ask"] or s.lines
    total = sum(l.words for l in s.lines)
    part = lambda l: l.start_word / total

    # length
    lo, hi = CH.word_budget(channel)
    add("words", lo <= total <= hi, f"{total} words, about {total * 60 / channel['words_per_minute']:.0f} s",
        f"{total} words; {channel['seconds'][0]}-{channel['seconds'][1]} s in channel.json is {lo}-{hi} words")
    long_lines = [f"L{l.n} ({l.words})" for l in lines if l.words > LINE_WORDS]
    add("lines", not long_lines, "every line is short enough for one shot", f"lines over {LINE_WORDS} words are more than one shot: {', '.join(long_lines)}", "warn")

    # the opening
    first = re.split(r"(?<=[.!?])\s+", lines[0].text)[0].split()
    add("hook", lines[0].marker == "hook" and len(first) <= HOOK_WORDS, f"hook: {len(first)} words",
        f"line 1 must be {{hook}}, its first sentence {HOOK_WORDS} words or fewer (now {len(first)})")
    intro = next((l for l in lines[:5] if INTRO.match(l.text)), None)
    add("intro", not intro, "nobody stops the story to be introduced",
        f"L{intro.n if intro else 0} stops the story for an introduction: name people inside an action", "warn")

    # something changes, often
    jolts = [l for l in lines if l.marker]
    after = [l for l in jolts if l.marker != "hook"]
    stops = [0] + [l.start_word for l in jolts] + [sum(l.words for l in lines)]
    gap, at = max((b - a, a) for a, b in zip(stops, stops[1:]))
    add("first_jolt", bool(after) and after[0].start_word <= FIRST_JOLT, "something changes right after the hook",
        f"the first {{jolt}} after the hook must start by word {FIRST_JOLT}")
    add("jolts", gap <= GAP, f"longest stretch without a change: {gap} words", f"{gap} words without a {{jolt}} from word {at} (max {GAP}, about 10 s)")
    kinds = {l.marker for l in after}
    add("variety", len(kinds) >= 3, f"{len(kinds)} kinds of jolt", f"only {len(kinds)} kinds of jolt ({', '.join(sorted(kinds))}): use at least 3")
    noisy = [f"L{l.n} ({', '.join(sorted(set(toks(l.text)) & SOUNDS))})" for l in lines if set(toks(l.text)) & SOUNDS]
    add("sounds", not noisy, "no sound words in the narration", "sound words belong to the sound effects, say what happens instead: " + "; ".join(noisy))

    # every place and every thing has a reason
    scenes, problems = scene_list(s)
    add("scenes", not problems, " -> ".join(p for p, _ in scenes), "; ".join(problems))
    soft = [] if problems else implied_moves(s, scenes)
    add("moves", not soft, "every move is said", "implied moves, fine if a listener can still tell they moved: " + ", ".join(f"'{p}' (L{n})" for p, n in soft), "warn")
    late = [p["what"] for p in s.plants if not 1 <= p["plant_line"] < p["payoff_line"] <= len(s.lines)]
    add("plants", not late, f"{len(s.plants)} plant(s) before their payoff", "a plant must come before its payoff: " + ", ".join(late))
    add("clue", bool(s.plants), "a clue is planted early", "plant one clue early, in plain sight ('plants:'), so the reveal feels earned", "warn")

    # flow: the viewer always waits for something
    quiet = [k for k in range(2) if not any(k <= part(l) * 3 < k + 1 and (l.text.rstrip().endswith(("?", "...", "…", ":")) or LOOP.search(l.text))
                                          for l in lines[1:])]
    add("open_questions", not quiet, "a question stays open until the last part",
        "no question, '...' or promise in part " + " and ".join(str(k + 1) for k in quiet) + " of 3: the viewer waits for nothing there", "warn")
    turns, need = sum(bool(TURN.search(l.text)) for l in lines), max(3, total // 55)
    add("turns", turns >= need, f"{turns} lines turn the story (but / so / until ...)", f"{turns} turning lines, need {need}: write 'but' and 'so', never 'and then'", "warn")
    reveal = [l for l in lines if l.marker in ("twist", "payoff", "reversal") and part(l) >= 0.55]
    add("reveal", bool(reveal), "the answer comes in the last part", "hold the real answer for the last part ({twist} or {payoff} after 55 % of the words)", "warn")
    early = [l for l in lines if l.marker in ("twist", "payoff") and part(l) < 0.35]
    add("early_answer", not early, "the hook's question stays open", f"L{early[0].n if early else 0} answers the hook too early: tease it first", "warn")
    echo = keys(lines[0].text) & keys(" ".join(l.text for l in s.lines[-3:]))
    add("callback", bool(echo), "the end echoes the hook: " + ", ".join(sorted(echo)), "the last lines never echo a word of the hook: close the loop it opened", "warn")

    # the spine
    add("want", bool(s.want), f"wants: {s.want}", "add 'want:' (one concrete thing the main character is after)", "warn")
    bk = keys(s.belief)
    held = any(part(l) < 0.5 and keys(l.text) & bk for l in lines[1:])
    broken = any(part(l) >= 0.55 and keys(l.text) & bk for l in lines)
    add("belief", bool(bk) and held and broken, "a wrong belief, held early and broken late",
        "add 'belief:' (the wrong thing they believe)" if not bk else "say the belief early and overturn it, with its own words, in the last part", "warn")
    gk = {w for g in s.gag.split(",") for w in toks(g)}
    uses = [l for l in lines if gk & set(toks(l.text))]
    add("gag", len(uses) >= 3 and part(uses[-1]) >= 0.5, f"the gag comes back {len(uses)} times",
        "add 'gag:' (words of one joke that comes back 3 times, the last time in the second half)", "warn")

    # the end
    if asks:
        q = asks[0]
        ok = asks == [s.lines[-1]] and ("?" in q.text or re.search(r"\b(comment|share|send|tag|vote)", q.text, re.I))
        if ok and q.words > ASK_WORDS + 3:
            add("ask", False, "", f"the closing question has {q.words} words (aim {ASK_WORDS}): viewers leave the moment the story is over", "warn")
        else:
            add("ask", ok, "closing question: " + q.text, "{ask} must be the single last line and invite the viewer in")
    if not (s.shape and s.ending):
        again = "add 'shape:' and 'ending:'"
    elif recent and recent[-1]["shape"] == s.shape:
        again = f"same shape as the last video {recent[-1]['id']}: pick another one"
    else:
        again = "third same ending in a row: end this one differently" if [r["ending"] for r in recent[-2:]] == [s.ending] * 2 else ""
    add("shape", not again, f"{s.shape}, {s.ending} ending", again, "warn")

    if ledger:
        sc, e = (ideas.score(f"{s.title}. {s.logline}", [e for e in ledger if e["id"] != self_id]) or [(0, {"id": "-"})])[0]
        v = ideas.verdict(sc)
        add("new", v == "OK", "no story like it yet", f"{v}: {sc:.2f} like {e['id']}", "fail" if v == "DUPLICATE" else "warn")
    return out


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("path")
    ap.add_argument("--json", action="store_true")
    a = ap.parse_args(argv)
    p = Path(a.path).resolve()
    self_id, ledger = p.parent.name, ideas.load()
    res = check(SF.parse(p.read_text()), ledger=ledger, self_id=self_id, recent=recent_shapes(ledger, self_id))
    if a.json:
        print(json.dumps(res, indent=1, ensure_ascii=False))
    else:
        for r in res:
            print(f"{r['level'].upper():4s}  {r['id']:14s} {r['msg']}")
    return 1 if any(r["level"] == "fail" for r in res) else 0


if __name__ == "__main__":
    sys.exit(main())
