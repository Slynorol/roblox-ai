import json
from pathlib import Path

import pytest

from roblox_refs.cli import main
from roblox_refs.records import (
    check_records,
    load_games,
    load_posts,
    search_games,
    search_posts,
)


def game(name, universe, visits, genre="Survival"):
    return {
        "name": name,
        "creator": "Studio",
        "genre": genre,
        "subgenre": "",
        "universe_id": universe,
        "place_id": universe * 10,
        "url": f"https://www.roblox.com/games/{universe * 10}",
        "visits": visits,
        "note": "One colour of light per image.",
    }


def post(number, category="vfx", handle="maker", date="2026-01-01", note="Slash effect"):
    return {
        "id": str(number),
        "url": f"https://x.com/{handle}/status/{number}",
        "handle": handle,
        "date": date,
        "media": "video",
        "category": category,
        "note": note,
    }


@pytest.fixture
def library(tmp_path):
    for slug, record in (("doors", game("DOORS", 1, 50)), ("piggy", game("Piggy", 2, 90))):
        folder = tmp_path / "game-refs/survival" / slug
        folder.mkdir(parents=True)
        (folder / "game.json").write_text(json.dumps(record), encoding="utf-8")
        (folder / "icon.jpg").write_bytes(b"x")
    (tmp_path / "x-refs").mkdir()
    lines = [post(1, date="2025-01-01"), post(2, date="2026-05-01", note="Water splash")]
    (tmp_path / "x-refs/vfx.jsonl").write_text(
        "".join(json.dumps(item) + "\n" for item in lines), encoding="utf-8"
    )
    return tmp_path


def test_games_are_ordered_by_visits_and_list_their_images(library):
    games = load_games(library)
    assert [item["name"] for item in games] == ["Piggy", "DOORS"]
    assert games[0]["images"] == ["game-refs/survival/piggy/icon.jpg"]


def test_game_search_matches_name_note_and_genre(library):
    games = load_games(library)
    assert [item["name"] for item in search_games(games, "door")] == ["DOORS"]
    assert len(search_games(games, "light")) == 2
    assert search_games(games, genre="shooter") == []


def test_posts_are_newest_first_and_filterable(library):
    posts = load_posts(library)
    assert [item["id"] for item in posts] == ["2", "1"]
    assert [item["id"] for item in search_posts(posts, "water")] == ["2"]
    assert len(search_posts(posts, handle="@Maker")) == 2
    assert search_posts(posts, category="ui") == []


def test_a_sound_library_has_no_problems(library):
    assert check_records(library) == []


def test_bad_records_are_reported(library):
    wrong = post(3)
    wrong["url"] = "https://example.com/3"
    with (library / "x-refs/vfx.jsonl").open("a", encoding="utf-8") as handle:
        handle.write(json.dumps(wrong) + "\n")
        handle.write("not json\n")
    problems = "\n".join(check_records(library))
    assert "url does not match" in problems
    assert "not JSON" in problems


def test_cli_lists_games_and_posts(library, capsys):
    assert main(["--root", str(library), "games", "piggy"]) == 0
    assert "https://www.roblox.com/games/20" in capsys.readouterr().out
    assert main(["--root", str(library), "posts", "splash"]) == 0
    assert "https://x.com/maker/status/2" in capsys.readouterr().out
    assert main(["--root", str(library), "posts", "nothing-here"]) == 1


def test_this_repository_records_are_sound():
    repo = Path(__file__).resolve().parents[2]
    if not (repo / "x-refs").is_dir():
        pytest.skip("x-refs was not downloaded")
    assert check_records(repo) == []


def test_a_preview_from_another_host_is_reported(library):
    wrong = post(4)
    wrong["preview"] = "https://example.com/picture.jpg"
    with (library / "x-refs/vfx.jsonl").open("a", encoding="utf-8") as handle:
        handle.write(json.dumps(wrong) + "\n")
    assert "preview is not" in "\n".join(check_records(library))
