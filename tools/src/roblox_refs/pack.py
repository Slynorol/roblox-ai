"""Build a short context pack for a model that cannot browse the library.

The pack is a few filenames plus, when the first hit is an image, its colour
script. It is meant to be pasted, not to replace looking at the images.
"""

from __future__ import annotations

from pathlib import Path

from .catalog import Asset
from .palette import extract
from .search import SearchIndex

IMAGE = {".png", ".jpg", ".jpeg", ".webp", ".gif"}


def build_pack(
    root: Path,
    assets: list[Asset],
    query: str,
    *,
    limit: int = 4,
) -> str:
    """Return a plain-text pack. An empty query produces an empty pack."""
    query = query.strip()
    if not query:
        return ""
    results = SearchIndex(assets).search(query, limit=limit)
    lines = [
        "TASK",
        query,
        "",
        "REFERENCES",
    ]
    if not results:
        lines.append("(none — broaden the query)")
        return "\n".join(lines) + "\n"

    for result in results:
        lines.append(result.asset.path)

    first = results[0].asset
    path = root / first.path
    if path.suffix.lower() in IMAGE and path.is_file():
        try:
            colours = extract(path, 5)
        except (OSError, ValueError):
            colours = []
        if colours:
            lines.extend(["", "COLOURS", ", ".join(f"{item['hex']} {item['share']:.0%}" for item in colours)])

    lines.extend(
        [
            "",
            "RULES",
            "Take the structure, not the artwork.",
            "Layout with UIListLayout, UIGridLayout and UIPadding. No absolute offsets.",
            "Write the palette down before writing any code.",
        ]
    )
    return "\n".join(lines) + "\n"
