"""Index the media files of a local roblox-ai clone.

The index is built from the files on disk each time, so it can't go stale and a
sparse checkout only lists what was actually downloaded.
"""

from __future__ import annotations

import os
from collections import Counter
from collections.abc import Iterable
from dataclasses import dataclass
from pathlib import Path

COLLECTIONS: dict[str, str] = {
    "animations": "Motion, action and interface animation",
    "cutscenes": "Framing, camera and storytelling",
    "game-refs": "Gameplay, icon and thumbnail references by genre",
    "logos": "Game branding and icon composition",
    "map-refs": "Environment, layout and lighting references for maps",
    "motion-references": "Animation, camera and cutscene frame sequences",
    "previews": "Quick inspiration by category",
    "roblox-docs": "Creator documentation visuals",
    "sfx": "Sound effects and visual timing cues",
    "style-refs": "Mockups and visual direction",
    "thumbnails": "Game cover composition and marketing",
    "ui-styles": "Menu, HUD, shop and layout examples",
    "vfx": "Particles, impact effects and motion",
    "visual-refs": "Sports, studs UI, icon and interface references",
}

KINDS: dict[str, str] = {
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

ENV_ROOT = "ROBLOX_REFS_ROOT"


@dataclass(frozen=True)
class Asset:
    path: str  # relative to the library root, with forward slashes
    collection: str
    category: str  # folders between the collection and the file, may be ""
    name: str  # filename without extension
    kind: str
    size: int


def is_library_root(path: Path) -> bool:
    return any((path / name).is_dir() for name in COLLECTIONS)


def is_checkout(path: Path) -> bool:
    """Stricter than is_library_root: game projects also have folders like animations/."""
    return (path / "tools" / "src" / "roblox_refs").is_dir() and is_library_root(path)


def find_root(explicit: str | os.PathLike[str] | None = None) -> Path:
    """Locate the library: explicit path, then $ROBLOX_REFS_ROOT, then parent folders."""
    chosen = explicit or os.environ.get(ENV_ROOT)
    if chosen:
        root = Path(chosen).expanduser().resolve()
        if not is_library_root(root):
            raise FileNotFoundError(f"{root} does not contain any roblox-ai collection folder")
        return root

    for start in (Path.cwd(), Path(__file__).resolve().parent):
        for candidate in (start, *start.parents):
            if is_checkout(candidate):
                return candidate.resolve()

    raise FileNotFoundError(f"roblox-ai library not found. Pass --root or set {ENV_ROOT}.")


def scan(root: Path) -> list[Asset]:
    """Return every media file in the known collections, sorted by path."""
    assets: list[Asset] = []
    for collection in COLLECTIONS:
        base = root / collection
        for folder, subfolders, files in os.walk(base):
            subfolders[:] = [name for name in subfolders if not name.startswith(".")]
            for filename in files:
                stem, extension = os.path.splitext(filename)
                kind = KINDS.get(extension.lower())
                if kind is None:
                    continue
                full = Path(folder) / filename
                try:
                    size = full.stat().st_size
                except OSError:  # e.g. a path too long for Windows without long path support
                    continue
                category = full.relative_to(base).parent.as_posix()
                assets.append(
                    Asset(
                        path=full.relative_to(root).as_posix(),
                        collection=collection,
                        category="" if category == "." else category,
                        name=stem,
                        kind=kind,
                        size=size,
                    )
                )
    assets.sort(key=lambda asset: asset.path)
    return assets


def describe_collections(assets: Iterable[Asset]) -> list[dict]:
    """Describe each collection that has files: count, purpose and top folders."""
    assets = list(assets)
    counts = Counter(asset.collection for asset in assets)
    folders: dict[str, set[str]] = {}
    for asset in assets:
        if asset.category:
            folders.setdefault(asset.collection, set()).add(asset.category.split("/")[0])
    return [
        {
            "collection": name,
            "best_for": description,
            "files": counts[name],
            "folders": sorted(folders.get(name, ())),
        }
        for name, description in COLLECTIONS.items()
        if counts[name]
    ]


def resolve_asset(root: Path, relative: str) -> Path:
    """Turn a library path into a file path, refusing anything outside the collections."""
    root = root.resolve()
    full = (root / relative).resolve()
    if not full.is_relative_to(root):
        raise ValueError(f"path is outside the library: {relative}")
    parts = full.relative_to(root).parts
    if len(parts) < 2 or parts[0] not in COLLECTIONS or full.suffix.lower() not in KINDS:
        raise ValueError(f"not a library media file: {relative}")
    if not full.is_file():
        raise FileNotFoundError(f"no such file in the library: {relative}")
    return full
