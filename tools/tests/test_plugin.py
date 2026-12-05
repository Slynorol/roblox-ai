"""refs-audit: allow-file

The OpenCode plugin is TypeScript, so the contract is checked as text.

The things that must not drift: the tool names the README promises, the refusal
to read outside the library, and the absence of anything that phones home.
"""

from pathlib import Path

PLUGIN = Path(__file__).resolve().parents[2] / "agents" / "opencode" / "plugin" / "index.ts"
README = Path(__file__).resolve().parents[2] / "agents" / "opencode" / "README.md"


def test_plugin_registers_the_tools_the_readme_names():
    source = PLUGIN.read_text(encoding="utf-8")
    readme = README.read_text(encoding="utf-8")
    for name in ("roblox_refs_search", "roblox_refs_open"):
        assert name in readme
    assert 'name: "search"' in source
    assert 'name: "open"' in source
    assert 'name: "roblox_refs"' in source


def test_plugin_refuses_a_path_outside_the_library():
    source = PLUGIN.read_text(encoding="utf-8")
    assert "Refusing to read outside the library" in source
    assert "COLLECTIONS" in source


def test_plugin_does_not_exfiltrate():
    source = PLUGIN.read_text(encoding="utf-8").lower()
    for pattern in ("document.cookie", "localstorage", "webhook", "discord.com/api"):
        assert pattern not in source
