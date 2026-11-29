import pytest

from roblox_refs.catalog import ENV_ROOT, find_root, resolve_asset, scan


def test_scan_indexes_only_collection_media(library):
    paths = [asset.path for asset in scan(library)]
    assert len(paths) == 10
    assert paths == sorted(paths)
    assert not any(path.startswith("tools/") or path.endswith(".txt") for path in paths)


def test_scan_fills_in_asset_fields(library):
    by_path = {asset.path: asset for asset in scan(library)}
    asset = by_path["visual-refs/studs-ui/simulator-games/merge-an-animal-2.png"]
    assert asset.collection == "visual-refs"
    assert asset.category == "studs-ui/simulator-games"
    assert asset.name == "merge-an-animal-2"
    assert asset.kind == "image"
    assert asset.size == 3
    assert by_path["sfx/cc0-audio/explosion/big-boom-0a1b2c3d.mp3"].kind == "audio"
    assert by_path["animations/11-tab-switch/ui-book-styles-1.gif"].kind == "animation"


def test_find_root_prefers_explicit_path_over_environment(library, tmp_path_factory, monkeypatch):
    monkeypatch.setenv(ENV_ROOT, str(tmp_path_factory.mktemp("empty")))
    assert find_root(library) == library.resolve()


def test_find_root_reads_environment(library, monkeypatch):
    monkeypatch.setenv(ENV_ROOT, str(library))
    assert find_root() == library.resolve()


def test_find_root_rejects_a_folder_without_collections(tmp_path):
    with pytest.raises(FileNotFoundError):
        find_root(tmp_path)


def test_resolve_asset_returns_the_file(library):
    path = resolve_asset(library, "vfx/01-hit-spark/combat-fx-1.png")
    assert path.read_bytes() == b"shared"


@pytest.mark.parametrize(
    "relative",
    [
        "../outside.png",
        "vfx/../../outside.png",
        "tools/assets/icon.png",
        "README.md",
        "vfx/01-hit-spark/notes.txt",
    ],
)
def test_resolve_asset_refuses_paths_outside_the_collections(library, relative):
    (library.parent / "outside.png").write_bytes(b"secret")
    with pytest.raises(ValueError):
        resolve_asset(library, relative)


def test_resolve_asset_refuses_absolute_paths_outside_the_library(library):
    outside = library.parent / "outside.png"
    outside.write_bytes(b"secret")
    with pytest.raises(ValueError):
        resolve_asset(library, str(outside))


def test_resolve_asset_reports_missing_files(library):
    with pytest.raises(FileNotFoundError):
        resolve_asset(library, "vfx/01-hit-spark/nope.png")
