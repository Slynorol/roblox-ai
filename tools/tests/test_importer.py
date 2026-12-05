import pytest
from PIL import Image

from roblox_refs.importer import import_image, readme_stub, validate_placement


def test_reencodes_and_drops_to_a_plain_jpeg(tmp_path):
    source = tmp_path / "shot.jpg"
    Image.new("RGB", (30, 20), (10, 20, 30)).save(source, "JPEG")
    # A trailing payload is the thing re-encoding exists to remove.
    source.write_bytes(source.read_bytes() + b"PAYLOAD")
    target = import_image(source, tmp_path / "out" / "shot.jpg")
    assert target.read_bytes()[-7:] != b"PAYLOAD"
    with Image.open(target) as image:
        assert image.size == (30, 20)
        assert "exif" not in image.info


def test_keeps_transparency_as_png(tmp_path):
    source = tmp_path / "icon.png"
    Image.new("RGBA", (8, 8), (255, 0, 0, 128)).save(source)
    target = import_image(source, tmp_path / "out" / "icon.jpg")
    assert target.suffix == ".png"
    with Image.open(target) as image:
        assert image.mode == "RGBA"


def test_rejects_a_non_image(tmp_path):
    source = tmp_path / "notes.jpg"
    source.write_bytes(b"not an image")
    with pytest.raises(ValueError, match="not an image"):
        import_image(source, tmp_path / "out.jpg")


def test_placement_rules():
    validate_placement("map-refs", "shrine-gate", "wide-shot")
    with pytest.raises(ValueError, match="unknown collection"):
        validate_placement("new-refs", "shrine", "wide")
    with pytest.raises(ValueError, match="folder name"):
        validate_placement("map-refs", "Shrine Gate", "wide")
    with pytest.raises(ValueError, match="file name"):
        validate_placement("map-refs", "shrine", "Wide Shot")


def test_readme_stub_has_the_required_sections():
    text = readme_stub("Shrine gate", "A close shot.", "@someone, inspiration only")
    for heading in ("# Shrine gate", "## Source", "## What to learn", "## What to change"):
        assert heading in text
