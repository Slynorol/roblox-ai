# Style references

Mockups, contact sheets and palette studies. Use this collection when you have
decided what a game should feel like but not yet what it should look like.

## Folders

| Folder | Style |
| :--- | :--- |
| `studs/` | Stud-style HUD, shop, inventory, settings, leaderboard, loading and palette mockups |
| `simulator/`, `tycoon/`, `tower-defense/` | Genre-typical layouts |
| `anime/`, `cartoon/`, `kawaii/` | Bright, character-led styles |
| `candy/`, `pixel/`, `retro-pixel/` | Chunky, high-saturation styles |
| `fantasy/`, `medieval/`, `pirate/`, `western/` | Period and theme direction |
| `cyberpunk/`, `sci-fi/`, `space/`, `glass/` | Cool, technical styles |
| `dark-pro/`, `horror/` | Low-key, high-contrast styles |
| `speed/`, `sports/` | Motion and broadcast styling |
| `survival/` | Muted, textured styles |
| `input-prompts/` | Keyboard, mouse and gamepad prompt sheets |
| `curated-2026-11/` | Mixed highlights |

## How to use a style reference

1. Pick two references, not one. One for structure, one for mood.
2. Extract a palette of five colours and name the role of each: background,
   surface, stroke, text, accent.
3. Note the shape language: corner radius, stroke weight, whether panels are
   solid, glass or outlined.
4. Write the rules down as a short style block before building. A style that is
   not written down drifts by the third screen.
5. Build one screen completely, then reuse the tokens. Do not style each screen
   from scratch.

## Example style block

```text
Palette   bg #10131a, surface #1a1f2b, stroke #2b3444,
          text #e8edf7, accent #6ee7b7
Shape     radius 8, stroke 1.5, no drop shadows, 1 px inner highlight
Type      title 28, heading 20, body 16, number 24 bold
Spacing   8 px grid, panel padding 16
Motion    120 ms hover, 180 ms open, ease-out
```

## Rights

Mixed sources, inspiration only. The Kenney-derived contact sheets in this
folder are CC0; everything else is not. See the
[rights section](../README.md#rights) in the root README.
