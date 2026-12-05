"""Keep the agent integrations honest.

Two things go wrong with a file like these: it points at a folder that was
renamed, or it quietly acquires something that reads credentials. Both are cheap
to check.
"""

import re
from pathlib import Path

import pytest

REPO = Path(__file__).resolve().parents[2]
AGENTS = REPO / "agents"

# Every per-agent file, plus the shared prompt. Folder READMEs are excluded
# because they explain the integration rather than instruct an agent.
DOCS = sorted(
    path
    for path in AGENTS.rglob("*")
    if path.suffix in {".md", ".mdc"} and path.name not in {"README.md"}
)


def test_the_index_lists_every_agent_folder():
    readme = (AGENTS / "README.md").read_text(encoding="utf-8")
    for folder in (path.name for path in AGENTS.iterdir() if path.is_dir()):
        assert f"./{folder}/" in readme, f"{folder} is not in the agents index"


def test_every_doc_names_folders_that_exist():
    """A doc that names a renamed folder sends the agent nowhere.

    The allowed set is built from the catalog plus the non-media folders that
    documentation lives in, so the check works in a sparse checkout that has not
    downloaded the media.
    """
    from roblox_refs.catalog import COLLECTIONS

    allowed = set(COLLECTIONS) | {"agents", "docs", "references", "skill", "tools", "x-refs"}
    mentioned = re.compile(r"`([a-z][a-z0-9-]+)/")
    for doc in DOCS:
        text = doc.read_text(encoding="utf-8")
        names = set(mentioned.findall(text))
        assert names <= allowed, f"{doc.name} mentions missing folders: {sorted(names - allowed)}"
        if "Where to look" in text:
            assert len(names) >= 3, f"{doc.name} names too few folders to be useful"


@pytest.mark.parametrize("doc", DOCS, ids=lambda path: path.name)
def test_no_doc_contains_a_credential_grab(doc):
    text = doc.read_text(encoding="utf-8").lower()
    for pattern in ("document.cookie", "localstorage", "webhook", "bearer ", "api_key="):  # refs-audit: allow
        assert pattern not in text, f"{doc.name} contains {pattern}"


def test_the_shared_core_prompt_still_has_its_sections():
    core = (AGENTS / "core-prompt.md").read_text(encoding="utf-8")
    for heading in ("## When to use it", "## How to search", "## Where to look", "## Rules"):
        assert heading in core


def test_each_agent_file_tells_the_agent_to_look_first():
    for doc in DOCS:
        if doc.name == "core-prompt.md":
            continue
        text = doc.read_text(encoding="utf-8").lower()
        assert "reference" in text, f"{doc.name} does not mention references at all"
