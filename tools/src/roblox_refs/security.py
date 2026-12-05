"""refs-audit: allow-file

Checks that the checkout contains references and nothing else.

This repository is a media library with a small tool attached, and it has
acquired a reputation for hosting browser-extension and cookie-stealer code.
None of that belongs here. These checks make that claim testable instead of
asserted:

- no code that reads cookies, local storage or webhooks;
- no dynamic evaluation, no shell-out with a string;
- no media file whose content is not actually that media type;
- no file with an extension the library does not use.
"""

from __future__ import annotations

import os
import re
from collections.abc import Iterable
from dataclasses import dataclass
from pathlib import Path

from .catalog import KINDS, Asset

CODE_SUFFIXES = {
    ".py",
    ".js",
    ".mjs",
    ".cjs",
    ".ts",
    ".tsx",
    ".jsx",
    ".sh",
    ".bash",
    ".ps1",
    ".bat",
    ".cmd",
    ".lua",
    ".luau",
    ".html",
    ".svg",
}

# (label, pattern, why it matters)
CODE_PATTERNS: tuple[tuple[str, re.Pattern[str], str], ...] = (
    ("cookie-access", re.compile(r"document\s*\.\s*cookie"), "reads browser cookies"),
    ("storage-access", re.compile(r"\b(localStorage|sessionStorage|indexedDB)\b"), "reads browser storage"),
    ("webhook", re.compile(r"(discord(app)?\.com/api/webhooks|hooks\.slack\.com)"), "posts to a webhook"),
    ("eval", re.compile(r"\b(eval|new\s+Function)\s*\("), "evaluates a string as code"),
    ("shell-out", re.compile(r"\b(os\.system|shell\s*=\s*True|execSync|spawnSync)\b"), "runs a shell command"),
    ("remote-script", re.compile(r"(curl|wget)[^|\n]*\|\s*(ba)?sh"), "pipes a download into a shell"),
    ("base64-blob", re.compile(r"[\"'][A-Za-z0-9+/]{200,}={0,2}[\"']"), "embeds a large encoded payload"),
    ("obfuscated", re.compile(r"\\x[0-9a-f]{2}(?:\\x[0-9a-f]{2}){40,}"), "embeds an escaped payload"),
)

# Extensions the repository is allowed to contain. Everything else is a
# surprise and gets reported.
ALLOWED_SUFFIXES = (
    set(KINDS)
    | CODE_SUFFIXES
    | {
        ".md",
        ".mdc",
        ".txt",
        ".json",
        ".jsonl",
        ".jsonc",
        ".toml",
        ".lock",
        ".yml",
        ".yaml",
        ".cfg",
        ".ini",
        ".gitignore",
        ".gitattributes",
        ".png",  # tool icons live under tools/
    }
)

MAGIC = {
    ".png": (b"\x89PNG\r\n\x1a\n",),
    ".jpg": (b"\xff\xd8\xff",),
    ".jpeg": (b"\xff\xd8\xff",),
    ".gif": (b"GIF87a", b"GIF89a"),
    ".webp": (b"RIFF",),
    ".ogg": (b"OggS",),
    ".wav": (b"RIFF",),
    ".mp3": (b"ID3", b"\xff\xfb", b"\xff\xf3", b"\xff\xf2", b"\xff\xfa"),
    ".mp4": (b"\x00\x00\x00",),
}


@dataclass(frozen=True)
class Finding:
    check: str
    path: str
    detail: str

    def __str__(self) -> str:
        return f"{self.check}: {self.path} ({self.detail})"


def tracked_files(root: Path) -> list[str]:
    """Ask Git what it tracks, so build output and .gitignore noise are ignored.

    Falls back to walking the directory when there is no repository, which is
    what the tests use and what a plain download of the archive looks like.
    """
    import subprocess

    try:
        listing = subprocess.run(
            ["git", "-C", str(root), "ls-files", "-z"],
            capture_output=True,
            check=True,
            timeout=120,
        )
        names = [name for name in listing.stdout.decode("utf-8").split("\0") if name]
        if names:
            return names
    except (OSError, subprocess.CalledProcessError):
        pass
    skip = {".git", ".venv", "__pycache__", "node_modules"}
    names = []
    for directory, folders, files in os.walk(root):
        folders[:] = [folder for folder in folders if folder not in skip]
        for name in files:
            names.append(str(Path(directory, name).relative_to(root)).replace("\\", "/"))
    return sorted(names)


def code_files(root: Path, files: Iterable[str]) -> list[Path]:
    return [
        root / name
        for name in files
        if Path(name).suffix.lower() in CODE_SUFFIXES and (root / name).is_file()
    ]


def scan_code(root: Path, files: Iterable[str] | None = None) -> list[Finding]:
    """Look for credential, exfiltration and dynamic-execution patterns."""
    files = list(files if files is not None else tracked_files(root))
    findings = []
    for path in code_files(root, files):
        try:
            text = path.read_text(encoding="utf-8", errors="ignore")
        except OSError:
            continue
        # A file whose job is to detect these patterns declares that once.
        if "refs-audit: allow-file" in text[:2000]:
            continue
        for label, pattern, why in CODE_PATTERNS:
            match = pattern.search(text)
            if not match:
                continue
            line_start = text.rfind("\n", 0, match.start()) + 1
            line_end = text.find("\n", match.end())
            line = text[line_start : line_end if line_end != -1 else len(text)]
            # A file that detects a pattern has to contain it. Say so on the line.
            if re.search(r"refs-audit:\s*allow", line):
                continue
            number = text[: match.start()].count("\n") + 1
            findings.append(Finding(label, str(path.relative_to(root)), f"line {number}: {why}"))
    return findings


def unexpected_suffixes(root: Path, files: Iterable[str] | None = None) -> list[Finding]:
    files = list(files if files is not None else tracked_files(root))
    findings = []
    for name in files:
        path = Path(name)
        if path.name.startswith(".") or name == "LICENSE":
            continue
        suffix = path.suffix.lower()
        if suffix in ALLOWED_SUFFIXES:
            continue
        findings.append(Finding("unexpected-file", name, f"extension {suffix or '(none)'}"))
    return findings


def wrong_media_type(root: Path, assets: Iterable[Asset]) -> list[Finding]:
    """A file that claims to be an image but is not one is the classic payload drop."""
    findings = []
    for asset in assets:
        path = root / asset.path
        expected = MAGIC.get(path.suffix.lower())
        if not expected:
            continue
        try:
            with path.open("rb") as handle:
                header = handle.read(16)
        except OSError:
            continue
        if not any(header.startswith(prefix) for prefix in expected):
            findings.append(
                Finding("wrong-media-type", asset.path, f"header {header[:8]!r}")
            )
    return findings


def audit(
    root: Path,
    assets: Iterable[Asset],
    *,
    media: bool = False,
    files: Iterable[str] | None = None,
) -> list[Finding]:
    """Run every check. Media header checks are opt-in because they read every file."""
    findings = [*scan_code(root, files), *unexpected_suffixes(root, files)]
    if media:
        findings.extend(wrong_media_type(root, assets))
    return findings
