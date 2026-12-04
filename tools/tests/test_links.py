"""Every relative link in the docs should point at something.

The library has a lot of prose and it is easy to rename a folder and leave ten
links behind. This walks the tracked Markdown, resolves each relative link
against the file system, and checks that an anchor exists in the target.
"""

import re
from pathlib import Path
from urllib.parse import unquote

import pytest

REPO = Path(__file__).resolve().parents[2]
LINK = re.compile(r"\[[^\]]*\]\(([^)\s]+)(?:\s+\"[^\"]*\")?\)")
SKIP_SCHEMES = ("http://", "https://", "mailto:", "tel:", "#")


def markdown_files() -> list[Path]:
    return sorted(
        path
        for path in REPO.rglob("*.md")
        if ".git" not in path.parts and ".venv" not in path.parts
    )


def slug(heading: str) -> str:
    """GitHub's heading anchor: lowercase, punctuation dropped, spaces to dashes."""
    text = re.sub(r"[^\w\s-]", "", heading.strip().lower())
    return re.sub(r"\s+", "-", text)


def anchors(path: Path) -> set[str]:
    found = set()
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("#"):
            found.add(slug(line.lstrip("#")))
    return found


def in_checkout(path: Path) -> bool:
    """Whether the top-level folder a path lives in was downloaded at all."""
    try:
        relative = path.resolve().relative_to(REPO)
    except ValueError:
        return True  # outside the repo: let the normal existence check decide
    if not relative.parts:
        return True
    return (REPO / relative.parts[0]).exists()


def broken_links() -> list[str]:
    """Report links whose target is missing from the checkout.

    A link into a folder that was not downloaded (a sparse checkout) is skipped
    rather than reported, because the target may exist upstream.
    """
    problems = []
    for doc in markdown_files():
        text = doc.read_text(encoding="utf-8")
        for raw in LINK.findall(text):
            if raw.startswith(SKIP_SCHEMES):
                continue
            target, _, anchor = raw.partition("#")
            target = unquote(target)
            resolved = (doc.parent / target).resolve() if target else doc
            if not resolved.exists():
                downloaded = in_checkout(doc.parent / target) if target else True
                if downloaded:
                    problems.append(f"{doc.relative_to(REPO)}: {raw} does not exist")
                continue
            if anchor and resolved.suffix == ".md":
                if slug(anchor) not in anchors(resolved):
                    problems.append(f"{doc.relative_to(REPO)}: {raw} has no anchor")
    return problems


def test_all_relative_links_resolve():
    problems = broken_links()
    assert problems == [], "\n".join(problems)


def test_every_collection_folder_has_a_readme():
    from roblox_refs.catalog import COLLECTIONS

    missing = [
        name for name in COLLECTIONS if (REPO / name).is_dir() and not (REPO / name / "README.md").is_file()
    ]
    assert missing == []


@pytest.mark.parametrize("doc", [path for path in markdown_files() if path.name == "README.md"])
def test_readmes_do_not_end_with_a_dangling_section(doc):
    text = doc.read_text(encoding="utf-8").rstrip()
    assert text.endswith((".", "```", "|", ")", ">", "!")), f"{doc} ends mid-sentence"
