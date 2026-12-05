from PIL import Image

from roblox_refs.catalog import scan
from roblox_refs.verify import (
    empty_files,
    missing_readmes,
    unreadable_images,
    unknown_media_folders,
    verify,
)


def test_unknown_media_folder_is_reported(tmp_path):
    (tmp_path / "map-refs").mkdir()
    (tmp_path / "map-refs/spark.png").write_bytes(b"x")
    (tmp_path / "new-refs").mkdir()
    (tmp_path / "new-refs/thing.png").write_bytes(b"x")
    issues = unknown_media_folders(tmp_path)
    assert [issue.path for issue in issues] == ["new-refs"]
    assert issues[0].kind == "unknown-collection"


def test_text_only_folders_are_not_flagged(tmp_path):
    (tmp_path / "map-refs").mkdir()
    (tmp_path / "map-refs/spark.png").write_bytes(b"x")
    (tmp_path / "docs").mkdir()
    (tmp_path / "docs/notes.md").write_text("hi")
    assert unknown_media_folders(tmp_path) == []


def test_missing_readme_is_reported(tmp_path):
    (tmp_path / "map-refs").mkdir()
    (tmp_path / "map-refs/spark.png").write_bytes(b"x")
    (tmp_path / "sfx").mkdir()
    (tmp_path / "sfx/README.md").write_text("sounds")
    assert [issue.path for issue in missing_readmes(tmp_path)] == ["map-refs"]


def test_empty_files_are_reported(library):
    (library / "map-refs/01-hit-spark/empty.png").write_bytes(b"")
    assert [issue.path for issue in empty_files(scan(library))] == [
        "map-refs/01-hit-spark/empty.png"
    ]


def test_unreadable_images_are_reported(library):
    path = library / "ui-styles/103-settings-menu/broken.png"
    path.write_bytes(b"not a png")
    issues = unreadable_images(library, scan(library))
    assert "ui-styles/103-settings-menu/broken.png" in [issue.path for issue in issues]
    assert all(issue.kind == "bad-image" for issue in issues)


def test_real_images_pass_the_decode_check(tmp_path):
    (tmp_path / "map-refs/one").mkdir(parents=True)
    Image.new("RGB", (8, 8), "red").save(tmp_path / "map-refs/one/real.png")
    assert unreadable_images(tmp_path, scan(tmp_path)) == []


def test_verify_skips_images_unless_asked(library):
    (library / "ui-styles/103-settings-menu/broken.png").write_bytes(b"nope")
    kinds = {issue.kind for issue in verify(library, scan(library))}
    assert "bad-image" not in kinds
    kinds = {issue.kind for issue in verify(library, scan(library), check_images=True)}
    assert "bad-image" in kinds


def test_downloaded_post_media_is_not_an_unknown_collection(tmp_path):
    (tmp_path / "x-refs/media/vfx").mkdir(parents=True)
    (tmp_path / "x-refs/media/vfx/1-1.mp4").write_bytes(b"x")
    assert unknown_media_folders(tmp_path) == []
    (tmp_path / "x-refs/stray.png").write_bytes(b"x")
    assert [issue.path for issue in unknown_media_folders(tmp_path)] == ["x-refs"]
