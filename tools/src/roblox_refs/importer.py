"""Place one reference image into the library, stripped of metadata.

Re-encoding is the point. A copied screenshot keeps its EXIF, its colour
profile and, occasionally, a payload appended after the image data. Saving
through Pillow drops all of that and proves the file is an image.
"""

from __future__ import annotations

import re
from pathlib import Path

from PIL import Image, UnidentifiedImageError

from .catalog import COLLECTIONS

_NAME = re.compile(r"^[a-z0-9]+(?:-[a-z0-9]+)*$")
STUB = """\
# {title}

{sentence}

## Source

{source}

## What to learn

- 

## What to change

- 
"""


def import_image(
    source: Path,
    destination: Path,
    *,
    quality: int = 88,
) -> Path:
    """Re-encode `source` into `destination` as a JPEG or PNG.

    JPEG sources stay JPEG. Everything else is saved as PNG so transparency
    survives. Raises ValueError when the file is not an image.
    """
    try:
        with Image.open(source) as image:
            has_alpha = image.mode in {"RGBA", "LA"} or (
                image.mode == "P" and "transparency" in image.info
            )
            picture = image.convert("RGBA" if has_alpha else "RGB").copy()
    except (OSError, UnidentifiedImageError) as error:
        raise ValueError(f"not an image: {source}") from error

    destination.parent.mkdir(parents=True, exist_ok=True)
    if destination.suffix.lower() in {".jpg", ".jpeg"} and picture.mode == "RGB":
        picture.save(destination, "JPEG", quality=quality, optimize=True, progressive=True)
    else:
        if destination.suffix.lower() not in {".png"}:
            destination = destination.with_suffix(".png")
        picture.save(destination, "PNG", optimize=True)
    return destination


def validate_placement(collection: str, folder: str, name: str) -> None:
    """Refuse a placement the catalog or the naming rules would reject."""
    if collection not in COLLECTIONS:
        raise ValueError(f"unknown collection {collection!r}")
    if not _NAME.match(folder):
        raise ValueError(f"folder name must be lowercase and hyphenated: {folder!r}")
    if not _NAME.match(name):
        raise ValueError(f"file name must be lowercase and hyphenated: {name!r}")


def readme_stub(title: str, sentence: str, source: str) -> str:
    return STUB.format(title=title, sentence=sentence.strip(), source=source.strip())
