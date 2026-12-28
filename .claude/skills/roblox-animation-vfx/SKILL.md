---
name: roblox-animation-vfx
description: "Use when adding, changing, or fixing Roblox animations, particles, beams, trails, tweens, camera shake, or other visual effects."
when_to_use: "Also when an effect is invisible, too weak, laggy or doesn't clean up, an animation won't play or blend, and when reviewing game feel or hit feedback."
last_reviewed: 2026-11-27
sources:
  - https://create.roblox.com/docs/reference/engine/classes/AnimationTrack
  - https://create.roblox.com/docs/animation/using
  - https://create.roblox.com/docs/reference/engine/classes/Animator
  - https://create.roblox.com/docs/reference/engine/classes/ParticleEmitter
  - https://create.roblox.com/docs/effects/particle-emitters
  - https://create.roblox.com/docs/tutorials/use-case-tutorials/vfx/create-volcanoes
  - https://create.roblox.com/docs/tutorials/use-case-tutorials/vfx/create-waterfalls
  - https://create.roblox.com/docs/reference/engine/classes/TweenService
  - https://create.roblox.com/docs/projects/server-authority
  - https://create.roblox.com/docs/projects/server-authority/techniques
  - original
  - https://raw.githubusercontent.com/Roblox/creator-docs/main/content/en-us/reference/engine/classes/Instance.yaml
  - https://create.roblox.com/docs/animation/graph-editor-state-machine
  - https://create.roblox.com/docs/animation/expressions
  - https://create.roblox.com/docs/reference/engine/classes/AnimationConstraint
  - https://create.roblox.com/docs/reference/engine/classes/Highlight
---

# roblox animation and vfx

> **Making a video with this kit: read the last section, it is the one you need. The rest is for games.**

## When to Load

Animation, graphs, procedural poses, particles, beams, tweens, effect cleanup.

## Quick Reference

**Animation**
- `Animator` under the `Humanoid` (`AnimationController` for other rigs); set `Priority`; cue effects from `GetMarkerReachedSignal()`. `Ended` = post-fade; `Stopped` includes `Stop()`.
- Animation Graphs: load like an `Animation`, drive with `track:SetParameter()`. Give competing state-machine transitions distinct priorities (ties are random).
- New R15 rigs use `AnimationConstraint`, not `Motor6D`. Multiply poses into `.Transform` in `PreSimulation`; find joints lazily, accept both.
- Server Authority: `BindToSimulation()` (needs `Workspace.UseFixedSimulation`); query tracks (`GetTrackByAnimationId`), don't cache; key predicted effects, make them reversible.

**Effects**
- Bursts: `Rate = 0` + `:Emit(n)`, timed by `EmitCount`/`EmitDelay` attributes; clean up after the longest lifetime (max 20 s).
- Phases: warning, contact, peak, fade. Silhouette first.
- Cap effects per kind; scale extra layers by frame time, not `SavedQualityLevel`; pool.
- Small additive accents need `Brightness`; `TimeScale = 0` freezes particles (hitstop, screenshots).
- Beams/trails need stable attachments and an owner. `Highlight` cap is 255; disabled ones still count.
- Upload every texture; preload the image id, not a Decal id.
- Springs: fixed substeps and clamped dt, or they explode at 30 FPS.

**Details:** `references/full.md` (graphs, joints, `EffectPlayer`, budgets, feel, viewmodels).

## Effects and sounds in a video of this kit
**For a video this section wins over everything above.** Loudness, timing and method are the kit's; the LOOK of the effects is yours (`docs/my-style.md`).

**Effects**
- Every effect runs on the story clock, so any frame can be checked and a half-speed take looks the same. Roblox particles, smoke and fire run on their own clock:
  the kit uses small modelled pieces instead (`HitFx` stars and swooshes, `ActKit` puffs, bursts and hearts, `WaterFx`, `SnowKit`). Want particles anyway? Then record at full speed.
- Every impact = ONE layered effect + ONE sound on the same frame, and a small shake when it is hard. Big ones sit BEHIND the body. One signature effect per video.
- Soft moments (a look, a whisper) get no effect. A frame full of effects has no focus.
- A new effect goes into its own shared module, so the next video can use it.

**Sounds: go shot by shot and ask "what here would I hear?"**
| Action on screen | Sound (pitch, trim) | Effect |
|---|---|---|
| Shock, reveal, caught | `pop` 0.8 | `burst` round the head |
| A thing lands, is put down, a hard-floor run | `thudS` 1.1-1.4, trim 0.2-0.7 | a small `puff` |
| A body falls, a table is slammed | `bodyHit`, `thudL` | `M.hit` behind it + shake |
| Into a pocket, snatched, cloth | `rustle`, trim 0.3-0.5 | none |
| Snow | `snowHit`, `snowStep` | `spray` |
| Leaves or a bush | `leaves`, `leavesS` | flying leaves |
| Metal, plates, paper, a door | `clang`, `dishes`, `paper`, `slideDoor` | none or a ring |
| Realisation, magic, a lucky find | `sparkle` | `burst`, small |
| A bite, a kiss, a tap on glass | `chomp`, `smooch`, `clickPhone` | none or `hearts` |

- One sound per action, on the frame it happens, never repeated while something is held. Ordinary steps stay silent; a RUN gets a soft step.
- The sound fits the material (skin = `skinRub`, cloth = `rustle`, writing only on paper) and ends with its action. A voice-like sound (giggle, moo) plays to its end.
- **Nothing is ever loud.** Volume = the sound's own `LEVEL` x the distance from the camera, never over `K.CEIL`. `SfxKit` does this; never write a volume by hand.
- The list of a video is its `<Prefix>Sfx` module (see `DemoSfx`). Check: `HitCheck.silent` = SOUND PASS.
- **A new sound:** find it in the Creator Store (sounds made by Roblox or "Pro Sound Effects" are safe on YouTube, unknown uploads may not be), let the person hear it, then measure
  it in Play with an `AudioPlayer` wired to an `AudioAnalyzer`: `PEAK` = highest `PeakLevel` x LIB volume x 0.71, `LEAD` = the `TimePosition` of the hit.
  Put both and a `LEVEL` in `SoundKit`. (`Sound.PlaybackLoudness` is another scale: never use it for this.)
