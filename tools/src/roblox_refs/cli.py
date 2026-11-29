"""Command line interface for the reference library."""

from __future__ import annotations

import argparse
import json
from collections import Counter
from dataclasses import asdict

from .catalog import COLLECTIONS, KINDS, find_root, scan
from .search import SearchIndex


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(prog="roblox-refs", description=__doc__)
    parser.add_argument("--root", help="path to your roblox-ai clone")
    commands = parser.add_subparsers(dest="command", required=True)

    commands.add_parser("collections", help="list the collections and how many files each has")

    search = commands.add_parser("search", help="search by file and folder name")
    search.add_argument("query", nargs="*", help="words to look for, e.g. pet shop")
    search.add_argument("--collection", default="", choices=["", *COLLECTIONS], metavar="NAME")
    search.add_argument("--category", default="", help="only folders containing this text")
    search.add_argument("--kind", default="", choices=["", *sorted(set(KINDS.values()))])
    search.add_argument("--limit", type=int, default=20)
    search.add_argument("--json", action="store_true", help="print results as JSON")
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    try:
        root = find_root(args.root)
    except FileNotFoundError as error:
        parser.error(str(error))
    assets = scan(root)

    if args.command == "collections":
        counts = Counter(asset.collection for asset in assets)
        for name, description in COLLECTIONS.items():
            print(f"{name:<18} {counts[name]:>6}  {description}")
        return 0

    results = SearchIndex(assets).search(
        " ".join(args.query),
        collection=args.collection,
        category=args.category,
        kind=args.kind,
        limit=args.limit,
    )
    if args.json:
        print(json.dumps([asdict(result.asset) for result in results], indent=2))
    else:
        for result in results:
            print(result.asset.path)
    return 0 if results else 1


if __name__ == "__main__":
    raise SystemExit(main())
