from pathlib import Path

import pytest

from roblox_refs import catalog
from roblox_refs.catalog import ENV_ROOT, describe_collections, find_root, resolve_asset, scan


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
    assert by_path["thumbnails/11-tab-switch/ui-book-styles-1.gif"].kind == "animation"


def test_scan_skips_files_it_cannot_read(library, monkeypatch):
    """Windows can list a file whose path is too long for it to open."""
    real_stat = Path.stat

    def stat(path, *args, **kwargs):
        if path.name == "after-3-am-1.jpg":
            raise FileNotFoundError(path)
        return real_stat(path, *args, **kwargs)

    monkeypatch.setattr(Path, "stat", stat)
    paths = [asset.path for asset in scan(library)]
    assert len(paths) == 9
    assert "game-refs/horror/after-3-am-1.jpg" not in paths


def test_find_root_prefers_explicit_path_over_environment(library, tmp_path_factory, monkeypatch):
    monkeypatch.setenv(ENV_ROOT, str(tmp_path_factory.mktemp("empty")))
    assert find_root(library) == library.resolve()


def test_find_root_reads_environment(library, monkeypatch):
    monkeypatch.setenv(ENV_ROOT, str(library))
    assert find_root() == library.resolve()


def test_find_root_rejects_a_folder_without_collections(tmp_path):
    with pytest.raises(FileNotFoundError):
        find_root(tmp_path)


def test_find_root_ignores_other_projects_with_similar_folders(tmp_path, monkeypatch):
    """A game project with its own thumbnails/ folder is not the library."""
    (tmp_path / "thumbnails").mkdir()
    monkeypatch.delenv(ENV_ROOT, raising=False)
    monkeypatch.chdir(tmp_path)
    # Pretend the package is installed here too, so the real checkout isn't found.
    monkeypatch.setattr(catalog, "__file__", str(tmp_path / "site-packages" / "catalog.py"))
    with pytest.raises(FileNotFoundError):
        find_root()


def test_find_root_detects_a_checkout_from_a_subfolder(library, monkeypatch):
    (library / "tools/src/roblox_refs").mkdir(parents=True)
    monkeypatch.delenv(ENV_ROOT, raising=False)
    monkeypatch.chdir(library / "ui-styles")
    assert find_root() == library.resolve()


def test_resolve_asset_returns_the_file(library):
    path = resolve_asset(library, "map-refs/01-hit-spark/combat-fx-1.png")
    assert path.read_bytes() == b"shared"


@pytest.mark.parametrize(
    "relative",
    [
        "../outside.png",
        "map-refs/../../outside.png",
        "tools/assets/icon.png",
        "README.md",
        "map-refs/01-hit-spark/notes.txt",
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
        resolve_asset(library, "map-refs/01-hit-spark/nope.png")

def test_describe_collections_reports_purpose_and_folders(library):
    rows = {row["collection"]: row for row in describe_collections(scan(library))}
    assert "logos" not in rows
    assert rows["sfx"]["best_for"]
    assert rows["sfx"]["files"] == 2
    assert rows["sfx"]["folders"] == ["cc0-audio"]
