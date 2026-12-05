import io

import pytest
from PIL import Image

from roblox_refs.sheet import contact_sheet


def test_sheet_lays_images_out_in_a_grid(tmp_path):
    paths = []
    for name, colour in (("a.png", "red"), ("b.png", "green"), ("c.png", "blue")):
        path = tmp_path / name
        Image.new("RGB", (100, 50), colour).save(path)
        paths.append(path)
    data = contact_sheet(paths, columns=2, thumb=64)
    with Image.open(io.BytesIO(data)) as sheet:
        assert sheet.format == "JPEG"
        # 2 columns, 2 rows, 8 px gaps, 64 px cells.
        assert sheet.size == (2 * 64 + 8 * 3, 2 * 64 + 8 * 3)


def test_sheet_skips_unreadable_files(tmp_path):
    good = tmp_path / "ok.png"
    Image.new("RGB", (10, 10), "white").save(good)
    bad = tmp_path / "nope.png"
    bad.write_bytes(b"not an image")
    data = contact_sheet([bad, good], columns=1, thumb=64)
    assert data[:2] == b"\xff\xd8"


def test_sheet_refuses_when_nothing_opens(tmp_path):
    bad = tmp_path / "nope.png"
    bad.write_bytes(b"nope")
    with pytest.raises(ValueError):
        contact_sheet([bad])
