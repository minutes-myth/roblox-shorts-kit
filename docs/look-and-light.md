# Look and light

**The look is yours.** This page shows the tools and a few habits that help any style. The decisions belong in `docs/my-style.md`; how to design a set: the `roblox-set-style` skill.

## Light (`ShaderLight`)
One line in the film's Show: `S.light = require(RSI.ShaderLight:Clone())(S, {{0, "day"}, {27.7, "golden"}, {45.7, "night"}})` = {second, mood}.

| Mood | For |
|---|---|
| `morning` `day` `golden` `sunset` `dusk` `night` | outside |
| `snowday` `snowsunset` | outside with snow |
| `indoor` | rooms with a lot of daylight |
| `bulb` | a room lit by a lamp you can see: `lamps = {kitchen = {from, aim}}` (its header) |
| `window` | a room with daylight through its windows |
| `space` | no sky |

- Change a mood for one film: `{0, {mood = "day", ClockTime = 9}}`. Make your own: copy one in `M.MOODS`.
- The light comes from the side, so that faces and bodies have a bright and a shaded half. Straight from the camera looks flat.
- Skin is never white and never black. Look at faces first, then at the sky.
- After `S:apply` the film owns the Lighting. `S.light.off()` gives it back.

## Tools for the world
| Tool | Makes |
|---|---|
| `LowTrees` | trees, bushes, flowers in one low-poly family |
| `LawnKit`, `DigKit`, `SnowKit` + `SnowFeet` | grass, soil, snow or sand with prints |
| `WaterKit`, `WaterFx`, `LakeKit` | drawn water, splashes, a lake |
| `RoomKit`, `RoomHide` | rooms with furniture in four themes, only there while a shot sees them |
| `DepthKit`, `CarveKit` | tones, layers, clean cut shapes |
| `StashKit`, `ZFix`, `PropScan` | put sets away, remove flicker, clean store models |
Each explains itself in its header. They have a chunky cartoon look: change the colours and shapes, or build your own beside them.

## Frame rate
Studio must hold about 60 frames per second while it plays, or the film is recorded at half speed (the normal way here). Few big parts beat many small ones, repeated things are clones, far things are simple,
rooms and unused sets are not in the world. Check with `WatchShow`: it prints the frames per second and every pause.
