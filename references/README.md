# Reference sources

Where the references in this library come from, and where to look when the
library does not yet cover something.

This folder is deliberately text only. It exists so that:

- every image in the library can be traced to a source and a reason;
- contributors can add high-quality references instead of more volume;
- an AI assistant can be pointed at the source index and understand which
  creator to study for which discipline.

## Index

| Page | Covers | Primary source |
| :--- | :--- | :--- |
| [`vfx-sources.md`](./vfx-sources.md) | Particles, impact effects, trails, auras, cast effects | [@Kumokoiscool](https://x.com/Kumokoiscool), [@Elevelen](https://x.com/Elevelen) |
| [`model-sources.md`](./model-sources.md) | 3D models, props, characters, hard-surface and organic work | [@Porasion3](https://x.com/Porasion3) |
| [`map-sources.md`](./map-sources.md) | Environments, layouts, lighting and set dressing | [@wuusai](https://x.com/wuusai), [@ParrierDev](https://x.com/ParrierDev) |
| [`ui-sources.md`](./ui-sources.md) | GUI, HUD, menus, icons, typography and layout | [@Andxrson4](https://x.com/Andxrson4), [@lovelymoon767](https://x.com/lovelymoon767) |
| [`curation-standard.md`](./curation-standard.md) | What makes a reference worth keeping | This repository |

## Rules for adding a source

1. **Credit the creator by handle and link.** A reference with no source is not
   a reference, it is an orphan file.
2. **Describe what to learn, not just what it shows.** "Readable silhouette at
   small size" is useful. "Cool VFX" is not.
3. **Never imply a licence you have not verified.** Most of these are
   inspiration-only. Say so.
4. **Do not add login-gated or scraped content.** If a post is only visible
   while signed in, link to it and describe it. Do not commit a capture made
   with someone's session, and never commit cookies or session tokens.
5. **Prefer a handful of representative images to a dump.** Six good frames of
   one effect teach more than sixty random ones.

## A note on X (Twitter)

X serves profiles publicly but gates timelines, media grids and most posts
behind a login. That means a reference cannot be captured from X by an
automated tool without a session, and this repository will not ask for or store
one.

The workflow that works:

1. Open the account while signed in yourself.
2. Save the two to six frames that actually teach the technique.
3. Drop them in a folder and run the importer described in
   [`docs/adding-references.md`](../docs/adding-references.md).
4. Fill in the attribution block that the importer writes for you.

That keeps the library free of credentials, cookies and scraped sessions while
still letting the references in.
