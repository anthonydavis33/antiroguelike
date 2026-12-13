"""What the Design Editor's dropdowns offer, from everything the project already has, so
designers pick instead of type (and links always point at a real page).

    picks(vault, game) -> {
      "characters" | "locations" | "factions" | "quests" | "events":
          [{"id", "name", "wiki": bool, "pitch": "raw/..." or ""}],
      "roles": [str], "quest_types": [str], "location_kinds": [str],
      "items": [{"id", "name"}], "damage_types": [str],
      "tiles": [{"x", "y", "terrain", "place"}],
    }

A pitch that isn't in the wiki yet is offered under the id its wiki page will get (its
name, lowercased with dashes, without "Pitch-"), so a link written now still works after
Claude ingests it. link_warnings() says when a [[link]] points nowhere.
"""

import re
from pathlib import Path

import location_format
import pitch_format
import quest_format
import event_format
import world_format

ROLES = ["protagonist", "quest giver", "merchant", "townsperson", "companion", "quest target", "enemy", "boss"]
QUEST_TYPES = ["main", "side", "tutorial"]
TERRAINS = ["Village", "Mountains", "Forest", "Cave"]
LINK_RE = re.compile(r"\[\[([^\]|#]+)(?:[#|][^\]]*)?\]\]")


def slug(s):
    return re.sub(r"[^a-z0-9]+", "-", str(s).lower().replace("'", "")).strip("-")


def pitch_id(stem_or_name):
    return slug(re.sub(r"(?i)^pitch[-_ ]+|[-_ ]+pitch$", "", str(stem_or_name).strip()))


def _read(p: Path) -> str:
    return p.read_text(encoding="utf-8")


def _fm(text, key):
    m = re.search(r'^%s:\s*"?([^"\n#]*?)"?\s*(?:#.*)?$' % re.escape(key), text, re.M)
    return m.group(1).strip() if m else ""


def _wiki(vault: Path, folder: str):
    d = vault / "wiki" / folder
    out = {}
    for p in sorted(d.glob("*.md")) if d.exists() else []:
        text = _read(p)
        out[p.stem] = {"id": p.stem, "name": _fm(text, "name") or p.stem, "wiki": True, "pitch": "", "_text": text}
        if folder == "characters":
            out[p.stem]["role"] = _fm(text, "role")
    return out


def _merge(vault: Path, wiki: dict, pitch_dir: str, files, name_of):
    """Add pitches: each is its wiki page (whose sources list it) or a new id."""
    for p in files:
        rel = "raw/%s/%s" % (pitch_dir, p.relative_to(vault / "raw" / pitch_dir).as_posix())
        try:
            name = name_of(_read(p)) or p.stem
        except Exception:
            name = p.stem
        page = next((pid for pid, e in wiki.items() if rel in e.get("_text", "")), "")
        pid = page or (pitch_id(p.stem) if pitch_id(p.stem) in wiki else pitch_id(name) or pitch_id(p.stem))
        if pid in wiki:
            wiki[pid]["pitch"] = wiki[pid]["pitch"] or rel
        else:
            wiki[pid] = {"id": pid, "name": name, "wiki": False, "pitch": rel}
    return sorted(({k: v for k, v in e.items() if k != "_text"} for e in wiki.values()),
                  key=lambda e: (not e["wiki"], e["name"].lower()))


def _files(vault: Path, folder: str):
    d = vault / "raw" / folder
    return sorted(d.rglob("*.md")) if d.exists() else []


def picks(vault: Path, game: Path):
    chars = _wiki(vault, "characters")
    roles = set(ROLES) | {_fm(e["_text"], "role") for e in chars.values()} - {""}
    out = {
        "characters": _merge(vault, chars, "character-pitches", _files(vault, "character-pitches"),
                             lambda t: pitch_format.parse(t)["name"]),
        "locations": _merge(vault, _wiki(vault, "locations"), "Locations", _files(vault, "Locations"),
                            lambda t: location_format.parse(t)["name"]),
        "factions": _merge(vault, _wiki(vault, "factions"), "faction-pitches", _files(vault, "faction-pitches"),
                           lambda t: ""),
        "quests": _merge(vault, _wiki(vault, "quests"), "quest-pitches", _files(vault, "quest-pitches"),
                         lambda t: quest_format.parse(t)["name"]),
        "events": _merge(vault, _wiki(vault, "events"), "event-pitches", _files(vault, "event-pitches"),
                         lambda t: event_format.parse(t)["name"]),
        "roles": sorted(roles, key=lambda r: (r not in ROLES, ROLES.index(r) if r in ROLES else 0, r)),
        "quest_types": QUEST_TYPES,
        "location_kinds": location_format.KINDS,
        "items": [], "tiles": [],
    }
    for p in sorted((game / "data" / "items").glob("*.tres")) if (game / "data" / "items").exists() else []:
        m = re.search(r'^display_name = "([^"]*)"', _read(p), re.M)
        out["items"].append({"id": p.stem, "name": m.group(1) if m else p.stem})
    wm = game / "scenes" / "areas" / "world_map.tscn"
    if wm.exists():
        w = world_format.read(_read(wm))
        places = {tuple(p["cell"]): p["name"] for p in w["places"]}
        out["tiles"] = [{"x": c["x"], "y": c["y"], "terrain": TERRAINS[c["ay"]] if c["ay"] < len(TERRAINS) else "?",
                         "place": places.get((c["x"], c["y"]), "")} for c in sorted(w["cells"], key=lambda c: (c["y"], c["x"]))]
    return out


def link_warnings(label, value, kind, pk):
    """Warnings for [[links]] in value that aren't a known page or pitch of [kind]."""
    known = {e["id"]: e for e in pk.get(kind, [])}
    every = {e["id"] for k in ("characters", "locations", "factions", "quests", "events") for e in pk.get(k, [])}
    w = []
    for target in LINK_RE.findall(value or ""):
        t = target.strip()
        if t in known:
            continue
        if re.match(r"(?i)^pitch[-_ ]", t) and pitch_id(t) in known:
            w.append("%s: [[%s]] is the pitch's file name; link [[%s]] (its wiki id) instead." % (label, t, pitch_id(t)))
        elif t in every:
            w.append("%s: [[%s]] isn't one of the %s." % (label, t, kind))
        else:
            w.append("%s: nothing called [[%s]] yet (no wiki page or pitch). Pick from the list, or pitch it first." % (label, t))
    return w
