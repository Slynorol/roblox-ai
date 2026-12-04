# Animation references

Motion references for character animation, combat timing and interface motion.
Every file here is either a GIF you can scrub frame by frame or a still that
shows a key pose.

## Folders

| Folder | What it shows | Use it for |
| :--- | :--- | :--- |
| `01-button-hover-scale/` | Button scale and settle | UI hover and press feedback |
| `11-tab-switch/` | Tab indicator travel | Menu and tab transitions |
| `16-idle-breathing/` | Subtle idle motion | Making a character feel alive |
| `17-run-cycle-lean/` | Run cycle with forward lean | Locomotion, sprint feel |
| `19-punch-combo/` | Multi-hit punch sequence | Combat pacing and hit timing |
| `20-sword-swing-combo/` | Sword arc and follow-through | Melee weight and recovery |
| `27-cast-spell/` | Wind-up, release, settle | Ability casts |
| `29-dash-and-slide/` | Fast translation with a stop | Dashes, slides, dodges |
| `33-2d-sprite-reference-sets/` | Sprite sheets and pixel characters | 2D and billboard animation |
| `curated-2026-11/` | Mixed highlights | Quick direction checks |

## How to read a motion reference

1. Count the frames of the anticipation, the action and the recovery separately.
   Most amateur animation has no recovery, which is why it feels snappy and dead
   at the same time.
2. Find the frame where the silhouette is clearest. If there is no readable
   silhouette at any point, the pose is not doing its job.
3. Watch the arc, not the character. Hands, weapons and props should travel on a
   curve rather than a straight line.
4. Note the easing. A fast-in, slow-out action reads as heavy; the reverse reads
   as light.
5. Check the loop point on cycles. Idle and run should not pop.

## Using these in Roblox

- Rebuild the timing first with three keyframes, then add the in-betweens.
- Set `AnimationTrack.Priority` deliberately: `Idle`, `Movement`, `Action`,
  `Action2`. Priority mistakes are the most common cause of "my animation does
  not play".
- Keep combat animations short. A punch that takes longer than about 0.35 s
  feels unresponsive in a Roblox game, regardless of how good it looks.
- Match the camera and the effect timing to the animation, not the other way
  around.

## Rights

Mixed sources, inspiration only. See the
[rights section](../README.md#rights) in the root README.
