# Visual references

The collection the rest of the library is judged against. It holds the reference
sets that have actually been used to build something, so it is the first place to
look and the standard for what belongs elsewhere.

## Folders

| Folder | Contents |
| :--- | :--- |
| `studs-ui/` | 377 files: the stud-style interface language, in variants |
| `icons/` | 31 outline icons at 256 px |
| `animation-refs/` | 5 MP4 clips: combat, sports, cutscene, battle |
| `sports/` | 5 sports UI and composition references |
| `curated-2026-11/` | Mixed highlights |

### `studs-ui/`

This is the best reference set in the repository, and the one to copy the
*approach* from rather than the pixels. It contains:

- `original/` — 48 hand-built studs-style screens: HUD, shop, inventory,
  settings, leaderboard, loading, reward, dialogue, buttons, daily rewards and a
  palette sheet.
- `simulator-games/` — 322 captures of shipped simulator interfaces, grouped by
  game, which is what makes it useful: you can compare the same screen across
  twenty games and see which conventions are actually universal.
- Root-level `Stud-GUI-*`, `Stud-Shop`, `Stud-Buttons`, `Stud-DailyRewards` —
  individual screens kept out of the folders for quick access.

The `original/` set is the important half. It shows a complete, consistent
system: one palette, one corner radius, one stroke weight, one type scale, and
every screen built from the same tokens. That is what makes a game look
intentional, and it is much harder to get from a folder of screenshots than from
a folder of screenshots plus one complete system.

## Why this collection exists

Every other folder is a pile of references. This one is a working set: it has
been through the curation standard in
[`references/curation-standard.md`](../references/curation-standard.md) and it
has a complete example system next to the references it was derived from. Use it
as the model for any new collection.

## How to use it

1. Open `studs-ui/original/mockup-palette.png` first. Extract the palette.
2. Open two or three `simulator-games/` folders and note what stays the same
   across all of them: currency position, shop button placement, the shape of a
   reward popup.
3. Open the `original/` screen closest to what you are building and rebuild its
   layout with layouts and constraints, not offsets.
4. Pull icons from `icons/` rather than drawing new ones; they are already on a
   consistent 256 px grid with a consistent stroke.
5. Use `animation-refs/` for motion timing, not for the models.

## Rights

Mixed sources, inspiration only. The `original/` screens and the icon set were
produced for this library and can be used as a starting point. The
`simulator-games/` captures belong to their respective games and are included as
references only. See the [rights section](../README.md#rights) in the root
README.
