"""Find reference files that are stored more than once.

Only files that share a size are hashed, so a library of 14,000 unique files
costs one stat each instead of one full read each.
"""

from __future__ import annotations

import hashlib
from collections import defaultdict
from collections.abc import Iterable
from dataclasses import dataclass
from pathlib import Path

from .catalog import Asset

CHUNK = 1024 * 1024


@dataclass(frozen=True)
class Duplicate:
    digest: str
    size: int
    paths: tuple[str, ...]

    @property
    def wasted(self) -> int:
        """Bytes that could be freed by keeping one copy."""
        return self.size * (len(self.paths) - 1)


def digest_file(path: Path) -> str:
    hasher = hashlib.sha256()
    with path.open("rb") as handle:
        for block in iter(lambda: handle.read(CHUNK), b""):
            hasher.update(block)
    return hasher.hexdigest()


def find_duplicates(root: Path, assets: Iterable[Asset]) -> list[Duplicate]:
    """Return groups of two or more files with identical content, largest first.

    Files that cannot be read are skipped rather than failing the whole scan,
    which matches how the catalog treats unreadable paths.
    """
    by_size: dict[int, list[Asset]] = defaultdict(list)
    for asset in assets:
        if asset.size > 0:
            by_size[asset.size].append(asset)

    groups: dict[str, list[Asset]] = defaultdict(list)
    for size, candidates in by_size.items():
        if len(candidates) < 2:
            continue
        for asset in candidates:
            try:
                digest = digest_file(root / asset.path)
            except OSError:
                continue
            groups[digest].append(asset)

    duplicates = [
        Duplicate(
            digest=digest,
            size=group[0].size,
            paths=tuple(sorted(asset.path for asset in group)),
        )
        for digest, group in groups.items()
        if len(group) > 1
    ]
    duplicates.sort(key=lambda item: (-item.wasted, -item.size, item.paths[0]))
    return duplicates
