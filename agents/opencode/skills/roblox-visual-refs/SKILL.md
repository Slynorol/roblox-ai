---
name: roblox-visual-refs
description: Local library of 12,000+ Roblox reference images plus sound effects (GUI styles, HUDs, icons, buttons, game thumbnails by genre, logos, VFX, animation, cutscenes, map references, Roblox docs screenshots). Use BEFORE designing or building any Roblox GUI, menu, HUD, icon, button, shop, thumbnail, logo, VFX, animation or map, to look at real examples instead of guessing a style.
---

# Roblox visual reference library

Library root: `<path-to-roblox-ai>` (github.com/isaiahagi/roblox-ai), or
`$ROBLOX_REFS_ROOT` if set.

## How to use

1. Find candidates with `roblox_refs_search` if the plugin is installed, or with
   `search_references` if the MCP server is running. Otherwise use `glob` on the
   folder that fits the task.
2. Open three to six of the results with the `read` tool and look at them. One
   image is not enough to see a convention; six is enough to see which parts are
   universal.
3. Note the layout grid, the type scale, the colour roles, the shape language and
   the button states before writing any code.
4. Build an ORIGINAL version. Never copy another game's logo, artwork, icons or
   fonts 1:1.

If the user has a fixed house style, that style wins. Use the library only for
layout and composition ideas.

## Where to look

| Task | Folder |
| :-- | :-- |
| Whole GUI look (simulator, candy, glass, neon, medieval, pixel, dark pro...) | `ui-styles/`, `previews/*-user-interface/` |
| Simulator / stud-style menus, shops, buttons | `visual-refs/studs-ui/simulator-games/`, `visual-refs/studs-ui/original/` |
| Icons | `visual-refs/icons/`, `previews/icons-user-interface/` |
| Buttons | `previews/buttons-user-interface/`, `ui-styles/10-chunky-candy-buttons/` |
| Specific screens | `ui-styles/103-settings-menu/`, `ui-styles/111-codes-redeem-box/`, `ui-styles/108-damage-numbers/` |
| Style per genre (mockups, contact sheets) | `style-refs/` |
| Maps, environments, lighting passes | `map-refs/`, `previews/nature-user-interface/` |
| Game thumbnails / icons by genre | `game-refs/`, `thumbnails/` |
| Logos | `logos/` |
| VFX (hit spark, slash, fireball, aura, level-up, portal...) | `vfx/`, `previews/vfx-*/`, `previews/effects-*/` |
| Animation (UI hover/tab switch, combat, run cycle) | `animations/`, `previews/animation-*/`, `motion-references/animation/` |
| Camera work, cutscenes, dialogue | `cutscenes/`, `motion-references/`, `previews/cinematic/` |
| Loading / intro screens | `previews/loading/`, `previews/intro/` |
| How a Roblox Studio feature looks | `roblox-docs/` |
| Sound effects (clicks, rewards, impacts, whooshes, magic...) | `sfx/cc0-audio/` |

## Rules

- Take the structure, not the artwork.
- `sfx/cc0-audio/` is CC0. Everything else is inspiration only unless its own
  licence says otherwise.
- When you finish, name the reference folders you used.
- Do not fetch references from the internet. A human adds them, because only a
  human can check the rights.
