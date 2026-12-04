---
name: roblox-visual-refs
description: Local library of 12,000+ Roblox reference images plus sound effects (GUI styles, HUDs, icons, buttons, game thumbnails by genre, logos, VFX, animation, cutscenes, map references, Roblox docs screenshots). Use BEFORE designing or building any Roblox GUI, menu, HUD, icon, button, shop, thumbnail, logo, VFX, animation or map, to look at real examples instead of guessing a style.
---

# Roblox visual reference library

Library root: `<path-to-roblox-ai>` (github.com/isaiahagi/roblox-ai), or
`$ROBLOX_REFS_ROOT` if set.

## How to use

1. Find candidates:
   - If the `roblox-refs` MCP tools are available, call `search_references`
     (e.g. "pet shop").
   - Otherwise, pick the folder that fits the task (table below) and list it.
     From a shell:
     `uv run --project <root>/tools roblox-refs --root <root> search pet shop`
     searches the whole library.
2. Most filenames describe the subject or game. `previews/` and
   `game-refs/game-icons/` use numbers or IDs, so the folder name is the only
   clue there.
3. Look at 3-6 matching images with `view_references` or the Read tool, and note
   layout, spacing, colours, outline thickness, font weight and hierarchy.
4. Build an ORIGINAL version in the game's own style. Never copy logos,
   thumbnails or distinctive artwork of other games 1:1.

If the user has a fixed house style, that style wins; use the library only for
layout and composition ideas.

## Where to look

| Task | Folder |
| :-- | :-- |
| Whole GUI look (simulator, candy, glass, neon, medieval, pixel, dark pro...) | `ui-styles/`, `previews/*-user-interface/` |
| Simulator / stud-style menus, shops, buttons | `visual-refs/studs-ui/simulator-games/`, `visual-refs/studs-ui/original/` |
| Icons | `visual-refs/icons/`, `previews/icons-user-interface/` |
| Buttons | `previews/buttons-user-interface/`, `ui-styles/10-chunky-candy-buttons/`, `ui-styles/11-glossy-bubble/` |
| Specific screens | `ui-styles/103-settings-menu/`, `ui-styles/111-codes-redeem-box/`, `ui-styles/13-pet-collector-grid/`, `ui-styles/108-damage-numbers/` |
| Style per genre (mockups, contact sheets) | `style-refs/` |
| Maps, environments, lighting passes | `map-refs/`, `previews/nature-user-interface/` |
| Game thumbnails / icons by genre | `game-refs/`, `thumbnails/` |
| Logos | `logos/` |
| VFX (hit spark, slash, fireball, aura, level-up, portal...) | `vfx/`, `previews/vfx-*/`, `previews/effects-*/` |
| Animation (UI hover/tab switch, combat, run cycle) | `animations/`, `previews/animation-*/`, `motion-references/animation/` |
| Camera work, cutscenes, dialogue | `cutscenes/`, `motion-references/`, `previews/cinematic/`, `previews/cutscene/` |
| Loading / intro screens | `previews/loading/`, `previews/intro/` |
| How a Roblox Studio feature looks | `roblox-docs/` (ui, studio, lighting-and-effects, animation, monetization...) |
| Sound effects (clicks, rewards, impacts, whooshes, magic...) | `sfx/cc0-audio/` |

Find images fast with Glob, e.g. `<root>/ui-styles/**/*shop*`.

## Rights

Reference does not mean free to reuse. The audio in `sfx/cc0-audio/` is released
under CC0. Treat everything else as inspiration unless its licence says
otherwise.
