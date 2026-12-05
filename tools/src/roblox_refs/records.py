"""Search the two kinds of sourced reference: real games and real posts.

Games live in ``game-refs/<genre>/<slug>/game.json`` next to their official
images. Posts live in ``x-refs/<category>.jsonl``, one post per line, as links
only. Both are read from disk each time, so a sparse checkout lists what it has.
"""

from __future__ import annotations

import json
import re
from collections.abc import Iterable
from pathlib import Path

GAMES_DIR = "game-refs"
POSTS_DIR = "x-refs"

GAME_FIELDS = ("name", "creator", "genre", "subgenre", "universe_id", "place_id", "url", "visits", "note")
POST_FIELDS = ("id", "url", "handle", "date", "media", "category", "note")


def _words(text: str) -> list[str]:
    return re.findall(r"[^\W_]+", text.lower())


def _matches(query: str, haystack: str) -> bool:
    """Every query word must start a word in the haystack."""
    words = _words(haystack)
    return all(any(word.startswith(term) for word in words) for term in _words(query))


def load_games(root: Path) -> list[dict]:
    """Return every game record, most visited first. Unreadable records are skipped."""
    games = []
    for path in sorted((root / GAMES_DIR).glob("*/*/game.json")):
        try:
            record = json.loads(path.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            continue
        folder = path.parent
        record["folder"] = folder.relative_to(root).as_posix()
        record["images"] = sorted(
            item.relative_to(root).as_posix() for item in folder.glob("*.jpg")
        )
        games.append(record)
    games.sort(key=lambda game: -int(game.get("visits", 0)))
    return games


def load_posts(root: Path) -> list[dict]:
    """Return every post record, newest first. Unreadable lines are skipped."""
    posts = []
    for path in sorted((root / POSTS_DIR).glob("*.jsonl")):
        try:
            lines = path.read_text(encoding="utf-8").splitlines()
        except OSError:
            continue
        for line in lines:
            try:
                posts.append(json.loads(line))
            except ValueError:
                continue
    posts.sort(key=lambda post: post.get("date", ""), reverse=True)
    return posts


def search_games(
    games: Iterable[dict], query: str = "", genre: str = "", limit: int = 20
) -> list[dict]:
    found = []
    for game in games:
        if genre and not _matches(genre, f"{game.get('genre', '')} {game.get('subgenre', '')}"):
            continue
        text = " ".join(
            str(game.get(key, "")) for key in ("name", "creator", "genre", "subgenre", "note")
        )
        if _matches(query, text):
            found.append(game)
    return found[: max(limit, 0)]


def search_posts(
    posts: Iterable[dict],
    query: str = "",
    category: str = "",
    handle: str = "",
    limit: int = 20,
) -> list[dict]:
    wanted = handle.lstrip("@").lower()
    found = []
    for post in posts:
        if category and post.get("category") != category:
            continue
        if wanted and post.get("handle", "").lower() != wanted:
            continue
        text = f"{post.get('note', '')} {post.get('handle', '')} {post.get('category', '')}"
        if _matches(query, text):
            found.append(post)
    return found[: max(limit, 0)]


def check_records(root: Path) -> list[str]:
    """Report records that are incomplete, duplicated or point somewhere unexpected."""
    problems = []
    seen_games: dict[int, str] = {}
    for path in sorted((root / GAMES_DIR).glob("*/*/game.json")):
        name = path.relative_to(root).as_posix()
        try:
            record = json.loads(path.read_text(encoding="utf-8"))
        except (OSError, ValueError) as error:
            problems.append(f"{name}: unreadable ({error})")
            continue
        missing = [key for key in GAME_FIELDS if key not in record]
        if missing:
            problems.append(f"{name}: missing {', '.join(missing)}")
            continue
        if record["url"] != f"https://www.roblox.com/games/{record['place_id']}":
            problems.append(f"{name}: url does not match place_id")
        if record["universe_id"] in seen_games:
            problems.append(f"{name}: same game as {seen_games[record['universe_id']]}")
        seen_games[record["universe_id"]] = name
        if not (path.parent / "icon.jpg").is_file() and not list(path.parent.glob("thumb-*.jpg")):
            problems.append(f"{name}: no images beside the record")

    for path in sorted((root / POSTS_DIR).glob("*.jsonl")):
        name = path.relative_to(root).as_posix()
        seen: set[str] = set()
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            try:
                post = json.loads(line)
            except ValueError:
                problems.append(f"{name}:{number}: not JSON")
                continue
            missing = [key for key in POST_FIELDS if not post.get(key)]
            if missing:
                problems.append(f"{name}:{number}: missing {', '.join(missing)}")
                continue
            if post["url"] != f"https://x.com/{post['handle']}/status/{post['id']}":
                problems.append(f"{name}:{number}: url does not match handle and id")
            if "preview" in post and not post["preview"].startswith("https://pbs.twimg.com/"):
                problems.append(f"{name}:{number}: preview is not a picture on pbs.twimg.com")
            if post["category"] != path.stem:
                problems.append(f"{name}:{number}: category does not match the file")
            if post["id"] in seen:
                problems.append(f"{name}:{number}: duplicate post {post['id']}")
            seen.add(post["id"])
    return problems
