# Contributing

Contributions should make the library easier to search or better to learn from.
Only real references are accepted: a named Roblox experience with its link, or
a creator's post linked back to them. Asset-pack covers, mockups and generated
art are not references.
A pull request that only increases the file count will be closed.

## Before you add a file

Read, in this order:

1. [Curation standard](./references/curation-standard.md) — the four questions and the quality bar.
2. [Adding references](./docs/adding-references.md) — naming, re-encoding, the folder README.
3. [Security policy](./SECURITY.md) — what this repository will never contain.

If you cannot say what the file teaches in one sentence, do not add it.

## Mechanics

```bash
uv run --project tools pytest tools
uv run --project tools roblox-refs verify
uv run --project tools roblox-refs audit
uv run --project tools roblox-refs names --prefix <your-folder>/ --fail
```

`verify` checks structure. `audit` checks that nothing in the diff reads cookies,
posts to a webhook, or is a payload wearing an image extension. `names --fail`
checks the folder you added, not the imported library.

Re-encode images. Do not `git add` a screenshot you saved from a browser without
running it through the importer:

```bash
uv run --project tools roblox-refs import shot.jpg \
  --collection map-refs --folder shrine-gate --name wide-shot \
  --source-note "@someone, inspiration only" --title "Shrine gate"
```

The `import` command is added for this. If it is not in your checkout yet, the
Python in [adding references](./docs/adding-references.md) does the same job.

## Commits

One subject per commit. The message says what the change teaches or fixes, not
that files were added.

```text
Add close-up shrine gate map reference

Companion shot at player eye level, centred on the gate. Shows the
focal-point treatment and prop grouping that the wide shot cannot.
```

## What will be rejected

- A new top-level folder that is not in the catalog.
- Media with no folder README.
- A file you had to log in to capture, or anything that came with a cookie or a
  token.
- Executables, archives, HTML, SVG, or a script disguised as an image.
- A copy of another creator's mesh, texture, logo or layout presented as an
  asset rather than a reference.
- A change that makes `pytest`, `verify` or `audit` fail.

## Rights

Reference does not mean free to reuse. Say where a file came from and that it is
inspiration only, unless you have checked a licence that says otherwise.
`sfx/cc0-audio/` is CC0. Roblox documentation screenshots are CC BY 4.0.
Everything else is inspiration only until its own README says different.
