#!/usr/bin/env python3
"""Where viewers leave, line by line.

    python3 scripts/retention.py <slug> [<slug> ...]     # needs lines.json + a published video with analytics (about a day old)
`lost` = % of the viewers still watching at the start of the line who are gone by the next line; `rate` = lost per second, so long
lines are not blamed for being long. The curve has 100 points and always falls fastest at the start and at the very end: compare a
line with its NEIGHBOURS and with the same moment of other videos, never with the middle of the video."""
import json, subprocess, sys
from datetime import date
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import perf_log as P

STORIES = Path(__file__).resolve().parent.parent / "stories"


def at(points, x):
    """Share watching at position x (0-1), straight line between the two nearest points."""
    pts = sorted(points)
    if x <= pts[0][0]:
        return pts[0][1]
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        if x <= x1:
            return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
    return pts[-1][1]


def line_drops(lines, points, dur):
    if not points:
        return []
    out = []
    for i, l in enumerate(lines):
        end = lines[i + 1]["s"] if i + 1 < len(lines) else dur
        a, b = at(points, l["s"] / dur), at(points, end / dur)
        lost = (a - b) / a * 100 if a else 0.0
        out.append(dict(s=l["s"], start=a * 100, end=b * 100, lost=lost, rate=lost / max(end - l["s"], 0.1),
                        marker=l.get("marker") or "", text=l["text"]))
    return out


def curve(get, video_id, published):
    import youtube_stats as Y
    rows = Y.parse_report(get(Y.ANALYTICS, metrics="audienceWatchRatio", dimensions="elapsedVideoTimeRatio", filters=f"video=={video_id}",
                              ids="channel==MINE", startDate=published, endDate=date.today().isoformat()))
    return [(r["elapsedVideoTimeRatio"], r["audienceWatchRatio"]) for r in rows]


def main(slugs):
    if not slugs:
        sys.exit(__doc__)
    import youtube_stats as Y
    get, rows = Y.real_get(), {r["slug"]: r for r in P.load()}
    for slug in slugs:
        r, d = rows.get(slug), STORIES / slug
        if not r or not r.get("video_id") or not (d / "lines.json").exists():
            print(f"\n{slug}: no published video in performance.json, or no lines.json")
            continue
        lines = json.loads((d / "lines.json").read_text())
        dur = float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(d / "final.mp4")]))
        drops = line_drops(lines, curve(get, r["video_id"], r["published"]), dur)
        print(f"\n== {slug}  {dur:.0f} s  {r.get('views')} views" + ("" if drops else "  (no retention curve yet)"))
        for x in drops:
            print(f"{x['s']:5.1f}s {x['start']:4.0f}>{x['end']:<4.0f} lost {x['lost']:4.1f}% ({x['rate']:4.1f}/s) {'{' + x['marker'] + '} ' if x['marker'] else ''}{x['text']}")


if __name__ == "__main__":
    main(sys.argv[1:])
