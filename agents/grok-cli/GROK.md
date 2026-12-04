# Grok CLI — Roblox project instructions

Place this file at the root of the Roblox project as `GROK.md`, alongside the
code you want changed.

Reference library: `<path-to-roblox-ai>` (or `$ROBLOX_REFS_ROOT`). It is a local
clone; no network access is needed.

## Ground rule

Look before you build. This project has a local library of real Roblox
references — 12,000+ images plus sound effects — and there is no reason to
invent a visual style from memory.

## Finding references

From a shell:

```
uv run --project <root>/tools roblox-refs --root <root> search <words>
```

Or open the folder directly:

| Task | Folder |
| :--- | :--- |
| Whole GUI look | `ui-styles/`, `previews/*-user-interface/` |
| Stud-style menus, shops, HUDs | `visual-refs/studs-ui/` |
| Icons | `visual-refs/icons/` |
| Buttons | `previews/buttons-user-interface/` |
| Maps, environments, lighting | `map-refs/` |
| Thumbnails, icons by genre | `game-refs/`, `thumbnails/` |
| Logos | `logos/` |
| VFX | `vfx/`, `previews/vfx-*/` |
| Animation | `animations/`, `motion-references/` |
| Cutscenes, camera | `cutscenes/` |
| Studio feature screenshots | `roblox-docs/` |
| Sound effects | `sfx/cc0-audio/` (CC0 only) |

Open three to six images, not one, and note the layout grid, the type scale, the
colour roles and the button states before writing any UI code.

## Luau rules

- Modular, one responsibility per module, `--!strict` where practical.
- Server decides currency, rewards, purchases and progression. Client sends
  intent, server validates.
- Validate every remote argument and rate limit anything spammable.
- Clean up connections and instances you create.
- No polling loops for state that an event provides.

## UI rules

- `UIListLayout`, `UIGridLayout`, `UIPadding` and `UIAspectRatioConstraint`
  instead of absolute offsets.
- Palette and type scale in a module table, by role name.
- One corner radius, one stroke weight per hierarchy level.
- Check 1920x1080, 1280x720, phone aspect, and gamepad selection.

## Honesty rules

- Do not claim you tested something you did not run.
- If an API property is uncertain, say so rather than guessing.
- When you finish, name the reference folders you used.
