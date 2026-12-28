---
name: roblox-set-style
description: Use when designing or dressing a set for a video in Roblox Studio (streets, houses, rooms, schools, forests, any genre) - choosing the channel's own look, colours, shapes and props, or inserting Creator Store models.
---

# Your own set style

**The look is the channel's own choice.** This page is HOW to get a look that holds together, not WHICH look. What was decided is written in `docs/my-style.md`; it wins over
everything here. Nothing written there yet? Ask the person, show 2 or 3 small samples in Studio, write down what they pick.

## 1. Decide once, then stay with it
| Decide | Examples |
|---|---|
| Shapes | chunky and round, sharp low-poly, blocky, realistic |
| Colours | 5 to 7 main colours + one white or dark trim; pastel, neon night, earthy, black and white |
| Surfaces | smooth plastic, painted boards, brick, wood grain |
| Plants, cars, street things | one family, the same shapes and colours as the buildings |
| Light | the usual time of day, how strong the shadows are (`docs/look-and-light.md`) |

A thin realistic lamp beside chunky cartoon houses is a fault, even in the background. Before showing a new place: put a still of it beside a still of the last one. Same world?

## 2. What makes any style look good
- **Nothing is one flat colour.** At least 3 tones as real layers: dark inside or underneath that peeks out, the main colour outside, light on top or at the edge.
  Shade shifts the colour too (green to blue-green, warm to red-brown), it never just goes grey. `DepthKit` (`tones`, `tiers`, `check`) helps.
- **Broken edges and few pieces:** zigzag, scallops, facets. Quality comes from tone and clean edges, not from more parts.
- **Near, people, dressed things behind, far:** four layers in the picture. No shot looks into the void: ground, hills or houses, then sky.
- **The ground is part of the picture.** Bare flat grass or snow looks unfinished: `LawnKit` (grass), `SnowKit` + `SnowFeet` (snow, sand with `look = "sand"`), `DigKit` (soil).
- **Never busy:** the people and the one important prop stay the clearest things in the frame.
- Readable at phone size: big signs with short words, thick trim, oversized hand props.
- No two neighbours alike: another roof, colour, door side, height.

## 3. Build only what the camera sees
1. List the places in `shots.json`. Does one exist already? Reuse it: a world that comes back makes a channel recognisable.
2. Get references, block the set out, look through every planned camera in the 3x4 device, then dress what is in the picture and close the rest off.
3. Put it under `workspace.World`, with a part named after the place in `World.Places` as its origin (see `DemoSet`). Shots use that place's own coordinates.
4. Check the scale with a character: a body is 5 studs. Doors about 8, counters at the chest, tables at the hip, trees 15-25.
5. Sets no video uses now: `StashKit.put`. Rooms: `RoomKit` (furniture and four themes, change them), hidden outside their shots with `RoomHide`.

**Rooms:** closed on all sides, a clear aisle for people and camera (two people side by side need 9.5 studs, a door lets one through), one hero piece per wall, a lamp you can see.

## 4. Props
- Correct and specific, never boxes: shoes in a shoe shop, breads in a bakery. Papers and screens carry readable text.
- Creator Store first for small and background things, recoloured to your palette. Build the thing a shot is about yourself.
- A prop somebody grabs needs a clear grip point, and it touches what it stands on.

## 5. Store models: ALWAYS scan
- Insert into `ServerStorage.ShortsKit.PropLib` only, then `require(PropScan:Clone()).clean(model)`: it deletes every script, ScreenGui and Remote. Many free models carry hidden
  scripts; "no scripts" in the description means nothing. New uploads stuffed with keywords are the worst, old plain ones were mostly clean.
- Skip brands and characters from other games, films or shows. A Decal's asset id is not its image id: read the inner Texture.

## 6. No flicker, nothing floats
- Never two faces on one plane: offset by 0.02 studs or more. `ZFix.safe(set)` finds and fixes them, then look at a still.
- Everything placed really touches its ground, and faces the way it is used (benches look at something, mailboxes at the road).
