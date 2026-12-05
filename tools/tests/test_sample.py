from roblox_refs.catalog import scan
from roblox_refs.sample import sample


def paths(assets):
    return [asset.path for asset in assets]


def test_same_seed_gives_the_same_draw(library):
    assets = scan(library)
    first = paths(sample(assets, count=3, seed=7))
    second = paths(sample(assets, count=3, seed=7))
    assert first == second
    assert len(first) == 3


def test_different_seeds_can_differ(library):
    assets = scan(library)
    draws = {tuple(paths(sample(assets, count=4, seed=seed))) for seed in range(20)}
    assert len(draws) > 1


def test_filters_are_applied_before_sampling(library):
    assets = scan(library)
    picked = sample(assets, count=10, kind="audio", seed=1)
    assert {asset.kind for asset in picked} == {"audio"}
    assert len(picked) == 2


def test_collection_and_category_filters(library):
    assets = scan(library)
    picked = sample(assets, count=5, collection="sfx", category="explosion", seed=1)
    assert paths(picked) == ["sfx/cc0-audio/explosion/big-boom-0a1b2c3d.mp3"]


def test_count_above_the_candidates_returns_them_all(library):
    assets = scan(library)
    assert len(sample(assets, count=100, seed=1)) == len(assets)


def test_zero_or_negative_count_returns_nothing(library):
    assets = scan(library)
    assert sample(assets, count=0, seed=1) == []
    assert sample(assets, count=-3, seed=1) == []


def test_empty_library_is_fine():
    assert sample([], count=3, seed=1) == []
