from roblox_refs.catalog import scan
from roblox_refs.stats import human_size, summarise


def test_human_size_switches_units():
    assert human_size(0) == "0 B"
    assert human_size(512) == "512 B"
    assert human_size(1024) == "1.0 KB"
    assert human_size(1536) == "1.5 KB"
    assert human_size(1024**2) == "1.0 MB"
    assert human_size(1024**3) == "1.0 GB"


def test_summarise_totals_files_and_size(library):
    stats = summarise(scan(library))
    assert stats.files == 10
    assert stats.size == sum(asset.size for asset in scan(library))


def test_summarise_counts_kinds(library):
    stats = summarise(scan(library))
    assert stats.kinds["image"] == 7
    assert stats.kinds["audio"] == 2
    assert stats.kinds["animation"] == 1


def test_summarise_groups_by_collection(library):
    stats = summarise(scan(library))
    by_name = {item.collection: item for item in stats.collections}
    assert set(by_name) == {"ui-styles", "visual-refs", "game-refs", "sfx", "map-refs", "motion-references", "thumbnails"}
    assert by_name["sfx"].files == 2
    assert by_name["sfx"].folders == 2
    assert by_name["sfx"].kinds == {"audio": 2}
    assert by_name["game-refs"].folders == 2


def test_summarise_lists_collections_with_nothing_downloaded(library):
    stats = summarise(scan(library))
    assert "roblox-docs" in stats.empty_collections
    assert "ui-styles" not in stats.empty_collections


def test_summarise_handles_an_empty_library():
    stats = summarise([])
    assert stats.files == 0
    assert stats.size == 0
    assert stats.collections == ()
    assert stats.kinds == {}
