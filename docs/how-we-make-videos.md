# How we make a video (for Claude)

The exact workflow. The person's side of it is `docs/first-video.md`. `docs/my-style.md` wins over this page.
**Stop and wait for a yes after: idea, script, voice, new characters or places, the finished film in Studio, the upload.** Everything of a video lives in `stories/<slug>/`; keep a short `checkpoint.md` there (done, next, open), so a new session can go on.

| Step | Do | Skill | Done when |
|---|---|---|---|
| 1 Story | 3 ideas, one script | `story-writing` | `story_check.py` has no FAIL, the person said yes |
| 2 Voice | `narrate.py` | `story-writing` | `voice.wav`, `words.json`, `lines.json`; take chosen |
| 3 Shots | `shot_plan.py draft`, fill in, `check` | `roblox-camera` | PASS |
| 4 Sets, people, props | small sample first | `roblox-set-style`, `roblox-building` | a still from every planned camera looks right |
| 5 Animation | shot modules, then acting | `roblox-animation`, its `body-method.md` | every shot looked at |
| 6 Sound list + checks | `<Prefix>Sfx`, `Gates` | `roblox-animation-vfx` | the list in step 6 is clean |
| 7 Watch | the film in Play with the voice | | the person said yes |
| 8 Record | `docs/recording.md` | | picture checks clean |
| 9 Assemble | sound, captions, music | | `final.mp4` watched and listened to |
| 10 Thumbnail | `docs/thumbnail.md` | | reads at phone size |
| 11 Upload | the person, or private by script | | |

## 3. Shot plan
`python3 scripts/shot_plan.py draft stories/<slug>` makes timed empty shots, one per sentence. Fill in place, kind, frame, `see` (what is in the picture), `event`, `anim` (every movement), `face`, `refs`, `move`. Then `check`.
The first shot is the hook happening. A verb in the line is a movement in the shot ("ran" = a run).

## 4. Build
- Which places exist already? Reuse. New ones under `workspace.World` with their origin part in `World.Places`.
- **People:** `CastKit` in Edit. `C.search("face", "shocked")`, `C.search("hair", "messy brown", 20)`, then `C.make("SAM", {...})` (options in its header). Show 3 versions side by side with `C.lineup`. Look at the faces
  close up yourself first: some catalog faces look wrong on the body. Keep the chosen look as code in a `<Name>Cast` module, so it can be made again.
- Hand props: models in `ReplicatedStorage.ShortsKit.Props`, front = -Z, with a clear grip point.
- Store models only after `PropScan`.

## 5. The film's modules
Copy the five Demo modules and rename the prefix (`Demo` → a short name of your video, e.g. `Umb`):
| Module | Holds |
|---|---|
| `ServerStorage.ShortsKit.<P>Set` | builds the places and people |
| `<P>Show` | length `S.LEN`, `S.CUTS` = every shot's start from `shots.json`, the light, the actors; calls the others |
| `<P>A`, `<P>B`... | the choreography, about 10-15 shots per module |
| `<P>Act` | the acting on `BodyKit`, `B.bake()` last |
| `<P>Sfx` | the sounds |

Work in blocks of 3-5 shots: key, `S:apply(t)`, look at stills (start, middle, end), fix, go on. Edit mode shows every frame, no Play needed.
```lua
local S = require(game.ReplicatedStorage.ShortsKit.DemoShow:Clone())(); _G.S = S
S:apply(4.2)      -- any second of the film
S:clean()         -- puts the place back
```
Keep one Studio call under about 20 s; longer work goes in `task.spawn` and you look at the result later.

## 6. Checks
1. `print(require(game.ReplicatedStorage.ShortsKit.Gates:Clone())("<P>", {ignore = {"<held props>"}}))`. What every line means: `body-method.md`, last table.
   The demo itself lists one LIMBS line (8.3-8.6, she takes her half) and a few PROPS lines (stars, cookie bits): both look right in the picture, so they stay.
2. A still of EVERY shot at its key moment, 540 px or wider. Heads whole? Hands on the thing? Soles, black boxes, blank faces? Anything flickering or floating behind?
3. The cuts: 0.03 s before and after.
4. `runs`: `python3 scripts/shot_plan.py runs stories/<slug>` gives the shots where somebody must run.
**Tell the person what you could not fix.** A style choice in `my-style.md` that a check does not like is not a fault.

## 7. Let the person watch
Play, wait about 8 s, then in the **Client**: `_G.W = require(game.ReplicatedStorage.ShortsKit.WatchShow:Clone())("<P>")`; print `_G.W.report`. Take an epoch about 14 s ahead, start
`bash scripts/play_at.sh stories/<slug>/voice.wav <epoch ms>` in the background and call `_G.W.go(<epoch ms>)` in a `task.spawn`. It reports the frame rate. Fix, show again, until the yes.

## 8 and 9. Record and assemble
`docs/recording.md`. Then `python3 scripts/captions.py stories/<slug>/words.json stories/<slug>/captions.ass` and `python3 scripts/assemble.py stories/<slug>`.
Look at frames of `final.mp4` and check in `assemble.json` that its length is the film's.

## 11. Upload
- By hand on studio.youtube.com is the normal way. Write the title (the hook), a two-line description, the music credit from `channel.json` and the tags.
- By script, only when the person asks: `python3 scripts/youtube_upload.py stories/<slug>/final.mp4 --title "..." --description "..." --thumbnail stories/<slug>/thumbnail.jpg`. Always private; the person makes it public.
  It needs their own Google Cloud client (YouTube Data API v3 on, type Desktop app) and `python3 scripts/youtube_auth.py` once, run by them. **YouTube locks uploads from a Google project it
  has not audited to private:** for a video that must become public, upload by hand.

## After it
`ideas.py status <slug> published`, lessons into `docs/my-style.md`, `StashKit.put` for one-off sets, scripts backed up (`scripts/studio_backup.py`, its header), the place saved.
`python3 scripts/cleanup_pc.py` lists what can go; the person runs it with `--go`.
