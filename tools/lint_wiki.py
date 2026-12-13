#!/usr/bin/env python3
"""Lint the compiled design wiki.

Checks:
  - every page has valid YAML frontmatter with the required fields for its type
  - every [[link]] resolves to an existing page
  - every page appears in index.md, and index.md has no dead entries
  - orphan pages (no inbound links), reported as warnings
  - duplicate page names / ids

Usage:
  python tools/lint_wiki.py              # lint Wiki/AntiRoguelike/wiki
  python tools/lint_wiki.py --examples   # lint Wiki/AntiRoguelike/templates/examples
  python tools/lint_wiki.py --vault PATH # use another vault root

Exit codes: 0 = no errors, 1 = errors found, 2 = configuration problem.

Dependency-light: uses PyYAML if it is installed, otherwise a built-in parser
that covers the YAML subset used by the templates.
"""
from __future__ import annotations

import argparse
import datetime as _dt
import re
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
DEFAULT_VAULT = REPO_ROOT / "Wiki" / "AntiRoguelike"

SPECIAL_PAGES = {"index", "log", "open-questions", "post-mvp"}
# Pages whose outgoing links don't count as "inbound" for orphan detection.
NON_SEMANTIC_SOURCES = {"index", "log"}

FOLDER_TYPES = {
    "characters": "character",
    "factions": "faction",
    "systems": "system",
    "locations": "location",
    "lore": "lore",
    "quests": "quest",
    "events": "event",
}

S, L, M = "scalar", "list", "map"
COMMON = {"type": S, "id": S, "name": S, "status": S, "sources": L, "last_reviewed": S}
SCHEMA = {
    "character": {
        "role": S, "quest_giver": S, "faction": S, "home_location": S, "relationships": L,
        "abilities": L, "stats": M, "personality": S, "arc": S, "voice_notes": S,
        "route_resource": S, "schedule": L, "vision": M, "weaknesses": L, "loot": L, "loop_knowledge": L,
        "art": M,
    },
    "faction": {
        "kind": S, "leader": S, "members": L, "headquarters": S, "territory": L,
        "goals": L, "values": L, "allies": L, "rivals": L, "resources": L,
        "reputation": M, "art": M,
    },
    "system": {
        "category": S, "summary": S, "rules": L, "inputs": L, "outputs": L,
        "dependencies": L, "parameters": M, "godot_notes": S,
    },
    "location": {
        "kind": S, "region": S, "factions_present": L, "notable_characters": L,
        "points_of_interest": L, "connections": L, "danger_level": S, "art": M,
    },
    "lore": {"category": S, "era": S, "related": L},
    "quest": {
        "quest_type": S, "giver": S, "locations": L, "characters_involved": L,
        "prerequisites": L, "objectives": L, "rewards": L, "failure_conditions": L,
        "step_estimate": S, "loop_knowledge": L, "related": L,
    },
    "event": {
        "summary": S, "step": S, "end_step": S, "location": S, "characters_involved": L,
        "factions_involved": L, "preventable": S, "changes": L, "locks_out": L,
        "foreshadowing": L, "loop_knowledge": L, "related": L,
    },
}
ART_SCHEMA = {
    "character": {"visual_description": S, "pixellab_character_id": S, "asset_paths": L},
    "faction": {"visual_identity": S, "asset_paths": L},
    "location": {"tileset_description": S, "pixellab_tileset_id": S, "asset_paths": L},
}
# Optional art fields, checked only when present.
ART_OPTIONAL = {
    "character": {"parts": M},
}
# Fields whose non-empty values should be [[links]] (warning if not).
LINK_FIELDS = {
    "faction", "home_location", "leader", "headquarters", "region",
    "members", "territory", "allies", "rivals", "factions_present",
    "notable_characters", "connections", "dependencies", "related",
    "giver", "locations", "characters_involved", "location", "factions_involved",
}
STATUSES = {"draft", "canon"}
DATE_RE = re.compile(r"^\d{4}-\d{2}-\d{2}$")
LINK_RE = re.compile(r"\[\[([^\[\]\n]+?)\]\]")


# --------------------------------------------------------------------------
# Minimal YAML subset parser (fallback when PyYAML is not installed)
# --------------------------------------------------------------------------
class YamlError(Exception):
    pass


def _strip_comment(line: str) -> str:
    quote = None
    prev = " "
    i = 0
    while i < len(line):
        ch = line[i]
        if quote:
            if quote == '"' and ch == "\\":
                i += 2
                prev = "x"
                continue
            if ch == quote:
                quote = None
        else:
            if ch in "\"'" and prev in " \t[{,:-":
                quote = ch
            elif ch == "#" and prev in " \t":
                return line[:i]
        prev = ch
        i += 1
    return line


def _unquote(s: str) -> str:
    if s[0] == '"':
        body = s[1:-1]
        return (body.replace('\\"', '"').replace("\\n", "\n")
                .replace("\\t", "\t").replace("\\\\", "\\"))
    return s[1:-1].replace("''", "'")


def _scalar(s: str):
    s = s.strip()
    if s == "" or s in ("~", "null", "Null", "NULL"):
        return None
    if len(s) >= 2 and s[0] == s[-1] and s[0] in "\"'":
        return _unquote(s)
    if s in ("true", "True", "TRUE"):
        return True
    if s in ("false", "False", "FALSE"):
        return False
    if re.fullmatch(r"[-+]?\d+", s):
        return int(s)
    if re.fullmatch(r"[-+]?(\d+\.\d*|\.\d+|\d+)([eE][-+]?\d+)?", s):
        return float(s)
    return s


def _parse_flow(s: str, i: int):
    """Parse a flow value starting at s[i]. Returns (value, new_index)."""
    n = len(s)

    def ws(j):
        while j < n and s[j] in " \t":
            j += 1
        return j

    i = ws(i)
    if i >= n:
        return None, i
    ch = s[i]
    if ch in "[{":
        close = "]" if ch == "[" else "}"
        out = [] if ch == "[" else {}
        i = ws(i + 1)
        if i < n and s[i] == close:
            return out, i + 1
        while True:
            if ch == "[":
                val, i = _parse_flow(s, i)
                out.append(val)
            else:
                key, i = _parse_flow_token(s, i, ":,}")
                i = ws(i)
                if i < n and s[i] == ":":
                    val, i = _parse_flow(s, i + 1)
                else:
                    val = None
                out[str(_scalar(key))] = val
            i = ws(i)
            if i >= n:
                raise YamlError(f"unterminated flow collection: {s}")
            if s[i] == ",":
                i = ws(i + 1)
                if i < n and s[i] == close:  # trailing comma
                    return out, i + 1
                continue
            if s[i] == close:
                return out, i + 1
            raise YamlError(f"unexpected {s[i]!r} in flow collection: {s}")
    tok, i = _parse_flow_token(s, i, ",]}")
    return _scalar(tok), i


def _parse_flow_token(s: str, i: int, stops: str):
    n = len(s)
    if i < n and s[i] in "\"'":
        q = s[i]
        j = i + 1
        while j < n:
            if q == '"' and s[j] == "\\":
                j += 2
                continue
            if s[j] == q:
                if q == "'" and j + 1 < n and s[j + 1] == "'":
                    j += 2
                    continue
                return s[i:j + 1], j + 1
            j += 1
        raise YamlError(f"unterminated quoted string: {s}")
    j = i
    while j < n and s[j] not in stops:
        if s[j] == ":" and ":" in stops and (j + 1 >= n or s[j + 1] in " ,}"):
            break
        j += 1
    return s[i:j].strip(), j


_KEY_RE = re.compile(r"""^("(?:[^"\\]|\\.)*"|'(?:[^']|'')*'|[^\s"'\[\]{}#,][^:]*?)\s*:(?:\s+|$)(.*)$""")


class MiniYaml:
    def __init__(self, text: str):
        self.lines = text.replace("\r\n", "\n").split("\n")
        self.i = 0

    def peek(self):
        while self.i < len(self.lines):
            raw = self.lines[self.i]
            lead = raw[: len(raw) - len(raw.lstrip(" \t"))]
            content = _strip_comment(raw).rstrip()
            if content.strip() == "":
                self.i += 1
                continue
            if "\t" in lead:
                raise YamlError(f"tab used for indentation (frontmatter line {self.i + 1})")
            return len(lead), content.strip()
        return None

    def parse(self):
        nxt = self.peek()
        if nxt is None:
            return {}
        val = self.block(nxt[0])
        rest = self.peek()
        if rest is not None:
            raise YamlError(f"unexpected content at frontmatter line {self.i + 1}: {rest[1]!r}")
        return val

    def block(self, indent: int):
        _, c = self.peek()
        if c == "-" or c.startswith("- "):
            return self.seq(indent)
        return self.mapping(indent)

    def mapping(self, indent: int):
        out = {}
        while True:
            nxt = self.peek()
            if nxt is None:
                return out
            ind, c = nxt
            if ind < indent or (c == "-" or c.startswith("- ")):
                return out
            if ind > indent:
                raise YamlError(f"unexpected indentation at frontmatter line {self.i + 1}")
            m = _KEY_RE.match(c)
            if not m:
                raise YamlError(f"expected 'key: value' at frontmatter line {self.i + 1}: {c!r}")
            key = m.group(1)
            if key[0] in "\"'":
                key = _unquote(key)
            if key in out:
                raise YamlError(f"duplicate key {key!r} at frontmatter line {self.i + 1}")
            self.i += 1
            out[key] = self.value(m.group(2).strip(), indent)

    def seq(self, indent: int):
        out = []
        while True:
            nxt = self.peek()
            if nxt is None:
                return out
            ind, c = nxt
            if ind < indent or not (c == "-" or c.startswith("- ")):
                return out
            if ind > indent:
                raise YamlError(f"unexpected indentation at frontmatter line {self.i + 1}")
            body = c[1:].lstrip()
            if body == "":
                self.i += 1
                n2 = self.peek()
                out.append(self.block(n2[0]) if n2 and n2[0] > indent else None)
            elif _KEY_RE.match(body) and body[0] not in "[{":
                offset = ind + (len(c) - len(body))
                self.lines[self.i] = " " * offset + body
                out.append(self.mapping(offset))
            else:
                self.i += 1
                out.append(self.inline(body))

    def value(self, rest: str, parent_indent: int):
        if rest == "":
            nxt = self.peek()
            if nxt is None:
                return None
            ind, c = nxt
            if ind > parent_indent:
                return self.block(ind)
            if ind == parent_indent and (c == "-" or c.startswith("- ")):
                return self.seq(ind)
            return None
        if rest[0] in "|>":
            return self.block_scalar(rest[0], parent_indent)
        return self.inline(rest)

    def inline(self, s: str):
        if s[0] in "[{":
            val, j = _parse_flow(s, 0)
            if s[j:].strip():
                raise YamlError(f"trailing text after flow value: {s!r}")
            return val
        if s[0] in "\"'":
            tok, j = _parse_flow_token(s, 0, "")
            if s[j:].strip():
                raise YamlError(f"trailing text after quoted string: {s!r}")
            return _unquote(tok)
        return _scalar(s)

    def block_scalar(self, style: str, parent_indent: int):
        self.i += 1
        collected = []
        while self.i < len(self.lines):
            raw = self.lines[self.i]
            if raw.strip() == "" or (len(raw) - len(raw.lstrip(" "))) > parent_indent:
                collected.append(raw)
                self.i += 1
            else:
                break
        while collected and collected[-1].strip() == "":
            collected.pop()
        nonblank = [ln for ln in collected if ln.strip()]
        cut = min((len(ln) - len(ln.lstrip(" ")) for ln in nonblank), default=0)
        text = [ln[cut:] for ln in collected]
        return "\n".join(text) if style == "|" else " ".join(t.strip() for t in text)


def load_yaml(text: str):
    try:
        import yaml  # type: ignore
    except ImportError:
        return MiniYaml(text).parse()
    try:
        return yaml.safe_load(text)
    except yaml.YAMLError as exc:  # type: ignore[attr-defined]
        raise YamlError(str(exc).replace("\n", " ")) from exc


# --------------------------------------------------------------------------
# Lint
# --------------------------------------------------------------------------
class Report:
    def __init__(self, base: Path):
        self.base = base
        self.errors: list[str] = []
        self.warnings: list[str] = []

    def _fmt(self, path, line, msg):
        rel = path
        if isinstance(path, Path):
            try:
                rel = path.relative_to(self.base).as_posix()
            except ValueError:
                rel = path.as_posix()
        return f"{rel}{':' + str(line) if line else ''}: {msg}"

    def error(self, path, msg, line=None):
        self.errors.append(self._fmt(path, line, msg))

    def warn(self, path, msg, line=None):
        self.warnings.append(self._fmt(path, line, msg))


def split_frontmatter(text: str):
    """Return (frontmatter_text or None, body_text, body_start_line)."""
    text = text.lstrip("﻿")
    lines = text.replace("\r\n", "\n").split("\n")
    if not lines or lines[0].strip() != "---":
        return None, text, 1
    for idx in range(1, len(lines)):
        if lines[idx].strip() in ("---", "..."):
            return "\n".join(lines[1:idx]), "\n".join(lines[idx + 1:]), idx + 2
    raise YamlError("frontmatter opened with '---' but never closed")


def mask_code(text: str) -> str:
    """Blank out fenced code, inline code and HTML comments, keeping line numbers."""
    def blank(m):
        return re.sub(r"[^\n]", " ", m.group(0))
    text = re.sub(r"^(```|~~~).*?^\1[^\n]*$", blank, text, flags=re.S | re.M)
    text = re.sub(r"<!--.*?-->", blank, text, flags=re.S)
    text = re.sub(r"`[^`\n]*`", blank, text)
    return text


def extract_links(text: str):
    """Yield (target_name, line_number) for every [[link]] in text."""
    masked = mask_code(text)
    for m in LINK_RE.finditer(masked):
        target = m.group(1).split("|", 1)[0].split("#", 1)[0].strip()
        target = target.rsplit("/", 1)[-1]
        if target.lower().endswith(".md"):
            target = target[:-3]
        if target:
            yield target, masked.count("\n", 0, m.start()) + 1


def contains_link(value) -> bool:
    if isinstance(value, str):
        return bool(LINK_RE.search(value))
    return False


def is_empty(value) -> bool:
    return value is None or value == "" or value == [] or value == {}


def kind_ok(value, kind: str) -> bool:
    if value is None:
        return True
    if kind == L:
        return isinstance(value, list)
    if kind == M:
        return isinstance(value, dict)
    return not isinstance(value, (list, dict))


def check_fields(rep, path, fm, schema, prefix=""):
    for field, kind in schema.items():
        full = prefix + field
        if field not in fm:
            rep.error(path, f"missing required field '{full}'")
            continue
        val = fm[field]
        if not kind_ok(val, kind):
            hint = ""
            if kind == S and isinstance(val, list) and val and isinstance(val[0], list):
                hint = ' (unquoted [[link]]? write it as "[[page]]")'
            rep.error(path, f"field '{full}' should be a {kind}, got {type(val).__name__}{hint}")


def lint_page(rep, path: Path, ptype: str, fm) -> None:
    if not isinstance(fm, dict):
        rep.error(path, "frontmatter is not a key/value map")
        return
    for k, v in list(fm.items()):
        if isinstance(v, (_dt.date, _dt.datetime)):
            fm[k] = v.isoformat()[:10]
    check_fields(rep, path, fm, {**COMMON, **SCHEMA[ptype]})

    if "type" in fm and fm["type"] != ptype:
        rep.error(path, f"type '{fm['type']}' does not match folder (expected '{ptype}')")
    pid = fm.get("id")
    if is_empty(pid):
        rep.error(path, "field 'id' is empty")
    elif str(pid) != path.stem:
        rep.error(path, f"id '{pid}' does not match file name '{path.stem}'")
    if is_empty(fm.get("name")):
        rep.warn(path, "field 'name' is empty")
    status = fm.get("status")
    if "status" in fm and status not in STATUSES:
        rep.error(path, f"status '{status}' must be one of: {', '.join(sorted(STATUSES))}")
    lr = fm.get("last_reviewed")
    if not is_empty(lr) and not DATE_RE.match(str(lr)):
        rep.error(path, f"last_reviewed '{lr}' is not a YYYY-MM-DD date")

    art_schema = ART_SCHEMA.get(ptype)
    if art_schema and isinstance(fm.get("art"), dict):
        check_fields(rep, path, fm["art"], art_schema, prefix="art.")
        for field, kind in ART_OPTIONAL.get(ptype, {}).items():
            if field in fm["art"] and not kind_ok(fm["art"][field], kind):
                rep.error(path, f"field 'art.{field}' should be a {kind}, got {type(fm['art'][field]).__name__}")
        parts = fm["art"].get("parts")
        if isinstance(parts, dict):
            for slot, opts in parts.items():
                if not isinstance(opts, list) or not opts:
                    rep.error(path, f"art.parts.{slot} should be a non-empty list of options (first = default)")

    if ptype == "character" and isinstance(fm.get("relationships"), list):
        for n, rel in enumerate(fm["relationships"], 1):
            if not isinstance(rel, dict) or "character" not in rel or "nature" not in rel:
                rep.error(path, f"relationships[{n}] must have 'character' and 'nature'")
            elif not is_empty(rel["character"]) and not contains_link(rel["character"]):
                rep.warn(path, f"relationships[{n}].character should be a \"[[link]]\"")

    if ptype == "character" and isinstance(fm.get("schedule"), list):
        for n, entry in enumerate(fm["schedule"], 1):
            if not isinstance(entry, dict) or "step" not in entry or "location" not in entry:
                rep.error(path, f"schedule[{n}] must have 'step' and 'location'")
            elif not isinstance(entry["step"], int):
                rep.error(path, f"schedule[{n}].step must be a whole number, got {entry['step']!r}")
    if ptype == "event":
        for field in ("step", "end_step"):
            v = fm.get(field)
            if not is_empty(v) and not (isinstance(v, int) and v >= 0):
                rep.error(path, f"'{field}' must be a whole step number, got {v!r}")
        if is_empty(fm.get("step")):
            rep.warn(path, "event has no 'step' yet, so the timeline can't place it")
        elif isinstance(fm.get("end_step"), int) and fm["end_step"] < fm["step"]:
            rep.error(path, "'end_step' is before 'step'")
    if isinstance(fm.get("loop_knowledge"), list):
        for n, entry in enumerate(fm["loop_knowledge"], 1):
            if not isinstance(entry, dict) or "unlock" not in entry or "how" not in entry:
                rep.error(path, f"loop_knowledge[{n}] must have 'unlock' and 'how'")

    for field in LINK_FIELDS & fm.keys():
        val = fm[field]
        items = val if isinstance(val, list) else [val]
        for item in items:
            if is_empty(item) or isinstance(item, (dict, list)):
                continue
            if not contains_link(item):
                rep.warn(path, f"'{field}' value {item!r} should be a \"[[link]]\"")


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description="Lint the design wiki.")
    ap.add_argument("--vault", type=Path, default=DEFAULT_VAULT, help="vault root (default: Wiki/AntiRoguelike)")
    ap.add_argument("--examples", action="store_true", help="lint templates/examples instead of wiki/")
    args = ap.parse_args(argv)

    vault = args.vault.resolve()
    wiki = vault / ("templates/examples" if args.examples else "wiki")
    if not wiki.is_dir():
        print(f"error: wiki folder not found: {wiki}", file=sys.stderr)
        return 2
    rep = Report(vault)

    # Collect pages
    pages: dict[str, list[Path]] = {}
    typed: list[tuple[Path, str]] = []
    texts: dict[Path, str] = {}
    for path in sorted(wiki.rglob("*.md")):
        rel = path.relative_to(wiki)
        pages.setdefault(path.stem, []).append(path)
        texts[path] = path.read_text(encoding="utf-8", errors="replace")
        if len(rel.parts) == 1:
            if path.stem not in SPECIAL_PAGES:
                rep.error(path, "page is not inside a type folder (" + ", ".join(f + "/" for f in FOLDER_TYPES) + ")")
            continue
        folder = rel.parts[0]
        if folder not in FOLDER_TYPES or len(rel.parts) > 2:
            rep.error(path, f"unexpected location; pages belong directly in one of: {', '.join(FOLDER_TYPES)}")
            continue
        typed.append((path, FOLDER_TYPES[folder]))

    # Duplicate names
    for name, paths in pages.items():
        if len(paths) > 1:
            rep.error(paths[0], f"duplicate page name '{name}' also at: " +
                      ", ".join(p.relative_to(vault).as_posix() for p in paths[1:]))
        if name != name.lower() or " " in name:
            rep.warn(paths[0], f"page name '{name}' should be lowercase-kebab-case")

    # Frontmatter
    ids: dict[str, Path] = {}
    for path, ptype in typed:
        try:
            fm_text, _, _ = split_frontmatter(texts[path])
            if fm_text is None:
                rep.error(path, "missing YAML frontmatter (file must start with '---')")
                continue
            fm = load_yaml(fm_text)
        except YamlError as exc:
            rep.error(path, f"invalid frontmatter: {exc}")
            continue
        lint_page(rep, path, ptype, fm)
        if isinstance(fm, dict) and not is_empty(fm.get("id")):
            pid = str(fm["id"])
            if pid in ids:
                rep.error(path, f"duplicate id '{pid}' (also in {ids[pid].relative_to(vault).as_posix()})")
            else:
                ids[pid] = path

    # Links
    known = set(pages)
    raw_names: set[str] = set()
    raw_dir = vault / "raw"
    if not args.examples and raw_dir.is_dir():
        raw_names = {p.stem for p in raw_dir.rglob("*.md")}
        for path, _ in typed:
            if path.stem in raw_names:
                rep.warn(path, f"page name '{path.stem}' collides with a raw file; Obsidian links may be ambiguous")
    resolvable = known | raw_names
    inbound: dict[str, set[str]] = {path.stem: set() for path, _ in typed}
    for path, text in texts.items():
        if path == wiki / "index.md":
            continue  # index links are checked below as index entries
        for target, line in extract_links(text):
            if target not in resolvable:
                hint = " (example pages must not be linked from the real wiki)" if target.startswith("example-") and not args.examples else ""
                rep.error(path, f"broken link [[{target}]]{hint}", line)
            elif target in inbound and target != path.stem and path.stem not in NON_SEMANTIC_SOURCES:
                inbound[target].add(path.stem)

    # Index
    index = wiki / "index.md"
    if not index.exists():
        rep.error(index, "index.md is missing")
    else:
        entries: dict[str, int] = {}
        for target, line in extract_links(texts[index]):
            if target in entries:
                rep.warn(index, f"[[{target}]] is listed more than once", line)
            entries.setdefault(target, line)
        for target, line in entries.items():
            if target not in known:
                rep.error(index, f"dead index entry [[{target}]]", line)
        for path, _ in typed:
            if path.stem not in entries:
                rep.error(path, "page is not listed in index.md")

    # Orphans
    for path, _ in typed:
        if not inbound[path.stem]:
            rep.warn(path, "orphan page: no inbound links from other pages")

    # Report
    counts: dict[str, int] = {}
    for _, ptype in typed:
        counts[ptype] = counts.get(ptype, 0) + 1
    breakdown = ", ".join(f"{counts.get(t, 0)} {t}" for t in FOLDER_TYPES.values())
    print(f"Wiki lint: {wiki.relative_to(REPO_ROOT).as_posix() if wiki.is_relative_to(REPO_ROOT) else wiki}")
    print(f"  {len(typed)} pages ({breakdown})")
    if rep.errors:
        print(f"\nERRORS ({len(rep.errors)})")
        for e in rep.errors:
            print(f"  - {e}")
    if rep.warnings:
        print(f"\nWARNINGS ({len(rep.warnings)})")
        for w in rep.warnings:
            print(f"  - {w}")
    verdict = "FAIL" if rep.errors else "OK"
    print(f"\nResult: {verdict} - {len(rep.errors)} errors, {len(rep.warnings)} warnings")
    return 1 if rep.errors else 0


if __name__ == "__main__":
    sys.exit(main())
