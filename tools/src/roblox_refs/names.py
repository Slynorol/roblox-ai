"""Check filenames against the curation standard.

The existing library was imported before the standard existed, so this reports
rather than rewrites. New folders should come back clean; old ones are a list
of what to fix when a folder is next touched.
"""

from __future__ import annotations

import re
from collections.abc import Iterable
from dataclasses import dataclass

from .catalog import Asset

# Lowercase ASCII, hyphens, digits, dots. A single extension.
_CLEAN = re.compile(r"^[a-z0-9]+(?:-[a-z0-9]+)*(?:\.[a-z0-9]+)?$")
_SPACE = re.compile(r"\s")
_UPPER = re.compile(r"[A-Z]")


@dataclass(frozen=True)
class NameIssue:
    path: str
    reason: str

    def __str__(self) -> str:
        return f"{self.path}: {self.reason}"


def check_name(path: str) -> list[NameIssue]:
    """Return every rule a single relative path breaks."""
    name = path.rsplit("/", 1)[-1]
    issues = []
    if _SPACE.search(name):
        issues.append(NameIssue(path, "contains a space"))
    if _UPPER.search(name):
        issues.append(NameIssue(path, "contains uppercase"))
    if not _SPACE.search(name) and not _UPPER.search(name) and not _CLEAN.match(name):
        issues.append(NameIssue(path, "not lowercase hyphen-separated ASCII"))
    if len(name) > 80:
        issues.append(NameIssue(path, f"filename is {len(name)} characters"))
    return issues


def check_names(assets: Iterable[Asset], *, prefix: str = "") -> list[NameIssue]:
    """Check every asset, optionally only those under a path prefix."""
    issues = []
    for asset in assets:
        if prefix and not asset.path.startswith(prefix):
            continue
        issues.extend(check_name(asset.path))
    return issues
