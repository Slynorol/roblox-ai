"""Find media folders that have no README.

The collection READMEs say what a top-level folder is for. A subject folder
without its own README is where attribution and "what to learn" go missing,
which is the failure the curation standard exists to stop.
"""

from __future__ import annotations

import os
from pathlib import Path

from .catalog import COLLECTIONS, KINDS


def folders_missing_readmes(root: Path, collection: str = "") -> list[str]:
    """Return subject folders that hold media and have no README.md.

    The collection root itself is not included; that is `verify`'s job.
    """
    names = [collection] if collection else list(COLLECTIONS)
    missing = []
    for name in names:
        base = root / name
        if not base.is_dir():
            continue
        for directory, subdirs, files in os.walk(base):
            subdirs[:] = [item for item in subdirs if not item.startswith(".")]
            folder = Path(directory)
            if folder == base:
                continue
            has_media = any(Path(file).suffix.lower() in KINDS for file in files)
            if has_media and not (folder / "README.md").is_file():
                missing.append(folder.relative_to(root).as_posix())
    return sorted(missing)
