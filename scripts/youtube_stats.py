#!/usr/bin/env python3
"""Fill stories/performance.json from the YouTube Analytics API.

    python3 scripts/youtube_stats.py sync        # every upload on the channel: views, likes, comments, shares, subs, watch hours,
                                                 # average % viewed, engaged views, estimated length, retention curve start/end
Needs the read-only scopes from scripts/youtube_auth.py (run it once after enabling the YouTube Analytics API).
NOT in the API: Studio's "Stayed to watch / Swiped away" split; type it in with perf_log.py (`--stayed`).
Numbers you typed by hand (stayed, changed, note, premise) are never overwritten. Video -> story slug: a known video_id first,
then the YouTube title against the ledger titles (the title is the hook, often cut at "..."), else the row is called yt-<id>."""
import json, re, sys, urllib.error, urllib.parse, urllib.request
from datetime import date
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ideas
import perf_log as P

DATA = "https://www.googleapis.com/youtube/v3"
ANALYTICS = "https://youtubeanalytics.googleapis.com/v2/reports"
COLS = ["views", "likes", "comments", "shares", "subscribersGained", "estimatedMinutesWatched", "averageViewDuration", "averageViewPercentage"]
MIN_TITLE_WORDS = 4      # shorter titles are too generic to match a story by prefix ("This girl...")


def parse_report(resp):
    names = [c["name"] for c in resp.get("columnHeaders", [])]
    return [dict(zip(names, row)) for row in resp.get("rows", [])]


def log_fields(row, engaged=None):
    pct = row.get("averageViewPercentage") or 0
    f = dict(views=row.get("views"), likes=row.get("likes"), comments=row.get("comments"), shares=row.get("shares"),
             subs=row.get("subscribersGained"), avg_viewed=row.get("averageViewPercentage") or None,
             avg_view_s=row.get("averageViewDuration"), engaged=engaged)
    if row.get("estimatedMinutesWatched") is not None:
        f["watch_hours"] = round(row["estimatedMinutesWatched"] / 60, 1)
    if pct > 0 and row.get("averageViewDuration"):
        f["length_s"] = round(row["averageViewDuration"] / (pct / 100))      # estimate: average seconds / average share watched
    return f


def curve_ends(rows):
    pts = sorted(rows, key=lambda r: r["elapsedVideoTimeRatio"])
    if not pts:
        return None, None
    return round(pts[0]["audienceWatchRatio"] * 100), round(pts[-1]["audienceWatchRatio"] * 100)


def _norm(t):
    return " ".join(re.sub(r"[^a-z0-9 ]+", " ", t.lower()).split())


def match_slug(title, ledger):
    y = _norm(title)
    if len(y.split()) < MIN_TITLE_WORDS:
        return None
    for e in ledger:
        n = _norm(e.get("title", ""))
        if n and (n == y or n.startswith(y) or y.startswith(n)):
            return e["id"]
    return None


def list_uploads(get):
    ch = get(f"{DATA}/channels", part="contentDetails", mine="true")
    playlist = ch["items"][0]["contentDetails"]["relatedPlaylists"]["uploads"]
    out, token = [], None
    while True:
        q = dict(part="snippet,contentDetails", playlistId=playlist, maxResults=50)
        if token:
            q["pageToken"] = token
        page = get(f"{DATA}/playlistItems", **q)
        out += [dict(id=i["contentDetails"]["videoId"], title=i["snippet"]["title"], published=(i["contentDetails"].get("videoPublishedAt") or "")[:10])
                for i in page.get("items", [])]
        token = page.get("nextPageToken")
        if not token:
            return out


def sync(path, get, ledger=None, today=None):
    ledger = ideas.load() if ledger is None else ledger
    uploads = list_uploads(get)
    if not uploads:
        return []
    base = dict(ids="channel==MINE", startDate=min(u["published"] for u in uploads if u["published"]) or "2026-01-01",
                endDate=today or date.today().isoformat())
    per = {r["video"]: r for r in parse_report(get(ANALYTICS, metrics=",".join(COLS), dimensions="video", maxResults=200, sort="-views", **base))}
    eng = {r["video"]: r["engagedViews"] for r in parse_report(get(ANALYTICS, metrics="views,engagedViews", dimensions="video", maxResults=200, sort="-views", **base))}
    known = {r["video_id"]: r["slug"] for r in P.load(path) if r.get("video_id")}
    done = []
    for u in uploads:
        row = per.get(u["id"])
        if not row:
            continue                  # no analytics yet (private, or too new)
        slug = known.get(u["id"]) or match_slug(u["title"], ledger) or f"yt-{u['id']}"
        c0, c1 = curve_ends(parse_report(get(ANALYTICS, metrics="audienceWatchRatio", dimensions="elapsedVideoTimeRatio",
                                              filters=f"video=={u['id']}", **base))) if row.get("views") else (None, None)
        P.upsert(path, slug, video_id=u["id"], published=u["published"], curve_start=c0, curve_end=c1, **log_fields(row, eng.get(u["id"])))
        done.append(slug)
    return done


def real_get():
    import youtube_upload
    token = youtube_upload.access_token()

    def get(url, **q):
        req = urllib.request.Request(url + "?" + urllib.parse.urlencode(q), headers={"Authorization": "Bearer " + token})
        try:
            return json.load(urllib.request.urlopen(req, timeout=30))
        except urllib.error.HTTPError as e:
            msg = json.loads(e.read().decode() or "{}").get("error", {}).get("message", "")
            sys.exit(f"YouTube API {e.code}: {msg} (403 = run scripts/youtube_auth.py again after enabling the YouTube Analytics API)")
    return get


def main(argv=None):
    cmd = (argv if argv is not None else sys.argv[1:]) or ["sync"]
    if cmd[0] != "sync":
        sys.exit("usage: youtube_stats.py sync")
    done = sync(P.DEFAULT, real_get())
    print(f"synced {len(done)} video(s)\n")
    print(P.table(P.load(P.DEFAULT)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
