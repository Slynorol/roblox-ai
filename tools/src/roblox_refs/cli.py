"""Command line interface for the reference library."""

from __future__ import annotations

import argparse
from collections import Counter

from .catalog import COLLECTIONS, find_root, scan


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(prog="roblox-refs", description=__doc__)
    parser.add_argument("--root", help="path to your roblox-ai clone")
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("collections", help="list the collections and how many files each has")
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    try:
        root = find_root(args.root)
    except FileNotFoundError as error:
        parser.error(str(error))

    counts = Counter(asset.collection for asset in scan(root))
    for name, description in COLLECTIONS.items():
        print(f"{name:<18} {counts[name]:>6}  {description}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
