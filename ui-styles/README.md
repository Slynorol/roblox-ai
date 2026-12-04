# UI styles

Finished interface references, sorted by style and by component. This is the
collection to open when you know the screen you are building (a shop, a
settings menu, a HUD) but not how it should look.

## Folders

### Component and flow sets

| Folder | What it shows |
| :--- | :--- |
| `103-settings-menu/` | Settings panel with sliders and toggles |
| `108-damage-numbers/` | Floating combat numbers |
| `111-codes-redeem-box/` | Single-field redeem prompt |
| `113-...`, `120-community-shops/` | Shop grids and product cards |
| `121-community-inventories-trading/` | Inventory grids, item slots, trading |
| `122-community-menus-rewards/` | Reward, daily and battle-pass panels |
| `123-community-huds/` | In-game HUD layouts |
| `124-community-fantasy-scifi/` | Themed full-screen sets |
| `130-real-game-guis/` | 42 captures of shipped Roblox interfaces |

### Style families

`08-stud-wood-metal`, `09-modern-cartoon-simulator`, `10-chunky-candy-buttons`,
`11-glossy-bubble`, `13-pet-collector-grid`, `16-garden-farm-cozy`,
`22-modern-medieval`, `23-parchment-scroll`, `31-neon-cyberpunk`,
`32-holographic-hud`, `40-futuristic-racing`, `41-glassmorphism`,
`42-flat-material`, `43-dark-mode-pro`, `44-ios-soft`, `52-gothic-horror`,
`53-vhs-found-footage`, `55-minimal-survival-hud`, `57-pixel-art-retro`,
`58-8-bit-arcade`, `59-16-bit-jrpg-box`, `66-fighting-game`,
`68-racing-dashboard`, `73-steampunk-brass`, `74-kawaii-pastel`,
`85-cosmic-cartoon-space`, `90-anime-fighter-menu`.

`130-real-game-guis/` is the most useful folder for benchmarking, because every
image is a shipped interface rather than a mockup. Note that it also has the
longest file names in the repository; clone with `core.longpaths=true` on
Windows.

## How to use a UI reference

1. **Decide the screen type first.** A HUD, a modal, a shop grid and a settings
   panel have different density budgets, and mixing them produces a mess.
2. **Extract the spacing grid.** Most of these are built on 4, 6 or 8 px. Pick
   one and stay on it.
3. **Extract the type scale.** Count the distinct sizes. Three or four is
   normal; six is a warning sign.
4. **Name the colour roles**: background, surface, stroke, text, muted text,
   accent, danger. Seven values covers almost every screen.
5. **Note the corner radius and stroke weight per hierarchy level.** One radius
   for panels, one for buttons, one for chips is enough.
6. **Look for the state designs.** Hover, pressed, disabled, locked, cooldown.
   A reference with no states is only half a reference.

## Turning a reference into Roblox UI

- Lay out with `UIListLayout`, `UIGridLayout`, `UIPadding` and
  `UIAspectRatioConstraint` before styling. Absolute offsets break on phones.
- Put the palette in a `ModuleScript` table and reference it by role name, never
  by hex literal at the call site.
- Use `UIScale` for the whole screen rather than scaling each element, so the
  layout keeps its proportions.
- Test at 1920x1080, 1280x720, a 9:16 phone aspect and with the gamepad
  selection visible.
- Animate with `TweenService` at 120-200 ms and `ease-out`; anything slower
  feels unresponsive.

## Rights

Mixed sources, inspiration only. Do not copy icons, fonts or logos. See the
[rights section](../README.md#rights) in the root README.
