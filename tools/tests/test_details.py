import pytest
from PIL import Image

from roblox_refs.details import describe


@pytest.fixture
def media(tmp_path):
    (tmp_path / "ui-styles/real").mkdir(parents=True)
    Image.new("RGB", (1600, 800), "navy").save(tmp_path / "ui-styles/real/menu.png")
    frames = [Image.new("RGBA", (40, 30), (i * 40, 0, 0, 200)) for i in range(4)]
    frames[0].save(
        tmp_path / "ui-styles/real/spin.gif",
        save_all=True,
        append_images=frames[1:],
        duration=60,
    )
    (tmp_path / "sfx/click").mkdir(parents=True)
    (tmp_path / "sfx/click/click.mp3").write_bytes(b"ID3" + b"\x00" * 200)
    return tmp_path


def test_describes_an_image(media):
    info = describe(media, "ui-styles/real/menu.png")
    assert info["collection"] == "ui-styles"
    assert info["category"] == "real"
    assert info["name"] == "menu"
    assert info["kind"] == "image"
    assert (info["width"], info["height"]) == (1600, 800)
    assert info["aspect"] == 2.0
    assert info["frames"] == 1
    assert len(info["sha256"]) == 64
    assert info["bytes"] > 0
    assert info["size"].endswith(("B", "KB", "MB"))


def test_describes_a_gif(media):
    info = describe(media, "ui-styles/real/spin.gif")
    assert info["kind"] == "animation"
    assert info["frames"] == 4


def test_audio_has_no_dimensions(media):
    info = describe(media, "sfx/click/click.mp3")
    assert info["kind"] == "audio"
    assert "width" not in info


def test_rejects_a_path_outside_the_library(media):
    with pytest.raises(ValueError):
        describe(media, "../../etc/passwd")


def test_rejects_a_missing_file(media):
    with pytest.raises(FileNotFoundError):
        describe(media, "ui-styles/real/nope.png")


def test_reports_an_unreadable_image(media):
    (media / "ui-styles/real/broken.png").write_bytes(b"not an image")
    assert "unreadable" in describe(media, "ui-styles/real/broken.png")


def test_digest_changes_with_content(media):
    first = describe(media, "sfx/click/click.mp3")["sha256"]
    (media / "sfx/click/click.mp3").write_bytes(b"ID3" + b"\x01" * 200)
    assert describe(media, "sfx/click/click.mp3")["sha256"] != first
