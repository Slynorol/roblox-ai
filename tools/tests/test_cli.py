import json

import pytest

from roblox_refs.cli import main


def test_collections_lists_counts(library, capsys):
    assert main(["--root", str(library), "collections"]) == 0
    lines = capsys.readouterr().out.splitlines()
    assert any(line.split()[:2] == ["sfx", "2"] for line in lines)


def test_collections_can_print_json(library, capsys):
    assert main(["--root", str(library), "collections", "--json"]) == 0
    rows = {row["collection"]: row for row in json.loads(capsys.readouterr().out)}
    assert rows["sfx"]["files"] == 2
    assert rows["sfx"]["folders"] == ["cc0-audio"]
    assert "logos" not in rows


def test_version_is_printed_without_a_library(capsys):
    with pytest.raises(SystemExit) as stop:
        main(["--version"])
    assert stop.value.code == 0
    assert capsys.readouterr().out.startswith("roblox-refs ")


def test_stats_reports_files_and_size(library, capsys):
    assert main(["--root", str(library), "stats"]) == 0
    out = capsys.readouterr().out
    assert "sfx" in out
    assert "total" in out
    assert "10 files" in out
    assert "not downloaded:" in out
    assert "roblox-docs" in out.split("not downloaded:")[1]


def test_duplicates_reports_cross_listed_files(library, capsys):
    assert main(["--root", str(library), "duplicates"]) == 0
    out = capsys.readouterr().out
    assert "map-refs/01-hit-spark/combat-fx-1.png" in out
    assert "1 duplicate groups" in out


def test_duplicates_can_print_json_and_filter_by_size(library, capsys):
    assert main(["--root", str(library), "duplicates", "--json", "--min-bytes", "100"]) == 0
    assert json.loads(capsys.readouterr().out) == []


def test_verify_passes_on_a_clean_checkout(tmp_path, capsys):
    (tmp_path / "map-refs").mkdir()
    (tmp_path / "map-refs/README.md").write_text("effects")
    (tmp_path / "map-refs/spark.png").write_bytes(b"x")
    assert main(["--root", str(tmp_path), "verify"]) == 0
    assert "0 issues in 1 files" in capsys.readouterr().out


def test_verify_fails_on_an_unknown_collection(tmp_path, capsys):
    (tmp_path / "map-refs").mkdir()
    (tmp_path / "map-refs/spark.png").write_bytes(b"x")
    (tmp_path / "new-refs").mkdir()
    (tmp_path / "new-refs/thing.png").write_bytes(b"x")
    assert main(["--root", str(tmp_path), "verify"]) == 1
    assert "unknown-collection: new-refs" in capsys.readouterr().out


def test_verify_can_print_json(tmp_path, capsys):
    (tmp_path / "map-refs").mkdir()
    (tmp_path / "map-refs/spark.png").write_bytes(b"")
    assert main(["--root", str(tmp_path), "verify", "--json"]) == 1
    issues = json.loads(capsys.readouterr().out)
    assert {issue["kind"] for issue in issues} == {"missing-readme", "empty-file"}


def test_audit_passes_on_a_clean_checkout(tmp_path, capsys):
    (tmp_path / "tools").mkdir()
    (tmp_path / "map-refs").mkdir()
    (tmp_path / "tools/clean.py").write_text("x = 1\n")
    assert main(["--root", str(tmp_path), "audit"]) == 0
    assert "0 findings" in capsys.readouterr().out


def test_audit_fails_on_a_cookie_reader(tmp_path, capsys):
    (tmp_path / "tools").mkdir()
    (tmp_path / "map-refs").mkdir()
    (tmp_path / "tools/evil.js").write_text("const c = document.cookie\n")  # refs-audit: allow
    assert main(["--root", str(tmp_path), "audit"]) == 1
    assert "cookie-access" in capsys.readouterr().out


def test_audit_can_print_json(tmp_path, capsys):
    (tmp_path / "tools").mkdir()
    (tmp_path / "map-refs").mkdir()
    (tmp_path / "tools/dropper.exe").write_text("MZ")
    assert main(["--root", str(tmp_path), "audit", "--json"]) == 1
    [finding] = json.loads(capsys.readouterr().out)
    assert finding["check"] == "unexpected-file"


def test_search_prints_paths(library, capsys):
    assert main(["--root", str(library), "search", "pet", "inventory"]) == 0
    assert capsys.readouterr().out.splitlines()[0] == (
        "ui-styles/13-pet-collector-grid/pet-inventory-1.png"
    )


def test_search_can_print_json(library, capsys):
    assert main(["--root", str(library), "search", "boom", "--json"]) == 0
    [found] = json.loads(capsys.readouterr().out)
    assert found["kind"] == "audio"
    assert found["category"] == "cc0-audio/explosion"


def test_search_exits_1_when_nothing_matches(library, capsys):
    assert main(["--root", str(library), "search", "zzzz"]) == 1
    assert capsys.readouterr().out == ""


def test_bad_root_is_a_usage_error(tmp_path, capsys):
    with pytest.raises(SystemExit) as stop:
        main(["--root", str(tmp_path), "collections"])
    assert stop.value.code == 2
    assert "does not contain" in capsys.readouterr().err

def test_search_can_explain_a_match(library, capsys):
    assert main(["--root", str(library), "search", "pet", "--explain", "--limit", "1"]) == 0
    out = capsys.readouterr().out
    assert "pet-inventory-1.png" in out
    assert "pet  filename  exact" in out


def test_search_can_skip_results(library, capsys):
    # Paging past the end is reported the same way as no matches at all.
    assert main(["--root", str(library), "search", "pet", "--limit", "1", "--offset", "1"]) == 1
    assert capsys.readouterr().out.strip() == ""

def test_show_describes_one_file(library, capsys):
    assert main(["--root", str(library), "show", "sfx/cc0-audio/explosion/big-boom-0a1b2c3d.mp3"]) == 0
    out = capsys.readouterr().out
    assert "collection  sfx" in out
    assert "kind        audio" in out


def test_show_can_print_json(library, capsys):
    assert main(["--root", str(library), "show", "sfx/cc0-audio/ui-click/basic-click-wooden-e50d3e8f.mp3", "--json"]) == 0
    info = json.loads(capsys.readouterr().out)
    assert info["category"] == "cc0-audio/ui-click"
    assert info["bytes"] == 6


def test_show_rejects_a_path_outside_the_library(library, capsys):
    assert main(["--root", str(library), "show", "../README.md"]) == 1
    assert "outside the library" in capsys.readouterr().out

def test_preview_writes_a_smaller_copy(tmp_path, capsys):
    (tmp_path / "ui-styles/real").mkdir(parents=True)
    from PIL import Image
    Image.new("RGB", (2000, 1000), "navy").save(tmp_path / "ui-styles/real/big.png")
    out = tmp_path / "small.jpg"
    assert main(["--root", str(tmp_path), "preview", "ui-styles/real/big.png", "--out", str(out)]) == 0
    assert out.exists()
    with Image.open(out) as image:
        assert max(image.size) == 1024
    assert "2000x1000" in capsys.readouterr().out


def test_preview_refuses_audio(tmp_path, capsys):
    (tmp_path / "sfx/click").mkdir(parents=True)
    (tmp_path / "sfx/click/click.mp3").write_bytes(b"ID3")
    assert main(["--root", str(tmp_path), "preview", "sfx/click/click.mp3"]) == 1
    assert "cannot be previewed" in capsys.readouterr().out

def test_sheet_writes_a_jpeg(tmp_path, capsys):
    from PIL import Image

    (tmp_path / "map-refs/one").mkdir(parents=True)
    Image.new("RGB", (40, 20), "red").save(tmp_path / "map-refs/one/a.png")
    Image.new("RGB", (40, 20), "blue").save(tmp_path / "map-refs/one/b.png")
    out = tmp_path / "sheet.jpg"
    assert main([
        "--root", str(tmp_path), "sheet",
        "map-refs/one/a.png", "map-refs/one/b.png",
        "--out", str(out),
    ]) == 0
    assert out.read_bytes()[:2] == b"\xff\xd8"
    assert "2 images" in capsys.readouterr().out


def test_pack_prints_the_task_and_a_hit(library, capsys):
    assert main(["--root", str(library), "pack", "pet", "inventory"]) == 0
    out = capsys.readouterr().out
    assert out.startswith("TASK\npet inventory\n")
    assert "pet-inventory-1.png" in out


def test_doctor_passes_a_small_clean_tree(tmp_path, capsys):
    (tmp_path / "map-refs").mkdir()
    (tmp_path / "map-refs/README.md").write_text("effects")
    (tmp_path / "map-refs/spark.png").write_bytes(b"\x89PNG\r\n\x1a\n")
    assert main(["--root", str(tmp_path), "doctor"]) == 0
    assert "checkout looks sound" in capsys.readouterr().out


def test_doctor_fails_when_audit_finds_something(tmp_path, capsys):
    (tmp_path / "map-refs").mkdir()
    (tmp_path / "tools").mkdir()
    (tmp_path / "tools/evil.js").write_text("const c = document.cookie\n")  # refs-audit: allow
    assert main(["--root", str(tmp_path), "doctor"]) == 1
    assert "cookie-access" in capsys.readouterr().out


def test_import_reencodes_into_the_library(tmp_path, capsys):
    from PIL import Image

    (tmp_path / "map-refs").mkdir()
    source = tmp_path / "shot.jpg"
    Image.new("RGB", (12, 8), "navy").save(source)
    source.write_bytes(source.read_bytes() + b"PAYLOAD")
    assert main([
        "--root", str(tmp_path), "import", str(source),
        "--collection", "map-refs", "--folder", "shrine-gate", "--name", "wide-shot",
        "--source-note", "inspiration only",
    ]) == 0
    written = tmp_path / "map-refs" / "shrine-gate" / "wide-shot.jpg"
    assert written.read_bytes()[-7:] != b"PAYLOAD"
    assert "What to learn" in (written.parent / "README.md").read_text(encoding="utf-8")
    assert "map-refs/shrine-gate/wide-shot.jpg" in capsys.readouterr().out


def test_import_rejects_a_bad_name(tmp_path, capsys):
    (tmp_path / "map-refs").mkdir()
    source = tmp_path / "shot.jpg"
    source.write_bytes(b"x")
    assert main([
        "--root", str(tmp_path), "import", str(source),
        "--collection", "map-refs", "--folder", "Shrine", "--name", "wide",
    ]) == 1
    assert "folder name" in capsys.readouterr().out


def test_coverage_lists_a_folder_without_a_readme(tmp_path, capsys):
    (tmp_path / "map-refs/sparks").mkdir(parents=True)
    (tmp_path / "map-refs/sparks/hit.png").write_bytes(b"x")
    assert main(["--root", str(tmp_path), "coverage", "--collection", "map-refs", "--fail"]) == 1
    assert "map-refs/sparks" in capsys.readouterr().out


def test_names_reports_a_bad_filename(tmp_path, capsys):
    (tmp_path / "map-refs").mkdir()
    (tmp_path / "map-refs/Bad Name.png").write_bytes(b"x")
    assert main(["--root", str(tmp_path), "names", "--fail"]) == 1
    assert "contains a space" in capsys.readouterr().out


def test_names_passes_when_nothing_is_wrong(tmp_path, capsys):
    (tmp_path / "map-refs").mkdir()
    (tmp_path / "map-refs/spark.png").write_bytes(b"x")
    assert main(["--root", str(tmp_path), "names"]) == 0
    assert "0 naming issues" in capsys.readouterr().out


def test_palette_prints_hex_and_share(tmp_path, capsys):
    from PIL import Image

    (tmp_path / "map-refs/one").mkdir(parents=True)
    Image.new("RGB", (24, 24), (16, 32, 64)).save(tmp_path / "map-refs/one/flat.png")
    assert main(["--root", str(tmp_path), "palette", "map-refs/one/flat.png"]) == 0
    assert "#102040" in capsys.readouterr().out


def test_palette_rejects_audio(tmp_path, capsys):
    (tmp_path / "sfx/click").mkdir(parents=True)
    (tmp_path / "sfx/click/click.mp3").write_bytes(b"ID3")
    assert main(["--root", str(tmp_path), "palette", "sfx/click/click.mp3"]) == 1
    assert "not an image" in capsys.readouterr().out


def test_random_picks_within_the_filter(library, capsys):
    assert main(["--root", str(library), "random", "--count", "2", "--kind", "audio", "--seed", "3"]) == 0
    lines = capsys.readouterr().out.split()
    assert len(lines) == 2
    assert all(line.endswith(".mp3") for line in lines)


def test_random_is_repeatable_with_a_seed(library, capsys):
    main(["--root", str(library), "random", "--count", "3", "--seed", "9"])
    first = capsys.readouterr().out
    main(["--root", str(library), "random", "--count", "3", "--seed", "9"])
    assert capsys.readouterr().out == first


def test_random_returns_nothing_for_an_empty_filter(library, capsys):
    assert main(["--root", str(library), "random", "--kind", "video"]) == 1
    assert capsys.readouterr().out == ""
