"""Upload a video to YouTube as PRIVATE. There is deliberately no option to publish: you make it public by hand in YouTube Studio.
    python3 scripts/youtube_upload.py video.mp4 --title "..." --description "..." [--tags a,b] [--thumbnail t.jpg] [--synthetic]
YouTube Data API v3, resumable upload, scope youtube.upload. Credentials: YOUTUBE_CLIENT_ID / YOUTUBE_CLIENT_SECRET / YOUTUBE_REFRESH_TOKEN in .env
(never printed). stdout: 'PROGRESS <percent>' lines, then one JSON line {"id": ..., "url": ...} on success."""
import argparse, json, sys, urllib.error, urllib.parse, urllib.request
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import channel as CH

ROOT = CH.ROOT
CHUNK = 8 * 1024 * 1024   # multiple of 256 KiB, as the API requires


def creds():
    env = dict(l.split("=", 1) for l in (ROOT / ".env").read_text().splitlines() if "=" in l and not l.startswith("#"))
    return {k: env[k].strip() for k in ("YOUTUBE_CLIENT_ID", "YOUTUBE_CLIENT_SECRET", "YOUTUBE_REFRESH_TOKEN")}


def access_token():
    c = creds()
    data = urllib.parse.urlencode({"client_id": c["YOUTUBE_CLIENT_ID"], "client_secret": c["YOUTUBE_CLIENT_SECRET"],
                                   "refresh_token": c["YOUTUBE_REFRESH_TOKEN"], "grant_type": "refresh_token"}).encode()
    return json.load(urllib.request.urlopen(urllib.request.Request("https://oauth2.googleapis.com/token", data), timeout=30))["access_token"]


def shorts_check(path):
    """YouTube treats a video as a SHORT when it is vertical/square and <= 3 min (<= 60 s on older rules). Returns (ok, message)."""
    import subprocess
    try:
        w, h, d = subprocess.check_output(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=width,height:format=duration", "-of", "csv=p=0:s=,", str(path)], text=True).replace("\n", ",").strip(",").split(",")[:3]
        w, h, d = int(w), int(h), float(d)
    except Exception:
        return True, "could not probe the file"
    msg = f"{w}x{h}, {d:.0f}s"
    if h < w: return False, msg + ": NOT vertical, YouTube will not treat it as a Short"
    if d > 178: return False, msg + ": longer than ~3:00, YouTube will NOT treat it as a Short (keep <= 175 s)"
    if d > 170: msg += " - over 2:50, shorten it"
    elif d > 160: msg += " - close to the 2:50 cap"
    return True, msg + (" (over 60 s: relies on YouTube's 3-minute Shorts)" if d > 60 else "")


def thumbnail_request(video_id, path, token):
    """POST to thumbnails.set (scope youtube.upload is enough). The channel must be phone-verified. Max 2 MB, JPEG or PNG."""
    data = Path(path).read_bytes()
    if len(data) > 2 * 1024 * 1024:
        raise ValueError(f"thumbnail is {len(data)} bytes; YouTube's limit is 2 MB")
    ctype = "image/png" if str(path).lower().endswith(".png") else "image/jpeg"
    return urllib.request.Request(
        "https://www.googleapis.com/upload/youtube/v3/thumbnails/set?videoId=" + urllib.parse.quote(video_id), data,
        {"Authorization": "Bearer " + token, "Content-Type": ctype}, method="POST")


def with_credits(description, credit):
    """Free music usually asks for a credit line (CC BY): it goes in every description, once."""
    return description if not credit or credit in description else (description.rstrip() + "\n\n" + credit).strip()


def upload(path, title, description, tags, synthetic, credit=True):
    description = with_credits(description, CH.load()["music_credit"]) if credit else description
    size = path.stat().st_size
    # #Shorts in the description and the tags, so YouTube files it as a Short
    if "#shorts" not in (title + " " + description).lower():
        description = (description.rstrip() + "\n\n#Shorts").strip()
    if "shorts" not in [t.lower() for t in tags]:
        tags = list(tags) + ["shorts"]
    ok, why = shorts_check(path)
    print("SHORTS_CHECK " + ("ok " if ok else "WARNING ") + why, flush=True)
    meta = {"snippet": {"title": title[:100], "description": description[:4900], "tags": tags, "categoryId": "24"},
            "status": {"privacyStatus": "private", "selfDeclaredMadeForKids": False, "containsSyntheticMedia": bool(synthetic)}}
    tok = access_token()
    init = urllib.request.Request(
        "https://www.googleapis.com/upload/youtube/v3/videos?uploadType=resumable&part=snippet,status",
        json.dumps(meta).encode(),
        {"Authorization": "Bearer " + tok, "Content-Type": "application/json; charset=UTF-8",
         "X-Upload-Content-Length": str(size), "X-Upload-Content-Type": "video/mp4"}, method="POST")
    loc = urllib.request.urlopen(init, timeout=60).headers["Location"]
    sent = 0
    with open(path, "rb") as f:
        while sent < size:
            chunk = f.read(CHUNK)
            end = sent + len(chunk) - 1
            req = urllib.request.Request(loc, chunk, {"Content-Length": str(len(chunk)), "Content-Range": f"bytes {sent}-{end}/{size}",
                                                      "Content-Type": "video/mp4"}, method="PUT")
            try:
                resp = urllib.request.urlopen(req, timeout=600)
                body = json.load(resp)
                print("PROGRESS 100", flush=True)
                return body
            except urllib.error.HTTPError as e:
                if e.code != 308:   # 308 = resume incomplete: send the next chunk
                    raise
            sent = end + 1
            print(f"PROGRESS {int(sent / size * 100)}", flush=True)
    raise RuntimeError("upload ended without a response")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("video")
    ap.add_argument("--title", required=True)
    ap.add_argument("--description", default="")
    ap.add_argument("--tags", default=",".join(CH.load()["tags"]))
    ap.add_argument("--synthetic", action="store_true")
    ap.add_argument("--thumbnail", help="JPEG/PNG <= 2 MB, set right after the upload")
    ap.add_argument("--no-music-credit", action="store_true", help="the video does not use the channel's usual track")
    a = ap.parse_args()
    p = Path(a.video)
    if not p.is_file():
        sys.exit("video not found: " + a.video)
    try:
        r = upload(p, a.title, a.description, [t.strip() for t in a.tags.split(",") if t.strip()], a.synthetic, credit=not a.no_music_credit)
    except urllib.error.HTTPError as e:
        sys.exit(f"YouTube refused the upload: HTTP {e.code} {e.read().decode()[:300]}")
    out = {"id": r["id"], "url": "https://youtu.be/" + r["id"], "privacy": r.get("status", {}).get("privacyStatus", "private")}
    if a.thumbnail:
        try:
            urllib.request.urlopen(thumbnail_request(r["id"], a.thumbnail, access_token()), timeout=120).read()
            out["thumbnail"] = "set"
        except urllib.error.HTTPError as e:
            out["thumbnail"] = f"FAILED HTTP {e.code} {e.read().decode()[:200]}"
    print(json.dumps(out), flush=True)
