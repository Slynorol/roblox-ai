"""Keep the README and the skill in step with the files in this repository.

These read Git's file list instead of the disk, so they also pass in a sparse
checkout that hasn't downloaded the media.
"""

import re
import subprocess
from collections import Counter
from pathlib import Path, PurePosixPath

import pytest

from roblox_refs.catalog import COLLECTIONS, KINDS

REPO = Path(__file__).resolve().parents[2]


@pytest.fixture(scope="module")
def tracked() -> list[str]:
    if not (REPO / ".git").exists():
        pytest.skip("not a git checkout")
    listing = subprocess.run(
        ["git", "-C", str(REPO), "ls-files", "-z"], capture_output=True, check=True
    )
    return listing.stdout.decode("utf-8").split("\0")


def test_readme_file_counts_are_current(tracked):
    actual = Counter(
        path.split("/")[0]
        for path in tracked
        if "/" in path and PurePosixPath(path).suffix.lower() in KINDS
    )
    readme = (REPO / "README.md").read_text(encoding="utf-8")
    rows = re.findall(r"^\| \[`([\w-]+)/`\]\([^)]*\) \|[^|]*\| ([\d,]+) \|$", readme, re.MULTILINE)
    listed = {name: int(count.replace(",", "")) for name, count in rows}

    assert listed == {name: actual[name] for name in COLLECTIONS}


def test_every_media_folder_is_a_known_collection(tracked):
    folders = {
        path.split("/")[0]
        for path in tracked
        if "/" in path and PurePosixPath(path).suffix.lower() in KINDS
    }
    assert folders - {"tools"} == set(COLLECTIONS)


def test_folders_named_in_the_skill_exist(tracked):
    skill = (REPO / "skill" / "SKILL.md").read_text(encoding="utf-8")
    named = [
        path
        for path in re.findall(r"`([^`\s]+/)`", skill)
        if path.split("/")[0] in COLLECTIONS
    ]
    assert named
    for path in named:
        # A * stands for part of one folder name.
        pattern = re.compile(re.escape(path).replace(r"\*", "[^/]*"))
        assert any(pattern.match(file) for file in tracked), f"no files under {path}"
