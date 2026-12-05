from roblox_refs.coverage import folders_missing_readmes


def test_reports_a_media_folder_without_a_readme(tmp_path):
    (tmp_path / "map-refs/sparks").mkdir(parents=True)
    (tmp_path / "map-refs/sparks/hit.png").write_bytes(b"x")
    (tmp_path / "map-refs/portals").mkdir()
    (tmp_path / "map-refs/portals/README.md").write_text("portals")
    (tmp_path / "map-refs/portals/gate.png").write_bytes(b"x")
    assert folders_missing_readmes(tmp_path, "map-refs") == ["map-refs/sparks"]


def test_ignores_the_collection_root(tmp_path):
    (tmp_path / "map-refs").mkdir()
    (tmp_path / "map-refs/spark.png").write_bytes(b"x")
    assert folders_missing_readmes(tmp_path, "map-refs") == []


def test_limits_to_one_collection(tmp_path):
    (tmp_path / "map-refs/a").mkdir(parents=True)
    (tmp_path / "map-refs/a/x.png").write_bytes(b"x")
    (tmp_path / "sfx/b").mkdir(parents=True)
    (tmp_path / "sfx/b/y.mp3").write_bytes(b"x")
    assert folders_missing_readmes(tmp_path, "sfx") == ["sfx/b"]


def test_missing_collection_is_empty(tmp_path):
    assert folders_missing_readmes(tmp_path, "map-refs") == []
