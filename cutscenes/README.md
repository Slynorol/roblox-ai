# Cutscene references

Framing, camera placement and dialogue presentation. These are stills rather
than clips, so they are for composition and staging, not for timing.

## Folders

| Folder | What it shows | Use it for |
| :--- | :--- | :--- |
| `05-over-the-shoulder-dialogue/` | Two-character conversation framing | Dialogue scenes, NPC interaction |
| `10-impact-hit-stop/` | Freeze-frame impact composition | Finishers, critical hits |
| `17-visual-novel-dialogue-scene/` | Dialogue box over a scene | Visual novels, story intros |
| `curated-2026-11/` | Mixed cinematic frames | General direction |

## What a cutscene reference is actually teaching

- **Camera height.** Eye level, chest level and low angle change who has power in
  the shot. Note which one the reference uses and why.
- **Headroom and lead room.** Where the subject sits in frame, and how much space
  is left in the direction they are looking or moving.
- **Foreground occlusion.** A shoulder, a doorframe or a plant in the near field
  adds depth for almost no cost.
- **Lighting contrast.** Cutscenes usually push contrast further than gameplay.
- **UI intrusion.** In a visual novel shot, note where the dialogue box sits and
  how much of the scene it covers.

## Using these in Roblox

1. Build the shot with a `Camera` in `Scriptable` mode and a fixed `CFrame`. Do
   not try to do cinematics with the default follow camera.
2. Use `TweenService` on the camera `CFrame` for moves, and `Camera.FieldOfView`
   for emphasis.
3. Keep cutscenes skippable. Always provide a skip that restores the player's
   camera and control state, and test it.
4. For dialogue, a `ScreenGui` with a fixed aspect container and a
   `UIAspectRatioConstraint` survives phone and desktop better than absolute
   offsets.

## Rights

Mixed sources, inspiration only. See the
[rights section](../README.md#rights) in the root README.
