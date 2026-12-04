import json

import pytest

from roblox_refs.cli import main


def test_collections_lists_counts(library, capsys):
    assert main(["--root", str(library), "collections"]) == 0
    lines = capsys.readouterr().out.splitlines()
    assert any(line.split()[:2] == ["sfx", "2"] for line in lines)


def test_stats_reports_files_and_size(library, capsys):
    assert main(["--root", str(library), "stats"]) == 0
    out = capsys.readouterr().out
    assert "sfx" in out
    assert "total" in out
    assert "10 files" in out
    assert "not downloaded:" in out
    assert "roblox-docs" in out.split("not downloaded:")[1]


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
