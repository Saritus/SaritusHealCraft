#!/usr/bin/env python3
"""Check the unpackaged addon manifest and literal localization references."""

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RUNTIME_EXCLUSIONS = {"Tests"}


def require(condition, message):
    if not condition:
        raise SystemExit(message)


def read(path):
    source = path.read_text(encoding="utf-8-sig")
    require("\0" not in source, f"Unexpected NUL in {path}")
    return source


def runtime_files():
    return {
        p.relative_to(ROOT).as_posix()
        for p in ROOT.rglob("*.lua")
        if all(not part.startswith(".") for part in p.relative_to(ROOT).parts)
        and p.relative_to(ROOT).parts[0] not in RUNTIME_EXCLUSIONS
    }


def check_manifest():
    fields, files = {}, []
    toc = read(ROOT / "SaritusHealCraft.toc")
    for number, line in enumerate(toc.splitlines(), 1):
        line = line.strip()
        if line.startswith("##"):
            field, sep, value = line[2:].partition(":")
            require(sep and field.strip(), f"Invalid TOC metadata on line {number}")
            field = field.strip()
            require(field not in fields, f"Duplicate TOC field: {field}")
            fields[field] = value.strip()
        elif line and not line.startswith("#"):
            path = line.replace("\\", "/")
            require(
                path and all(part not in ("", ".", "..") for part in path.split("/"))
                and not Path(path).is_absolute() and ":" not in path,
                f"Invalid relative TOC path: {line}",
            )
            require(path not in files, f"Duplicate TOC entry: {path}")
            require((ROOT / path).is_file(), f"Missing TOC file (check case): {path}")
            files.append(path)

    required = {
        "Title": "SaritusHealCraft",
        "Version": "@project-version@",
        "X-Curse-Project-ID": "1875452",
        "AllowLoadGameType": "camelot",
        "SavedVariables": "SaritusHealCraftDB",
    }
    for name, value in required.items():
        require(fields.get(name) == value, f"TOC {name} must be {value!r}")
    require(re.fullmatch(r"16[0-9]{3}", fields.get("Interface", "")),
            "Expected a Forever interface")
    for name in ("Author", "Notes", "Notes-deDE"):
        require(fields.get(name), f"Missing TOC field: {name}")
    require((ROOT / "README.md").is_file(), "Missing README.md")

    sources = runtime_files()
    require(set(files) == sources,
            f"TOC/runtime Lua mismatch: unlisted={sorted(sources - set(files))}; "
            f"unexpected={sorted(set(files) - sources)}")
    require(files and files[0] == "Core/Init.lua", "TOC must load Core/Init.lua first")
    require(files[-1] == "Core/Events.lua", "TOC must load Core/Events.lua last")
    require(files.index("Core/Locale.lua") < files.index("Core/Locale_deDE.lua"),
            "Base locale must load before German translations")
    init = read(ROOT / files[0])
    match = re.search(r"^S\.interface\s*=\s*(\d+)\s*$", init, re.M)
    require(match and match[1] == fields["Interface"], "TOC and S.interface disagree")
    print(f"PASS: TOC metadata and {len(files)} runtime source files")
    return files


# Tokenize Lua strings, comments, identifiers and punctuation. This avoids
# matching apparent calls inside comments or other string literals.
TOKEN = re.compile(
    r"(?P<comment>--(?:\[(?P<c_eq>=*)\[.*?\](?P=c_eq)\]|[^\n]*))"
    r"|(?P<long>\[(?P<s_eq>=*)\[.*?\](?P=s_eq)\])"
    r"|(?P<quoted>\"(?:\\.|[^\"\\])*\"|'(?:\\.|[^'\\])*')"
    r"|(?P<identifier>[A-Za-z_][A-Za-z_0-9]*)|(?P<other>\S)", re.S
)


def tokens(source):
    return [m for m in TOKEN.finditer(source) if m.lastgroup != "comment"]


def literal(token):
    if token.lastgroup == "long":
        value = token[0][len(token["s_eq"]) + 2:-(len(token["s_eq"]) + 2)]
        return value[1:] if value.startswith("\n") else value
    if token.lastgroup != "quoted":
        return None
    value = token[0][1:-1]
    escapes = {"a": "\a", "b": "\b", "f": "\f", "n": "\n", "r": "\r",
               "t": "\t", "v": "\v", "\\": "\\", "'": "'", '"': '"', "\n": "\n"}
    parts = bytearray()
    previous = 0
    for m in re.finditer(r"\\(\d{1,3}|x[0-9a-fA-F]{2}|u\{[0-9a-fA-F]+\}|z\s*|.)", value, re.S):
        parts.extend(value[previous:m.start()].encode("utf-8"))
        escaped = m[1]
        if escaped.isdigit():
            parts.append(int(escaped))
        elif escaped.startswith("x") and len(escaped) == 3:
            parts.append(int(escaped[1:], 16))
        elif escaped.startswith("u{"):
            parts.extend(chr(int(escaped[2:-1], 16)).encode("utf-8"))
        elif not escaped.startswith("z"):
            require(escaped in escapes, f"Unsupported Lua escape in {token[0]}")
            parts.extend(escapes[escaped].encode("utf-8"))
        previous = m.end()
    parts.extend(value[previous:].encode("utf-8"))
    return parts.decode("utf-8")


def literal_argument(items, start, wanted):
    """Return a literal argument, ignoring computed/dynamic expressions."""
    depth, arg, current = 0, 1, []
    for token in items[start:]:
        value = token[0]
        if depth == 0 and value in (",", ")"):
            if arg == wanted:
                return literal(current[0]) if len(current) == 1 else None
            if value == ")":
                return None
            arg, current = arg + 1, []
            continue
        if value in ("(", "[", "{"):
            depth += 1
        elif value in (")", "]", "}"):
            depth -= 1
        current.append(token)
    return None


FORMAT = re.compile(r"%(?:%|[-+ #0]*\d*(?:\.\d+)?[cdiouxXeEfgGaqs])")


def format_signature(value, location):
    signature, start = [], 0
    while (start := value.find("%", start)) != -1:
        match = FORMAT.match(value, start)
        require(match, f"Invalid string.format placeholder at {location}: {value!r}")
        signature.append(match[0])
        start = match.end()
    return signature


def check_localization(files):
    path = ROOT / "Core/Locale_deDE.lua"
    items = tokens(read(path))
    translations = {}
    for i in range(len(items) - 4):
        if items[i][0] == "[" and items[i+2][0] == "]" and items[i+3][0] == "=":
            key, value = literal(items[i+1]), literal(items[i+4])
            if key is not None:
                require(key not in translations, f"Duplicate German translation: {key!r}")
                require(value is not None and value.strip(), f"Empty/nonliteral German translation: {key!r}")
                translations[key] = value
    require(translations, "No German translations found")

    # Intentional language-neutral chart abbreviations and close-button glyphs.
    invariant = {"HPS", "HPM", "X"}
    checked, formatted = set(), set()
    for filename in files:
        if filename == "Core/Locale_deDE.lua":
            continue
        source = read(ROOT / filename)
        items = tokens(source)
        calls = {"L": 1, "T": 1, "Msg": 1, "warn": 2}
        if filename == "UI/Main.lua":
            calls.update({"text": 6, "note": 4, "section": 4, "boolBtn": 5,
                          "Button": 6, "ButtonState": 2, "Text": 6,
                          "CopyText": 2, "Modal": 2, "line": 1})
        for i, token in enumerate(items[:-1]):
            name = token[0]
            if name not in calls or items[i+1][0] != "(":
                continue
            key = literal_argument(items, i+2, calls[name])
            if key is None:
                continue
            location = f"{filename}:{source.count(chr(10), 0, token.start()) + 1}"
            if name != "T" and (key in invariant or not any(c.isalpha() for c in key)):
                continue
            require(key in translations, f"Missing German translation at {location}: {key!r}")
            checked.add(key)
            if name == "T":
                require(format_signature(key, location) == format_signature(translations[key], location),
                        f"German format placeholders differ at {location}: {key!r}")
                formatted.add(key)
    print(f"PASS: {len(translations)} German translations; "
          f"{len(checked)} literal references and {len(formatted)} format strings checked")


def check_test_isolation():
    # Keep the large frozen regression fixtures out of the installed addon.
    pkgmeta = read(ROOT / ".pkgmeta")
    ignore = re.search(r"^ignore:\s*\n((?:[ \t]+- [^\n]+\n?)+)", pkgmeta, re.M)
    require(ignore, "Missing .pkgmeta ignore list")
    excluded = set(re.findall(r"^\s*- (.+)$", ignore[1], re.M))
    for name in ("Tests", ".github", ".gitignore", ".pkgmeta", ".release", ".env"):
        require(name in excluded, f"Development-only path must be ignored: {name}")
    for name in ("PRIEST", "SHAMAN", "DRUID", "PALADIN", "common"):
        fixture = ROOT / "Tests" / "Fixtures" / f"{name}.tsv"
        require(fixture.is_file() and fixture.stat().st_size > 0,
                f"Missing or empty behavior baseline: {fixture}")
    print("PASS: regression fixtures are present and excluded from release packaging")


if __name__ == "__main__":
    check_localization(check_manifest())
    check_test_isolation()
