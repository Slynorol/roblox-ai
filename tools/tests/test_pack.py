from PIL import Image

from roblox_refs.catalog import scan
from roblox_refs.pack import build_pack


def test_pack_lists_the_search_hits(library):
    text = build_pack(library, scan(library), "pet inventory")
    assert text.startswith("TASK\npet inventory\n")
    assert "ui-styles/13-pet-collector-grid/pet-inventory-1.png" in text
    assert "Take the structure" in text


def test_pack_includes_a_colour_script_for_an_image(tmp_path):
    (tmp_path / "map-refs/one").mkdir(parents=True)
    Image.new("RGB", (20, 20), (16, 32, 64)).save(tmp_path / "map-refs/one/spark.png")
    text = build_pack(tmp_path, scan(tmp_path), "spark")
    assert "#102040" in text
    assert "COLOURS" in text


def test_empty_query_is_an_empty_pack(library):
    assert build_pack(library, scan(library), "   ") == ""


def test_a_miss_says_so(library):
    text = build_pack(library, scan(library), "zzzz-no-such-thing")
    assert "(none" in text
    assert "RULES" not in text
