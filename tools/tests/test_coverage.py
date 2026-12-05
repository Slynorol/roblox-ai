from roblox_refs.coverage import folders_missing_readmes


def test_reports_a_media_folder_without_a_readme(tmp_path):
    (tmp_path / "vfx/sparks").mkdir(parents=True)
    (tmp_path / "vfx/sparks/hit.png").write_bytes(b"x")
    (tmp_path / "vfx/portals").mkdir()
    (tmp_path / "vfx/portals/README.md").write_text("portals")
    (tmp_path / "vfx/portals/gate.png").write_bytes(b"x")
    assert folders_missing_readmes(tmp_path, "vfx") == ["vfx/sparks"]


def test_ignores_the_collection_root(tmp_path):
    (tmp_path / "vfx").mkdir()
    (tmp_path / "vfx/spark.png").write_bytes(b"x")
    assert folders_missing_readmes(tmp_path, "vfx") == []


def test_limits_to_one_collection(tmp_path):
    (tmp_path / "vfx/a").mkdir(parents=True)
    (tmp_path / "vfx/a/x.png").write_bytes(b"x")
    (tmp_path / "sfx/b").mkdir(parents=True)
    (tmp_path / "sfx/b/y.mp3").write_bytes(b"x")
    assert folders_missing_readmes(tmp_path, "sfx") == ["sfx/b"]


def test_missing_collection_is_empty(tmp_path):
    assert folders_missing_readmes(tmp_path, "vfx") == []
