# Recording (for Claude)

The person said yes to the film in Studio, and the checks are clean. Tell them: **"I am recording for about N minutes. Please do not touch the mouse or keyboard. Your second monitor turns and comes back."**

Below: `P` = the film's prefix, `LEN` = its length in seconds, `slug` = the story folder.

## 1. Before
1. Save the place and **wait until Studio says it is saved**, then start Play.
2. Device "Shorts 3x4", portrait, fit to window (`SetupPlace.devices()`). Nothing selected, no pop-ups. No Roblox game running (it halves the frames).
3. About 8 s into Play, in the **Client**:
   `task.spawn(function() _G.T = require(game.ReplicatedStorage.ShortsKit.TakeKit:Clone())("P") end)`, wait until `_G.T` exists, print `_G.T.report`.

## 2. The take, at half speed
1. In the background: `bash scripts/record_studio.sh <2*LEN + 70> take.mp4`. Two Studio windows open: put `TITLE="<part of the right window's title>"` in front.
2. About 19 s later, when the monitor has turned: `task.spawn(function() _G.T.go(0.5) end)`. It shows a pink card for 1 second, then the film. Make no other Studio call until it is over.
3. Wait for the recorder to end. The monitor comes back by itself.
```
python3 scripts/crop_take.py outbox/raw/take.mp4 <2*LEN> outbox/raw/half.mp4
ffmpeg -i outbox/raw/half.mp4 -vf "setpts=0.5*PTS,fps=60" -t <LEN> -an -c:v libx264 -crf 16 stories/slug/video.mp4
```
Only some shots are bad? `_G.T.go(0.5, {{6.9, 10}})` records just those stretches, each after its own card. `crop_take.py <raw> <2 * seconds> <out> <search from s>` finds the next card. Every stretch holds its first pose for 1.5 s
first: cut there, and keep the total length.

## 3. Check the picture
- `python3 scripts/take_stutter.py stories/slug/video.mp4` = no pauses (a shot that is still on purpose may be listed).
- `python3 scripts/cut_jumps.py stories/slug/video.mp4 stories/slug/shots.json`: look at each cut it lists.
- Look at the first, middle and last frame of **every** shot, 540 px or wider.
- Sharp faces: `scripts/face_sheet.py` (its header). Blurry clothes: take the Shirt out and put it back, or restart Studio.

## Sound
The picture has no sound yet. Every effect is captured once, alone, and then laid at its exact time.
1. Play, Client, film built as above. `M = require(RS.ShortsKit.PSfx:Clone())`.
2. Per part (`parts` in the answer says how many): start `video_capture` (Client, about 30 s) and run `M.tape(_G.T.S, <part>)`. Save its answer as `stories/slug/sfx/tape<part>.json`; copy the capture beside it (the newest file in `python3 scripts/pc.py captures`). Studio's volume is up.
3. `python3 scripts/sfx_track.py stories/slug/sfx/track.wav <capture1> <tape1.json> [<capture2> <tape2.json> ...]`
4. Clothes: `S:rustles(LEN)` as JSON into `rustles.json`, then `python3 scripts/rustle_mix.py sfx/track.wav rustles.json sfx/mix.wav` (in the story folder; use full paths).
5. `stories/slug/sfx.json`: `{"items": [{"t": 0, "file": "sfx/mix.wav", "vol": 1}]}`

## Put it together
```
python3 scripts/captions.py stories/slug/words.json stories/slug/captions.ass
python3 scripts/assemble.py stories/slug
```
Voice clearly on top, music far under it, no effect that startles. Another track or no music for one video: `stories/slug/music.json` (header of `assemble.py`).

## This PC
`python3 scripts/pc.py encoder` shows which graphics card records. This way was used on an AMD card; NVIDIA and Intel are chosen automatically but were not tried in a real take, so **make a 10-second test with the demo first** and look at it.
