import pytest
from PIL import Image

from roblox_refs.palette import extract, extract_library


def test_a_flat_image_is_one_colour(tmp_path):
    path = tmp_path / "flat.png"
    Image.new("RGB", (40, 40), (16, 32, 64)).save(path)
    [colour] = extract(path, colours=3)
    assert colour["hex"] == "#102040"
    assert colour["share"] == 1.0


def test_orders_by_share(tmp_path):
    path = tmp_path / "split.png"
    image = Image.new("RGB", (100, 10), (255, 0, 0))
    for x in range(20):
        for y in range(10):
            image.putpixel((x, y), (0, 0, 255))
    image.save(path)
    colours = extract(path, colours=2)
    assert colours[0]["hex"] == "#ff0000"
    assert colours[0]["share"] > colours[1]["share"]
    assert abs(sum(item["share"] for item in colours) - 1) < 0.05


def test_clamps_the_colour_count(tmp_path):
    path = tmp_path / "noise.png"
    Image.new("RGB", (32, 32), "white").save(path)
    assert len(extract(path, colours=0)) == 1
    assert len(extract(path, colours=99)) <= 12


def test_extract_library_refuses_a_path_outside_the_collections(tmp_path):
    (tmp_path / "notes").mkdir()
    (tmp_path / "notes/secret.png").write_bytes(b"x")
    with pytest.raises(ValueError):
        extract_library(tmp_path, "notes/secret.png")


def test_extract_library_refuses_audio(tmp_path):
    (tmp_path / "sfx/click").mkdir(parents=True)
    (tmp_path / "sfx/click/click.mp3").write_bytes(b"ID3")
    with pytest.raises(ValueError, match="not an image"):
        extract_library(tmp_path, "sfx/click/click.mp3")


def test_extract_library_reads_a_real_image(tmp_path):
    (tmp_path / "map-refs/one").mkdir(parents=True)
    Image.new("RGB", (20, 20), (10, 200, 30)).save(tmp_path / "map-refs/one/spark.png")
    [colour] = extract_library(tmp_path, "map-refs/one/spark.png")
    assert colour["hex"] == "#0ac81e"
