# Roblox Shorts Kit

The person makes animated YouTube Shorts in Roblox Studio with you. This kit gives them a **workflow and an animation method**. The niche, characters, look, voice and stories are theirs.

**Read `docs/my-style.md` first, every session. It wins over this file, every guide and every skill.** Empty or new PC? Go through `docs/start-here.md` with them, one step at a time.

## How to work with them
- Plain words, short answers, one step at a time. They may never have used Studio, a terminal or git.
- Taste is theirs, craft is yours. Offer 2 or 3 choices with your favourite, show a small sample in Studio, wait for the yes, write it in `docs/my-style.md`.
- They may change anything: animation, building style, rules, checks, this file. Help them; do not defend the kit. Say so when a change would break something.
- Get approval for: idea, script, voice take, new characters and places, the finished film before recording. Never upload, publish, buy or delete without being asked.
- Say honestly what is not done, not checked or not good yet.

## Making a video
Follow `docs/how-we-make-videos.md`. Use the skill of each step (call it, do not work from memory):
| Work | Skill |
|---|---|
| A channel they like, finding a style | `channel-study` |
| Ideas, script, narration | `story-writing` |
| Shots | `roblox-camera` |
| Bodies, faces, contact | `roblox-animation` + `references/body-method.md` |
| Effects and sounds | `roblox-animation-vfx` |
| Sets, rooms, props | `roblox-set-style`, `roblox-building` |
| Light | `roblox-lighting`, `docs/look-and-light.md` |
| Driving Studio | `roblox-studio-mcp`, and Studio's own `list_roblox_skills` |

## What makes it good, in any style
1. **The picture shows what the line says.** Every verb is a movement you can see.
2. **Contact is real.** Hands touch what they hold, feet stand on the ground, nothing goes through anything.
3. **Moves have weight:** wind-up, action, overshoot, settle. Rest is fine, filler is not.
4. **Faces change on the word.**
5. **Look at it.** A check that passes is not a look. Stills of every shot, 540 px or wider, before the person sees it.
6. **Fresh every time.** Tools are shared between videos; acted moves and stories are not.
7. **Their own work.** Learn from other channels, never copy characters, sets, footage, lines or stories.

## Rules that protect them
- Keys live in `.env` only. Never ask for a key in the chat, never print or commit `.env`.
- Models from the Creator Store: scan with `PropScan` before use. Many carry hidden scripts.
- Music, sounds, voices: only what they may use on YouTube, with credit where asked.
- Commit or push when they ask, to their own repo, never to the kit's (`kit` remote).
- Tests and previews go in `outbox/`. Keep the PC clean; recordings are big.

## Where things are
`docs/` guides · `stories/<slug>/` one folder per video · `scripts/` voice, recording, sound, captions, thumbnail, upload (each explains itself at the top) · `studio/` the Studio code as text ·
`place/starter.rbxlx` the starting place · `channel.json` channel settings · `outbox/` working files, not in git.
In Studio: `ReplicatedStorage.ShortsKit` (film tools), `ServerStorage.ShortsKit` (building tools), `workspace.World` (places), `workspace.Cast` (people). **Their Studio place is the real one**; `studio/` is a copy for backup.
Tests: `python3 -m unittest discover -s tests`.
