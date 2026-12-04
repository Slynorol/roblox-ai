"""Summarise a library: how much is there, and what is it made of.

The numbers come from the same scan as search, so a sparse checkout reports what
was actually downloaded rather than what exists upstream.
"""

from __future__ import annotations

from collections import Counter
from collections.abc import Iterable
from dataclasses import dataclass, field

from .catalog import COLLECTIONS, Asset

UNITS = ("B", "KB", "MB", "GB", "TB")


def human_size(size: int) -> str:
    """Format a byte count the way a person reads it."""
    value = float(size)
    for unit in UNITS:
        if value < 1024 or unit == UNITS[-1]:
            return f"{value:.0f} {unit}" if unit == "B" else f"{value:.1f} {unit}"
        value /= 1024
    return f"{value:.1f} {UNITS[-1]}"


@dataclass(frozen=True)
class CollectionStats:
    collection: str
    files: int
    size: int
    folders: int
    kinds: dict[str, int] = field(default_factory=dict)


@dataclass(frozen=True)
class LibraryStats:
    files: int
    size: int
    kinds: dict[str, int]
    collections: tuple[CollectionStats, ...]

    @property
    def empty_collections(self) -> tuple[str, ...]:
        """Collections that exist in the catalog but have no files on disk."""
        present = {item.collection for item in self.collections}
        return tuple(name for name in COLLECTIONS if name not in present)


def summarise(assets: Iterable[Asset]) -> LibraryStats:
    """Group the assets by collection and by kind, and total their size."""
    assets = list(assets)
    files: Counter[str] = Counter()
    sizes: Counter[str] = Counter()
    folders: dict[str, set[str]] = {}
    kinds: Counter[str] = Counter()
    collection_kinds: dict[str, Counter[str]] = {}

    for asset in assets:
        files[asset.collection] += 1
        sizes[asset.collection] += asset.size
        kinds[asset.kind] += 1
        collection_kinds.setdefault(asset.collection, Counter())[asset.kind] += 1
        if asset.category:
            folders.setdefault(asset.collection, set()).add(asset.category)

    collections = tuple(
        CollectionStats(
            collection=name,
            files=files[name],
            size=sizes[name],
            folders=len(folders.get(name, ())),
            kinds=dict(sorted(collection_kinds.get(name, Counter()).items())),
        )
        for name in COLLECTIONS
        if files[name]
    )
    return LibraryStats(
        files=len(assets),
        size=sum(asset.size for asset in assets),
        kinds=dict(sorted(kinds.items())),
        collections=collections,
    )
