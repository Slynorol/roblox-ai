# VFX references

Effect references, one folder per effect family. Each folder holds either a
capture of the effect in engine or the texture and sprite sheets used to build
it.

## Folders

| Folder | Effect |
| :--- | :--- |
| `01-hit-spark/` | Melee and bullet impact spark |
| `02-slash-arc-trail/` | Sword arc and trail |
| `04-speed-lines-dash/` | Speed lines and dash streaks |
| `05-anime-impact-frame/` | Stylised impact freeze frame |
| `09-magic-circle-cast/` | Casting circle and rune ring |
| `10-heal-aura/` | Healing aura and rising particles |
| `13-water-splash/` | Water impact and splash |
| `14-fireball-explosion/` | Projectile and explosion |
| `15-black-hole-vortex/` | Vortex and suction |
| `17-teleport-portal/` | Portal and teleport |
| `19-rain-and-snow/` | Weather |
| `21-smoke-puff/` | Smoke and dust |
| `22-torch-fire/` | Persistent flame |
| `26-level-up-burst/` | Reward burst |
| `30-damage-number-pop/` | Number pop animation |
| `33-powerup-aura-flames/` | Persistent power aura |
| `35-particle-texture-library/` | Reusable particle textures |
| `36-cartoon-vfx-spritesheets/` | Spritesheets for billboard effects |
| `curated-2026-11/` | Mixed highlights |

## How to read an effect

1. **Split the effect into layers.** Most good Roblox effects are two or three
   emitters: a core, a trail or debris, and a flash. One emitter is almost never
   enough, and five is almost always too many.
2. **Find the peak frame.** That frame carries the whole read. If the peak is
   weak, no amount of fade tuning will fix it.
3. **Measure the duration.** Count frames or read the clip length. Roblox combat
   effects are usually 0.2-0.6 s; anything longer than a second is an ability,
   not a hit.
4. **Note the colour ramp.** Start, peak and fade colours, and whether the effect
   goes additive at the peak.
5. **Check the read against a bright background.** Effects that only work on a
   dark map are a common failure.

## Turning an effect into Roblox

1. Rebuild the silhouette with one `ParticleEmitter` and a flat colour.
2. Match the peak frame, then the timing, then the fade. In that order.
3. Add layers one at a time and delete any layer that does not change the read.
4. Drive numbers from a config table so the effect can be tuned without editing
   the emitter properties in Studio.
5. Test at gameplay camera distance and on a phone viewport. Most effects that
   look wrong in game are too small, not too weak.
6. Cap the particle count. `Rate` above roughly 200 on a single emitter will cost
   more than it looks like it is worth on a full server.

## Rights

Mixed sources, inspiration only. The particle textures in
`35-particle-texture-library/` are generic and can be used as a starting point;
everything else is a reference, not an asset. See the
[rights section](../README.md#rights) in the root README.
