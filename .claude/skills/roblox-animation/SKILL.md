---
name: roblox-animation
description: "Use when animating characters for a video in this kit: walks, runs, sits, falls, hugs, faces, eyes, blinks, head turns, hands that touch or carry things, contact gaps, floating or sliding feet, limbs inside bodies, stiff or dull shots."
---

# Animating a video

**[references/body-method.md](references/body-method.md) is the method.** Read it before the first shot. The demo film (`DemoShow`, `DemoA`, `DemoAct`) is the smallest complete example:
copy its structure, never its moves. How snappy, calm, soft or exaggerated the moves are is the channel's own choice (`docs/my-style.md`); the rules below hold for every style.

| Rule | What it means |
|---|---|
| **Contact is real** | A hand that grabs, pulls, pushes or holds is ON the thing, never hovering. Reach, then grip, then it moves with the hand. Check: `HitCheck.touch(S)` |
| Contact has force | A light touch = the surfaces meet. A grip, a hug or a foot in snow presses in 0.03-0.2 studs, never through |
| Limbs never pass through | One limb lies on top of or in front of the other. Check: `HitCheck.limbs(S, 0.2)` |
| People walk into the shot | Nobody pops up. Check: `MotionCheck.enter` |
| Ease everything | Wind-up, speed up, overshoot, settle; hips, then chest, then arms, then head. Nothing linear, nothing snaps |
| Small moves count, rest is fine | Every move has a cause in the story; a body with no reason to move may rest |
| Knee trick | An R6 body has no knees: where a knee would bend, the leg moves AND turns so that its top reads as the knee. Straight stick legs look dull |
| Faces | Eyes AND mouth change on the word (`actor:emo`, `actor:to(t, 0, {face = ...})`) |
| The verb is the move | "Ran" is a run, "sneaked" is a sneak: the picture does what the line says |
| Fresh every time | Tools are shared between videos, acted moves are not |
