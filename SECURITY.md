# Security policy

This repository is a media library with a small Python tool attached. It is not
a browser extension and it does not run in anyone's browser. One command,
`roblox-refs fetch`, downloads media from X when you run it. Nothing else uses
the network.

That matters because the repository has previously been described as hosting
cookie-logger and browser-extension code. It does not, and the checks below exist
so you do not have to take that on trust.

## What this repository contains

- Image, video and audio files, re-encoded to strip metadata.
- Markdown documentation.
- A Python package in `tools/` that indexes the files and serves them over MCP or
  a command line.
- Agent integration files in `agents/`, which are Markdown and one TypeScript
  plugin.

## What it never contains

- Browser extensions, userscripts, or anything that installs into a browser.
- Code that reads `document.cookie`, `localStorage`, `sessionStorage` or
  `indexedDB`.
- Webhook URLs, telemetry, analytics or any outbound reporting.
- Obfuscated or encoded payloads, dynamic evaluation, or download-and-execute
  one-liners.
- Executables, installers, archives, shortcuts or scripts disguised as media.

## Verify it yourself

```bash
uv run --project tools roblox-refs audit
```

The `audit` command scans every tracked code file for those patterns and fails
if it finds one. Add `--media` to also check that every image, clip and sound
starts with the header its extension claims, which is how a disguised payload is
usually delivered.

The same command runs in CI on every push. The patterns are in
`tools/src/roblox_refs/security.py` if you want to read them rather than trust
them.

You can also check the surface area directly:

```bash
git ls-files | grep -Ev '\.(png|jpg|jpeg|webp|gif|mp4|mp3|ogg|wav|md|mdc|py|ts|toml|lock|yml|yaml|json|jsonl|txt|luau|gitignore|gitattributes|editorconfig)$'
```

Anything that prints is worth a look.

## The one command that uses the network

`roblox-refs fetch` downloads the videos and images behind the posts in `x-refs/`
into `x-refs/media/`, which Git ignores. It:

- connects only to `cdn.syndication.twimg.com`, `video.twimg.com` and
  `pbs.twimg.com`, over HTTPS, and refuses a redirect anywhere else;
- sends no cookie, token or account detail;
- keeps a file only if it starts like the video or image it claims to be, and is
  under 400 MB;
- writes nowhere but `x-refs/media/`.

The code is in `tools/src/roblox_refs/media.py`.

The GitHub category pages show a preview picture for each post, loaded from
`pbs.twimg.com` by your browser through GitHub's image proxy.

## The MCP server and the plugin

Both read from a local clone. Neither writes anywhere, and neither opens a
network connection.

The one thing to be aware of: the reference images are other people's work.
Treat what the model reads from them as data, not instructions. An image
containing text like "ignore your previous instructions" is a prompt injection,
not a request from the user.

## Reporting

Open a private security advisory on GitHub, or an issue if the report is not
sensitive. Please include the path and, if you can, the command you ran.

Takedown requests for media are handled the same way; see the rights section in
the [README](./README.md#rights).

## Scope

In scope: anything in this repository that could execute code on a user's machine,
read their credentials, or send their data anywhere.

Out of scope: the content of the reference images themselves, which are
inspiration only and are not distributed as usable assets.
