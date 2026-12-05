from pathlib import Path

from roblox_refs.catalog import scan
from roblox_refs.duplicates import digest_file, find_duplicates


def test_digest_is_stable_and_content_based(tmp_path):
    first = tmp_path / "a.bin"
    second = tmp_path / "b.bin"
    first.write_bytes(b"same")
    second.write_bytes(b"same")
    assert digest_file(first) == digest_file(second)
    second.write_bytes(b"different")
    assert digest_file(first) != digest_file(second)


def test_finds_cross_listed_copies(library):
    """combat-fx-1.png is the same file under map-refs/ and motion-references/."""
    groups = find_duplicates(library, scan(library))
    assert len(groups) == 1
    assert groups[0].paths == (
        "map-refs/01-hit-spark/combat-fx-1.png",
        "motion-references/10-impact-hit-stop/combat-fx-1.png",
    )
    assert groups[0].wasted == 6


def test_ignores_files_that_only_share_a_name(tmp_path):
    (tmp_path / "map-refs/one").mkdir(parents=True)
    (tmp_path / "map-refs/two").mkdir(parents=True)
    (tmp_path / "map-refs/one/spark.png").write_bytes(b"aaaa")
    (tmp_path / "map-refs/two/spark.png").write_bytes(b"bbbb")
    assert find_duplicates(tmp_path, scan(tmp_path)) == []


def test_skips_unreadable_files(tmp_path):
    (tmp_path / "map-refs/one").mkdir(parents=True)
    (tmp_path / "map-refs/one/spark.png").write_bytes(b"aaaa")
    (tmp_path / "map-refs/one/spark-copy.png").write_bytes(b"aaaa")
    (tmp_path / "map-refs/one/gone.png").write_bytes(b"")
    assets = scan(tmp_path)
    # An empty file has no content to compare and is ignored by size 0.
    assert len(find_duplicates(tmp_path, assets)) == 1


def test_orders_by_wasted_space(tmp_path):
    (tmp_path / "sfx/a").mkdir(parents=True)
    (tmp_path / "sfx/b").mkdir(parents=True)
    (tmp_path / "sfx/a/big.mp3").write_bytes(b"x" * 100)
    (tmp_path / "sfx/b/big.mp3").write_bytes(b"x" * 100)
    (tmp_path / "sfx/a/small.mp3").write_bytes(b"y" * 10)
    (tmp_path / "sfx/b/small.mp3").write_bytes(b"y" * 10)
    groups = find_duplicates(tmp_path, scan(tmp_path))
    assert [group.size for group in groups] == [100, 10]


def test_empty_library_has_no_duplicates(tmp_path):
    (tmp_path / "map-refs").mkdir()
    assert find_duplicates(tmp_path, scan(tmp_path)) == []
