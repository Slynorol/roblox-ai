/**
 * Register the roblox-ai reference library as two tools.
 *
 * The plugin does not ship the library and does not download anything. It reads
 * a local clone and refuses any path that is not inside one of the catalog
 * collections, so a typo in a path cannot turn into a read of an arbitrary file.
 *
 * Root resolution order:
 *   1. the plugin's `root` option in opencode.json
 *   2. $ROBLOX_REFS_ROOT
 *   3. a `roblox-ai` folder next to the project
 */

import { readdir, stat } from "node:fs/promises"
import { existsSync } from "node:fs"
import path from "node:path"
import { Plugin } from "@opencode/plugin"

const COLLECTIONS: Record<string, string> = {
  animations: "Animation and interface motion",
  cutscenes: "Camera framing and dialogue staging",
  "game-refs": "Thumbnails and icons by genre",
  logos: "Game branding and icon composition",
  "map-refs": "Environment, layout and lighting references",
  "motion-references": "Animation, camera and cutscene sequences",
  previews: "Representative images per category",
  "roblox-docs": "Roblox creator documentation screenshots",
  sfx: "Sound effects",
  "style-refs": "Mockups and contact sheets per genre",
  thumbnails: "Thumbnail composition",
  "ui-styles": "Finished interface references",
  vfx: "Effect references",
  "visual-refs": "The curated working set",
}

const KINDS: Record<string, string> = {
  ".png": "image",
  ".jpg": "image",
  ".jpeg": "image",
  ".webp": "image",
  ".gif": "animation",
  ".mp4": "video",
  ".mp3": "audio",
  ".ogg": "audio",
  ".wav": "audio",
}

type Entry = { path: string; collection: string; kind: string; name: string }

function resolveRoot(ctx: { options: Record<string, unknown>; location: { directory: string } }) {
  const configured = typeof ctx.options.root === "string" ? ctx.options.root : undefined
  const candidates = [
    configured,
    process.env.ROBLOX_REFS_ROOT,
    path.join(ctx.location.directory, "roblox-ai"),
    path.resolve(ctx.location.directory, "..", "roblox-ai"),
  ].filter((value): value is string => Boolean(value))
  for (const candidate of candidates) {
    if (existsSync(path.join(candidate, "tools", "src", "roblox_refs"))) return path.resolve(candidate)
  }
  return undefined
}

async function walk(root: string, collection: string, prefix = ""): Promise<Entry[]> {
  const directory = path.join(root, collection, prefix)
  const found: Entry[] = []
  let entries
  try {
    entries = await readdir(directory, { withFileTypes: true })
  } catch {
    return found
  }
  for (const entry of entries) {
    if (entry.name.startsWith(".")) continue
    const relative = prefix ? `${prefix}/${entry.name}` : entry.name
    if (entry.isDirectory()) {
      found.push(...(await walk(root, collection, relative)))
      continue
    }
    const extension = path.extname(entry.name).toLowerCase()
    const kind = KINDS[extension]
    if (!kind) continue
    found.push({
      path: `${collection}/${relative}`,
      collection,
      kind,
      name: path.basename(entry.name, extension),
    })
  }
  return found
}

async function index(root: string): Promise<Entry[]> {
  const groups = await Promise.all(Object.keys(COLLECTIONS).map((name) => walk(root, name)))
  return groups.flat()
}

/** Split a name into lowercase words, dropping the ordering prefixes. */
function tokenize(value: string): string[] {
  return value
    .toLowerCase()
    .split(/[^a-z0-9]+/)
    .filter((word) => word.length > 1 && !/^\d+$/.test(word))
    .map((word) => (word.length > 3 && word.endsWith("s") ? word.slice(0, -1) : word))
}

function score(entry: Entry, terms: string[]): number {
  const folderWords = new Set(tokenize(entry.path.slice(0, entry.path.lastIndexOf("/"))))
  const nameWords = new Set(tokenize(entry.name))
  let total = 0
  for (const term of terms) {
    if (nameWords.has(term)) total += 3
    else if ([...nameWords].some((word) => word.startsWith(term))) total += 2
    if (folderWords.has(term)) total += 2
    else if ([...folderWords].some((word) => word.startsWith(term))) total += 1
  }
  return total
}

export default Plugin.define({
  id: "roblox-refs",
  async setup(ctx) {
    const root = resolveRoot(ctx as never)
    if (!root) {
      console.warn(
        "[roblox-refs] no library found; set ROBLOX_REFS_ROOT or the plugin's root option",
      )
      return
    }

    let cache: Entry[] | undefined
    const load = async () => (cache ??= await index(root))

    await ctx.tool.transform((editor) => {
      editor.namespace({
        name: "roblox_refs",
        description: "Search the local Roblox reference library",
      })

      editor.add({
        name: "search",
        description:
          "Find reference images, animations and sounds by keyword. Search here before designing any Roblox UI, VFX, animation or map.",
        input: {
          type: "object",
          properties: {
            query: { type: "string", description: "Two or three words, e.g. 'pet shop'" },
            kind: {
              type: "string",
              enum: ["image", "animation", "video", "audio"],
              description: "Optional filter",
            },
            limit: { type: "integer", minimum: 1, maximum: 50 },
          },
          required: ["query"],
          additionalProperties: false,
        },
        options: { codemode: true },
        execute: async (input) => {
          const { query, kind, limit } = input as {
            query: string
            kind?: string
            limit?: number
          }
          const terms = tokenize(query)
          if (terms.length === 0) return { content: "Give me at least one word to search for." }

          const entries = await load()
          const hits = entries
            .filter((entry) => !kind || entry.kind === kind)
            .map((entry) => ({ entry, value: score(entry, terms) }))
            .filter((hit) => hit.value > 0)
            .sort((a, b) => b.value - a.value || a.entry.path.localeCompare(b.entry.path))
            .slice(0, limit ?? 12)

          if (hits.length === 0) {
            return {
              content: `No matches for "${query}". Try a broader word, or drop the kind filter. Collections: ${Object.keys(COLLECTIONS).join(", ")}.`,
            }
          }
          return {
            content: [
              `${hits.length} matches for "${query}" in ${root}:`,
              ...hits.map((hit) => `- ${hit.entry.path} (${hit.entry.kind})`),
              "",
              "Open three to six of these with the read tool before designing anything.",
            ].join("\n"),
          }
        },
      })

      editor.add({
        name: "open",
        description: "Resolve a library path to an absolute file path and describe what it is.",
        input: {
          type: "object",
          properties: {
            path: { type: "string", description: "A path returned by roblox_refs_search" },
          },
          required: ["path"],
          additionalProperties: false,
        },
        options: { codemode: true },
        execute: async (input) => {
          const requested = (input as { path: string }).path.replaceAll("\\", "/")
          const [collection, ...rest] = requested.split("/")
          if (!COLLECTIONS[collection] || rest.length === 0) {
            return {
              content: `Not a library path: ${requested}. Use a path returned by roblox_refs_search.`,
            }
          }
          const absolute = path.resolve(root, collection, ...rest)
          if (!absolute.startsWith(path.resolve(root) + path.sep)) {
            return { content: `Refusing to read outside the library: ${requested}` }
          }
          const extension = path.extname(absolute).toLowerCase()
          const kind = KINDS[extension]
          if (!kind) return { content: `Not library media: ${requested}` }
          try {
            const info = await stat(absolute)
            return {
              content: [
                `path: ${absolute}`,
                `collection: ${collection} — ${COLLECTIONS[collection]}`,
                `kind: ${kind}`,
                `bytes: ${info.size}`,
                "",
                "Read it with the read tool, then write down the layout, type scale, colour roles and states before building.",
              ].join("\n"),
            }
          } catch {
            return { content: `Missing on disk: ${requested}. Your checkout may be sparse.` }
          }
        },
      })
    })
  },
})
