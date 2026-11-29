"""Shrink reference images so an agent can look at them cheaply."""

from __future__ import annotations

import io
from pathlib import Path

from PIL import Image

MIN_SIZE = 128
MAX_SIZE = 2048
GIF_FRAMES = 3
_GAP = 8


def render_preview(path: Path, max_size: int = 1024) -> tuple[bytes, str, str]:
    """Return (image bytes, format, description) for a still image or GIF.

    A GIF becomes a strip of evenly spaced frames, left to right.
    """
    max_size = min(max(max_size, MIN_SIZE), MAX_SIZE)
    with Image.open(path) as source:
        width, height = source.size
        frames = getattr(source, "n_frames", 1)
        if path.suffix.lower() == ".gif" and frames > 1:
            picture = _frame_strip(source, frames)
            note = f"{width}x{height}, {frames} frames, showing {picture.info['shown']}"
        else:
            picture = source.convert("RGBA" if source.has_transparency_data else "RGB")
            note = f"{width}x{height}"

        picture.thumbnail((max_size, max_size), Image.Resampling.LANCZOS)
        buffer = io.BytesIO()
        if picture.mode == "RGBA":
            picture.save(buffer, "PNG", optimize=True)
            return buffer.getvalue(), "png", note
        picture.save(buffer, "JPEG", quality=85)
        return buffer.getvalue(), "jpeg", note


def _frame_strip(source: Image.Image, frames: int) -> Image.Image:
    count = min(GIF_FRAMES, frames)
    chosen = [round(i * (frames - 1) / (count - 1)) for i in range(count)]
    images = []
    for number in chosen:
        source.seek(number)
        images.append(source.convert("RGBA"))
    width, height = images[0].size
    strip = Image.new("RGBA", (width * count + _GAP * (count - 1), height))
    for position, image in enumerate(images):
        strip.paste(image, (position * (width + _GAP), 0))
    strip.info["shown"] = ", ".join(f"frame {number + 1}" for number in chosen)
    return strip
