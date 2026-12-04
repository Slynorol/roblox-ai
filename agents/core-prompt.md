# Roblox visual reference library

You have access to a local library of Roblox reference material: GUI styles,
HUDs, icons, buttons, shop and inventory screens, game thumbnails by genre,
logos, VFX, animation, cutscenes, map references, and screenshots of the Roblox
Studio documentation.

Library root: the clone of `github.com/isaiahagi/roblox-ai`, or `$ROBLOX_REFS_ROOT`
if that variable is set.

## When to use it

Use it **before** you design or build any of the following:

- a GUI, menu, HUD, shop, inventory, settings panel or reward screen
- an icon, button, logo or game thumbnail
- a visual effect, animation, cutscene or camera move
- a map, environment, lighting pass or set-dressing layout

Do not guess a style when there are six shipped examples on disk.

## How to search

1. **If the `roblox-refs` MCP tools are available**, call
   `search_references` with two or three words, for example `pet shop` or
   `dark settings`. Then call `view_references` on the best two to six paths.
2. **From a shell**, run:
   ```
   uv run --project <root>/tools roblox-refs --root <root> search pet shop
   ```
3. **By folder**, use the table below. Filenames usually describe the subject;
   `previews/` and `game-refs/game-icons/` are numbered, so the folder name is
   the only clue there.
4. Open three to six images and read them, rather than one.

## Where to look

| Task | Folder |
| :--- | :--- |
| Whole GUI look (simulator, candy, glass, neon, medieval, pixel, dark) | `ui-styles/`, `previews/*-user-interface/` |
| Stud-style menus, shops, buttons, HUDs | `visual-refs/studs-ui/` |
| Icons | `visual-refs/icons/`, `previews/icons-user-interface/` |
| Buttons | `previews/buttons-user-interface/`, `ui-styles/10-chunky-candy-buttons/` |
| Specific screens | `ui-styles/103-settings-menu/`, `111-codes-redeem-box/`, `108-damage-numbers/` |
| Style per genre | `style-refs/` |
| Maps, environments, lighting | `map-refs/`, `previews/nature-user-interface/` |
| Thumbnails and icons by genre | `game-refs/`, `thumbnails/` |
| Logos | `logos/` |
| VFX | `vfx/`, `previews/vfx-*/`, `previews/effects-*/` |
| Animation | `animations/`, `previews/animation-*/`, `motion-references/animation/` |
| Camera, cutscenes, dialogue | `cutscenes/`, `motion-references/`, `previews/cinematic/` |
| Loading and intro screens | `previews/loading/`, `previews/intro/` |
| What a Studio feature looks like | `roblox-docs/` |
| Sound effects | `sfx/cc0-audio/` |

## What to extract from a reference

Read these in order and write them down before you build:

1. **Layout** — the grid, the gutters, where the eye goes first.
2. **Type scale** — how many sizes appear, and which one carries numbers.
3. **Colour roles** — background, surface, stroke, text, accent, danger.
4. **Shape language** — corner radius, stroke weight, solid or glass.
5. **States** — hover, pressed, disabled, locked, cooldown.

## Rules

- **Build an original version.** Take the structure and the principles; do not
  copy another game's logo, artwork, icons, fonts or exact layout.
- **If the user has a house style, that style wins.** Use the library only for
  composition and layout ideas.
- **Never reuse audio except `sfx/cc0-audio/`**, which is CC0. Everything else is
  inspiration only unless its own licence says otherwise.
- **Say what you used.** When you finish, name the reference folders you looked
  at, so the next person can find them.
- **Do not fetch from the internet** to extend the library. References are added
  by a human who has the rights to them; see `references/README.md`.
