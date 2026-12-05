"""The downloader, tested without the network."""

import io

import pytest

from roblox_refs import media
from roblox_refs.cli import main

MP4 = b"\x00\x00\x00\x18ftypmp42" + b"0" * 64
JPG = b"\xff\xd8\xff\xe0" + b"0" * 64

METADATA = {
    "__typename": "Tweet",
    "mediaDetails": [
        {
            "type": "video",
            "media_url_https": "https://pbs.twimg.com/thumb/a.jpg",
            "video_info": {
                "variants": [
                    {"content_type": "application/x-mpegURL", "url": "https://video.twimg.com/a.m3u8"},
                    {"content_type": "video/mp4", "bitrate": 832_000, "url": "https://video.twimg.com/360.mp4"},
                    {"content_type": "video/mp4", "bitrate": 2_176_000, "url": "https://video.twimg.com/720.mp4"},
                    {"content_type": "video/mp4", "bitrate": 10_368_000, "url": "https://video.twimg.com/1080.mp4"},
                ]
            },
        },
        {"type": "photo", "media_url_https": "https://pbs.twimg.com/media/b.jpg"},
    ],
}


class Response(io.BytesIO):
    def __init__(self, data, url):
        super().__init__(data)
        self.url = url

    def geturl(self):
        return self.url


def serve(monkeypatch, data_for, lands=None):
    def fake(request, timeout=0):
        url = request.full_url
        return Response(data_for(url), lands or url)

    monkeypatch.setattr(media.urllib.request, "urlopen", fake)


def test_picks_the_video_within_the_quality_cap():
    names = {item.name: item.url for item in media.media_items("7", METADATA, "720")}
    assert names["7-1.mp4"].endswith("720.mp4")
    assert names["7-1-poster.jpg"].endswith("a.jpg?name=medium")
    assert names["7-2.jpg"].endswith("b.jpg?name=large")
    low = media.media_items("7", METADATA, "360")[0]
    assert low.url.endswith("360.mp4")


def test_download_saves_once(tmp_path, monkeypatch):
    serve(monkeypatch, lambda url: MP4)
    item = media.Item("video", "https://video.twimg.com/a.mp4", "1-1.mp4")
    assert media.download(item, tmp_path) == len(MP4)
    assert media.download(item, tmp_path) == 0
    assert (tmp_path / "1-1.mp4").read_bytes() == MP4


@pytest.mark.parametrize(
    "url",
    ["http://video.twimg.com/a.mp4", "https://example.com/a.mp4", "file:///etc/passwd"],
)
def test_download_refuses_other_hosts(tmp_path, url):
    with pytest.raises(media.FetchError, match="refusing"):
        media.download(media.Item("video", url, "1-1.mp4"), tmp_path)


def test_download_refuses_a_redirect_elsewhere(tmp_path, monkeypatch):
    serve(monkeypatch, lambda url: MP4, lands="https://example.com/a.mp4")
    with pytest.raises(media.FetchError, match="redirected"):
        media.download(media.Item("video", "https://video.twimg.com/a.mp4", "1-1.mp4"), tmp_path)


def test_download_rejects_a_disguised_file_and_leaves_nothing(tmp_path, monkeypatch):
    serve(monkeypatch, lambda url: b"<html>not a video</html>")
    with pytest.raises(media.FetchError, match="claims"):
        media.download(media.Item("video", "https://video.twimg.com/a.mp4", "1-1.mp4"), tmp_path)
    assert list(tmp_path.iterdir()) == []


def test_category_cannot_leave_the_media_folder(tmp_path):
    with pytest.raises(media.FetchError):
        media.category_folder(tmp_path, "../..")


def test_fetch_command_downloads_and_lists_files(tmp_path, monkeypatch, capsys):
    import json

    (tmp_path / "ui-styles").mkdir()
    (tmp_path / "x-refs").mkdir()
    post = {"id": "7", "url": "https://x.com/m/status/7", "handle": "m", "date": "2026-01-01",
            "media": "video", "category": "vfx", "note": "Slash"}
    (tmp_path / "x-refs/vfx.jsonl").write_text(json.dumps(post) + "\n", encoding="utf-8")

    def data_for(url):
        if "tweet-result" in url:
            return json.dumps(METADATA).encode()
        return MP4 if ".mp4" in url else JPG

    serve(monkeypatch, data_for)
    assert main(["--root", str(tmp_path), "fetch"]) == 0
    assert "3 new files" in capsys.readouterr().out
    assert media.local_media(tmp_path, post) == [
        "x-refs/media/vfx/7-1-poster.jpg",
        "x-refs/media/vfx/7-1.mp4",
        "x-refs/media/vfx/7-2.jpg",
    ]


def test_fetch_dry_run_uses_no_network(tmp_path, monkeypatch, capsys):
    (tmp_path / "ui-styles").mkdir()

    def refuse(*args, **kwargs):
        raise AssertionError("network used")

    monkeypatch.setattr(media.urllib.request, "urlopen", refuse)
    assert main(["--root", str(tmp_path), "fetch", "--dry-run"]) == 1
    assert "0 posts" in capsys.readouterr().out
