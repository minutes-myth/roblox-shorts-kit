# How bodies move in this kit

A film is a set of functions of ONE clock: `S:apply(t)` puts every body, prop, lamp and camera where it is at story second `t`. So any frame can be looked at, measured and
fixed, and a slow take shows exactly the same film. No AnimationTracks, no Tweens, no particles.

| Module | Job |
|---|---|
| `FilmKit` | the clock: actors, props, camera, faces, `S:apply`, `S:play` |
| `ActKit` | short words for a shot module: `M.stand`, `M.hop`, `M.cam`, `M.part`, `M.puff`, `M.hearts`... (list in its header) |
| `BodyKit` | turns keyed moves into weight: planted feet, hips first, follow-through, walks and runs |
| `FaceKit`, `EmotionFX`, `FaceTears` | drawn faces, blush, tears |
| `CastKit` | makes a character from catalog items; drawn, swapped or animated catalog faces |
| `PaperKit`, `SkinKit`, `SnowFeet`, `LawnKit`, `WaterFx`, `HitFx` | sheets and cloth, bending shapes, prints, grass, water, impacts |
| `Gates` | every check in one call |

## Order of work
1. **Shot module** (`<Prefix>A`, longer films `B`, `C`...): where people stand, their path and facing, props, cameras. One action per narrated line, times from `words.json`.
2. **Acting** (`<Prefix>Act`) on top of `BodyKit(S, cfg)`: accents, looks, expressions; `B.bake()` once at the end.
3. `LensFit` last. Then the sound list (`<Prefix>Sfx`).
4. `Gates("<Prefix>")`, fix, look at a still of every shot, let the person watch it, only then record.
Change a module = `require` a fresh `:Clone()` of it, or Studio keeps running the old code.

## Before keying a shot, one line for each
1. **Bodies:** wind-up, action, overshoot, settle. Which foot pushes, where does the weight go, what does the free arm do?
2. **What they touch reacts:** the cart rolls, the table jumps and its plates rattle, the bush shakes.
3. **The thing itself has physics:** it speeds up, falls in an arc, bounces, comes to rest. Wheels turn as far as the cart travels.
4. **Faces:** a change on the word, eyes on what matters, a blink on impacts.
5. **Others in the picture:** whoever would notice turns, ducks or gasps.
6. **Ground:** prints, dust, a shadow under everybody.
7. **Camera:** moves with the action, shakes on the hard hit.
8. **Everything the lens sees:** look at the whole still, not only at the actors.

## Contact first
Do this for every touch, in this order:
1. **Can the arm reach?** The target lies within 1.58 studs of the shoulder at size 1.0. Too far = bring the body: step in, lean the hips, crouch. An arm that is too short just points.
2. **One point for both.** The hand's target and the thing's grip point are the SAME function of time (`S:hand(who, side)` gives the hand; the prop rides on it). Never key them apart.
3. **Order:** reach, close on it (0.05-0.1 s, it dents or shifts), only then it moves with the hand, then let go and it falls on its own.
4. **Press in** 0.03-0.2 studs for a grip or a push. Never through.
5. **Prove it:** `HitCheck.touch(S)`, then a close still at the grab, the middle and the release.

## Bodies (`BodyKit`)
- Do not tilt the body forward to talk or react. Use hips (`side`, `drop`), chest (`twist`), head, hands and face. `lean` is damped on purpose; a real pull, fall or landing goes in `cfg.phys`.
- `B.add(who, t, {channel = v}, in, hold, out, wind)` = one accent with a small wind-up. `B.osc` = nods, giggles, shivers. `B.face`, `B.look` = expression and eyes.
  2-4 accents per shot and person, never the same set twice.
- `cfg.sharp` keeps hits snappy. `cfg.calm` = held close moments. `cfg.free` = the feet really are off the ground (falling, sitting, hanging) and ONLY then: it switches off
  planted feet, and a whole scene of it turns a standing person into a statue.
- A listener reacts, a talker uses hands and weight. Then a real rest, on purpose.
- A body that travels with no walk and no `cfg.free` keeps its feet where the shot began, sinks and tips like a ragdoll. Use a walk, a run or `cfg.free`.

## Walks
Key only the path and the facing; `actor:walk(t0, t1)` picks the steps from the real path.
| Kind | Looks like |
|---|---|
| forward | long steps, knee leads, heel lands ahead, opposite arm and leg |
| `{run = true}` | short fast strides, high knees, pumping arms, both feet off the ground. Path at 9 studs/s or more, 13+ for a wild chase |
| faster than 4.5 studs/s without `run` | still READS as a walk: never use it for "ran" |
| backward | short careful steps, arms quiet |
| sideways | step and close, feet never cross |
- Under 2.2 studs it becomes one or two planned steps. `keepR` / `keepL` keeps an arm that holds something.
- Plan the path BEFORE keying: a body with swinging arms is 4 studs wide, so stay 2 studs from every table edge and seat. Corners = waypoints, not a straight line through a table.
- A door lets one person through: one goes first, the other about 4.5 studs behind.

## Two bodies close together
- Side by side: roots at least 4.1 apart (sitting too), or every arm is inside the other's arm.
- Limbs that cross: decide who is in FRONT or ON TOP and give that hand its own depth, about 0.95 studs between arm centres. A hand on a chest = 0.97 from its middle.
- Holding hands: roots about 4.6 apart, both arms roll toward each other, hands meet at the bottom of a V.
- Hugging from behind: hands on top of the shoulders, roots 2.4 apart or more.
- After every new pose look again: no raised arm over a face, nobody cut at the edge of the frame.

## Heavy things
Hands ride the thing (both hands, both people). It dips 0.05-0.08 studs with every step and answers late. The bodies pay: knees give, steps get shorter, a wind-up before the lift, a
breath after setting it down. It sheds something (dust, leaves, drops), lands with a thud and a damped wobble.

## Falls and crashes
Five parts, each visible: tip over, flail in the air, hit, struggle, get out with a reaction. What they crash into acts too, and stays broken. Never fly in as a stiff pose and cut to "sitting".

## Soft ground
On snow, sand or mud: `SnowFeet(S, {places = ..., sink = 0.2})` right after `B.bake()`. Every step leaves a print with a rim. On road and floors: soles flat on it (within 0.02), no marks.

## Sheets, cloth, straps (`PaperKit`)
Carried only at the hand; it hangs, swings late and rests on bodies, never inside them. **It moves only when it is moved:** a still hand means a still sheet.

## Faces
- One feeling per beat; a sad, hurt or scared line never gets a smiling face. Three ways, chosen per character in `CastKit.make`: drawn faces (`FaceKit`, every emotion there is),
  catalog heads swapped in one frame (`faces = {...}`), or one animated catalog head (`live = headId`).
- `FaceControls` differ per head. Test which ones really move the mesh before building an emotion on them.
- In Edit a face shown for the first time can be blank until its picture has loaded; before a take `S:warmFaces()` shows each one once.

## Smooth
The tools smooth heads, eyes and arms by themselves. What breaks it: a filter that reads across a cut, a hard switch or clamp (fade it over 0.4 s), two big head turns within 0.2 s
(give a turn 0.25 s or more), a hand target on a raised arm that spins it. A tiny jerk nobody sees is fine; stop polishing there.

## Shots join up
Look at every cut 0.03 s before and after. Nobody changes sides or jumps, unless the story changed place. A move that crosses a cut has already begun before it. Whoever the line is
about is in the first frame of the new shot, unless the shot is their entrance.

## Checks (Edit mode, before anybody watches)
`print(require(game.ReplicatedStorage.ShortsKit.Gates:Clone())("<Prefix>", {ignore = {"HeldProp"}}))`

| Line | Good |
|---|---|
| lens | nothing says STILL CUT |
| sounds on every hit | SOUND PASS |
| faces | PASS: every face the film asks for is on that actor |
| limbs in heads / limbs | nothing deeper than about 0.3; a hand that meets a hand is fine when the still looks right |
| hands touch | every line left is a hand that points or waves on purpose |
| soles | nobody's shoe soles point straight at the lens (they read as black boxes) |
| bodies in things | no WALL lines, nothing over 0.3 for more than a frame, except effects and held props |
| walks | PASS: planted feet slide 0.3 studs/s or less, no leg going the wrong way |
| people enter the shot | PASS |
| life | under about 17 % still. Look at every rest it lists: on purpose, or forgotten? |
A pass means no mistakes, not that it moves well. Watch it, put it beside your best video, and ask which shots are only a face changing.
