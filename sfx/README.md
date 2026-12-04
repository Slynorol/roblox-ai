# Sound effects

Short audio clips plus the visual timing cues that go with them. The bulk of the
collection is CC0, sorted by what the sound is for.

## Folders

| Folder | Contents |
| :--- | :--- |
| `cc0-audio/` | 2,210 CC0 clips in 31 categories |
| `01-button-click/`, `14-sword-swing-whoosh/`, `15-sword-hit-metal/`, `27-spell-cast-charge/` | Individual curated cues with a visual reference |
| `curated-2026-11/` | Mixed highlights |

The `cc0-audio/` categories include `button-press`, `menu-select`, `coin-pickup`,
`level-up`, `chest-open`, `impact-hit`, `explosion`, `magic-spell`, `laser`,
`footstep`, `jump`, `land-thud`, `door-open`, `error-buzz`, `notification`,
`charge-up`, `fire-burst`, `gunshot`, `pickup-item` and more.

## Using the sounds

1. Search by category name, for example `roblox-refs search coin --kind audio`.
2. Preview the file, then check the length. A UI click should be under 150 ms; a
   level-up sting can be 1-2 s.
3. Import into `SoundService` and set `SoundGroup` per category so you can mix
   categories against each other rather than one clip at a time.
4. Set `PlaybackSpeed` variation of roughly 0.95-1.05 on repeated sounds. Identical
   repeated clips are the fastest way to make a game sound cheap.

## Timing cues

The visual references in the numbered folders exist because a sound is half of an
effect. A hit sound that lands 80 ms after the impact frame reads as broken even
if the sound itself is good. Match the sound to the frame, not to the button
press.

## Licence

Everything under `cc0-audio/` is released under CC0 and can be used freely. The
curated folders may include material with different terms; check before shipping.
