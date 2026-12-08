#!/usr/bin/env python3
"""Static structural checks for the Luau sources.

This is NOT a type checker or linter. It exists because no Luau toolchain is
available in every environment this project is edited in. It catches the
mistakes that would stop a script from loading at all:

  * unbalanced blocks (function/if/for/while/do/repeat ... end/until)
  * unbalanced brackets, unterminated strings and comments
  * require() paths that do not resolve to a file in the Rojo tree
  * ModuleScripts without a top-level return
  * bootstrap ORDER lists that name a missing module, or miss one

Run the real tools too when you have them:  selene src  /  luau-analyze
Usage: python3 tools/luau_check.py [paths...]
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "src"

# Rojo tree: instance path prefix -> folder on disk
MOUNTS = {
    ("ReplicatedStorage", "Shared"): ROOT / "src/shared",
    ("ServerScriptService", "Server"): ROOT / "src/server",
    ("ServerStorage", "Tests"): ROOT / "tests",
    ("StarterPlayerScripts", "Client"): ROOT / "src/client",
}

KEYWORDS = {
    "and", "break", "do", "else", "elseif", "end", "false", "for", "function", "if", "in",
    "local", "nil", "not", "or", "repeat", "return", "then", "true", "until", "while", "continue",
}
# tokens after which `if` starts an if-expression rather than a statement
EXPR_PREV = {"=", "(", ",", "return", "{", "[", "..", "+", "-", "*", "/", "//", "%", "^", "and", "or",
             "not", "==", "~=", "<", ">", "<=", ">=", "+=", "-=", "*=", "/=", "..=", "then_expr", "else_expr", "#"}


class LuauError(Exception):
    pass


def tokenize(src: str):
    """Yields (kind, text, line). kinds: name, kw, num, str, op."""
    i, n, line = 0, len(src), 1
    while i < n:
        c = src[i]
        if c == "\n":
            line += 1
            i += 1
            continue
        if c in " \t\r":
            i += 1
            continue
        if src.startswith("--", i):
            m = re.match(r"--\[(=*)\[", src[i:])
            if m:
                close = "]" + m.group(1) + "]"
                j = src.find(close, i + len(m.group(0)))
                if j < 0:
                    raise LuauError(f"line {line}: unterminated block comment")
                line += src.count("\n", i, j)
                i = j + len(close)
            else:
                j = src.find("\n", i)
                i = n if j < 0 else j
            continue
        m = re.match(r"\[(=*)\[", src[i:])
        if m:
            close = "]" + m.group(1) + "]"
            j = src.find(close, i + len(m.group(0)))
            if j < 0:
                raise LuauError(f"line {line}: unterminated long string")
            line += src.count("\n", i, j)
            i = j + len(close)
            yield ("str", "[[...]]", line)
            continue
        if c in "\"'":
            start_line = line
            j = i + 1
            while j < n and src[j] != c:
                if src[j] == "\\":
                    if j + 1 < n and src[j + 1] == "\n":
                        line += 1
                    j += 2
                    continue
                if src[j] == "\n":
                    raise LuauError(f"line {start_line}: unterminated string")
                j += 1
            if j >= n:
                raise LuauError(f"line {start_line}: unterminated string")
            i = j + 1
            yield ("str", "s", start_line)
            continue
        if c == "`":
            # interpolated string: skip text, tokenize holes as code
            start_line = line
            j = i + 1
            while j < n and src[j] != "`":
                if src[j] == "\\":
                    j += 2
                    continue
                if src[j] == "{":
                    depth = 1
                    k = j + 1
                    while k < n and depth:
                        if src[k] == "{":
                            depth += 1
                        elif src[k] == "}":
                            depth -= 1
                        elif src[k] in "\"'":
                            q = src[k]
                            k += 1
                            while k < n and src[k] != q:
                                k += 2 if src[k] == "\\" else 1
                        k += 1
                    for tok in tokenize(src[j + 1:k - 1]):
                        yield tok
                    j = k
                    continue
                if src[j] == "\n":
                    line += 1
                j += 1
            if j >= n:
                raise LuauError(f"line {start_line}: unterminated interpolated string")
            i = j + 1
            yield ("str", "`", start_line)
            continue
        m = re.match(r"0[xX][0-9a-fA-F_]+|0[bB][01_]+|\d[\d_]*(\.[\d_]*)?([eE][+-]?\d+)?|\.\d[\d_]*([eE][+-]?\d+)?", src[i:])
        if m:
            i += len(m.group(0))
            yield ("num", m.group(0), line)
            continue
        m = re.match(r"[A-Za-z_][A-Za-z0-9_]*", src[i:])
        if m:
            w = m.group(0)
            i += len(w)
            yield ("kw" if w in KEYWORDS else "name", w, line)
            continue
        m = re.match(r"\.\.\.|\.\.=|\.\.|//=|==|~=|<=|>=|\+=|-=|\*=|/=|%=|\^=|->|::|//|[-+*/%^#=<>(){}\[\];:,.?&|@!]", src[i:])
        if m:
            i += len(m.group(0))
            yield ("op", m.group(0), line)
            continue
        raise LuauError(f"line {line}: unexpected character {c!r}")


def check_blocks(tokens) -> None:
    stack: list[tuple[str, int]] = []
    brackets: list[tuple[str, int]] = []
    pairs = {")": "(", "]": "[", "}": "{"}
    pending_do = 0  # `do` owed by for/while
    prev = None
    for kind, text, line in tokens:
        if kind == "op" and text in "([{":
            brackets.append((text, line))
        elif kind == "op" and text in ")]}":
            if not brackets or brackets[-1][0] != pairs[text]:
                raise LuauError(f"line {line}: unmatched {text!r}")
            brackets.pop()
        elif kind == "kw":
            if text == "function":
                stack.append(("function", line))
            elif text == "if":
                if prev in EXPR_PREV:
                    pass  # if-expression: no `end`
                else:
                    stack.append(("if", line))
            elif text in ("for", "while"):
                stack.append((text, line))
                pending_do += 1
            elif text == "do":
                if pending_do:
                    pending_do -= 1
                else:
                    stack.append(("do", line))
            elif text == "repeat":
                stack.append(("repeat", line))
            elif text == "until":
                if not stack or stack[-1][0] != "repeat":
                    raise LuauError(f"line {line}: 'until' without 'repeat'")
                stack.pop()
            elif text == "end":
                if not stack or stack[-1][0] == "repeat":
                    raise LuauError(f"line {line}: unexpected 'end'")
                stack.pop()
        prev = text if kind in ("op", "kw") else kind
    if brackets:
        raise LuauError(f"line {brackets[-1][1]}: unclosed {brackets[-1][0]!r}")
    if stack:
        raise LuauError(f"line {stack[-1][1]}: '{stack[-1][0]}' is never closed")


def instance_dir(path: Path) -> list[str] | None:
    """Instance path of the folder containing a source file."""
    rel = None
    for (service, name), folder in MOUNTS.items():
        try:
            rel = path.resolve().relative_to(folder.resolve())
            return [service, name] + list(rel.parts[:-1])
        except ValueError:
            continue
    return None


def resolve_instance(parts: list[str]) -> Path | None:
    for (service, name), folder in MOUNTS.items():
        if parts[:2] == [service, name]:
            p = folder.joinpath(*parts[2:]) if len(parts) > 2 else folder
            for cand in (p.with_suffix(".luau"), p.with_suffix(".lua"), p.with_suffix(".json"),
                         p / "init.luau", p / "init.lua"):
                if cand.is_file():
                    return cand
            if p.is_dir():
                return p
            # scripts are named Foo.server.luau / Foo.client.luau
            for suffix in (".server.luau", ".client.luau"):
                cand = Path(str(p) + suffix)
                if cand.is_file():
                    return cand
            return None
    return None


CHAIN = re.compile(r"""(script|[A-Za-z_]\w*)((?:\s*(?:\.\s*[A-Za-z_]\w*|:\s*WaitForChild\(\s*"[^"]+"(?:\s*,\s*[\d.]+)?\s*\)|:\s*FindFirstChild\(\s*"[^"]+"\s*\)))*)""")
STEP = re.compile(r"""\.\s*([A-Za-z_]\w*)|:\s*(?:WaitForChild|FindFirstChild)\(\s*"([^"]+)"[^)]*\)""")
SERVICES = {"ReplicatedStorage", "ServerScriptService", "ServerStorage", "StarterPlayerScripts", "StarterPlayer"}


def chain_parts(base: str, rest: str, aliases: dict, here: list[str]) -> list[str] | None:
    if base == "script":
        parts = here + ["<self>"]
    elif base in aliases:
        parts = list(aliases[base])
    elif base in SERVICES:
        parts = [base]
    elif base == "game":
        parts = []
    else:
        return None
    for m in STEP.finditer(rest):
        name = m.group(1) or m.group(2)
        if name == "Parent":
            if not parts:
                return None
            parts = parts[:-1]
        elif base == "game" and not parts and name in ("ServerStorage", "ReplicatedStorage", "ServerScriptService"):
            parts = [name]
        else:
            parts = parts + [name]
    if parts[:1] == ["StarterPlayer"]:
        parts = parts[1:]
    return parts


def check_requires(path: Path, src: str) -> list[str]:
    errors = []
    here = instance_dir(path)
    if here is None:
        return errors
    aliases: dict[str, list[str]] = {}
    for m in re.finditer(r"local\s+([A-Za-z_]\w*)\s*=\s*game:GetService\(\s*\"(\w+)\"\s*\)\s*$", src, re.M):
        aliases[m.group(1)] = [m.group(2)]
    for m in re.finditer(r"local\s+([A-Za-z_]\w*)\s*(?::[^=]+)?=\s*" + CHAIN.pattern, src):
        name, base, rest = m.group(1), m.group(2), m.group(3)
        if base == "require" or not rest:
            continue
        parts = chain_parts(base, rest, aliases, here)
        if parts:
            aliases[name] = parts
    for m in re.finditer(r"require\(\s*" + CHAIN.pattern + r"\s*\)", src):
        base, rest = m.group(1), m.group(2)
        parts = chain_parts(base, rest, aliases, here)
        if parts is None:
            continue
        if "<self>" in parts:
            errors.append(f"require of a path through the script itself: {m.group(0)}")
            continue
        target = resolve_instance(parts)
        if target is None:
            line = src.count("\n", 0, m.start()) + 1
            errors.append(f"line {line}: require target not found: {'.'.join(parts)}")
    return errors


def check_bootstrap(path: Path, src: str) -> list[str]:
    errors = []
    m = re.search(r"local ORDER = \{(.*?)\n\}", src, re.S)
    if not m:
        return errors
    names = re.findall(r'"(\w+)"', m.group(1))
    folder = path.parent / ("Services" if "Services" in src else "Controllers")
    on_disk = {p.stem for p in folder.glob("*.luau")}
    for n in names:
        if n not in on_disk:
            errors.append(f"ORDER names missing module {n}")
    expected_skip = {"Common"}
    for n in sorted(on_disk - set(names) - expected_skip):
        errors.append(f"module {n} is not in ORDER (never started)")
    return errors


def check_file(path: Path) -> list[str]:
    src = path.read_text(encoding="utf-8")
    errors = []
    try:
        check_blocks(list(tokenize(src)))
    except LuauError as e:
        errors.append(str(e))
    errors += check_requires(path, src)
    is_module = not path.name.endswith((".server.luau", ".client.luau"))
    if is_module and not any(l.startswith("return") for l in src.splitlines()):
        errors.append("module has no top-level return")
    if path.name.startswith("Bootstrap"):
        errors += check_bootstrap(path, src)
    return errors


def main(argv: list[str]) -> int:
    targets = [Path(a).resolve() for a in argv] or [ROOT / "src", ROOT / "tests"]
    files: list[Path] = []
    for t in targets:
        files += sorted(t.rglob("*.luau")) if t.is_dir() else [t]
    bad = 0
    for f in files:
        errs = check_file(f)
        if errs:
            bad += 1
            for e in errs:
                print(f"{f.relative_to(ROOT) if f.resolve().is_relative_to(ROOT) else f}: {e}")
    print(f"checked {len(files)} files, {bad} with problems")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
