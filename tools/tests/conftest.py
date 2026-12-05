from pathlib import Path

import pytest

FILES = {
    "ui-styles/103-settings-menu/roblox-button-fx-1.png": b"a",
    "ui-styles/13-pet-collector-grid/pet-inventory-1.png": b"bb",
    "visual-refs/studs-ui/simulator-games/merge-an-animal-2.png": b"ccc",
    "game-refs/horror/after-3-am-1.jpg": b"dddd",
    "game-refs/game-icons/batch-01/roblox-10000284712.webp": b"eeeee",
    "sfx/cc0-audio/ui-click/basic-click-wooden-e50d3e8f.mp3": b"ffffff",
    "sfx/cc0-audio/explosion/big-boom-0a1b2c3d.mp3": b"ggggggg",
    "map-refs/01-hit-spark/combat-fx-1.png": b"shared",
    "motion-references/10-impact-hit-stop/combat-fx-1.png": b"shared",
    "thumbnails/11-tab-switch/ui-book-styles-1.gif": b"hhhhhhhh",
    # Not library media, so never indexed.
    "map-refs/01-hit-spark/notes.txt": b"x",
    "tools/assets/icon.png": b"x",
    "README.md": b"x",
}


@pytest.fixture
def library(tmp_path: Path) -> Path:
    for relative, data in FILES.items():
        path = tmp_path / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
    return tmp_path
