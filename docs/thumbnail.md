# Thumbnail

A poster made in Studio with the characters of the video: 9:16, 1080 x 1920. Letters, colours and layout are the channel's own.

## What makes people stop
1. **Something happens between two people** (or a person and a thing), with real touch. Not two people standing side by side.
2. **Big faces, two different feelings**, both clear.
3. **Three or four short words**, huge.
4. **One thing that tells the story**: a letter, a phone, a cookie.
5. **Bright edges** on hair and shoulders, so that people stand off the background.
6. **Something to see in the lower half**, not one plain colour.
It shows what is really in the video. Expect 5 or more tries.

## How (for Claude)
```lua
local RSI = game.ReplicatedStorage.ShortsKit
local S = require(RSI.DemoShow:Clone())(); S:apply(8.65)     -- then pose the actors; never S:apply again after the light
local V = Vector3.new
local P = require(RSI.PosterKit:Clone())(S, {place = "yard", eye = V(2.5, 3.8, -13.6), at = V(2.5, 4.3, -3.2), fov = 68}); _G.Poster = P
P.device(true)                         -- the 9:16 screen
P.light("day", {S.actors.BO.m.Head, S.actors.MIA.m.Head})
```
1. Camera about 10 studs away with a wide lens (68): people fill the width, the world shows behind. The top third stays free for the words. No hair or arm over eyes and mouth.
2. Ground marks when they stand on soft ground (`P.feet`, `P.track`), `P.edges` for bright rims by day. No flying effects (hearts, stars): they take the eye away from the faces, so pick a second without them.
3. Real pixels off the turned monitor: start `bash scripts/poster_shot.sh outbox/thumb-<slug>` and **at once** `P.shoot()` in Studio. About 50 s later there are three pictures.
4. ```
   python3 scripts/poster_thumb.py shade outbox/thumb-<slug>/still.png outbox/thumb-<slug>/shaded.png outbox/thumb-<slug>/white.png outbox/thumb-<slug>/black.png day
   python3 scripts/poster_thumb.py title outbox/thumb-<slug>/shaded.png stories/<slug>/thumbnail.jpg short "MY LAST:white" "COOKIE!:purple" --day
   ```
5. Look at the picture, at the small one, and at `_vs.jpg` beside the best one so far. Save the best ever as `brand/best_thumbnail.jpg`. Then `P.restore()`.
YouTube asks for a verified phone number before it takes own thumbnails (youtube.com/verify). For Shorts it may only let you choose the picture in some places; the person sets it by hand.
