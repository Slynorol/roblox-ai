# roblox-refs

Search the reference library from your terminal, or let an AI assistant search it and look at the images itself.

You need [uv](https://docs.astral.sh/uv/) and a clone of this repository.

## Get the library

The full library is over 1 GB. To download only what you need:

```bash
git clone -c core.longpaths=true --filter=blob:none --sparse https://github.com/isaiahagi/roblox-ai.git
cd roblox-ai
git sparse-checkout set tools skill game-refs x-refs ui-styles
```

Add or remove collection names on the last line. Leave out `--filter=blob:none --sparse` and the last line to get everything.

Some filenames are very long. On Windows, `core.longpaths` lets Git write them; if the search skips some, also [enable long paths in Windows](https://learn.microsoft.com/windows/win32/fileio/maximum-file-path-limitation).

## MCP server

In the commands below, replace `/path/to/roblox-ai` with the folder you cloned into.

Claude Code:

```bash
claude mcp add --scope user roblox-refs -- uv run --project /path/to/roblox-ai/tools roblox-refs-mcp --root /path/to/roblox-ai
```

Codex:

```bash
codex mcp add roblox-refs -- uv run --project /path/to/roblox-ai/tools roblox-refs-mcp --root /path/to/roblox-ai
```

Other clients that use a JSON config:

```json
{
  "mcpServers": {
    "roblox-refs": {
      "command": "uv",
      "args": ["run", "--project", "/path/to/roblox-ai/tools", "roblox-refs-mcp", "--root", "/path/to/roblox-ai"]
    }
  }
}
```

Then ask for something like *"Look at some pet shop references, then build me an original shop UI."*

| Tool | What it does |
| :--- | :--- |
| `list_collections` | Lists the collections, what each is for, and its folders |
| `search_games` | Real games with their link, art paths and a note on the art |
| `search_posts` | Posts by Roblox creators on X, by topic, category or handle, with downloaded files |
| `view_post` | Shows a downloaded post's images and video poster frames |
| `library_stats` | What this checkout downloaded, and which collections it did not |
| `search_references` | Finds files by words in their names. `offset` pages |
| `sample_references` | A random draw, repeatable with `seed` |
| `describe_reference` | Size, dimensions, frames and a content hash, without viewing the image |
| `palette_reference` | Dominant colours and their share of the frame |
| `view_references` | Returns up to 6 images, downscaled. GIFs become a strip of frames. For audio and video it returns the file's location |

The server only reads files inside the collection folders. It indexes them when it starts, so restart it after downloading more.

## Claude Code skill

[`skill/SKILL.md`](../skill/SKILL.md) tells Claude when to reach for the library. Copy it to `~/.claude/skills/roblox-visual-refs/SKILL.md` and replace `<path-to-roblox-ai>` with your clone's path. It works with or without the MCP server.

## Command line

Run these from inside your clone. `--json` is available on the commands that print a list.

```bash
uv run --project tools roblox-refs collections
uv run --project tools roblox-refs search pet shop
uv run --project tools roblox-refs search level up --kind audio --limit 5
uv run --project tools roblox-refs search horror --collection game-refs --json
uv run --project tools roblox-refs search backpack --explain
uv run --project tools roblox-refs show ui-styles/103-settings-menu/roblox-button-fx-1.png
uv run --project tools roblox-refs palette map-refs/japanese-shrine-parking/shrine-gate-close-up.jpg
uv run --project tools roblox-refs pack dark settings
uv run --project tools roblox-refs random --collection game-refs --count 4 --seed 7
uv run --project tools roblox-refs games horror --limit 5
uv run --project tools roblox-refs posts cutscene --category cinematics
uv run --project tools roblox-refs records
uv run --project tools roblox-refs stats
uv run --project tools roblox-refs doctor
```

| Command | What it does |
| :--- | :--- |
| `collections` | Collections, file counts, and what each is for |
| `stats` | Size, kind and which collections this checkout did not download |
| `search` | Ranked paths. `--offset` pages, `--explain` says why a path matched |
| `show` | Dimensions, frames, bytes and a content hash for one file |
| `palette` | Dominant colours and their share of the frame |
| `preview` | A downscaled copy, or a GIF frame strip |
| `sheet` | A contact sheet of several library paths |
| `pack` | A short paste for a model that cannot browse |
| `random` | A sample, repeatable with `--seed` |
| `duplicates` | Files stored more than once, and the bytes that could be reclaimed |
| `verify` | Structure: unknown collections, missing READMEs, empty files |
| `names` | Filenames that break the curation standard |
| `coverage` | Subject folders with media and no README |
| `import` | Re-encode one image into a folder, and stub a README |
| `audit` | Cookie access, webhooks, payloads, disguised media |
| `doctor` | `verify` and `audit` together |
| `games` | Search real games by name, creator, genre or art note |
| `posts` | Search linked creator posts |
| `records` | Check every game and post record |
| `fetch` | Download the videos and images behind the posts (uses the network) |

## Get the videos and images

The repository holds links to the posts, not their media. Download the media to
your own machine with:

```bash
uv run --project tools roblox-refs fetch                      # everything, about 2.7 GB at 720p
uv run --project tools roblox-refs fetch --category vfx       # one category
uv run --project tools roblox-refs fetch --quality 360        # about 1.1 GB for everything
```

Files land in `x-refs/media/<category>/`, named by post ID. Git ignores that
folder. Running it again only fetches what is missing. A post its author has
deleted is reported and skipped. The media belongs to its creators: use it to
study, and do not republish it.

## How search works

Search matches words in file and folder names, not what a picture shows. It handles plurals, word beginnings and synonyms (`ui`/`gui`/`hud`, `sfx`/`sound`, `inventory`/`backpack`, `map`/`environment`, and others listed in [docs/search.md](../docs/search.md)). `games` and `posts` search the records instead of file names.

## Development

```bash
uv run --project tools pytest tools
```
