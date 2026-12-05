"""Pick a few references at random.

Useful when you want to break out of the obvious result: searching for "shop"
returns the same ten screens every time, but a random draw from `ui-styles`
shows you directions you would not have asked for. The seed makes a draw
repeatable, so a result someone liked can be found again.
"""

from __future__ import annotations

import random
from collections.abc import Iterable

from .catalog import Asset


def sample(
    assets: Iterable[Asset],
    *,
    count: int = 5,
    collection: str = "",
    category: str = "",
    kind: str = "",
    seed: int | None = None,
) -> list[Asset]:
    """Return up to `count` assets, chosen without replacement.

    `seed` makes the draw repeatable. Without one, each call is different.
    """
    candidates = [
        asset
        for asset in assets
        if (not collection or asset.collection == collection)
        and (not category or category.lower() in asset.category.lower())
        and (not kind or asset.kind == kind)
    ]
    if count <= 0 or not candidates:
        return []
    picker = random.Random(seed)
    picked = picker.sample(candidates, min(count, len(candidates)))
    return sorted(picked, key=lambda asset: asset.path)
