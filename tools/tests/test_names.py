from roblox_refs.catalog import Asset
from roblox_refs.names import check_name, check_names


def asset(path: str) -> Asset:
    return Asset(path, path.split("/")[0], "", path.rsplit("/", 1)[-1], "image", 1)


def test_a_clean_name_passes():
    assert check_name("map-refs/japanese-shrine-parking/shrine-gate-close-up.jpg") == []


def test_spaces_and_uppercase_are_reported():
    reasons = [issue.reason for issue in check_name("visual-refs/icons/Basic Egg Outline 256px.png")]
    assert "contains a space" in reasons
    assert "contains uppercase" in reasons


def test_punctuation_is_reported_once_case_is_clean():
    [issue] = check_name("map-refs/spark_01.png")
    assert "hyphen-separated" in issue.reason


def test_a_long_name_is_reported():
    name = "a" * 81 + ".png"
    assert any("characters" in issue.reason for issue in check_name(f"map-refs/{name}"))


def test_prefix_limits_the_scan():
    assets = [
        asset("map-refs/shrine/gate.jpg"),
        asset("logos/Bad Name.png"),
    ]
    assert check_names(assets, prefix="map-refs/") == []
    assert len(check_names(assets, prefix="logos/")) == 2
