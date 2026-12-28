---
name: roblox-camera
description: "Use when scripting or fixing Roblox camera behavior: CFrame placement, screen raycasts, first/third-person, shoulder views, cutscenes."
when_to_use: "Also when the camera clips through walls, goes outside a room, jitters near furniture or stairs, is blocked by something, frames the wrong thing in the 3:4 crop, planning the shots of a video, aims wrong on touch or gamepad, or needs a death cam or spectate view."
last_reviewed: 2026-11-27
sources:
  - https://create.roblox.com/docs/reference/engine/classes/Camera
  - https://create.roblox.com/docs/reference/engine/enums/CameraType
  - https://create.roblox.com/docs/reference/engine/datatypes/CFrame
  - https://create.roblox.com/docs/reference/engine/classes/ViewportCamera
  - https://create.roblox.com/docs/reference/engine/classes/Player
  - https://create.roblox.com/docs/workspace/camera/free-camera
  - original
  - https://raw.githubusercontent.com/Roblox/creator-docs/main/content/en-us/reference/engine/classes/WorldRoot.yaml
---

# Roblox Camera

> **Making a video with this kit: the last two sections are the ones you need. The rest is for games.**

## When to Load

Custom camera behavior (cutscenes, follow, shoulder or orthographic views), `CFrame` placement, screen raycasts, shake and recoil, or a non-default player view. Client-only.

## Quick Reference

- `workspace.CurrentCamera`, one per client. `CameraType = Scriptable` takes full control; otherwise defaults overwrite your CFrame every frame. `CameraSubject` can't be `nil`.
- Types: `Custom` (default), `Scriptable`, `Fixed`, `Follow`/`Track`/`Watch`/`Attach`, `Orbital`.
- Properties: `CFrame`, `FieldOfView`, `FieldOfViewMode`, `NearPlaneZ`, `ViewportSize` (safe area), `Focus`; `ProjectionType = Orthographic` + `OrthographicSize`/`OrthographicMode`.
- CFrame: `CFrame.lookAt(pos, target)`, `CFrame.Angles(rx, ry, rz)`, `cf * offset`, `cf:Lerp(goal, a)`. `CFrame.new(pos, lookAt)` is legacy; `SetRoll` is outdated.
- Custom loop on `PreRender` (not `Heartbeat`):

```luau
camera.CameraType = Enum.CameraType.Scriptable
RunService.PreRender:Connect(function(dt)
    local desired = CFrame.lookAt(head.Position - offset, head.Position)
    camera.CFrame = camera.CFrame:Lerp(desired, math.min(dt * 10, 1))
end)
```

- Rays: `ScreenPointToRay` (with GUI inset) vs `ViewportPointToRay` (without); unit length, so scale `Direction`.
- Render order: assist at `Enum.RenderPriority.Camera.Value - 1`, overlays at `+ 1`.
- Rotational kicks drift the default camera's aim: remove at `Camera - 2`, re-apply at `Camera + 3`. Additive offsets pile up on `Scriptable`.
- Fast subjects: velocity-led follow on an anchored proxy part.
- `ViewportCamera` for `ViewportFrame`s (replicates); `Player:GetCameraState()` under Server Authority.
- VR: `GetRenderCFrame()` for the true view.

> Details: [references/full.md](references/full.md)

## Shots for a video in this kit
These are a proven start for fast story Shorts. `docs/my-style.md` wins where it says something else (a calm channel holds its shots longer).
- Judge everything in the real portrait 3:4 view (device "Shorts 3x4", 1080x1440). Nothing the line needs is cut off; fix it by moving the camera or widening the lens.
- ONE shot per narrated sentence or event, 1.5-3 s (the hook 2-4 s); only reactions and impacts get 0.5-1 s. Plan them in `shots.json`
  (`scripts/shot_plan.py check` = PASS). Medium (knees up) or wide by default, close-ups about a quarter of the shots, for emotion.
- Frame 1 is the premise already happening and moving, never a calm view of the place. A new person gets their own medium shot on the line that names them.
- The camera is never a dead tripod and never teleports inside one place: a slow push, drift, pan or follow. Neighbouring shots do not look alike.
- A fast mover sets the camera's timing: give the lens the same ease as the path, and leave room AHEAD of them.
- Cameras are keyed with `M.cam(t, seconds, place, eye, at, lens, eye2, at2)` in the shot module (see `DemoA`). `LensFit` then widens a lens until no head is cut;
  a line that says STILL CUT means the camera itself stands wrong.
- Look at a still of EVERY shot at its key moment, and scan the whole clock for heads half off a side edge.

## Where the camera stands
| Rule | What it means |
|---|---|
| **The story is in the middle** | What the line says (the person, the thing, the action) sits in the centre and reads at a glance on a phone |
| **Open space round the lens** | No wall, shelf or furniture within about 2 studs, nothing between the lens and the subject |
| **Close to what is talked about** | Close or medium on the face or thing the line names, the full body for an action, wide only for scale |
| **Inside stays inside** | A shot in a room keeps the lens in that room: never outside a wall, above the ceiling or in a part |
| **No jitter** | The path is smooth inside a shot; snaps happen only on cuts |

In a room the lens stands in the OPEN MIDDLE and shoots TOWARD a wall or a corner. Eye level for most, slightly high for somebody on the floor, low for a giant.
**Contact is in the picture:** when a line is about a grab, a pull or a hit, the lens sees the hand meet the thing.
