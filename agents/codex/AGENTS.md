# AGENTS.md — Roblox reference library

Drop this file at the root of the Roblox project you are building, or copy the
section into an existing `AGENTS.md`.

The library lives at `<path-to-roblox-ai>` (or `$ROBLOX_REFS_ROOT`). It is a
local clone; nothing here needs network access.

## Before you design any Roblox UI, art or map

Open real references first. Do not invent a style from memory.

1. Pick the folder from the table below.
2. Open three to six images. Use `glob` on the folder, or the `roblox-refs`
   search if the MCP server is running:
   ```
   uv run --project <root>/tools roblox-refs --root <root> search <words>
   ```
3. Write down the layout grid, the type scale, the colour roles, the shape
   language and the button states you see.
4. Build an original version of that structure. Do not copy another game's
   artwork, logo, icons or fonts.

## Where to look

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
| Cutscenes, camera | `cutscenes/`, `motion-references/camera/` |
| Studio feature screenshots | `roblox-docs/` |
| Sound effects | `sfx/cc0-audio/` (CC0 only) |

## Code rules for this project

These are the standards that keep generated Roblox code reviewable:

- Luau, modular, one responsibility per module. `--!strict` where practical.
- The server owns rewards, currency, purchases and progression. The client
  requests; the server validates and decides.
- Validate every client-to-server remote: type, range, rate, and ownership.
- No `while true do` polling for state that an event already provides.
- Disconnect every `RBXScriptConnection` you create outside a script's lifetime.
- DataStore writes: retry with backoff, and never block a player's join on a
  write.
- One remote per feature, not one per action.

## UI rules

- Lay out with `UIListLayout`, `UIGridLayout`, `UIPadding`,
  `UIAspectRatioConstraint`. No absolute offsets for anything that has to
  survive a phone.
- Palette and type scale in a `ModuleScript` table, referenced by role name.
- One corner radius and one stroke weight per hierarchy level.
- Test at 1920x1080, 1280x720, a 9:16 phone aspect, and with the gamepad
  selection visible.

## Reporting

When you finish a build, state which reference folders you used, what you tested
in Studio, and what you could not test.
