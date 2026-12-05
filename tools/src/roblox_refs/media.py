"""Download the videos and images behind the posts in x-refs, for local use.

The repository stores links. This module fetches the media those links point to
into ``x-refs/media/``, which Git ignores, so you and your assistant can look at
it without republishing anyone's work.

It is the only part of the tools that uses the network. It reads the same public
data X serves for embedded posts, needs no account, sends no cookie, and refuses
any host that is not listed below.
"""

from __future__ import annotations

import json
import re
import time
import urllib.error
import urllib.request
from collections.abc import Callable, Iterable
from dataclasses import dataclass
from pathlib import Path
from urllib.parse import urlsplit

from .records import POSTS_DIR

MEDIA_DIR = f"{POSTS_DIR}/media"
METADATA_HOST = "cdn.syndication.twimg.com"
MEDIA_HOSTS = frozenset({"video.twimg.com", "pbs.twimg.com"})
# Highest video bitrate accepted for each quality, in bits per second.
QUALITIES = {"720": 2_500_000, "360": 900_000}
MAX_BYTES = 400 * 1024 * 1024
USER_AGENT = "roblox-refs"


class FetchError(Exception):
    """A post or file that could not be fetched. The message is safe to print."""


@dataclass(frozen=True)
class Item:
    kind: str  # "video" or "image"
    url: str
    name: str  # file name inside the category folder


def _open(url: str, hosts: Iterable[str], timeout: int = 60):
    parts = urlsplit(url)
    if parts.scheme != "https" or parts.hostname not in set(hosts):
        raise FetchError(f"refusing to fetch from {parts.scheme}://{parts.hostname}")
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    response = urllib.request.urlopen(request, timeout=timeout)
    landed = urlsplit(response.geturl())
    if landed.scheme != "https" or landed.hostname not in set(hosts):
        response.close()
        raise FetchError(f"redirected away to {landed.hostname}")
    return response


def post_metadata(post_id: str) -> dict:
    if not post_id.isdigit():
        raise FetchError(f"not a post id: {post_id!r}")
    url = f"https://{METADATA_HOST}/tweet-result?id={post_id}&token=a&lang=en"
    for attempt in range(4):
        try:
            with _open(url, {METADATA_HOST}) as response:
                data = json.loads(response.read() or b"{}")
            break
        except urllib.error.HTTPError as error:
            if error.code == 404 or attempt == 3:
                raise FetchError(f"post is not available (HTTP {error.code})") from error
            time.sleep(4 * (attempt + 1))
        except (OSError, ValueError) as error:
            if attempt == 3:
                raise FetchError(f"could not read the post: {error}") from error
            time.sleep(2)
    if data.get("__typename") != "Tweet":
        raise FetchError("post is deleted or hidden")
    return data


def media_items(post_id: str, metadata: dict, quality: str = "720") -> list[Item]:
    """List the files to download for one post: each image, each video and its poster."""
    cap = QUALITIES[quality]
    items: list[Item] = []
    for number, media in enumerate(metadata.get("mediaDetails") or [], 1):
        still = media.get("media_url_https", "")
        stem = f"{post_id}-{number}"
        if media.get("type") == "photo":
            extension = "png" if still.lower().endswith(".png") else "jpg"
            items.append(Item("image", f"{still}?name=large", f"{stem}.{extension}"))
            continue
        variants = sorted(
            (
                variant
                for variant in (media.get("video_info") or {}).get("variants", [])
                if variant.get("content_type") == "video/mp4"
            ),
            key=lambda variant: variant.get("bitrate", 0),
        )
        if not variants:
            continue
        within = [variant for variant in variants if variant.get("bitrate", 0) <= cap]
        chosen = within[-1] if within else variants[0]
        items.append(Item("video", chosen["url"], f"{stem}.mp4"))
        if still:
            items.append(Item("image", f"{still}?name=medium", f"{stem}-poster.jpg"))
    return items


def _looks_right(name: str, header: bytes) -> bool:
    if name.endswith(".mp4"):
        return header[4:8] == b"ftyp"
    if name.endswith(".png"):
        return header.startswith(b"\x89PNG\r\n\x1a\n")
    return header.startswith(b"\xff\xd8\xff")


def download(item: Item, folder: Path) -> int:
    """Save one file and return its size. An existing file is left alone."""
    target = folder / item.name
    if target.is_file():
        return 0
    folder.mkdir(parents=True, exist_ok=True)
    partial = folder / f"{item.name}.part"
    size = 0
    try:
        with _open(item.url, MEDIA_HOSTS, timeout=120) as response, partial.open("wb") as out:
            while chunk := response.read(1 << 20):
                if not size and not _looks_right(item.name, chunk[:16]):
                    raise FetchError(f"{item.name} is not the kind of file it claims to be")
                size += len(chunk)
                if size > MAX_BYTES:
                    raise FetchError(f"{item.name} is larger than {MAX_BYTES >> 20} MB")
                out.write(chunk)
        if not size:
            raise FetchError(f"{item.name} came back empty")
        partial.replace(target)
    except OSError as error:
        raise FetchError(f"{item.name}: {error}") from error
    finally:
        partial.unlink(missing_ok=True)
    return size


def category_folder(root: Path, category: str) -> Path:
    if not re.fullmatch(r"[a-z]+", category):
        raise FetchError(f"not a category: {category!r}")
    return root / MEDIA_DIR / category


def local_media(root: Path, post: dict) -> list[str]:
    """Library paths of the files already downloaded for a post."""
    post_id = str(post.get("id", ""))
    try:
        folder = category_folder(root, str(post.get("category", "")))
    except FetchError:
        return []
    if not post_id.isdigit() or not folder.is_dir():
        return []
    return sorted(
        item.relative_to(root).as_posix()
        for item in folder.glob(f"{post_id}-*")
        if item.suffix != ".part"
    )


def fetch_posts(
    root: Path,
    posts: Iterable[dict],
    quality: str = "720",
    report: Callable[[str], None] = print,
) -> tuple[int, int, list[str]]:
    """Download the media for each post. Returns files saved, bytes saved and failures."""
    saved = total = 0
    failures: list[str] = []
    posts = list(posts)
    for number, post in enumerate(posts, 1):
        try:
            folder = category_folder(root, post["category"])
            for item in media_items(post["id"], post_metadata(post["id"]), quality):
                size = download(item, folder)
                if size:
                    saved += 1
                    total += size
        except FetchError as error:
            failures.append(f"{post.get('url', post.get('id'))}: {error}")
        if number % 25 == 0 or number == len(posts):
            report(f"{number}/{len(posts)} posts, {saved} new files, {total / 1e6:.0f} MB")
    return saved, total, failures
