# roblox-refs

Search the reference library from your terminal, or let an AI assistant search it and look at the images itself.

You need [uv](https://docs.astral.sh/uv/) and a clone of this repository.

## Get the library

The full library is over 1 GB. To download only what you need:

```bash
git clone -c core.longpaths=true --filter=blob:none --sparse https://github.com/isaiahagi/roblox-ai.git
cd roblox-ai
git sparse-checkout set tools skill ui-styles vfx animations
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
| `search_references` | Finds files by words in their names, filtered by collection, folder or file type |
| `view_references` | Returns up to 6 images, downscaled. GIFs become a strip of frames. For audio and video it returns the file's location |

The server only reads files inside the collection folders. It indexes them when it starts, so restart it after downloading more.

## Claude Code skill

[`skill/SKILL.md`](../skill/SKILL.md) tells Claude when to reach for the library. Copy it to `~/.claude/skills/roblox-visual-refs/SKILL.md` and replace `<path-to-roblox-ai>` with your clone's path. It works with or without the MCP server.

## Command line

Run these from inside your clone:

```bash
uv run --project tools roblox-refs collections
uv run --project tools roblox-refs search pet shop
uv run --project tools roblox-refs search level up --kind audio --limit 5
uv run --project tools roblox-refs search horror --collection game-refs --json
```

## How search works

Search matches words in file and folder names, not what a picture shows. It handles plurals, word beginnings and a few synonyms (`ui`/`gui`, `sfx`/`sound`, `vfx`/`effect`). Files in `previews/` and `game-refs/game-icons/` are named by number or ID, so search those by folder, for example `neon` or `horror`.

## Development

```bash
uv run --project tools pytest tools
```
