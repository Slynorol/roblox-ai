"""Keyword search over file and folder names."""

from __future__ import annotations

import re
from collections import Counter
from collections.abc import Iterable
from dataclasses import dataclass

from .catalog import Asset

# How much a match is worth depending on where the word was found.
FILENAME_WEIGHT = 3.0
CATEGORY_WEIGHT = 4.0
COLLECTION_WEIGHT = 1.0
PREFIX_FACTOR = 0.5
MIN_PREFIX = 3

SYNONYMS: tuple[frozenset[str], ...] = (
    frozenset({"ui", "gui", "interface", "hud"}),
    frozenset({"sfx", "sound", "audio"}),
    frozenset({"vfx", "effect", "particle"}),
    frozenset({"shop", "store"}),
    frozenset({"cutscene", "cinematic"}),
    frozenset({"thumbnail", "cover"}),
    frozenset({"inventory", "backpack"}),
    frozenset({"button", "control"}),
    frozenset({"icon", "glyph"}),
    frozenset({"map", "environment"}),
    frozenset({"lighting", "atmosphere"}),
    frozenset({"shrine", "temple"}),
    frozenset({"animation", "motion"}),
)

_WORDS = re.compile(r"[A-Z]+(?![a-z])|[A-Z]?[a-z]+|\d+")
_HASH_SUFFIX = re.compile(r"-(?=[0-9a-f]*\d)[0-9a-f]{8}$")
_NOISE = {"batch", "curated"}
# Shorter numbers are ordering prefixes; longer ones are Roblox IDs worth searching.
_MIN_ID_LENGTH = 6


def _singular(word: str) -> str:
    if len(word) > 3 and word.endswith("s") and not word.endswith("ss"):
        return word[:-1]
    return word


def tokenize(text: str) -> list[str]:
    words = []
    for word in _WORDS.findall(text):
        if word.isdigit() and len(word) < _MIN_ID_LENGTH:
            continue
        word = _singular(word.lower())
        if word not in _NOISE:
            words.append(word)
    return words


def _expand(word: str) -> frozenset[str]:
    for group in SYNONYMS:
        if word in group:
            return group
    return frozenset({word})


@dataclass(frozen=True)
class Result:
    asset: Asset
    matched: int  # how many query words were found
    score: float


class SearchIndex:
    def __init__(self, assets: Iterable[Asset]) -> None:
        self.assets = list(assets)
        self._fields = [
            (
                (frozenset(tokenize(_HASH_SUFFIX.sub("", asset.name))), FILENAME_WEIGHT),
                (frozenset(tokenize(asset.category)), CATEGORY_WEIGHT),
                (frozenset(tokenize(asset.collection)), COLLECTION_WEIGHT),
            )
            for asset in self.assets
        ]

    def search(
        self,
        query: str = "",
        *,
        collection: str = "",
        category: str = "",
        kind: str = "",
        limit: int = 20,
        offset: int = 0,
    ) -> list[Result]:
        """Rank assets by how many query words they match, then by where they match.

        An empty query lists everything that passes the filters. Equally ranked
        results are spread across folders. Cross-listed copies that share a
        filename and size appear once. `offset` skips ranked results, so a caller
        can page through a large result set.
        """
        terms = [_expand(word) for word in dict.fromkeys(tokenize(query))]
        if query.strip() and not terms:
            return []

        found: list[Result] = []
        for asset, fields in zip(self.assets, self._fields):
            if collection and asset.collection != collection:
                continue
            if category and category.lower() not in asset.category.lower():
                continue
            if kind and asset.kind != kind:
                continue
            scores = [_term_score(term, fields) for term in terms]
            matched = sum(1 for score in scores if score)
            if terms and not matched:
                continue
            found.append(Result(asset, matched, sum(scores)))

        ranked = _spread(found)
        start = max(offset, 0)
        return ranked[start : start + max(limit, 0)]

    def explain(self, query: str, path: str) -> list[dict]:
        """Say which query words matched a path, and in which field.

        An empty list means the query would not have returned this file. Useful
        when a result looks wrong and you want to know why it ranked at all.
        """
        asset = next((item for item in self.assets if item.path == path), None)
        if asset is None:
            return []
        fields = (
            ("filename", frozenset(tokenize(_HASH_SUFFIX.sub("", asset.name)))),
            ("folder", frozenset(tokenize(asset.category))),
            ("collection", frozenset(tokenize(asset.collection))),
        )
        reasons = []
        for word in dict.fromkeys(tokenize(query)):
            group = _expand(word)
            for field, tokens in fields:
                if group & tokens:
                    reasons.append({"word": word, "field": field, "match": "exact"})
                elif any(
                    len(term) >= MIN_PREFIX and any(token.startswith(term) for token in tokens)
                    for term in group
                ):
                    reasons.append({"word": word, "field": field, "match": "prefix"})
        return reasons


def _term_score(term: frozenset[str], fields) -> float:
    total = 0.0
    for tokens, weight in fields:
        if term & tokens:
            total += weight
        elif any(
            len(word) >= MIN_PREFIX and any(token.startswith(word) for token in tokens)
            for word in term
        ):
            total += weight * PREFIX_FACTOR
    return total


def _spread(results: list[Result]) -> list[Result]:
    """Order by rank, taking one result per folder in turn among ties."""
    seen_files: set[tuple[str, int]] = set()
    per_folder: Counter[tuple[int, float, str, str]] = Counter()
    keyed = []
    for result in sorted(results, key=lambda r: (-r.matched, -r.score, r.asset.path)):
        asset = result.asset
        identity = (asset.path.rsplit("/", 1)[-1], asset.size)
        if identity in seen_files:
            continue
        seen_files.add(identity)
        folder = (result.matched, result.score, asset.collection, asset.category)
        keyed.append(((-result.matched, -result.score, per_folder[folder], asset.path), result))
        per_folder[folder] += 1
    keyed.sort(key=lambda item: item[0])
    return [result for _, result in keyed]
