#!/usr/bin/env python3
"""Learning log: one row per published video in stories/performance.json.

Why: without it nobody can say which change moved which number. Fill a row from YouTube Studio
(Analytics > Engagement) a few days after upload, and write in `changed` the ONE thing you changed versus the last video.

    python3 scripts/perf_log.py add my-first-story --stayed 78.7 --likes 52 --subs 18 --views 4000 --changed "first video"
    python3 scripts/perf_log.py list
"""
import argparse, json, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEFAULT = ROOT / "stories" / "performance.json"
NUMBERS = ("views", "stayed", "avg_viewed", "likes", "comments", "shares", "subs", "watch_hours", "length_s", "curve_start", "curve_end",
           "engaged", "avg_view_s")      # engaged = Shorts engagedViews, avg_view_s = average seconds watched (both from youtube_stats.py)
TEXTS = ("premise", "changed", "note", "video_id", "published")      # premise type, the one thing changed vs the last video, free note
FIELDS = NUMBERS + TEXTS


def load(path=DEFAULT):
    p = Path(path)
    return json.loads(p.read_text()) if p.exists() else []


def upsert(path, slug, **fields):
    bad = [k for k in fields if k not in FIELDS]
    if bad:
        raise ValueError(f"unknown field(s): {', '.join(bad)} (allowed: {', '.join(FIELDS)})")
    rows = load(path)
    row = next((r for r in rows if r["slug"] == slug), None)
    if row is None:
        row = {"slug": slug}
        rows.append(row)
    row.update({k: v for k, v in fields.items() if v is not None})    # None never erases a number we already know
    Path(path).write_text(json.dumps(rows, indent=1, ensure_ascii=False) + "\n")
    return row


def rates(row):
    v = row.get("views")

    def per(k, scale):
        return None if not v or row.get(k) is None else row[k] / v * scale
    return {"likes_pct": per("likes", 100), "comments_pct": per("comments", 100), "subs_per_1k": per("subs", 1000)}


def _f(x, nd=1):
    return "-" if x is None else (f"{x:.{nd}f}" if isinstance(x, float) else str(x))


def table(rows):
    head = ("video", "len s", "stayed%", "avg%", "views", "likes%", "comm%", "subs/1k", "curve", "changed")
    out = [head]
    for r in rows:
        k = rates(r)
        curve = "-" if r.get("curve_start") is None and r.get("curve_end") is None else f"{_f(r.get('curve_start'), 0)}>{_f(r.get('curve_end'), 0)}"
        out.append((r["slug"], _f(r.get("length_s"), 0), _f(r.get("stayed")), _f(r.get("avg_viewed")), _f(r.get("views"), 0),
                    _f(k["likes_pct"], 2), _f(k["comments_pct"], 2), _f(k["subs_per_1k"]), curve, r.get("changed", "-")))
    w = [max(len(str(x[i])) for x in out) for i in range(len(head))]
    return "\n".join("  ".join(str(c).ljust(w[i]) for i, c in enumerate(row)) for row in out)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--file", default=str(DEFAULT))
    sub = ap.add_subparsers(dest="cmd", required=True)
    add = sub.add_parser("add", help="add or update one video's row")
    add.add_argument("slug")
    for k in NUMBERS:
        add.add_argument("--" + k.replace("_", "-"), type=float, dest=k)
    for k in TEXTS:
        add.add_argument("--" + k, dest=k)
    sub.add_parser("list", help="print the table")
    a = ap.parse_args(argv)
    if a.cmd == "add":
        vals = {k: getattr(a, k) for k in FIELDS}
        for k in ("views", "likes", "comments", "shares", "subs"):      # whole numbers read better in the file
            if vals[k] is not None:
                vals[k] = int(vals[k])
        upsert(a.file, a.slug, **vals)
    print(table(load(a.file)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
