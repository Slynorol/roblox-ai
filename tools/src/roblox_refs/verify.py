"""Check that a checkout is coherent before it is committed or published.

The checks are deliberately cheap by default. Image decoding is opt-in because
verifying 12,000 files takes minutes, and CI only needs the structural checks.
"""

from __future__ import annotations

import os
from collections.abc import Iterable
from dataclasses import dataclass
from pathlib import Path

from PIL import Image, UnidentifiedImageError

from .catalog import COLLECTIONS, KINDS, Asset
from .media import MEDIA_DIR

SKIP_FOLDERS = {".git", ".github", "tools", "node_modules", "__pycache__"}
IMAGE_KINDS = {"image", "animation"}


@dataclass(frozen=True)
class Issue:
    kind: str
    path: str
    detail: str

    def __str__(self) -> str:
        return f"{self.kind}: {self.path} ({self.detail})"


def unknown_media_folders(root: Path) -> list[Issue]:
    """Top-level folders that hold media but are not a known collection.

    This is what stops a contributor from adding `new-refs/` and quietly
    breaking the search index, which only walks the collections in the catalog.
    """
    issues = []
    for entry in sorted(root.iterdir()):
        if not entry.is_dir() or entry.name.startswith(".") or entry.name in SKIP_FOLDERS:
            continue
        if entry.name in COLLECTIONS:
            continue
        for folder, subfolders, files in os.walk(entry):
            # Media fetched for local use is expected, and Git ignores it.
            subfolders[:] = [
                item for item in subfolders if Path(folder, item) != root / MEDIA_DIR
            ]
            if any(Path(name).suffix.lower() in KINDS for name in files):
                issues.append(
                    Issue("unknown-collection", entry.name, "media outside the catalog")
                )
                break
    return issues


def missing_readmes(root: Path) -> list[Issue]:
    """Every collection folder should say what it is for."""
    return [
        Issue("missing-readme", name, "collection has no README.md")
        for name in COLLECTIONS
        if (root / name).is_dir() and not (root / name / "README.md").is_file()
    ]


def empty_files(assets: Iterable[Asset]) -> list[Issue]:
    return [
        Issue("empty-file", asset.path, "zero bytes")
        for asset in assets
        if asset.size == 0
    ]


def unreadable_images(root: Path, assets: Iterable[Asset]) -> list[Issue]:
    """Decode just enough of each image to prove it is one."""
    issues = []
    for asset in assets:
        if asset.kind not in IMAGE_KINDS:
            continue
        try:
            with Image.open(root / asset.path) as image:
                image.verify()
        except (OSError, UnidentifiedImageError) as error:
            issues.append(Issue("bad-image", asset.path, str(error)))
    return issues


def verify(
    root: Path,
    assets: Iterable[Asset],
    *,
    check_images: bool = False,
) -> list[Issue]:
    """Run every structural check, plus image decoding when asked."""
    assets = list(assets)
    issues = [
        *unknown_media_folders(root),
        *missing_readmes(root),
        *empty_files(assets),
    ]
    if check_images:
        issues.extend(unreadable_images(root, assets))
    return issues
