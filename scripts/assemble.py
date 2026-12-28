"""Final video = the layers mixed once at the end: picture first, then narration, effects and music, so nothing is re-recorded.
    python3 scripts/assemble.py stories/<slug>
Inputs: video.mp4 (silent, recorded on the narration's clock), voice.wav (narration incl. its 0.05 s lead), sfx.json ({"items":
[{"t": 0, "file": "sfx/track.wav", "vol": 1}]}, optional), captions.ass (optional) and background music (channel.json; looped, faded out at the end).
One video's music: stories/<slug>/music.json {"file": path or null, "db_under": 17} = this many dB under the voice, or "vol": 0-1. Output: final.mp4 (1080x1440 3:4 H.264 + AAC 48 kHz
stereo) with your watermark and subscribe button when channel.json names them, and assemble.json (report). Audio is trimmed to the video length; a limiter stops clipping."""
import json, subprocess, sys, time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import channel as CH

REPO, MINE = CH.ROOT, CH.load()
WATERMARK, SUBSCRIBE = CH.path_of(MINE, "watermark"), CH.path_of(MINE, "subscribe")
# The subscribe button covers the Roblox menu buttons in the top left of a portrait Studio window. TOPBAR_BOX = where those land in the
# 1080x1440 frame (x, y, w, h). The watermark sits just below it: the Shorts screen covers the right side and the bottom.
SUB_X, SUB_Y, SUB_W = 10, 10, 330
SUB_H = round(SUB_W * 230 / 760)
TOPBAR_BOX = (24, 26, 230, 60)
WM_WIDTH, WM_OPACITY, WM_MARGIN = 120, 0.22, 24
WM_Y = SUB_Y + SUB_H + 12
MUSIC, MUSIC_VOL, MUSIC_FADE = CH.path_of(MINE, "music"), 0.28, 1.5
NAR_VOL, TARGET_LUFS, DB_UNDER = 1.0, -14.5, 17.0   # music this far under the narration, the whole mix at this loudness
MUSIC_FX = "acompressor=threshold=0.03:ratio=3:attack=80:release=600:makeup=3"   # evens out tracks that start quiet and swell
FONT_DIR = REPO / "assets/fonts"   # caption font (Luckiest Guy, OFL)
W, H, SR = 1080, 1440, 48000   # 3:4 portrait


def duration(f):
    return float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(f)]).decode())


def channels(f):
    out = subprocess.check_output(["ffprobe", "-v", "error", "-select_streams", "a:0", "-show_entries", "stream=channels",
                                   "-of", "csv=p=0", str(f)]).decode().strip()
    return int(out or 2)


def to_stereo(f):
    """mono -> both channels at full level (ffmpeg's default upmix drops mono 3 dB, so 100 % would not be the file's level)"""
    up = "pan=stereo|c0=c0|c1=c0," if channels(f) == 1 else ""
    return f"aresample={SR},{up}aformat=sample_rates={SR}:channel_layouts=stereo"


def has_audio(f):
    return bool(subprocess.check_output(["ffprobe", "-v", "error", "-select_streams", "a", "-show_entries", "stream=index",
                                         "-of", "csv=p=0", str(f)]).decode().strip())


def music_vol_for(voice, music, dur, db_under, nar_vol=1.0):
    """Linear music gain that puts the (compressed) music `db_under` dB below the narration, both measured in LUFS."""
    import re
    def lufs(args, filt):
        r = subprocess.run(["ffmpeg", "-nostats", *args, "-filter_complex", filt, "-map", "[o]", "-f", "null", "-"], capture_output=True, text=True).stderr
        return float(re.findall(r"I:\s+(-?[\d.]+) LUFS", r)[-1])
    nar = lufs(["-i", str(voice)], "[0:a]ebur128[o]") + 20 * __import__("math").log10(nar_vol)
    mus = lufs(["-stream_loop", "-1", "-i", str(music)], f"[0:a]atrim=0:{dur:.3f},{MUSIC_FX},ebur128[o]")
    return 10 ** ((nar - db_under - mus) / 20)


def build_cmd(video, voice, items, vdur, out, music=None, watermark=None, subscribe=None, studio=False, captions=None, nar_vol=NAR_VOL):
    """items = [(path, t, vol)], music = (path, vol) or None, voice may be None (test take without narration),
    studio = mix video's own audio track (SFX played in Studio and recorded), captions = .ass file to burn in"""
    cmd = ["ffmpeg", "-v", "error", "-y", "-i", str(video)]
    if voice:
        cmd += ["-i", str(voice)]
    first = 2 if voice else 1
    for p, _, _ in items:
        cmd += ["-i", str(p)]
    n = first + len(items)
    marks = [(p, w, y, a) for p, w, y, a in ((watermark, WM_WIDTH, WM_Y if subscribe else WM_MARGIN, WM_OPACITY), (subscribe, SUB_W, SUB_Y, 1)) if p]
    for p, *_ in marks:
        cmd += ["-loop", "1", "-i", str(p)]
    if music:
        cmd += ["-stream_loop", "-1", "-i", str(music[0])]
    fc, labels = [], []
    if voice:
        fc.append(f"[1:a]{to_stereo(voice)},volume={nar_vol:.3f}[nar]")
        labels.append("[nar]")
    if studio:
        fc.append(f"[0:a]{to_stereo(video)}[studio]")
        labels.append("[studio]")
    for k, (p, t, vol) in enumerate(items):
        ms = max(0, round(t * 1000))
        fc.append(f"[{k + first}:a]{to_stereo(p)},volume={vol:.3f},adelay={ms}:all=1[s{k}]")
        labels.append(f"[s{k}]")
    if not labels:
        fc.append(f"anullsrc=r={SR}:cl=stereo,atrim=0:{vdur:.3f}[silent]")
        labels.append("[silent]")
    if music:
        fade0 = max(0.0, vdur - MUSIC_FADE)
        fc.append(f"[{n + len(marks)}:a]{to_stereo(music[0])},atrim=0:{vdur:.3f},{MUSIC_FX},volume={music[1]:.3f},"
                  f"afade=t=in:st=0:d=0.5,afade=t=out:st={fade0:.3f}:d={MUSIC_FADE:.3f}[mus]")
        labels.append("[mus]")
    fc.append("".join(labels) + f"amix=inputs={len(labels)}:duration=longest:normalize=0,loudnorm=I={TARGET_LUFS}:TP=-1.5:LRA=11,alimiter=limit=0.89:level=false,"
              f"apad,atrim=0:{vdur:.3f}[aout]")
    subs = ""
    if captions:
        esc = str(captions).replace("\\", "/").replace(":", "\\:").replace("'", "\\'")
        fonts = str(FONT_DIR).replace(":", "\\:")
        subs = f",subtitles='{esc}':fontsdir='{fonts}'"
    fc.append(f"[0:v]scale={W}:{H}:force_original_aspect_ratio=decrease,pad={W}:{H}:(ow-iw)/2:(oh-ih)/2,setsar=1{subs}[base]")
    last = "base"
    for k, (_, w, y, a) in enumerate(marks):
        fc.append(f"[{n + k}:v]scale={w}:-1,format=rgba,colorchannelmixer=aa={a}[m{k}]")
        fc.append(f"[{last}][m{k}]overlay={SUB_X if a == 1 else WM_MARGIN}:{y}:shortest=1[v{k}]")
        last = f"v{k}"
    cmd += ["-filter_complex", ";".join(fc), "-map", f"[{last}]", "-map", "[aout]", "-t", f"{vdur:.3f}",
            "-c:v", "libx264", "-preset", "veryfast", "-crf", "18", "-pix_fmt", "yuv420p", "-movflags", "+faststart",
            "-c:a", "aac", "-b:a", "192k", "-ar", str(SR), str(out)]
    return cmd


def assemble(d):
    d = Path(d).resolve()

    def report(**kw):
        rep = dict(at=time.strftime("%Y-%m-%d %H:%M:%S"), **kw)
        (d / "assemble.json").write_text(json.dumps(rep, indent=1, ensure_ascii=False))
        return rep
    try:
        video, voice = d / "video.mp4", d / "voice.wav"
        if not video.exists():
            return report(state="failed", error="missing the video (video.mp4): video.mp4 not found")
        voice = voice if voice.exists() else None
        caps = d / "captions.ass"
        caps = caps if caps.exists() else None
        sj = d / "sfx.json"
        raw = json.loads(sj.read_text())["items"] if sj.exists() else []
        items = []
        for it in raw:
            p = (d / it["file"]).resolve()
            if not p.is_relative_to(d / "sfx") or not p.exists():
                return report(state="failed", error=f"SFX file missing: {it['file']}")
            items.append((p, float(it["t"]), float(it.get("vol", 1.0))))
        music = (MUSIC, MUSIC_VOL) if MUSIC and Path(MUSIC).exists() else None
        mj = d / "music.json"
        nar_vol, db_under = NAR_VOL, DB_UNDER
        if mj.exists():
            m = json.loads(mj.read_text())
            nar_vol = float(m.get("narration_vol", NAR_VOL))
            db_under = m["db_under"] if "db_under" in m else (None if "vol" in m else DB_UNDER)   # "music is N dB under the voice"; an explicit "vol" wins if no db_under
            if "file" in m and m["file"] is None:
                music = None
            else:
                mp = (d / m["file"]).resolve() if m.get("file") else Path(MUSIC)
                if not mp.exists():
                    return report(state="failed", error=f"music file missing: {m['file']}")
                music = (mp, float(m.get("vol", MUSIC_VOL)))
        report(state="running", step="mixing video, narration, SFX and music")
        vdur = duration(video)
        if music and voice and db_under is not None:
            music = (music[0], music_vol_for(voice, music[0], vdur, float(db_under), nar_vol))
        out = d / "final.mp4"
        r = subprocess.run(build_cmd(video, voice, items, vdur, out, music, WATERMARK, SUBSCRIBE, studio=has_audio(video), captions=caps, nar_vol=nar_vol), capture_output=True, text=True)
        if r.returncode != 0:
            return report(state="failed", error=r.stderr.strip()[-400:])
        return report(state="done", seconds=round(duration(out), 2), sfx=len(items), narration=bool(voice), captions=bool(caps), size_mb=round(out.stat().st_size / 1e6, 1),
                      music=(None if not music else {"file": Path(music[0]).name, "vol": music[1]}))
    except Exception as ex:
        return report(state="failed", error=f"{type(ex).__name__}: {str(ex)[:400]}")


if __name__ == "__main__":
    rep = assemble(sys.argv[1])
    print(json.dumps(rep, indent=1))
    sys.exit(0 if rep["state"] == "done" else 1)
