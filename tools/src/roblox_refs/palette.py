"""Pull a small colour script out of a reference image.

A model that is handed six hex values and their share of the frame makes better
colour decisions than one that is handed the image and told to "match the vibe".
The extraction is a quantize, not a perceptual study: it is good enough to name
the dominant, the support and the accent, and honest about being approximate.
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, UnidentifiedImageError

from .catalog import resolve_asset


def _hex(red: int, green: int, blue: int) -> str:
    return f"#{red:02x}{green:02x}{blue:02x}"


def extract(path: Path, colours: int = 5) -> list[dict]:
    """Return the dominant colours, most common first.

    `share` is the fraction of the sampled pixels. The image is shrunk before
    quantizing, so a 4 MB screenshot costs the same as a thumbnail.
    """
    count = min(max(colours, 1), 12)
    with Image.open(path) as source:
        # copy() detaches the pixels from the file, which Pillow closes on exit.
        picture = source.convert("RGB").copy()
    picture.thumbnail((160, 160))
    pixels = picture.width * picture.height
    if pixels == 0:
        return []
    reduced = picture.quantize(colors=count, method=Image.Quantize.MEDIANCUT)
    raw = reduced.getpalette() or []
    found = []
    for amount, index in reduced.getcolors(maxcolors=count + 1) or []:
        start = index * 3
        channel = raw[start : start + 3]
        if len(channel) < 3:
            continue
        red, green, blue = channel
        found.append(
            {
                "hex": _hex(red, green, blue),
                "rgb": [red, green, blue],
                "share": round(amount / pixels, 3),
            }
        )
    found.sort(key=lambda item: -item["share"])
    return found


def extract_library(root: Path, relative: str, colours: int = 5) -> list[dict]:
    """Extract a palette from a library path, refusing anything outside it."""
    path = resolve_asset(root, relative)
    if path.suffix.lower() not in {".png", ".jpg", ".jpeg", ".webp", ".gif"}:
        raise ValueError(f"not an image: {relative}")
    try:
        return extract(path, colours)
    except (OSError, UnidentifiedImageError) as error:
        raise ValueError(f"could not read {relative}: {error}") from error
