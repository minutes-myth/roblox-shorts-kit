#!/usr/bin/env python3
"""Look closely at a YouTube channel you like, so Claude can learn HOW it works (the channel-study skill reads the result).

    python3 scripts/study_channel.py list  <channel link or @name>        its Shorts (the newest 60) with their views, best and worst first
    python3 scripts/study_channel.py watch <channel link or @name> [n]    downloads its n best Shorts (default 4) and its 2 weakest, then
                                                                          measures them: every cut, a picture of every shot, the spoken words
    python3 scripts/study_channel.py clean                                deletes the downloaded videos, keeps the notes and numbers

Everything lands in outbox/study/<channel>/. It is for learning only: never publish, copy or remake what is in there."""
import json
import re
import statistics
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "outbox/study"
YT = [sys.executable, "-m", "yt_dlp", "--ignore-config", "--no-warnings"]
TILE, COLS = 180, 6


def shorts_url(link):
    m = re.fullmatch(r"(?:https://(?:www\.|m\.)?youtube\.com/)?(@[\w.\-]+|channel/[\w\-]+|c/[\w\-]+)(?:[/?].*)?", link.strip())
    if not m:
        sys.exit("Give a YouTube channel: its @name or its link (https://www.youtube.com/@name)")
    return f"https://www.youtube.com/{m[1]}/shorts"


def listing(url):
    out = subprocess.run([*YT, "--flat-playlist", "--dump-json", "--", url], capture_output=True, text=True)
    rows = [json.loads(l) for l in out.stdout.splitlines() if l.startswith("{")]
    if not rows:
        sys.exit("No Shorts found: " + (out.stderr.strip()[-300:] or "is the link right?"))
    return fill([dict(id=r["id"], title=r.get("title") or "", views=r.get("view_count"), duration=r.get("duration")) for r in rows])


def ask_counts(ids):
    """{id: (views, seconds)}, one question per video (about a second each)"""
    print(f"asking YouTube for the views of the newest {len(ids)} Shorts, about {len(ids) * 1.5 / 60:.0f} min...", file=sys.stderr)
    out = subprocess.run([*YT, "--ignore-errors", "--skip-download", "--print", "%(id)s %(view_count)s %(duration)s", "--",
                          *(f"https://www.youtube.com/shorts/{i}" for i in ids)], capture_output=True, text=True).stdout
    num = lambda s: float(s) if re.fullmatch(r"[\d.]+", s) else None
    return {r[0]: (num(r[1]) and int(num(r[1])), num(r[2])) for r in (l.split() for l in out.splitlines()) if len(r) == 3}


def fill(rows, ask=ask_counts, newest=60):
    """YouTube often leaves the views out of the list of Shorts: ask for them, newest videos only"""
    if any(r["views"] for r in rows):
        return rows
    rows = rows[:newest]
    got = ask([r["id"] for r in rows])
    return [dict(r, views=got[r["id"]][0], duration=got[r["id"]][1]) for r in rows if r["id"] in got]


def pick(videos, n):
    """(the n best, the n weakest, the channel's own middle)"""
    v = sorted((x for x in videos if x["views"]), key=lambda x: -x["views"])
    if not v:
        sys.exit("YouTube gave no view counts for this channel")
    return v[:n], v[-n:][::-1], statistics.median(x["views"] for x in v)


def seconds(video):
    return float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(video)]))


def cuts(video, change=0.3):
    err = subprocess.run(["ffmpeg", "-hide_banner", "-i", str(video), "-an", "-vf", f"scale=270:-2,select='gt(scene,{change})',showinfo", "-f", "null", "-"],
                         capture_output=True, text=True).stderr
    return [float(t) for t in re.findall(r"pts_time:([\d.]+)", err)]


def shot_numbers(at, dur):
    edges = [0.0, *at, dur]
    lens = [round(b - a, 2) for a, b in zip(edges, edges[1:])]
    return dict(seconds=round(dur, 1), shots=len(lens), median=statistics.median(lens), longest=max(lens), first10=sum(t < 10 for t in edges[:-1]), lengths=lens)


def sheet(video, at, dur, out):
    """one picture per shot, with its start time: a third into the shot, where the pose is settled"""
    edges, tiles = [0.0, *at, dur], []
    for a, b in zip(edges, edges[1:]):
        with tempfile.TemporaryDirectory() as tmp:
            f = Path(tmp) / "f.png"
            subprocess.run(["ffmpeg", "-v", "error", "-ss", f"{a + (b - a) / 3:.3f}", "-i", str(video), "-frames:v", "1", "-vf", f"scale={TILE}:-2", str(f)], check=True)
            if f.exists():
                im = Image.open(f).convert("RGB")
                ImageDraw.Draw(im).text((5, 4), f"{a:.1f}s", fill="white", stroke_width=2, stroke_fill="black")
                tiles.append(im)
    h = max(t.height for t in tiles)
    page = Image.new("RGB", (TILE * min(COLS, len(tiles)), h * -(-len(tiles) // COLS)))
    for i, t in enumerate(tiles):
        page.paste(t, (TILE * (i % COLS), h * (i // COLS)))
    page.save(out, quality=88)


def words_of(vtt):
    """YouTube's automatic captions repeat every line: keep each once, with its start time"""
    out, t, last = [], 0.0, None
    for l in vtt.splitlines():
        m = re.match(r"(?:(\d+):)?(\d+):([\d.]+) --> ", l)
        if m:
            t = int(m[1] or 0) * 3600 + int(m[2]) * 60 + float(m[3])
            continue
        text = re.sub(r"<[^>]+>", "", l).strip()
        if text and text != last and not re.match(r"(WEBVTT|Kind:|Language:)", text):
            out.append((round(t, 2), text))
            last = text
    return out


def watch(link, n=4):
    url = shorts_url(link)
    videos = listing(url)
    best, worst, median = pick(videos, n)
    folder = OUT / re.sub(r"\W+", "-", url.split("/")[-2].strip("@")).lower()
    folder.mkdir(parents=True, exist_ok=True)
    report = dict(channel=url, shorts=len(videos), median_views=median, videos=[])
    for v, why in [(v, "best") for v in best] + [(v, "weak") for v in worst[:2] if v not in best]:
        subprocess.run([*YT, "-q", "-f", "bv*[height<=1280]+ba/b", "--merge-output-format", "mp4", "--write-auto-subs", "--write-subs", "--sub-langs", "en.*,en",
                        "-o", str(folder / "%(id)s.%(ext)s"), "--", f"https://www.youtube.com/shorts/{v['id']}"])
        f = folder / f"{v['id']}.mp4"
        if not f.exists():
            print("could not download", v["title"])
            continue
        dur, at = seconds(f), cuts(f)
        sheet(f, at, dur, folder / f"{v['id']}_shots.jpg")
        subs = next(iter(sorted(folder.glob(f"{v['id']}*.vtt"))), None)
        said = words_of(subs.read_text()) if subs else []
        report["videos"].append(dict(v, group=why, times_median=round(v["views"] / median, 1), **shot_numbers(at, dur),
                                     words_per_minute=round(sum(len(t.split()) for _, t in said) / dur * 60), said=said))
        print(f"{why}: {v['title']}  {v['views']:,} views, {dur:.0f} s, {len(at) + 1} shots")
    (folder / "all_shorts.json").write_text(json.dumps(videos, indent=1, ensure_ascii=False))
    (folder / "report.json").write_text(json.dumps(report, indent=1, ensure_ascii=False))
    print("->", folder / "report.json", "and one <id>_shots.jpg per video")


def main(argv):
    if argv[:1] == ["clean"]:
        gone = [f.unlink() for f in OUT.glob("*/*") if f.suffix in (".mp4", ".vtt")]
        print(len(gone), "files deleted")
    elif len(argv) >= 2 and argv[0] == "list":
        videos = listing(shorts_url(argv[1]))
        best, worst, median = pick(videos, 15)
        print(f"{len(videos)} Shorts, middle one {median:,.0f} views")
        for name, rows in (("BEST", best), ("WEAKEST", worst)):
            print(name)
            for v in rows:
                print(f"  {v['views']:>12,}  {v['views'] / median:5.1f}x  {v['title']}")
    elif len(argv) >= 2 and argv[0] == "watch":
        watch(argv[1], int(argv[2]) if len(argv) > 2 else 4)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
