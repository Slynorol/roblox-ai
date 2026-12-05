"""Command line interface for the reference library."""

from __future__ import annotations

import argparse
import json
import sys
from collections import Counter
from dataclasses import asdict
from pathlib import Path

from PIL import UnidentifiedImageError

from .catalog import COLLECTIONS, KINDS, describe_collections, find_root, resolve_asset, scan
from .coverage import folders_missing_readmes
from .details import describe
from .importer import import_image, readme_stub, validate_placement
from .duplicates import find_duplicates
from .media import MEDIA_DIR, QUALITIES, fetch_posts, local_media
from .names import check_names
from .pack import build_pack
from .palette import extract_library
from .records import check_records, load_games, load_posts, search_games, search_posts
from .render import render_preview
from .sample import sample
from .search import SearchIndex
from .sheet import contact_sheet
from .security import audit
from .stats import human_size, summarise
from .verify import verify
from . import __version__


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(prog="roblox-refs", description=__doc__)
    parser.add_argument("--root", help="path to your roblox-ai clone")
    parser.add_argument("--version", action="version", version=f"%(prog)s {__version__}")
    commands = parser.add_subparsers(dest="command", required=True)

    collections = commands.add_parser(
        "collections", help="list the collections and how many files each has"
    )
    collections.add_argument("--json", action="store_true", help="print the list as JSON")
    commands.add_parser("stats", help="show how much of the library is downloaded")

    duplicates = commands.add_parser(
        "duplicates", help="list files whose content is stored more than once"
    )
    duplicates.add_argument(
        "--min-bytes", type=int, default=1, help="ignore duplicates smaller than this"
    )
    duplicates.add_argument("--json", action="store_true", help="print groups as JSON")

    check = commands.add_parser(
        "verify", help="check that the checkout is structurally sound"
    )
    check.add_argument(
        "--images", action="store_true", help="also decode every image (slow)"
    )
    check.add_argument("--json", action="store_true", help="print issues as JSON")

    audit_parser = commands.add_parser(
        "audit", help="look for code that reads cookies, posts to webhooks or drops a payload"
    )
    audit_parser.add_argument(
        "--media", action="store_true", help="also check that every media file is what it claims"
    )
    audit_parser.add_argument("--json", action="store_true", help="print findings as JSON")

    show = commands.add_parser("show", help="describe one reference file")
    show.add_argument("path", help="a library path, as printed by search")
    show.add_argument("--json", action="store_true", help="print the description as JSON")

    preview = commands.add_parser(
        "preview", help="write a downscaled copy of an image so it can be attached cheaply"
    )
    preview.add_argument("path", help="a library path, as printed by search")
    preview.add_argument("--out", help="where to write it (default: alongside the original)")
    preview.add_argument("--size", type=int, default=1024, help="longest side in pixels")

    search = commands.add_parser("search", help="search by file and folder name")
    search.add_argument("query", nargs="*", help="words to look for, e.g. pet shop")
    search.add_argument("--collection", default="", choices=["", *COLLECTIONS], metavar="NAME")
    search.add_argument("--category", default="", help="only folders containing this text")
    search.add_argument("--kind", default="", choices=["", *sorted(set(KINDS.values()))])
    search.add_argument("--limit", type=int, default=20)
    search.add_argument("--offset", type=int, default=0, help="skip this many ranked results")
    search.add_argument("--json", action="store_true", help="print results as JSON")
    search.add_argument("--explain", action="store_true", help="say which words matched, and where")

    pick = commands.add_parser("random", help="pick references at random, to break out of a rut")
    pick.add_argument("--count", type=int, default=5, help="how many to pick")
    pick.add_argument("--collection", default="", choices=["", *COLLECTIONS], metavar="NAME")
    pick.add_argument("--category", default="", help="only folders containing this text")
    pick.add_argument("--kind", default="", choices=["", *sorted(set(KINDS.values()))])
    pick.add_argument("--seed", type=int, help="repeat a draw you liked")
    pick.add_argument("--json", action="store_true", help="print results as JSON")

    sheet = commands.add_parser("sheet", help="write a contact sheet of library images")
    sheet.add_argument("paths", nargs="+", help="library paths, as printed by search")
    sheet.add_argument("--out", required=True, help="where to write the JPEG")
    sheet.add_argument("--columns", type=int, default=3)
    sheet.add_argument("--thumb", type=int, default=256)

    pack = commands.add_parser("pack", help="write a short context pack for a model that cannot browse")
    pack.add_argument("query", nargs="+", help="what the model is about to build")
    pack.add_argument("--limit", type=int, default=4)

    bring = commands.add_parser("import", help="re-encode one image into a collection folder")
    bring.add_argument("source", help="the image to import")
    bring.add_argument("--collection", required=True, choices=list(COLLECTIONS))
    bring.add_argument("--folder", required=True, help="subject folder, lowercase and hyphenated")
    bring.add_argument("--name", required=True, help="file name, without an extension")
    bring.add_argument("--title", default="", help="heading for the folder README, if one is created")
    bring.add_argument("--source-note", default="Inspiration only.", help="attribution line for the README")

    commands.add_parser("doctor", help="run verify and audit, and say whether the checkout is safe to trust")

    games = commands.add_parser("games", help="search the real Roblox games in game-refs")
    games.add_argument("query", nargs="*", help="words in the name, creator, genre or art note")
    games.add_argument("--genre", default="", help="only this genre, e.g. survival")
    games.add_argument("--limit", type=int, default=20)
    games.add_argument("--json", action="store_true", help="print records as JSON")

    posts = commands.add_parser("posts", help="search the creator posts linked in x-refs")
    posts.add_argument("query", nargs="*", help="words in the note or handle")
    posts.add_argument("--category", default="", help="only this category, e.g. vfx")
    posts.add_argument("--handle", default="", help="only this creator")
    posts.add_argument("--limit", type=int, default=20)
    posts.add_argument("--json", action="store_true", help="print records as JSON")

    commands.add_parser("records", help="check every game and post record")

    fetch = commands.add_parser(
        "fetch", help="download the videos and images behind x-refs posts (uses the network)"
    )
    fetch.add_argument("--category", default="", help="only this category, e.g. vfx")
    fetch.add_argument("--handle", default="", help="only this creator")
    fetch.add_argument("--quality", default="720", choices=list(QUALITIES), help="video height")
    fetch.add_argument("--limit", type=int, default=0, help="stop after this many posts")
    fetch.add_argument("--dry-run", action="store_true", help="say what would be fetched")

    gaps = commands.add_parser("coverage", help="list subject folders that have media and no README")
    gaps.add_argument("--collection", default="", choices=["", *COLLECTIONS], metavar="NAME")
    gaps.add_argument("--fail", action="store_true", help="exit 1 when any folder is missing a README")
    gaps.add_argument("--json", action="store_true", help="print the folders as JSON")

    names = commands.add_parser("names", help="list filenames that break the curation standard")
    names.add_argument("--prefix", default="", help="only check paths starting with this")
    names.add_argument("--fail", action="store_true", help="exit 1 when anything is reported")
    names.add_argument("--json", action="store_true", help="print issues as JSON")

    colours = commands.add_parser("palette", help="extract the dominant colours from one image")
    colours.add_argument("path", help="a library path, as printed by search")
    colours.add_argument("--colours", type=int, default=5, help="how many colours to keep")
    colours.add_argument("--json", action="store_true", help="print the palette as JSON")
    return parser


def main(argv: list[str] | None = None) -> int:
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(errors="replace")
    parser = build_parser()
    args = parser.parse_args(argv)
    try:
        root = find_root(args.root)
    except FileNotFoundError as error:
        parser.error(str(error))
    if args.command == "games":
        found = search_games(load_games(root), " ".join(args.query), args.genre, args.limit)
        if args.json:
            print(json.dumps(found, indent=2))
        else:
            for game in found:
                print(f"{game['name']}  [{game['genre']}]  {game['url']}\n  {game['folder']}  {game['note']}")
        return 0 if found else 1

    if args.command == "posts":
        found = search_posts(
            load_posts(root), " ".join(args.query), args.category, args.handle, args.limit
        )
        if args.json:
            print(json.dumps(found, indent=2))
        else:
            for post in found:
                print(f"{post['category']:<12} @{post['handle']}  {post['note']}\n  {post['url']}")
                for path in local_media(root, post):
                    print(f"    {path}")
        return 0 if found else 1

    if args.command == "fetch":
        everything = load_posts(root)
        chosen = search_posts(
            everything,
            category=args.category,
            handle=args.handle,
            limit=args.limit or len(everything),
        )
        if args.dry_run or not chosen:
            print(f"{len(chosen)} posts would be fetched into {MEDIA_DIR}/ at {args.quality}p")
            return 0 if chosen else 1
        saved, total, failures = fetch_posts(root, chosen, quality=args.quality)
        for failure in failures:
            print(f"failed: {failure}")
        print(
            f"{saved} new files, {total / 1e6:.0f} MB, {len(failures)} failures, in {MEDIA_DIR}/"
        )
        return 1 if failures else 0

    if args.command == "records":
        problems = check_records(root)
        for problem in problems:
            print(problem)
        print(f"{len(problems)} record problems")
        return 1 if problems else 0

    assets = scan(root)

    if args.command == "collections":
        counts = Counter(asset.collection for asset in assets)
        if args.json:
            print(json.dumps(describe_collections(assets), indent=2))
            return 0
        for name, description in COLLECTIONS.items():
            print(f"{name:<18} {counts[name]:>6}  {description}")
        return 0

    if args.command == "stats":
        stats = summarise(assets)
        for item in stats.collections:
            kinds = ", ".join(f"{kind} {count}" for kind, count in item.kinds.items())
            print(
                f"{item.collection:<18} {item.files:>6} files "
                f"{human_size(item.size):>9} {item.folders:>4} folders  {kinds}"
            )
        print(f"{'total':<18} {stats.files:>6} files {human_size(stats.size):>9}")
        if stats.empty_collections:
            print(f"not downloaded: {', '.join(stats.empty_collections)}")
        return 0

    if args.command == "duplicates":
        groups = [
            group
            for group in find_duplicates(root, assets)
            if group.size >= args.min_bytes
        ]
        if args.json:
            print(
                json.dumps(
                    [
                        {
                            "digest": group.digest,
                            "size": group.size,
                            "wasted": group.wasted,
                            "paths": list(group.paths),
                        }
                        for group in groups
                    ],
                    indent=2,
                )
            )
            return 0
        for group in groups:
            print(f"{human_size(group.wasted):>9} wasted  {human_size(group.size)} x {len(group.paths)}")
            for path in group.paths:
                print(f"  {path}")
        total = sum(group.wasted for group in groups)
        print(f"{len(groups)} duplicate groups, {human_size(total)} reclaimable")
        return 0

    if args.command == "verify":
        issues = verify(root, assets, check_images=args.images)
        if args.json:
            print(
                json.dumps(
                    [
                        {"kind": issue.kind, "path": issue.path, "detail": issue.detail}
                        for issue in issues
                    ],
                    indent=2,
                )
            )
        else:
            for issue in issues:
                print(issue)
            print(f"{len(issues)} issues in {len(assets)} files")
        return 0 if not issues else 1

    if args.command == "audit":
        findings = audit(root, assets, media=args.media)
        if args.json:
            print(
                json.dumps(
                    [
                        {"check": item.check, "path": item.path, "detail": item.detail}
                        for item in findings
                    ],
                    indent=2,
                )
            )
        else:
            for item in findings:
                print(item)
            print(f"{len(findings)} findings")
        return 0 if not findings else 1

    if args.command == "show":
        try:
            info = describe(root, args.path)
        except (ValueError, FileNotFoundError) as error:
            print(error)
            return 1
        if args.json:
            print(json.dumps(info, indent=2))
            return 0
        width = max(len(key) for key in info)
        for key, value in info.items():
            print(f"{key:<{width}}  {value}")
        return 0

    if args.command == "preview":
        try:
            source = resolve_asset(root, args.path)
        except (ValueError, FileNotFoundError) as error:
            print(error)
            return 1
        if source.suffix.lower() in {".mp4", ".mp3", ".ogg", ".wav"}:
            print(f"{args.path} is {source.suffix}, which cannot be previewed as an image")
            return 1
        try:
            data, image_format, note = render_preview(source, args.size)
        except (OSError, UnidentifiedImageError) as error:
            print(f"could not read {args.path}: {error}")
            return 1
        target = Path(args.out) if args.out else source.with_name(f"{source.stem}-preview.{image_format}")
        target.write_bytes(data)
        print(f"{note} -> {target} ({human_size(len(data))})")
        return 0

    if args.command == "sheet":
        files = []
        for relative in args.paths:
            try:
                files.append(resolve_asset(root, relative))
            except (ValueError, FileNotFoundError) as error:
                print(error)
                return 1
        try:
            data = contact_sheet(files, columns=args.columns, thumb=args.thumb)
        except ValueError as error:
            print(error)
            return 1
        target = Path(args.out)
        target.write_bytes(data)
        print(f"{len(files)} images -> {target} ({human_size(len(data))})")
        return 0

    if args.command == "pack":
        text = build_pack(root, assets, " ".join(args.query), limit=args.limit)
        print(text, end="")
        return 0 if text and "(none" not in text else 1

    if args.command == "doctor":
        issues = verify(root, assets)
        findings = audit(root, assets)
        print(f"verify: {len(issues)} issues in {len(assets)} files")
        for issue in issues:
            print(f"  {issue}")
        print(f"audit: {len(findings)} findings")
        for finding in findings:
            print(f"  {finding}")
        if not issues and not findings:
            print("checkout looks sound")
        return 0 if not issues and not findings else 1

    if args.command == "import":
        try:
            validate_placement(args.collection, args.folder, args.name)
        except ValueError as error:
            print(error)
            return 1
        destination = root / args.collection / args.folder / f"{args.name}.jpg"
        try:
            written = import_image(Path(args.source), destination)
        except (ValueError, OSError) as error:
            print(error)
            return 1
        readme = written.parent / "README.md"
        if not readme.exists():
            title = args.title or args.folder.replace("-", " ").title()
            readme.write_text(
                readme_stub(title, "Describe what this folder is for.", args.source_note),
                encoding="utf-8",
            )
        print(written.relative_to(root).as_posix())
        return 0

    if args.command == "coverage":
        missing = folders_missing_readmes(root, args.collection)
        if args.json:
            print(json.dumps(missing, indent=2))
        else:
            for folder in missing:
                print(folder)
            print(f"{len(missing)} folders without a README")
        return 1 if args.fail and missing else 0

    if args.command == "names":
        issues = check_names(assets, prefix=args.prefix)
        if args.json:
            print(json.dumps([{"path": item.path, "reason": item.reason} for item in issues], indent=2))
        else:
            for item in issues:
                print(item)
            print(f"{len(issues)} naming issues")
        return 1 if args.fail and issues else 0

    if args.command == "palette":
        try:
            colours_found = extract_library(root, args.path, args.colours)
        except (ValueError, FileNotFoundError) as error:
            print(error)
            return 1
        if args.json:
            print(json.dumps(colours_found, indent=2))
            return 0
        for item in colours_found:
            print(f"{item['hex']}  {item['share']:>5.1%}")
        return 0 if colours_found else 1

    if args.command == "random":
        picked = sample(
            assets,
            count=args.count,
            collection=args.collection,
            category=args.category,
            kind=args.kind,
            seed=args.seed,
        )
        if args.json:
            print(json.dumps([asdict(asset) for asset in picked], indent=2))
        else:
            for asset in picked:
                print(asset.path)
        return 0 if picked else 1

    index = SearchIndex(assets)
    query = " ".join(args.query)
    results = index.search(
        query,
        collection=args.collection,
        category=args.category,
        kind=args.kind,
        limit=args.limit,
        offset=args.offset,
    )
    if args.json:
        rows = []
        for result in results:
            row = asdict(result.asset)
            if args.explain:
                row["why"] = index.explain(query, result.asset.path)
            rows.append(row)
        print(json.dumps(rows, indent=2))
    else:
        for result in results:
            print(result.asset.path)
            if args.explain:
                for reason in index.explain(query, result.asset.path):
                    print(f"  {reason['word']}  {reason['field']}  {reason['match']}")
    return 0 if results else 1


if __name__ == "__main__":
    raise SystemExit(main())
