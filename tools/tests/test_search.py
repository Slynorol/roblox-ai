import pytest

from roblox_refs.catalog import Asset, scan
from roblox_refs.search import SearchIndex, tokenize


@pytest.fixture
def index(library):
    return SearchIndex(scan(library))


def paths(results):
    return [result.asset.path for result in results]


def test_tokenize_splits_names_and_drops_ordering_numbers():
    assert tokenize("103-settings-menu") == ["setting", "menu"]
    assert tokenize("Stud-GUI-4") == ["stud", "gui"]
    assert tokenize("CutScene_Buttons") == ["cut", "scene", "button"]
    assert tokenize("batch-01/roblox-10000284712") == ["roblox", "10000284712"]
    assert tokenize("glass") == ["glass"]


def test_matches_folder_and_file_words(index):
    assert paths(index.search("pet inventory"))[0] == (
        "ui-styles/13-pet-collector-grid/pet-inventory-1.png"
    )


def test_plural_and_prefix_queries_match(index):
    assert paths(index.search("settings"))[0].startswith("ui-styles/103-settings-menu/")
    assert paths(index.search("explo")) == ["sfx/cc0-audio/explosion/big-boom-0a1b2c3d.mp3"]


def test_synonyms_match(index):
    assert paths(index.search("click sound"))[0] == (
        "sfx/cc0-audio/ui-click/basic-click-wooden-e50d3e8f.mp3"
    )


def test_hash_suffix_is_not_searchable(index):
    assert index.search("e50d3e8f") == []


def test_roblox_ids_are_searchable(index):
    assert paths(index.search("10000284712")) == [
        "game-refs/game-icons/batch-01/roblox-10000284712.webp"
    ]


def test_filters_narrow_results(index):
    assert paths(index.search(kind="animation")) == [
        "animations/11-tab-switch/ui-book-styles-1.gif"
    ]
    assert all(r.asset.collection == "sfx" for r in index.search(collection="sfx"))
    assert paths(index.search(category="horror")) == ["game-refs/horror/after-3-am-1.jpg"]


def test_cross_listed_copies_appear_once(index):
    names = [path.rsplit("/", 1)[-1] for path in paths(index.search("combat"))]
    assert names.count("combat-fx-1.png") == 1


def test_ties_are_spread_across_folders():
    names = [(folder, i) for folder in ("a", "b") for i in range(3)]
    assets = [
        Asset(f"vfx/{folder}/spark-{i}.png", "vfx", folder, f"spark-{i}", "image", size)
        for size, (folder, i) in enumerate(names)
    ]
    found = paths(SearchIndex(assets).search("spark", limit=4))
    assert [path.split("/")[1] for path in found] == ["a", "b", "a", "b"]


@pytest.mark.parametrize("query", ["zzzz", "42", "!!!"])
def test_unmatched_queries_return_nothing(index, query):
    assert index.search(query) == []


def test_limit_is_respected(index):
    assert len(index.search(limit=3)) == 3
    assert index.search(limit=0) == []
    assert index.search(limit=-1) == []
