"""Describe a single reference file in enough detail to decide whether to use it.

The agent-facing tools return a path and a kind. That is enough to open a file,
but not enough to answer "is this the right shot" or "will this cost me
bandwidth". This module answers those without loading the image into a model.
"""

from __future__ import annotations

import hashlib
from pathlib import Path

from PIL import Image, UnidentifiedImageError

from .catalog import KINDS, Asset, resolve_asset
from .stats import human_size

CHUNK = 1024 * 1024


def digest(path: Path) -> str:
    hasher = hashlib.sha256()
    with path.open("rb") as handle:
        for block in iter(lambda: handle.read(CHUNK), b""):
            hasher.update(block)
    return hasher.hexdigest()


def describe(root: Path, relative: str) -> dict:
    """Return a JSON-ready description of one library file.

    Raises the same errors as `resolve_asset`: ValueError for a path outside the
    library, FileNotFoundError when the file is not in this checkout.
    """
    path = resolve_asset(root, relative)
    asset = Asset(
        path=relative.replace("\\", "/"),
        collection=relative.replace("\\", "/").split("/")[0],
        category="/".join(relative.replace("\\", "/").split("/")[1:-1]),
        name=path.stem,
        kind=_kind(path),
        size=path.stat().st_size,
    )
    details = {
        "path": asset.path,
        "collection": asset.collection,
        "category": asset.category,
        "name": asset.name,
        "kind": asset.kind,
        "bytes": asset.size,
        "size": human_size(asset.size),
        "sha256": digest(path),
    }
    details.update(_image_details(path))
    return details


def _kind(path: Path) -> str:
    return KINDS.get(path.suffix.lower(), "unknown")


def _image_details(path: Path) -> dict:
    """Width, height, frame count and alpha, when the file is an image."""
    if path.suffix.lower() not in {".png", ".jpg", ".jpeg", ".webp", ".gif"}:
        return {}
    try:
        with Image.open(path) as image:
            width, height = image.size
            return {
                "width": width,
                "height": height,
                "frames": getattr(image, "n_frames", 1),
                "mode": image.mode,
                "aspect": round(width / height, 3) if height else None,
            }
    except (OSError, UnidentifiedImageError) as error:
        return {"unreadable": str(error)}
