"""The version a user sees and the version the package declares are the same number.

Parsed as text so the check runs on Python 3.10, which has no tomllib.
"""

import re
from pathlib import Path

from roblox_refs import __version__

ROOT = Path(__file__).resolve().parents[1]


def test_package_version_matches_pyproject():
    text = (ROOT / "pyproject.toml").read_text(encoding="utf-8")
    declared = re.search(r'(?m)^version = "([^"]+)"', text)
    assert declared is not None
    assert declared.group(1) == __version__
    assert re.fullmatch(r"\d+\.\d+\.\d+", __version__)
