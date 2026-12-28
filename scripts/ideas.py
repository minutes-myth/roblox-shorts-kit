"""Story ledger + repeat check. Source of truth: stories/ledger.json.
    python3 scripts/ideas.py list
    python3 scripts/ideas.py check "title or premise ..."      # exit 2 on DUPLICATE
    python3 scripts/ideas.py add --id ID --title T --logline L --kind comedy --mc M --premise P --twist T --ending E [--status idea]
    python3 scripts/ideas.py status <id> <status> [--note TEXT]
Score = the highest word-overlap cosine of the query against an entry's whole text, its title and its premise.
>= 0.78 DUPLICATE (blocked), >= 0.68 SIMILAR (warn). Word overlap misses a premise retold in new words: the skill also has
the writer judge the premise by reading the ledger. Reference videos are entries with status 'reference': never remake them."""
import argparse, json, math, re, sys, time
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LED = ROOT / "stories/ledger.json"
STATUSES = ("idea", "changes", "approved", "narrated", "built", "recorded", "published", "rejected", "reference")
FIELDS = ("title", "logline", "kind", "mc", "premise", "twist", "ending")
DUP, SIM = 0.78, 0.68
STOP = set("""a an the of and or to in on at for with is are was were it its that this as by from be been has have had into out up
down not no but they their he she we you i our my your his her if so then them me us""".split())


def load(path=LED):
    path = Path(path)
    return json.loads(path.read_text()) if path.exists() else []


def save(led, path=LED):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(led, indent=1, ensure_ascii=False) + "\n")


def text_of(e):
    return ". ".join(str(e.get(k, "")) for k in FIELDS if e.get(k))


def words(t):
    return [w for w in re.findall(r"[a-z0-9']+", t.lower()) if w not in STOP and len(w) > 2]


def cos(a, b):
    ca, cb = Counter(words(a)), Counter(words(b))
    dot = sum(ca[w] * cb[w] for w in ca)
    na, nb = math.sqrt(sum(v * v for v in ca.values())), math.sqrt(sum(v * v for v in cb.values()))
    return dot / (na * nb) if na and nb else 0.0


def score(text, led):
    """-> [(score, entry)] best first"""
    out = [(max(cos(text, text_of(e)), cos(text, e.get("title", "")), cos(text, e.get("premise", ""))), e) for e in led]
    return sorted(out, key=lambda x: -x[0])


def verdict(s):
    return "DUPLICATE" if s >= DUP else "SIMILAR" if s >= SIM else "OK"


def add(led, id, status="idea", **fields):
    if any(e["id"] == id for e in led):
        raise ValueError(f"id exists: {id}")
    if status not in STATUSES:
        raise ValueError(f"unknown status: {status}")
    e = dict(id=id, **{k: fields.get(k, "") for k in FIELDS}, status=status, created=time.strftime("%Y-%m-%d"), note="")
    led.append(e)
    return e


def set_status(led, id, status, note=""):
    if status not in STATUSES:
        raise ValueError(f"unknown status: {status} (one of {', '.join(STATUSES)})")
    e = next((x for x in led if x["id"] == id), None)
    if e is None:
        raise KeyError(id)
    e["status"] = status
    if note:
        e["note"] = note
    return e


def cmd_check(q, led):
    if not led:
        print("ledger is empty: nothing to compare")
        return 0
    res = score(q, led)
    print(f"closest stories to: {q[:90]}")
    for s, e in res[:6]:
        print(f"  {s:.2f} [{e['status']:9s}] {verdict(s):9s} {e['id']}  {e.get('title', '')}")
    v = verdict(res[0][0])
    if v == "DUPLICATE":
        print("BLOCKED: too close to an existing story. Change the premise, not the wording.")
        return 2
    if v == "SIMILAR":
        print("WARNING: similar to an existing story: make the rule, place and twist clearly different.")
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser()
    sp = ap.add_subparsers(dest="cmd", required=True)
    sp.add_parser("list")
    sp.add_parser("check").add_argument("q")
    a = sp.add_parser("add")
    a.add_argument("--id", required=True)
    for k in FIELDS:
        a.add_argument("--" + k, default="")
    a.add_argument("--status", default="idea")
    a.add_argument("--force", action="store_true", help="add even if DUPLICATE (only when you are sure it is not one)")
    s = sp.add_parser("status")
    s.add_argument("id")
    s.add_argument("status")
    s.add_argument("--note", default="")
    o = ap.parse_args(argv)
    led = load()
    if o.cmd == "list":
        for e in led:
            print(f"[{e['status']:9s}] {e['id']}  {e.get('title', '')}")
        return 0
    if o.cmd == "check":
        return cmd_check(o.q, led)
    try:
        if o.cmd == "add":
            fields = {k: getattr(o, k) for k in FIELDS}
            if cmd_check(text_of(fields), led) == 2 and not o.force:
                print("not added")
                return 2
            add(led, o.id, o.status, **fields)
        else:
            set_status(led, o.id, o.status, o.note)
    except (ValueError, KeyError) as ex:
        print(f"error: {ex}", file=sys.stderr)
        return 1
    save(led)
    print("ok", o.id)
    return 0


if __name__ == "__main__":
    sys.exit(main())
