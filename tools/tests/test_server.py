import asyncio
import base64
import io
import json
import os
import sys

import pytest
from mcp import Client, StdioServerParameters
from PIL import Image

from roblox_refs.server import create_server

STILL = "ui-styles/real/big-menu.png"
SEE_THROUGH = "ui-styles/real/overlay.png"
MOVING = "map-refs/real/burst.gif"
SOUND = "sfx/cc0-audio/ui-click/basic-click-wooden-e50d3e8f.mp3"


@pytest.fixture
def media(library):
    (library / "ui-styles/real").mkdir(parents=True)
    (library / "map-refs/real").mkdir(parents=True)
    Image.new("RGB", (1600, 800), "navy").save(library / STILL)
    Image.new("RGBA", (300, 300), (255, 0, 0, 80)).save(library / SEE_THROUGH)
    frames = [Image.new("RGB", (100, 60), colour) for colour in ("red", "green", "blue", "white")]
    frames[0].save(library / MOVING, save_all=True, append_images=frames[1:], duration=50)
    return library


def call(root, name, arguments=None):
    async def run():
        async with Client(create_server(root)) as client:
            return await client.call_tool(name, arguments or {})

    return asyncio.run(run())


def pictures(result):
    return [
        Image.open(io.BytesIO(base64.b64decode(block.data)))
        for block in result.content
        if block.type == "image"
    ]


def text(result):
    return "\n".join(block.text for block in result.content if block.type == "text")


def test_exposes_every_tool(media):
    async def run():
        async with Client(create_server(media)) as client:
            return await client.list_tools()

    assert [tool.name for tool in asyncio.run(run()).tools] == [
        "list_collections",
        "library_stats",
        "search_references",
        "sample_references",
        "describe_reference",
        "palette_reference",
        "search_games",
        "search_posts",
        "view_post",
        "view_references",
    ]


def test_list_collections_skips_empty_ones(media):
    result = call(media, "list_collections")
    listed = {item["collection"]: item for item in result.structured_content["result"]}
    assert "logos" not in listed
    assert listed["sfx"]["files"] == 2
    assert listed["sfx"]["folders"] == ["cc0-audio"]


def test_library_stats_counts_what_was_downloaded(media):
    info = json.loads(text(call(media, "library_stats")))
    assert info["files"] == 13  # fixture files plus the three real images
    assert info["kinds"]["audio"] == 2
    assert "roblox-docs" in info["not_downloaded"]


def test_search_returns_paths(media):
    result = call(media, "search_references", {"query": "pet inventory"})
    assert result.structured_content["result"][0] == {
        "path": "ui-styles/13-pet-collector-grid/pet-inventory-1.png",
        "kind": "image",
    }


def test_search_can_page(media):
    first = call(media, "search_references", {"query": "", "limit": 2, "offset": 0})
    second = call(media, "search_references", {"query": "", "limit": 2, "offset": 2})
    page_one = [item["path"] for item in first.structured_content["result"]]
    page_two = [item["path"] for item in second.structured_content["result"]]
    assert page_one and page_two
    assert set(page_one).isdisjoint(page_two)


def test_search_clamps_the_limit(media):
    result = call(media, "search_references", {"limit": -5})
    assert len(result.structured_content["result"]) == 1


def test_sample_references_is_repeatable(media):
    first = call(media, "sample_references", {"count": 3, "seed": 4})
    second = call(media, "sample_references", {"count": 3, "seed": 4})
    assert first.structured_content["result"] == second.structured_content["result"]
    assert len(first.structured_content["result"]) == 3


def test_sample_references_rejects_an_unknown_collection(media):
    result = call(media, "sample_references", {"collection": "nope"})
    assert result.is_error
    assert "unknown collection" in text(result)


def test_search_rejects_an_unknown_collection(media):
    result = call(media, "search_references", {"collection": "nope"})
    assert result.is_error
    assert "unknown collection" in text(result)


def test_describe_reference_reports_dimensions(media):
    result = call(media, "describe_reference", {"path": STILL})
    info = json.loads(text(result))
    assert info["width"] == 1600
    assert info["height"] == 800
    assert info["kind"] == "image"
    assert len(info["sha256"]) == 64


def test_describe_reference_rejects_a_path_outside_the_library(media):
    result = call(media, "describe_reference", {"path": "../secret.png"})
    assert result.is_error
    assert "outside the library" in text(result)


def test_palette_reference_returns_hex(media):
    result = call(media, "palette_reference", {"path": STILL, "colours": 3})
    colours = result.structured_content["result"]
    assert colours[0]["hex"].startswith("#")
    assert colours[0]["share"] > 0


def test_palette_reference_rejects_audio(media):
    result = call(media, "palette_reference", {"path": SOUND})
    assert result.is_error
    assert "not an image" in text(result)


def test_view_shrinks_large_images(media):
    result = call(media, "view_references", {"paths": [STILL], "max_size": 400})
    [picture] = pictures(result)
    assert picture.size == (400, 200)
    assert picture.format == "JPEG"
    assert "1600x800" in text(result)


def test_view_keeps_transparency(media):
    [picture] = pictures(call(media, "view_references", {"paths": [SEE_THROUGH]}))
    assert picture.format == "PNG"
    assert picture.mode == "RGBA"


def test_view_shows_gif_frames_side_by_side(media):
    result = call(media, "view_references", {"paths": [MOVING]})
    [picture] = pictures(result)
    assert picture.size == (316, 60)
    assert "4 frames" in text(result)


def test_view_reports_bad_paths_without_failing_the_good_ones(media):
    paths = ["../secret.png", "map-refs/real/missing.png", "map-refs/01-hit-spark/combat-fx-1.png", STILL]
    result = call(media, "view_references", {"paths": paths})
    assert not result.is_error
    assert len(pictures(result)) == 1
    report = text(result)
    assert "outside the library" in report
    assert "no such file" in report
    assert "could not read the image" in report


def test_view_returns_the_location_of_audio(media):
    result = call(media, "view_references", {"paths": [SOUND]})
    assert pictures(result) == []
    assert str((media / SOUND).resolve()) in text(result)


@pytest.mark.parametrize("paths", [[], [STILL] * 7])
def test_view_limits_the_number_of_paths(media, paths):
    result = call(media, "view_references", {"paths": paths})
    assert result.is_error


def test_serves_over_stdio(media):
    """Launch the real server process, the way an MCP client would."""
    parameters = StdioServerParameters(
        command=sys.executable,
        args=["-m", "roblox_refs.server", "--root", str(media)],
        env=dict(os.environ),
    )

    async def run():
        async with Client(parameters) as client:
            return await client.call_tool("view_references", {"paths": [STILL]})

    result = asyncio.run(asyncio.wait_for(run(), timeout=60))
    assert len(pictures(result)) == 1


def test_search_posts_returns_links(media):
    (media / "x-refs").mkdir()
    record = {
        "id": "1",
        "url": "https://x.com/maker/status/1",
        "handle": "maker",
        "date": "2026-01-01",
        "media": "video",
        "category": "vfx",
        "note": "Slash",
    }
    (media / "x-refs/vfx.jsonl").write_text(json.dumps(record), encoding="utf-8")
    result = call(media, "search_posts", {"query": "slash"})
    assert result.structured_content["result"][0]["url"] == "https://x.com/maker/status/1"


def test_view_post_shows_downloaded_stills(media):
    record = {
        "id": "1",
        "url": "https://x.com/maker/status/1",
        "handle": "maker",
        "category": "vfx",
        "note": "Slash",
    }
    (media / "x-refs/media/vfx").mkdir(parents=True)
    (media / "x-refs/vfx.jsonl").write_text(json.dumps(record), encoding="utf-8")
    before = call(media, "view_post", {"post_id": "1"})
    assert "not downloaded" in text(before)
    Image.new("RGB", (64, 36), "red").save(media / "x-refs/media/vfx/1-1.jpg")
    assert len(pictures(call(media, "view_post", {"post_id": "1"}))) == 1
