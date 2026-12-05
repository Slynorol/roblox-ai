"""Build a contact sheet from a handful of reference images.

Six thumbnails on one page is how you compare a direction. Opening six files
one at a time is how you forget what the first one looked like.
"""

from __future__ import annotations

import io
from pathlib import Path

from PIL import Image, UnidentifiedImageError

GAP = 8


def contact_sheet(paths: list[Path], *, columns: int = 3, thumb: int = 256) -> bytes:
    """Return a JPEG of the images that could be opened, in a grid.

    Raises ValueError when none of the paths is a readable image.
    """
    columns = min(max(columns, 1), 6)
    thumb = min(max(thumb, 64), 512)
    pictures = []
    for path in paths:
        try:
            with Image.open(path) as source:
                picture = source.convert("RGB").copy()
        except (OSError, UnidentifiedImageError):
            continue
        picture.thumbnail((thumb, thumb))
        pictures.append(picture)
    if not pictures:
        raise ValueError("none of the paths was a readable image")

    rows = (len(pictures) + columns - 1) // columns
    cell = thumb
    width = columns * cell + GAP * (columns + 1)
    height = rows * cell + GAP * (rows + 1)
    canvas = Image.new("RGB", (width, height), (24, 26, 32))
    for index, picture in enumerate(pictures):
        column = index % columns
        row = index // columns
        x = GAP + column * (cell + GAP) + (cell - picture.width) // 2
        y = GAP + row * (cell + GAP) + (cell - picture.height) // 2
        canvas.paste(picture, (x, y))
    buffer = io.BytesIO()
    canvas.save(buffer, "JPEG", quality=85)
    return buffer.getvalue()
