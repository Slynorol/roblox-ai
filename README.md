# Roblox AI

Visual references for better Roblox experiences.

A categorized media library for **Roblox developers, designers, animators, and AI-assisted workflows**. This repository contains image, video and audio files.

**12,141 image files** · **14 collections** · **5 MP4 clips** · **2,210 MP3 sound effects** · **14,220 unique media files by content**

## Contents

| Folder | Best for | Files |
| :--- | :--- | ---: |
| [`animations/`](./animations/) | Motion, action, and interface animation | 16 |
| [`cutscenes/`](./cutscenes/) | Framing, camera, and storytelling | 6 |
| [`game-refs/`](./game-refs/) | Gameplay, icons, and thumbnail references | 6,604 |
| [`logos/`](./logos/) | Game branding and icon composition | 10 |
| [`map-refs/`](./map-refs/) | Environment, layout, and lighting references for maps | 2 |
| [`motion-references/`](./motion-references/) | Animation, camera, cutscene, and motion sequence references | 172 |
| [`previews/`](./previews/) | Quick inspiration by category | 709 |
| [`roblox-docs/`](./roblox-docs/) | Creator documentation visuals | 3,732 |
| [`sfx/`](./sfx/) | Sound effects plus visual timing cues for sound and interaction | 2,222 |
| [`style-refs/`](./style-refs/) | Mockups and visual direction | 295 |
| [`thumbnails/`](./thumbnails/) | Game cover composition and marketing | 10 |
| [`ui-styles/`](./ui-styles/) | Menu, HUD, shop, and layout examples | 153 |
| [`vfx/`](./vfx/) | Particles, impact effects, and motion | 30 |
| [`visual-refs/`](./visual-refs/) | Sports, studs UI, icon, and interface references | 420 |

> Some references are cross-listed in more than one folder so they are easier to find, so the file count is higher than the unique count. The sound effects in [`sfx/cc0-audio/`](./sfx/cc0-audio/) are short clips released under CC0, sorted by type: interface clicks, rewards, impacts, whooshes, explosions, magic, swords, footsteps, doors, power-ups, and more.

## Let your AI assistant search it

The [`tools/`](./tools/) folder has an MCP server so Claude Code, Codex and other agents can search the library and look at the images themselves, plus a `roblox-refs` command line search. There is also a [Claude Code skill](./skill/SKILL.md), based on [@Usermanfr](https://github.com/Usermanfr)'s suggestion in [#1](https://github.com/isaiahagi/roblox-ai/issues/1).

Setup takes one command: see the [setup guide](./tools/README.md).

### Ready-made integrations

[`agents/`](./agents/) has a drop-in file for each agent, all generated from one [core prompt](./agents/core-prompt.md) so they cannot drift apart:

| Agent | File | Installs to |
| :--- | :--- | :--- |
| Claude Code | [`agents/claude-code/SKILL.md`](./agents/claude-code/SKILL.md) | `~/.claude/skills/roblox-visual-refs/` |
| OpenAI Codex | [`agents/codex/AGENTS.md`](./agents/codex/AGENTS.md) | `AGENTS.md` in your project |
| Google Antigravity | [`agents/antigravity/rules.md`](./agents/antigravity/rules.md) | your workspace rules file |
| OpenCode | [`agents/opencode/`](./agents/opencode/) | `.opencode/` |
| Grok CLI | [`agents/grok-cli/GROK.md`](./agents/grok-cli/GROK.md) | `GROK.md` in your project |
| Grok Build / Cursor | [`agents/grok-build/roblox-refs.mdc`](./agents/grok-build/roblox-refs.mdc) | `.cursor/rules/` |
| Local LLMs | [`agents/local-llm/`](./agents/local-llm/) | paste the prompt, or build a context pack |

None of these integrations fetch anything from the network, read cookies, or send data anywhere. They point the agent at a local clone and tell it where to look.

## Using the references

1. Pick the folder that matches your goal, such as `ui-styles/`, `vfx/`, or `game-refs/`.
2. Attach two to five relevant images to your assistant. Naming a folder is not enough; the assistant has to see the files.
3. State which design patterns to take from each reference and what must be different.
4. Ask for Roblox-ready output: hierarchy, sizing, input handling, and test steps.
5. Review the result in Studio on desktop, mobile, and gamepad before publishing.

### Copyable prompt

```text
I'm building an original Roblox experience in Roblox Studio.
Use the attached references for visual direction, not direct copying.

Goal: [describe the gameplay feature or UI]
Visual priorities: [colors, composition, spacing, typography, effects]
Constraints: [R6/R15, PC/mobile/controller, art style, performance]

Implement the feature in Roblox-compatible Luau and Studio objects.
Explain the Explorer hierarchy, scripts, UI sizing, and how to test.
Keep the result responsive and readable on multiple screen sizes.
Do not reuse another game's logos or copyrighted artwork.
```

## Rights

Reference does not mean free to reuse. The collection mixes Roblox promotional and documentation imagery, original mockups, and other visual inspiration. Build an original result and respect the rights of the creators. If you own a file and want it removed, open an issue and it will be taken down.

## Tools, docs and security

The command line does more than search. `show`, `palette`, `pack`, `random`, `verify`, `audit` and `doctor` are documented in the [tools guide](./tools/README.md). How search ranks, how to read scale, and how to read lighting are in [docs/](./docs/).

This repository does not read cookies, host a browser extension, or send data anywhere. That is checked, not just stated: see [SECURITY.md](./SECURITY.md) and `roblox-refs audit`.

## Contributing

Contributions should improve **quality and discoverability**, not just increase the number. The bar and the commands are in [CONTRIBUTING.md](./CONTRIBUTING.md).

- Add real, readable media files, rather than link files or placeholders.
- Choose the correct category and use descriptive filenames that explain the subject.
- Prefer high-resolution, relevant references and avoid exact duplicates.
- Include attribution and source/license information where practical.
- Avoid unsafe files, suspicious downloads, tracking material, and unrelated content.

## Support the project

If this collection helps, [star the repository](https://github.com/isaiahagi/roblox-ai/stargazers) and contribute organized references with verified provenance. Please prioritize useful files over artificial count inflation.
