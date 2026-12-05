# Changelog

Notable changes to the tools and the documentation. Reference images are not
listed individually; their folder README is the record.

## 0.4.0 - 2026-12-05

- `roblox-refs fetch` downloads the videos and images behind the X posts into
  `x-refs/media/`, which Git ignores.
- Category pages show a preview picture for every post.
- The MCP server lists downloaded files and adds `view_post`.
- Post notes checked against still frames: 40 corrected, 2 posts recategorised,
  2 removed.

## 0.3.0 - 2026-12-05

### Real references only

- `game-refs/` is now 259 named games with official art, links, numbers and a
  note each. The 6,000 ID-named icons and thumbnails and the unsourced genre
  captures are gone.
- New `x-refs/`: 330 posts by 243 Roblox creators on X, linked, not copied.
- Removed `previews/`, `style-refs/`, `vfx/`, `animations/`, `cutscenes/` and
  the UI kit art: store covers and mockups, many not Roblox at all. They remain in
  Git history.

### Tools

- New `games`, `posts` and `records` commands, and `search_games` and
  `search_posts` MCP tools.
- Emoji and non-Latin names no longer crash a legacy Windows console.

## Unreleased before 0.3.0

Released as tools 0.2.0.

### Search and inspection

- `search` pages with `--offset` and explains a hit with `--explain`.
- Synonyms cover the words people actually type: hud, backpack, environment,
  atmosphere, temple, motion.
- `show` describes one file: dimensions, frames, size, content hash.
- `palette` extracts a colour script from one image.
- `pack` writes a short context pack for a model that cannot browse.
- `random` draws a repeatable sample so search is not the only way to look.
- `preview` writes a downscaled copy. `sheet` writes a contact sheet.

### Library health

- `stats` reports size and which collections a sparse checkout did not download.
- `duplicates` finds files stored more than once, hashing only size collisions.
- `verify` reports media outside the catalog, missing collection READMEs, empty
  files, and optionally images that will not decode.
- `names` reports filenames that break the curation standard.
- `coverage` reports subject folders with media and no README.
- `audit` fails on cookie access, browser storage, webhooks, dynamic evaluation,
  shell-outs, download-and-execute one-liners, embedded payloads, unexpected
  extensions, and media whose header does not match its extension.
- `import` re-encodes one image into a collection folder and stubs a README.
- `doctor` runs `verify` and `audit` together.
- `palette_reference` is an MCP tool, next to describe, sample and paged search.

### Agents

- Drop-in integrations for Claude Code, Codex, Antigravity, OpenCode, Grok CLI,
  Grok Build / Cursor, and local models, generated from one core prompt.
- The MCP server can list, search, page, sample, describe, view and report
  coverage. It refuses paths outside the catalog.

### Documentation

- Every collection has a README.
- `map-refs/` is a collection, with a worked breakdown of the shrine parking lot.
- `references/` indexes the creators to study, and the curation standard.
- `docs/` covers adding a reference, search, scale, lighting and the glossary.
- `SECURITY.md` states what the repository will never contain, and CI runs the
  audit so the statement is checked.
