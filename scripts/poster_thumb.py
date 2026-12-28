#!/usr/bin/env python3
"""Movie-poster thumbnail from our own Studio captures: no AI. The scene stays exactly as in the video;
the text colours are in FILL and GLOW, change them to yours.

    python3 scripts/poster_thumb.py stitch <out.png> <vfov> <tile_vfov> <tile.jpg:pitch:yaw> ...   (degrees)
    python3 scripts/poster_thumb.py shade <still.png> <out.png> <white.png> <black.png> day|sunset|night
    python3 scripts/poster_thumb.py title <still.png> <out.jpg> short|long "DON'T:white" "HUG HER!:purple" [--day]
frames: the three pictures out of scripts/poster_shot.sh (the normal way: real pixels off the rotated monitor)
stitch: only when the monitor cannot be rotated. Frame the shot in the "Shorts 3x4" device (the thumbnail is the middle 3/4 of its width), then from the same eye capture tiles with a
        narrow lens (PosterKit.view: pitch 20, 0, -20 x yaw 10, -10, lens 32 for a 68 degree picture), camera =
        base * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0): a sharper picture than one viewport capture.
shade <in.png> <out.png> <fog_white.jpg> <fog_black.jpg> day|sunset|night [focus studs]: the "shaders" look at every time of
        day, computed from the scene's own depth (same full frame captured unlit with white, then black fog, FogEnd 40): soft contact
        shadows, lit edges, blurred background, glow, soft highlights, no black shadows. Nothing is drawn or moved.
title:  short = 1080x1920 (text top centre), long = 1280x720 (text left; keep the characters on the right). Also writes <out>_small.jpg and <out>_vs.jpg (beside your best thumbnail, brand/best_thumbnail.jpg, once you have one)."""
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont, ImageOps

FONT = Path(__file__).resolve().parent.parent / "assets/fonts/Anton-Regular.ttf"
FILL = {"purple": ((236, 150, 255), (150, 30, 245)), "white": ((255, 255, 255), (226, 220, 245))}   # top, bottom of the letters
GLOW = {"purple": (174, 69, 234), "white": (110, 40, 190)}                                          
INK = (14, 6, 30)
SHORT = (1080, 1920)   # Shorts thumbnails are always 9:16 (the video itself stays 3:4)
LAYOUT = {"short": dict(size=SHORT, x=(70, 1010), top=120, tall=205, align="c"),
          "long": dict(size=(1280, 720), x=(40, 690), top=34, tall=135, align="l")}
BAR = Path(__file__).resolve().parent.parent / "brand/best_thumbnail.jpg"
SLANT, TILT = 0.16, 3


def stitch(vfov, tile_vfov, tiles, size=SHORT):
    w, h = size
    t = np.tan(np.radians(vfov / 2))
    X, Y = np.meshgrid((np.arange(w) + .5 - w / 2) / (h / 2) * t, -(np.arange(h) + .5 - h / 2) / (h / 2) * t)
    acc, wt = np.zeros((h, w, 3)), np.zeros((h, w, 1))
    for path, pitch, yaw in tiles:
        im = np.asarray(Image.open(path).convert("RGB"), float)
        th, tw = im.shape[:2]
        a, b, f = np.radians(pitch), np.radians(yaw), (th / 2) / np.tan(np.radians(tile_vfov / 2))
        xb, zb = X * np.cos(b) + np.sin(b), np.cos(b) - X * np.sin(b)    # +yaw turns left, +pitch looks up
        z = zb * np.cos(a) + Y * np.sin(a)
        u, v = xb / z * f + tw / 2 - .5, -(Y * np.cos(a) - zb * np.sin(a)) / z * f + th / 2 - .5
        ok = (z > 0) & (u >= 0) & (u < tw - 1) & (v >= 0) & (v < th - 1)
        u, v = np.clip(u, 0, tw - 1.001), np.clip(v, 0, th - 1.001)
        x0, y0 = u.astype(int), v.astype(int)
        fx, fy = (u - x0)[..., None], (v - y0)[..., None]
        px = (im[y0, x0] * (1 - fx) + im[y0, x0 + 1] * fx) * (1 - fy) + (im[y0 + 1, x0] * (1 - fx) + im[y0 + 1, x0 + 1] * fx) * fy
        edge = np.clip(np.minimum(np.minimum(v, th - 1 - v), np.minimum(u, tw - 1 - u)) / 30, 0.001, 1) * ok     # tiles melt into each other over 30 px
        acc += px * edge[..., None]
        wt += edge[..., None]
    if (wt == 0).any():
        raise SystemExit(f"{int((wt == 0).sum())} pixels are covered by no tile: use a wider tile lens")
    return Image.fromarray(np.clip(acc / wt, 0, 255).astype("uint8"))


def frames(raw, out, fps=5):
    """poster_shot.sh's capture -> still.png, white.png, black.png. PosterKit.shoot: magenta card 2 s, lit 4 s, white fog 3 s, black fog 3 s."""
    cap, last, box, i = cv2.VideoCapture(str(raw)), None, None, 0
    keep = {}
    want = {"still": 3.0, "white": 6.3, "black": 9.4}   # seconds after the card is gone
    while True:
        ok, f = cap.read()
        if not ok:
            break
        m = (f[..., 2] > 200) & (f[..., 0] > 200) & (f[..., 1] < 60)
        if m.mean() > .15:
            ys, xs = np.where(m)
            last, box, keep = i, (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1), {}
        elif last is not None:
            for n, t in want.items():
                if i == last + round(t * fps):
                    keep[n] = f
        i += 1
    if len(keep) < 3:
        raise SystemExit(f"card seen: {last is not None}, pictures: {sorted(keep)}: run P.shoot() right after the script starts, or raise SECS")
    x0, y0, x1, y1 = box
    mx, my = (x1 - x0) // 10, (y1 - y0) // 10      # shot a quarter wider: the middle 80 % is the picture, Studio's view cube stays outside
    x0, x1, y0, y1 = x0 + mx, x1 - mx, y0 + my, y1 - my
    print(f"picture {x1 - x0} x {y1 - y0} real pixels")
    for n, f in keep.items():
        cv2.imwrite(str(Path(out) / f"{n}.png"), f[y0:y1, x0:x1])


FOG = 40
# shadow = colour of the contact shadows, edge = light on the edges, side = where that light comes from (x, y), lift = darkest tone
MOOD = {"day": dict(shadow=(.70, .47, .40), edge=(255, 244, 214), side=(-1, -1), lift=(16, 13, 14), gain=1.03, warm=(1.0, .995, 1.0), glow=.10, sat=1.2),
        "sunset": dict(shadow=(.62, .38, .42), edge=(255, 206, 140), side=(-1, -1), lift=(22, 13, 20), gain=1.05, warm=(1.05, 1.0, .94), glow=.18, sat=1.05),
        "night": dict(shadow=(.38, .38, .62), edge=(196, 222, 255), side=(-1, -1), lift=(7, 8, 20), gain=1.06, warm=(1.02, 1.0, 1.0), glow=.14, sat=1.12)}


def depth(white, black, size):
    """distance in studs per pixel (sky = 200)"""
    lin = lambda f: (np.asarray(Image.open(f).convert("L"), np.float32) / 255) ** 2.2
    d = np.clip(lin(white) - lin(black), 0, 1)
    d = cv2.medianBlur(d.astype(np.float32), 5)
    # sky takes no fog. A day sky is blue in the white-fog capture and its clouds drift between the two captures, so there every
    # low patch that touches the top edge counts; a night sky is black, and that wider rule would swallow the people
    top = np.asarray(Image.open(white).convert("RGB"), np.float32)[:12].reshape(-1, 3)
    sky = d < .03
    if np.median(top[:, 2]) > 90 and np.median(top[:, 2] - top[:, 0]) > 25:
        # people in front of the sky are not sky: they go black in the black-fog capture, the sky stays bright (mermaid-girlfriend: both of them were blurred)
        lit = np.asarray(Image.open(black).convert("RGB"), np.float32).max(axis=2) > 40
        n, lab = cv2.connectedComponents(((d < .5) & lit).astype(np.uint8))
        sky = ((d < .13) & lit) | np.isin(lab, [i for i in np.unique(lab[0]) if i])
        sky = cv2.dilate(sky.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
    # fogged things are grey in the white capture and black in the black one; whatever is still blue in both is day sky, also when a ship
    # or a roof covers the top edge (alien-girl: drifting clouds got white squiggles)
    wrgb, brgb = (np.asarray(Image.open(f).convert("RGB"), np.float32) for f in (white, black))
    blue = (wrgb[..., 2] - wrgb[..., 0] > 18) & (brgb[..., 2] > 45) & (brgb[..., 2] - brgb[..., 0] > 18) & (wrgb[..., 0] < 200)
    sky = sky | (cv2.dilate(cv2.morphologyEx(blue.astype(np.uint8), cv2.MORPH_OPEN, np.ones((5, 5), np.uint8)), np.ones((3, 3), np.uint8)) > 0)
    d = np.where(sky, 1, d) * FOG
    d[sky] = 200
    h, w = d.shape   # the capture is 3:4, the picture may be narrower or flatter: same middle part
    cw, ch = min(w, round(h * size[0] / size[1])), min(h, round(w * size[1] / size[0]))
    d = d[(h - ch) // 2:(h - ch) // 2 + ch, (w - cw) // 2:(w - cw) // 2 + cw]
    d = cv2.resize(d.astype(np.float32), size, interpolation=cv2.INTER_LINEAR)
    for _ in range(3):   # the capture has 256 steps: smooth the steps (rings on round things), keep real edges
        d = cv2.bilateralFilter(d, 0, .5, 7)
    return d


def washed(im, people):
    """share of the people (0-1) that is nearly white: over 0.08 their details are gone"""
    lum = im @ np.array([.2126, .7152, .0722], np.float32)
    return float((lum[people] > 222).mean()) if people.any() else 0.0


def shade(still, white, black, mood, focus=None):
    im = Image.open(still).convert("RGB")
    if im.size != SHORT and im.height > im.width:   # poster_shot.sh gives the viewport's own pixels
        im = ImageOps.fit(im, SHORT, Image.LANCZOS)
    im = np.asarray(im, np.float32)
    h, w = im.shape[:2]
    m, d = MOOD[mood], depth(white, black, (w, h))
    near = focus or float(np.percentile(d, 12))
    blur = lambda a, s: cv2.GaussianBlur(a, (0, 0), s)
    # contact shadows: a point that lies a little behind what surrounds it gets less light
    occ = np.zeros((h, w), np.float32)
    capped = np.minimum(d, near + 25)
    for s, k in ((6, .30), (16, .34), (40, .30)):
        diff = capped - blur(capped, s) - .10
        occ += k * np.clip(diff / 1.1, 0, 1) * np.exp(-np.clip(diff - 1.4, 0, None) / 1.2)
    occ *= np.clip((near + 9 - d) / 2, 0, 1)      # only on the people and what stands with them
    occ = blur(np.clip(occ, 0, 1), 1.6)[..., None]
    im = im * (1 - occ * (1 - np.array(m["shadow"], np.float32)))
    # light on the edges that face the sun or the moon
    dx, dy = m["side"]
    shift = cv2.warpAffine(d, np.float32([[1, 0, -4 * dx], [0, 1, -4 * dy]]), (w, h), borderMode=cv2.BORDER_REPLICATE)
    edge = blur(((shift - d > .7) & (d < near + 9)).astype(np.float32), 1.3)[..., None]
    im += (255 - im) * (np.array(m["edge"], np.float32) / 255) * edge * .38
    # background a little out of focus; the people never bleed into it
    far = np.clip((d - near - 7) / 10, 0, 1)
    keep = blur((far > .02).astype(np.float32), 1)[..., None]
    soft = blur(im * keep, 4.5) / np.maximum(blur(keep[..., 0], 4.5)[..., None], .02)
    a = (blur(far, 1.2) * keep[..., 0])[..., None]
    im = im * (1 - a) + soft * a
    # glow, colour, soft highlights, no pure black
    hi = np.clip(im - 215, 0, None) * 255 / 40
    im = 255 - (255 - np.clip(im, 0, 255)) * (1 - np.clip(blur(hi, w / 45), 0, 255) / 255 * m["glow"])
    im *= np.array(m["warm"], np.float32) * m["gain"]
    g = im @ np.array([.2126, .7152, .0722], np.float32)
    im = g[..., None] + (im - g[..., None]) * m["sat"]
    x = np.clip(im / 255, 0, 1)
    im = np.where(im < 255, 255 * (x + .22 * (x * x * (3 - 2 * x) - x)), im)      # gentle contrast
    im = np.where(im > 205, 205 + 47 * (1 - np.exp(-(im - 205) / 47)), im)
    lift = np.array(m["lift"], np.float32)
    im = np.clip(lift + im * (1 - lift / 255), 0, 255)
    out = washed(im, d < near + 5)
    print(f"people nearly white: {out:.1%}" + ("  TOO BRIGHT: lower o.expose in PosterKit and shoot again" if out > .08 else "  ok"))
    return Image.fromarray(im.astype("uint8"))


def word(text, color, max_w, tall):
    size = 40
    while True:   # biggest letters that fit the width and the line height
        f = ImageFont.truetype(str(FONT), size + 4)
        x0, y0, x1, y1 = f.getbbox(text)
        if (x1 - x0) + (y1 - y0) * SLANT > max_w or y1 - y0 > tall:
            break
        size += 4
    f = ImageFont.truetype(str(FONT), size)
    x0, y0, x1, y1 = f.getbbox(text)
    pad, st = 70, max(7, size // 22)
    W, H = x1 - x0 + 2 * pad + int((y1 - y0) * SLANT), y1 - y0 + 2 * pad

    def mask(stroke):
        m = Image.new("L", (W, H))
        ImageDraw.Draw(m).text((pad - x0, pad - y0), text, font=f, fill=255, stroke_width=stroke)
        return m.transform((W, H), Image.AFFINE, (1, SLANT, -SLANT * (H - pad), 0, 1, 0), Image.BICUBIC)
    core, line = mask(0), mask(st)
    out = Image.new("RGBA", (W, H))
    glow = line.filter(ImageFilter.GaussianBlur(20)).point(lambda v: min(255, int(v * 1.1)))
    out.paste(GLOW[color] + (255,), (0, 0), glow)
    for k in range(1, st + 4):   # thick side of the letters
        out.paste(INK + (255,), (k, k), line)
    out.paste(INK + (255,), (0, 0), line)
    a, b = (np.array(c, float) for c in FILL[color])
    g = np.clip((np.arange(H) - pad) / (y1 - y0), 0, 1)[:, None, None]
    out.paste(Image.fromarray(np.broadcast_to(a * (1 - g) + b * g, (H, W, 3)).astype("uint8")), (0, 0), core)
    return out, pad, y1 - y0


def title(still, kind, lines, corners=0.35):
    L = LAYOUT[kind]
    W, H = L["size"]
    im = Image.open(still).convert("RGB")
    k = max(W / im.width, H / im.height)
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    ox, oy = (im.width - W) // 2, (im.height - H) // 2
    im = im.crop((ox, oy, ox + W, oy + H)).filter(ImageFilter.UnsharpMask(2, 50, 3))
    # poster falloff: corners a little darker so the eye goes to the faces
    yy, xx = np.mgrid[0:H, 0:W]
    v = 1 - corners * np.clip(np.hypot((xx / W - .5) * 1.1, yy / H - .5) * 1.5 - .35, 0, 1)
    im = Image.fromarray((np.asarray(im) * v[..., None]).astype("uint8"))
    y, (x0, x1) = L["top"], L["x"]
    for text, color in lines:
        w, pad, tall = word(text, color, x1 - x0, L["tall"])
        r = w.rotate(TILT, Image.BICUBIC, expand=True)
        x = (W - r.width) // 2 if L["align"] == "c" else x0 - pad
        im.paste(r, (x, y - pad), r)
        y += tall + (r.height - w.height) // 2 + 16
    return im


def beside(im, bar=BAR):
    """your best thumbnail so far left, the new one right (None while there is no best one)"""
    if not Path(bar).exists():
        return None
    out = Image.new("RGB", (im.width * 2, im.height))
    out.paste(Image.open(bar).convert("RGB").resize(im.size, Image.LANCZOS), (0, 0))
    out.paste(im, (im.width, 0))
    return out


if __name__ == "__main__":
    cmd, a = sys.argv[1], sys.argv[2:]
    if cmd == "stitch":
        stitch(float(a[1]), float(a[2]), [(p, float(d), float(y)) for p, d, y in (s.rsplit(":", 2) for s in a[3:])]).save(a[0])
    elif cmd == "frames":
        frames(a[0], a[1])
    elif cmd == "shade":
        shade(a[0], a[2], a[3], a[4], float(a[5]) if len(a) > 5 else None).save(a[1])
    else:
        day = "--day" in a      # sunny picture: the corners stay bright
        a = [s for s in a if s != "--day"]
        im = title(a[0], a[2], corners=0.1 if day else 0.35, lines=[tuple(s.rsplit(":", 1)) for s in a[3:]])
        im.save(a[1], quality=93)
        im.resize((im.width // 6, im.height // 6), Image.LANCZOS).save(a[1].replace(".jpg", "_small.jpg"))
        both = beside(im) if a[2] == "short" else None
        if both:
            both.save(a[1].replace(".jpg", "_vs.jpg"), quality=93)
            print("LOOK at", a[1].replace(".jpg", "_vs.jpg"), ": as good as your best one?")
