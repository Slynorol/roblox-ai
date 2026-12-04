# Antigravity workspace rules — Roblox

Copy this file into the rules location your Antigravity workspace reads, or
paste the sections into an existing rules file. It is plain Markdown on purpose,
so it survives being copied between editors.

The reference library is at `<path-to-roblox-ai>` (or `$ROBLOX_REFS_ROOT`). It is
a local clone and needs no network access.

## Reference-first workflow

Before writing UI, art, VFX, animation or map code:

1. Choose a folder from the table below and open three to six images.
2. Extract, in writing: the layout grid, the type scale, the colour roles, the
   corner radius and stroke weight, and the button states.
3. Rebuild the structure with your own artwork.
4. Never copy another game's logo, icons, fonts or exact layout.

| Task | Folder |
| :--- | :--- |
| Whole GUI look | `ui-styles/`, `previews/*-user-interface/` |
| Stud-style menus, shops, HUDs | `visual-refs/studs-ui/` |
| Icons | `visual-refs/icons/` |
| Maps, environments, lighting | `map-refs/` |
| Thumbnails, icons by genre | `game-refs/`, `thumbnails/` |
| Logos | `logos/` |
| VFX | `vfx/`, `previews/vfx-*/` |
| Animation | `animations/`, `motion-references/` |
| Cutscenes, camera | `cutscenes/` |
| Studio feature screenshots | `roblox-docs/` |
| Sound effects | `sfx/cc0-audio/` (CC0 only) |

Search from a shell with:

```
uv run --project <root>/tools roblox-refs --root <root> search <words>
```

## Implementation rules

- **Server authority.** Currency, rewards, purchases, progression and inventory
  are decided on the server. The client sends intent.
- **Validate remotes.** Check argument types, ranges and ownership, and rate
  limit anything a player can spam.
- **No invented APIs.** If you are not sure a property or method exists, check
  `roblox-docs/` or the API reference. A plausible-looking property that does
  not exist is worse than a comment saying you were unsure.
- **No silent fallbacks.** If a DataStore read fails, log it and tell the
  player; do not quietly reset their save.
- **Prefer layouts to offsets** in every `ScreenGui`.
- **Keep the diff small.** Do not reformat files you were not asked to change.

## Before you say you are done

- List the reference folders you opened.
- List what you actually ran or tested in Studio, and what you did not.
- Do not claim something works if you only reasoned about it.
