"""Design Editor: a small local app for writing dialogue, character pitches and items.

Four tabs: Dialogue (raw/dialogue-pitches), Characters (raw/character-pitches),
Items (the game's data/items/*.tres) and Timeline (every route, conversation and
quest on the steps of the day; dragging there edits the pitches and route files).

Run it from the repo root:
    python tools/dialogue_editor/dialogue_editor.py

It opens in your browser at http://127.0.0.1:8765. It reads and writes the markdown
files in Wiki/AntiRoguelike/raw/dialogue/ (the same format as
templates/pitches/dialogue-pitch.md), so files made with it and files written by hand
are interchangeable. Only Python 3.9+ is needed; nothing to install.

Options:
    --vault PATH     the Obsidian vault (default: Wiki/AntiRoguelike next to this repo's tools/)
    --dialogue PATH  the folder of dialogue files (default: the one you last picked in the
                     editor, else <vault>/raw/dialogue or <vault>/raw/dialogue-pitches)
    --game PATH      the Godot project whose items the Items tab edits (default: Game/anti-roguelike)
    --port N         port to use (default 8765; the next free one is used if it's taken)
    --no-browser     don't open the browser
"""

import argparse
import json
import os
import re
import sys
import threading
import webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlparse

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import dialogue_format as fmt  # noqa: E402
import event_format  # noqa: E402
import location_format  # noqa: E402
import world_format  # noqa: E402
import area_format  # noqa: E402
import picklists  # noqa: E402
import quest_format  # noqa: E402
import item_format  # noqa: E402
import pitch_format  # noqa: E402
import tags  # noqa: E402
import timeline  # noqa: E402

REPO = HERE.parent.parent
STATIC = HERE / "static"
# Any .md file name without folders in it. New files are named lowercase-with-dashes.
NAME_RE = re.compile(r'^[^/\\:*?"<>|.][^/\\:*?"<>|]*\.md$')
CONFIG = {"vault": REPO / "Wiki" / "AntiRoguelike", "dialogue": None, "routes": REPO / "Game" / "anti-roguelike" / "data" / "routes"}
# Your own choice of folder, remembered between runs. Not committed (each person's own).
SETTINGS = HERE / "settings.local.json"
GAME = REPO / "Game" / "anti-roguelike"
ITEM_ID_RE = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")


def dialogue_dir() -> Path:
    if CONFIG["dialogue"]:
        return CONFIG["dialogue"]
    raw = CONFIG["vault"] / "raw"
    for name in ("dialogue", "dialogue-pitches"):
        if (raw / name).is_dir():
            return raw / name
    return raw / "dialogue"


def find_vault(folder: Path):
    """The vault a dialogue folder belongs to: the nearest parent with wiki/ and raw/ in it."""
    for p in [folder, *folder.parents]:
        if (p / "wiki").is_dir() and (p / "raw").is_dir():
            return p
    return None


def set_folder(folder: Path, remember=True):
    folder = folder.resolve()
    CONFIG["dialogue"] = folder
    vault = find_vault(folder)
    if vault:
        CONFIG["vault"] = vault
        load_template()
    if remember:
        try:
            SETTINGS.write_text(json.dumps({"dialogue": str(folder)}, indent=2), encoding="utf-8")
        except OSError:
            pass


def load_settings():
    try:
        data = json.loads(SETTINGS.read_text(encoding="utf-8"))
        p = Path(data.get("dialogue", ""))
        if data.get("dialogue") and p.is_dir():
            set_folder(p, remember=False)
    except (OSError, ValueError):
        pass


def folder_info():
    d = dialogue_dir()
    return {"dialogue": str(d), "exists": d.is_dir(), "count": len(dialogue_files()),
            "vault": str(CONFIG["vault"]),
            "suggested": [str(p) for p in [CONFIG["vault"] / "raw" / "dialogue-pitches", CONFIG["vault"] / "raw" / "dialogue",
                                           CONFIG["vault"] / "templates" / "pitches" / "examples"] if p.is_dir()]}


def browse_folder(start: str):
    """Show the system's folder picker on this computer. Returns a path or ""."""
    import tkinter
    from tkinter import filedialog
    root = tkinter.Tk()
    root.withdraw()
    root.attributes("-topmost", True)
    try:
        return filedialog.askdirectory(initialdir=start or str(CONFIG["vault"]), title="Folder with your dialogue files", parent=root) or ""
    finally:
        root.destroy()


def _read(p: Path) -> str:
    return p.read_text(encoding="utf-8")


def load_template():
    t = CONFIG["vault"] / "templates" / "pitches" / "dialogue-pitch.md"
    if t.exists():
        fmt.load_template_prompts(_read(t))
    c = CONFIG["vault"] / "templates" / "pitches" / "character-pitch.md"
    if c.exists():
        pitch_format.load_template(_read(c))
    e = CONFIG["vault"] / "templates" / "pitches" / "event-pitch.md"
    if e.exists():
        event_format.load_template(_read(e))
    qt = CONFIG["vault"] / "templates" / "pitches" / "quest-pitch.md"
    if qt.exists():
        quest_format.load_template(_read(qt))
    lt = CONFIG["vault"] / "templates" / "pitches" / "location-pitch.md"
    if lt.exists():
        location_format.load_template(_read(lt))


# --- Characters tab: raw/character-pitches ------------------------------------------

def event_dir() -> Path:
    return CONFIG["vault"] / "raw" / "event-pitches"


def event_path(name: str):
    """A pitch file directly in raw/event-pitches, or None if the name is unsafe."""
    if not NAME_RE.match(name or ""):
        return None
    p = (event_dir() / name).resolve()
    return p if p.parent == event_dir().resolve() else None


def event_catalog():
    """Every event pitch, plus wiki event pages that have no pitch here."""
    evs = timeline.events(CONFIG["vault"])
    out = []
    pitch_files = {p.resolve(): p for p in event_dir().glob("*.md")} if event_dir().exists() else {}
    for e in evs:
        pitch = next((Path(f["path"]) for f in e["files"] if Path(f["path"]).resolve() in pitch_files), None)
        page = next((Path(f["path"]) for f in e["files"] if Path(f["path"]).parent.name == "events"), None)
        out.append({"id": e["id"], "name": e["name"], "step": e["step"], "location": e["location"],
                    "file": pitch.name if pitch else "", "page": str(page) if page else "", "summary": e.get("summary", "")})
    out.sort(key=lambda e: (e["step"] is None, e["step"] or 0, e["name"]))
    return {"events": out, "dir": str(event_dir()), "places": _pages("locations"), "template": event_format.template_info()}


def event_save(body):
    p = event_path(body.get("file", ""))
    if not p:
        return 400, {"error": "A file name ends in .md and has no folders or special characters, e.g. bandit-raid.md"}
    err = _changed_on_disk(p, body)
    if err:
        return 409, err
    doc = body.get("doc") or {}
    p.parent.mkdir(parents=True, exist_ok=True)
    with open(p, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(event_format.render(doc))
    _picks_cache["data"] = None
    note = ""
    # Its wiki page keeps the same step, so the timeline and the game agree.
    step = str(doc.get("step", "")).strip()
    for e in timeline.events(CONFIG["vault"]):
        if step.isdigit() and any(Path(f["path"]).resolve() == p.resolve() for f in e["files"]):
            for f in e["files"]:
                page = Path(f["path"])
                if page.parent.name == "events" and e["step"] != int(step):
                    new_text = timeline.set_event_step(_read(page), int(step))
                    with open(page, "w", encoding="utf-8", newline="\n") as fh:
                        fh.write(new_text)
                    note = " Its wiki page now says step %s too." % step
    return 200, {"file": p.name, "mtime": p.stat().st_mtime, "note": note + _export_note(p)}


_picks_cache = {"at": 0.0, "data": None}


def picks():
    """Everything the dropdowns offer (picklists.py), re-read at most every 2 seconds."""
    import time
    if _picks_cache["data"] is None or time.time() - _picks_cache["at"] > 2:
        _picks_cache["data"] = picklists.picks(CONFIG["vault"], GAME)
        _picks_cache["at"] = time.time()
    return _picks_cache["data"]


# --- Quests tab: raw/quest-pitches ---------------------------------------------------------

def quest_dir() -> Path:
    return CONFIG["vault"] / "raw" / "quest-pitches"


def quest_path(name: str):
    if not NAME_RE.match(name or ""):
        return None
    p = (quest_dir() / name).resolve()
    return p if p.parent == quest_dir().resolve() else None


def quest_catalog():
    out = []
    for p in sorted(quest_dir().glob("*.md")) if quest_dir().exists() else []:
        try:
            name = quest_format.parse(_read(p))["name"] or p.stem
        except Exception:
            name = p.stem
        out.append({"file": p.name, "name": name})
    return {"quests": out, "dir": str(quest_dir()), "template": quest_format.template_info(), "types": quest_format.TYPES}


def quest_save(body):
    p = quest_path(body.get("file", ""))
    if not p:
        return 400, {"error": "A file name ends in .md and has no folders or special characters, e.g. lost-dog.md"}
    err = _changed_on_disk(p, body)
    if err:
        return 409, err
    p.parent.mkdir(parents=True, exist_ok=True)
    with open(p, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(quest_format.render(body.get("doc") or {}))
    _picks_cache["data"] = None
    return 200, {"file": p.name, "mtime": p.stat().st_mtime}


def loc_dir() -> Path:
    return CONFIG["vault"] / "raw" / "Locations"


def loc_path(name: str):
    if not NAME_RE.match(name or ""):
        return None
    p = (loc_dir() / name).resolve()
    return p if p.parent == loc_dir().resolve() else None


def _slug(s):
    return re.sub(r"[^a-z0-9]+", "-", str(s).lower().replace("'", "")).strip("-")


def loc_pitches():
    """Location pitches, each with the wiki page it became (if any)."""
    out = []
    pages = {}
    for p in sorted((CONFIG["vault"] / "wiki" / "locations").glob("*.md")):
        pages[p.stem] = _read(p)
    for p in sorted(loc_dir().glob("*.md")) if loc_dir().exists() else []:
        try:
            doc = location_format.parse(_read(p))
        except Exception:
            doc = {"name": p.stem}
        rel = "raw/Locations/" + p.name
        page = next((pid for pid, text in pages.items() if rel in text), "")
        guess = _slug(re.sub(r"(?i)^pitch-|-pitch$", "", p.stem))
        out.append({"file": p.name, "name": doc.get("name") or p.stem, "page": page or (guess if guess in pages else ""),
                    "id": page or guess, "kind": doc.get("kind", ""), "mtime": p.stat().st_mtime})
    return out


def loc_save(body):
    p = loc_path(body.get("file", ""))
    if not p:
        return 400, {"error": "A file name ends in .md and has no folders or special characters, e.g. northwatch.md"}
    err = _changed_on_disk(p, body)
    if err:
        return 409, err
    p.parent.mkdir(parents=True, exist_ok=True)
    with open(p, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(location_format.render(body.get("doc") or {}))
    _picks_cache["data"] = None
    return 200, {"file": p.name, "mtime": p.stat().st_mtime}


# --- World tab: the world map scene ------------------------------------------------------

def world_scene() -> Path:
    return GAME / "scenes" / "areas" / "world_map.tscn"


def world_data():
    p = world_scene()
    w = world_format.read(_read(p), _read(GAME / "scripts" / "world" / "world_map.gd"))
    pitches = []
    for lp in loc_pitches():
        try:
            doc = location_format.parse(_read(loc_dir() / lp["file"]))
        except Exception:
            continue
        m = re.match(r"^\(?\s*(-?\d+)\s*,\s*(-?\d+)\s*\)?$", (doc.get("tile") or "").strip())
        if m:
            pitches.append({"name": lp["name"], "file": lp["file"], "id": lp["id"], "cell": [int(m.group(1)), int(m.group(2))]})
    maw = _read(GAME / "data" / "world" / "maw_front.tres")
    mc = re.search(r"^maw_cell = Vector2i\((-?\d+), (-?\d+)\)", maw, re.M)
    return {**w, "mtime": p.stat().st_mtime, "areas": world_format.areas(GAME), "pitches": pitches,
            "tileset": "/game/art/tilesets/world/world_tiles.png", "tile": 64,
            "rows": ["Village", "Mountains", "Forest", "Cave"], "maw": [int(mc.group(1)), int(mc.group(2))] if mc else None,
            "locations": _pages("locations")}


def world_save(body):
    p = world_scene()
    err = _changed_on_disk(p, body)
    if err:
        return 409, err
    areas = {a["scene"]: a for a in world_format.areas(GAME)}
    made = []
    # New areas first (made from a base area), so places can lead to them.
    for na in body.get("new_areas", []):
        aid = na.get("id", "")
        if not world_format.ID_RE.match(aid):
            return 400, {"error": "A new area's id is lowercase words joined by _ (e.g. north_watch)."}
        base = na.get("base", "")
        if base not in areas:
            return 400, {"error": "No base area %s." % base}
        f = GAME / "scenes" / "areas" / (aid + ".tscn")
        res = "res://scenes/areas/%s.tscn" % aid
        if f.exists():
            return 400, {"error": "%s already exists; pick it from the list instead." % res}
        loc = na.get("location", "")
        if loc and not re.match(r"^[a-z0-9-]+$", loc):
            return 400, {"error": "Bad wiki location id: %s" % loc}
        node = "".join(w.capitalize() for w in aid.split("_"))
        made.append((f, world_format.new_area_text(base, node, loc), res))
    try:
        text = world_format.write(_read(p), body.get("cells", []), body.get("places", []))
    except ValueError as e:
        return 400, {"error": str(e)}
    for f, t, _res in made:
        with open(f, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(t)
    with open(p, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(text)
    # When the demons reach each area depends on its tile (MawFront.area_tiles).
    areas = {a["scene"]: a for a in world_format.areas(GAME)}
    tiles = {}
    for pl in body.get("places", []):
        loc = areas.get(pl["scene"], {}).get("location", "")
        if loc and loc not in ("wild", "world-map"):
            tiles[loc] = tuple(pl["cell"])
    note = ""
    if tiles:
        mp = GAME / "data" / "world" / "maw_front.tres"
        old = _read(mp)
        new = world_format.set_maw_tiles(old, tiles)
        if new != old:
            with open(mp, "w", encoding="utf-8", newline="\n") as fh:
                fh.write(new)
            note = " The demons' timing follows the new tiles."
    if made:
        note += " New area%s: %s (dress %s in Godot)." % ("s" if len(made) > 1 else "", ", ".join(r for _, _, r in made), "them" if len(made) > 1 else "it")
    return 200, {**world_data(), "message": "Saved the world map." + note}


# --- Areas tab: inside an area scene ----------------------------------------------------

def _area_res(res):
    if not isinstance(res, str) or not res.startswith("res://scenes/areas/") or not res.endswith(".tscn") or ".." in res:
        raise ValueError("Not an area scene: %s" % res)
    if res.endswith("/world_map.tscn"):
        raise ValueError("The world map is edited in the World tab.")
    p = area_format.res_to_path(GAME, res)
    if not p.exists():
        raise ValueError("No such area: %s" % res)
    return p


def area_data(res):
    _area_res(res)
    a = area_format.read(GAME, res)
    places = {p["scene"]: p for p in world_format.read(_read(world_scene()))["places"]}
    a["place"] = places.get(res)
    a["areas"] = world_format.areas(GAME)
    return a


def area_save(body):
    res = body.get("scene", "")
    try:
        p = _area_res(res)
    except ValueError as e:
        return 400, {"error": str(e)}
    err = _changed_on_disk(p, body)
    if err:
        return 409, err
    try:
        text = area_format.write(GAME, res, body.get("terrain", []), body.get("props", []), body.get("exits", []),
                                 body.get("blocked"), body.get("sight"), body.get("buildings"))
    except ValueError as e:
        return 400, {"error": str(e)}
    with open(p, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(text)
    return 200, {**area_data(res), "message": "Saved %s. Reopen it in Godot to see it there." % res.replace("res://", "")}


def char_dir() -> Path:
    return CONFIG["vault"] / "raw" / "character-pitches"


def char_path(rel: str):
    """The pitch file at [rel] (e.g. "Enemies/Pitch-Warrior-Skeleton.md") inside the
    character folder, or None if the path is unsafe."""
    parts = rel.replace("\\", "/").split("/")
    if not rel or not NAME_RE.match(parts[-1]) or any(not p or p.startswith(".") or not re.match(r'^[^/\\:*?"<>|]+$', p) for p in parts):
        return None
    p = (char_dir() / Path(*parts)).resolve()
    return p if char_dir().resolve() in p.parents else None


def char_files():
    d = char_dir()
    out = []
    if d.exists():
        for p in sorted(d.rglob("*.md")):
            rel = p.relative_to(d).as_posix()
            try:
                name = pitch_format.parse(_read(p))["name"] or p.stem
            except Exception:
                name = p.stem
            out.append({"path": rel, "name": name, "folder": p.parent.relative_to(d).as_posix() if p.parent != d else ""})
    return out


def char_catalog():
    d = char_dir()
    folders = sorted({""} | {p.relative_to(d).as_posix() for p in d.rglob("*") if p.is_dir()}) if d.exists() else [""]
    return {"files": char_files(), "folders": folders, "dir": str(d), "template": pitch_format.template_info(),
            "damage_types": damage_types(), "items": [i["id"] for i in item_list()]}


# --- Items tab: the game's data/items/*.tres -----------------------------------------

def item_fields():
    return item_format.read_fields(_read(GAME / "scripts" / "items" / "item_data.gd"))


def item_file(item_id: str) -> Path:
    return GAME / "data" / "items" / (item_id + ".tres")


def item_list():
    fields, _ = item_fields()
    out = []
    for p in sorted((GAME / "data" / "items").glob("*.tres")):
        try:
            v = item_format.read_item(_read(p), fields)["values"]
        except Exception:
            v = {}
        out.append({"id": p.stem, "name": v.get("display_name") or p.stem, "icon": v.get("icon") or "",
                    "slot": v.get("slot") or "", "color": v.get("color")})
    return out


def _ids(folder: str, key: str):
    found = set()
    for p in (GAME / "data" / folder).glob("*.tres"):
        found |= set(re.findall(r'^%s = &"([^"]+)"' % key, _read(p), re.M))
    return sorted(found)


def damage_types():
    found = {"slashing", "piercing", "bludgeoning", "fire", "ice", "lightning"}
    for folder in ("items", "combat", "spells"):
        for key in ("damage_type", "shot_type"):
            found |= set(_ids(folder, key))
    return sorted(found)


def item_catalog():
    fields, slots = item_fields()
    spells = sorted(p.stem for p in (GAME / "data" / "spells").glob("*.tres"))
    images = sorted("res://" + p.relative_to(GAME).as_posix() for p in (GAME / "art" / "items").glob("*.png"))
    chars = _pages("characters")
    return {"items": item_list(), "fields": fields, "slots": slots, "spells": spells, "images": images,
            "damage_types": damage_types(), "kinds": _ids("combat", "kind"),
            "npcs": [c["id"] for c in chars], "places": [p["id"] for p in _pages("locations")]}


def item_warnings(values):
    spells = {p.stem for p in (GAME / "data" / "spells").glob("*.tres")}
    return item_format.check(values, spells, GAME)


def _frontmatter_name(p: Path) -> str:
    m = re.search(r"^name:\s*\"?([^\"\n]+)\"?\s*$", _read(p), re.M)
    return m.group(1).strip() if m else p.stem


def _pages(folder: str):
    d = CONFIG["vault"] / "wiki" / folder
    if not d.exists():
        return []
    out = []
    for p in sorted(d.glob("*.md")):
        page = {"id": p.stem, "name": _frontmatter_name(p)}
        if folder == "characters":
            # quest_giver: true marks the people you talk to (wiki character pages).
            page["quest_giver"] = bool(re.search(r"^quest_giver:\s*true\s*$", _read(p), re.M | re.I))
        out.append(page)
    return out


def dialogue_files():
    d = dialogue_dir()
    return sorted(d.glob("*.md")) if d.exists() else []


def build_index():
    """Everything the pickers offer: other conversations' lines and choices, pages, and
    the facts, flags, items, moods and places already used somewhere."""
    files = {}
    found = {"fact": set(), "flag": set(), "item": set(), "mood": set(tags.MOODS), "place": set()}
    speakers = set()
    for p in dialogue_files():
        try:
            doc = fmt.parse(_read(p))
        except Exception as e:  # keep going; the file is shown with an error
            files[p.stem] = {"title": p.stem, "error": str(e), "lines": {}}
            continue
        lines = {}
        for line in doc["lines"]:
            first = line["speakers"][0] if line["speakers"] else {"name": "", "text": ""}
            lines[line["id"]] = {
                "speaker": first.get("name", ""),
                "text": first.get("text", ""),
                "choices": [c["text"] for c in line["choices"]],
            }
            for sp in line["speakers"]:
                if sp.get("name"):
                    speakers.add(sp["name"])
        files[p.stem] = {"title": doc["title"], "lines": lines}
        for t, _ in fmt._all_terms(doc):
            for k, v in (t.get("values") or {}).items():
                typ = tags.FIELD_TYPES.get(t.get("tag"), {}).get(k)
                if typ in found and v:
                    found[typ].add(v)
        for line in doc["lines"]:
            for o in line["options"]:
                if o["key"] == "mood" and isinstance(o["value"], str) and o["value"]:
                    found["mood"].add(o["value"])
    # Route notes ("opens the shop") are places on an NPC's route.
    route_notes = []
    rd = CONFIG["routes"]
    if rd.exists():
        for p in sorted(rd.glob("*.tres")):
            m = re.search(r"notes = \{(.*?)\}", _read(p), re.S)
            if m:
                for note in re.findall(r'"([^"]+)"', m.group(1)):
                    if "placeholder" not in note:
                        found["place"].add(note)
                        route_notes.append({"name": note, "where": p.stem.replace("__", ": ")})
    chars, quests, places = _pages("characters"), _pages("quests"), _pages("locations")
    return {
        "files": files,
        "npcs": chars,
        "quests": quests,
        "links": chars + quests + places,
        "events": [{"id": e["id"], "name": e["name"]} for e in timeline.events(CONFIG["vault"])],
        "locations": places,
        "markers": game_places(),
        "route_notes": route_notes,
        "speakers": sorted(speakers),
        "suggest": {k: sorted(v) for k, v in found.items()},
    }


def game_places():
    """Named spots in the game's areas (PlaceMarker nodes in the scenes), for
    "when seth reaches" and "npc at". Each: {"name", "where": area, "aliases"}."""
    out = []
    scenes = CONFIG["routes"].parent.parent / "scenes"
    if not scenes.exists():
        return out
    for p in sorted(scenes.rglob("*.tscn")):
        text = _read(p)
        if "place_marker.gd" not in text:
            continue
        for block in re.split(r"\n(?=\[node )", text):
            m = re.search(r'^place_name = "((?:[^"\\]|\\.)*)"', block, re.M)
            if m:
                al = re.search(r'^aliases = PackedStringArray\((.*)\)', block, re.M)
                out.append({"name": m.group(1), "where": p.stem,
                            "aliases": re.findall(r'"([^"]+)"', al.group(1)) if al else []})
    return out


# --- Timeline ----------------------------------------------------------------------

# Edits made on the timeline, newest last: {"path", "before", "after", "what"}.
TIMELINE_UNDO = []


def placeholder_dir() -> Path:
    return GAME / "data" / "dialogue" / "placeholders"


def routes_dir() -> Path:
    return GAME / "data" / "routes"


def _exporter_module():
    """export_dialogue, reading and writing the folders this editor uses."""
    import export_dialogue
    export_dialogue.use_folders(CONFIG["vault"], GAME)
    return export_dialogue


def timeline_data():
    export_dialogue = _exporter_module()
    ex = export_dialogue.Exporter()
    sources = [(p, False) for p in dialogue_files()]
    if placeholder_dir().exists():
        sources += [(p, True) for p in sorted(placeholder_dir().glob("*.md"))]
    chars = {export_dialogue.npc_id(c["id"]): c["name"] for c in _pages("characters")}
    quests = {}
    for p in sorted((CONFIG["vault"] / "wiki" / "quests").glob("*.md")):
        m = re.search(r'^step_estimate:\s*"?([^"\n]*)"?\s*$', _read(p), re.M)
        quests[p.stem] = {"name": _frontmatter_name(p) or p.stem, "step_estimate": m.group(1) if m else ""}
    data = timeline.build(GAME, sources, lambda n: ex.speaker(n)["npc"], chars, quests,
                          world_events=timeline.events(CONFIG["vault"]))
    data["undo"] = TIMELINE_UNDO[-1]["what"] if TIMELINE_UNDO else ""
    return data


def locations_data():
    """The Locations tab: who is in each place, when, and their conversations."""
    data = timeline_data()
    pitches = {}
    for f in char_files():
        pitches.setdefault(f["name"].lower(), f["path"])
    chars = []
    for p in sorted((CONFIG["vault"] / "wiki" / "characters").glob("*.md")):
        text = _read(p)
        name = _frontmatter_name(p)
        home = re.search(r'^home_location:\s*"?(\[\[[^\]]+\]\])?', text, re.M)
        role = re.search(r'^role:\s*"?([^"\n]*)', text, re.M)
        pic = GAME / "art" / "characters" / p.stem / "idle_south.png"
        chars.append({"id": p.stem, "name": name, "home_location": timeline._link_id(home.group(1)) if home and home.group(1) else "",
                      "schedule": timeline.schedule(text), "role": role.group(1).strip() if role else "",
                      "pitch": pitches.get(name.lower(), ""),
                      "picture": "/game/art/characters/%s/idle_south.png" % p.stem if pic.exists() else ""})
    locs = []
    for p in sorted((CONFIG["vault"] / "wiki" / "locations").glob("*.md")):
        kind = re.search(r'^kind:\s*"?([^"\n]*)', _read(p), re.M)
        locs.append({"id": p.stem, "name": _frontmatter_name(p), "kind": kind.group(1).strip() if kind else ""})
    import export_dialogue
    view = timeline.locations_view(data, chars, locs, export_dialogue.npc_id)
    view["warnings"] = data["warnings"]
    # Pitches: on their place, or a place of their own until Claude makes its wiki page.
    pitches = loc_pitches()
    for lp in pitches:
        pl = next((x for x in view["places"] if x["id"] == lp["id"]), None)
        if pl is None:
            pl = {"id": lp["id"], "name": lp["name"], "kind": lp["kind"], "area": "", "people": [], "wiki": False,
                  "events": [], "demons_at": None}
            view["places"].append(pl)
        pl["pitch"] = lp["file"]
    view["places"].sort(key=lambda pl: (not pl["people"] and not pl.get("pitch") and not pl.get("wiki"), pl["name"].lower()))
    view["pitch_template"] = location_format.template_info()
    view["kinds"] = location_format.KINDS
    view["wiki_places"] = locs
    return view


def _timeline_file(path: str, folders):
    """A file the timeline may change: inside one of [param folders], or None."""
    try:
        p = Path(path).resolve()
    except (OSError, ValueError):
        return None
    if not p.exists() or not any(f.resolve() in p.parents for f in folders if f.exists()):
        return None
    return p


def timeline_edit(body):
    """Apply one drag from the timeline. Returns (http code, reply)."""
    kind = body.get("kind")
    if kind == "window":
        p = _timeline_file(body.get("path", ""), [dialogue_dir(), placeholder_dir()])
        if p is None or p.suffix != ".md":
            return 400, {"error": "That conversation file isn't in the dialogue folder."}
    elif kind == "event":
        return _timeline_event_edit(body)
    elif kind in ("wait", "note", "presence"):
        p = _timeline_file(str(routes_dir() / body.get("file", "")), [routes_dir()])
        if p is None or p.suffix != ".tres":
            return 400, {"error": "No such route file: %s" % body.get("file", "")}
    else:
        return 400, {"error": "Unknown change."}
    if _changed_on_disk(p, {"mtime": body.get("mtime")}):
        return 409, {"error": "%s changed on disk since the timeline was loaded (your partner, git, Godot or another tab). "
                              "The timeline now shows the new version; make your change again." % p.name,
                     "conflict": True, "timeline": timeline_data()}
    before = _read(p)
    try:
        if kind == "window":
            w = body.get("window")
            after = timeline.set_window(before, body.get("line", ""), w)
            what = "%s%s: %s" % (p.stem, " / " + body["line"] if body.get("line") else "",
                                  "steps %d–%d" % tuple(w) if w else "any time")
        elif kind == "presence":
            until = body.get("until")
            until = -1 if until in (None, "", -1) else int(until)
            after = timeline.set_presence(before, int(body.get("from") or 0), until, body.get("requires", ""))
            what = "%s: here %s%s" % (p.stem, "steps %d–%s" % (int(body.get("from") or 0), "end of day" if until < 0 else until),
                                       ", only if " + body["requires"].strip() if body.get("requires", "").strip() else "")
        elif kind == "wait":
            after = timeline.set_wait(before, int(body["index"]), int(body["delta"]))
            what = "%s: wait %+d steps" % (p.stem, int(body["delta"]))
        else:
            route = timeline.parse_route(before)
            new_index = timeline.route_index_for_step(route, int(body["step"]))
            after = timeline.move_note(before, int(body["index"]), new_index)
            what = "%s: note moved to route step %d" % (p.stem, new_index)
    except (ValueError, KeyError, TypeError) as e:
        return 400, {"error": str(e)}
    if after == before:
        return 200, {"timeline": timeline_data(), "message": "Nothing changed."}
    with open(p, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(after)
    TIMELINE_UNDO.append({"files": [(p, before, after)], "what": what})
    del TIMELINE_UNDO[:-50]
    msg = "Saved: " + what + "." + _export_note(p)
    return 200, {"timeline": timeline_data(), "message": msg}


def timeline_undo():
    if not TIMELINE_UNDO:
        return 400, {"error": "Nothing to undo."}
    last = TIMELINE_UNDO[-1]
    for p, _before, after in last["files"]:
        if not p.exists() or _read(p) != after:
            TIMELINE_UNDO.clear()
            return 409, {"error": "%s changed since then (another tab, your partner or git), so it can't be undone here." % p.name,
                         "timeline": timeline_data()}
    TIMELINE_UNDO.pop()
    for p, before, _after in last["files"]:
        with open(p, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(before)
    return 200, {"timeline": timeline_data(), "message": "Undone: " + last["what"] + "." + _export_note(last["files"][0][0])}


def _timeline_event_edit(body):
    """Move a world event: its wiki page and its pitch together. Conversations tied to it
    (before/after event) follow, since the game's dialogue is re-exported."""
    ev = next((e for e in timeline.events(CONFIG["vault"]) if e["id"] == body.get("id")), None)
    if ev is None:
        return 400, {"error": "No such event: %s" % body.get("id")}
    try:
        step = int(body["step"])
    except (KeyError, ValueError, TypeError):
        return 400, {"error": "Give the event a step."}
    seen = {f["path"]: f["mtime"] for f in body.get("files", [])}
    changes = []
    for f in ev["files"]:
        p = Path(f["path"])
        if p.resolve() in [x.resolve() for x, _, _ in changes]:
            continue
        if abs(seen.get(f["path"], f["mtime"]) - p.stat().st_mtime) > 0.001:
            return 409, {"error": "%s changed on disk since the timeline was loaded (your partner, git or another tab). "
                                  "The timeline now shows the new version; move it again." % p.name,
                         "conflict": True, "timeline": timeline_data()}
        before = _read(p)
        try:
            changes.append((p, before, timeline.set_event_step(before, step)))
        except ValueError as e:
            return 400, {"error": "%s: %s" % (p.name, e)}
    changes = [c for c in changes if c[1] != c[2]]
    if not changes:
        return 200, {"timeline": timeline_data(), "message": "Nothing changed."}
    for p, _before, after in changes:
        with open(p, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(after)
    what = "%s moved to step %d" % (ev["name"], step)
    TIMELINE_UNDO.append({"files": changes, "what": what})
    del TIMELINE_UNDO[:-50]
    names = " and ".join("its wiki page" if p.parent.name == "events" else "its pitch" for p, _, _ in changes)
    return 200, {"timeline": timeline_data(), "message": "Saved: %s (%s).%s" % (what, names, _export_note(changes[0][0]))}


def _export_note(p: Path) -> str:
    """Re-export the game's dialogue after a conversation (or a route's 'only if') changed."""
    if p.suffix not in (".md", ".tres"):
        return ""
    try:
        _exporter_module().export()
        return " Sent to the game."
    except Exception as e:  # the edit itself worked
        return " (The game export failed: %s)" % e


def file_index():
    return {f: set(info["lines"].keys()) for f, info in build_index()["files"].items()}


def wiki_pages():
    """Page ids by kind, to check links against."""
    chars = {p["id"] for p in _pages("characters")}
    quests = {p["id"] for p in _pages("quests")}
    places = {p["id"] for p in _pages("locations")}
    return {"npc": chars, "quest": quests, "link": chars | quests | places,
            "event": {e["id"] for e in timeline.events(CONFIG["vault"])}}


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def _send(self, code, body, ctype="application/json; charset=utf-8"):
        data = body if isinstance(body, bytes) else json.dumps(body).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(data)

    def _body(self):
        n = int(self.headers.get("Content-Length") or 0)
        return json.loads(self.rfile.read(n) or b"{}")

    def do_GET(self):
        url = urlparse(self.path)
        q = parse_qs(url.query)
        if url.path == "/api/catalog":
            return self._send(200, {**tags.catalog(), **build_index(), "folder": folder_info()})
        if url.path == "/api/folder":
            return self._send(200, folder_info())
        if url.path == "/api/files":
            return self._send(200, [{"name": p.name, "title": fmt.parse(_read(p))["title"]} for p in dialogue_files()])
        if url.path == "/api/file":
            name = (q.get("name") or [""])[0]
            p = dialogue_dir() / name
            if not NAME_RE.match(name) or not p.exists():
                return self._send(404, {"error": "No such file: %s" % name})
            doc = fmt.parse(_read(p))
            return self._send(200, {"name": name, "doc": doc, "mtime": p.stat().st_mtime,
                                    "warnings": fmt.check(doc, file_index(), wiki_pages())})
        if url.path == "/api/chars":
            return self._send(200, char_catalog())
        if url.path == "/api/char":
            rel = (q.get("path") or [""])[0]
            p = char_path(rel)
            if not p or not p.exists():
                return self._send(404, {"error": "No such pitch: %s" % rel})
            doc = pitch_format.parse(_read(p))
            return self._send(200, {"path": rel, "doc": doc, "mtime": p.stat().st_mtime,
                                    "markdown": pitch_format.render(doc), "warnings": pitch_format.check(doc, picks())})
        if url.path == "/api/items":
            return self._send(200, item_catalog())
        if url.path == "/api/timeline":
            return self._send(200, timeline_data())
        if url.path == "/api/events":
            return self._send(200, event_catalog())
        if url.path == "/api/event":
            name = (q.get("file") or [""])[0]
            p = event_path(name)
            if not p or not p.exists():
                return self._send(404, {"error": "No such event pitch: %s" % name})
            doc = event_format.parse(_read(p))
            return self._send(200, {"file": name, "doc": doc, "mtime": p.stat().st_mtime,
                                    "markdown": event_format.render(doc), "warnings": event_format.check(doc, picks())})
        if url.path == "/api/location":
            name = (q.get("file") or [""])[0]
            p = loc_path(name)
            if not p or not p.exists():
                return self._send(404, {"error": "No such location pitch: %s" % name})
            doc = location_format.parse(_read(p))
            return self._send(200, {"file": name, "doc": doc, "mtime": p.stat().st_mtime,
                                    "markdown": location_format.render(doc), "warnings": location_format.check(doc, picks())})
        if url.path == "/api/world":
            return self._send(200, world_data())
        if url.path == "/api/picks":
            _picks_cache["data"] = None
            return self._send(200, picks())
        if url.path == "/api/quests":
            return self._send(200, quest_catalog())
        if url.path == "/api/quest":
            name = (q.get("file") or [""])[0]
            p = quest_path(name)
            if not p or not p.exists():
                return self._send(404, {"error": "No such quest pitch: %s" % name})
            doc = quest_format.parse(_read(p))
            return self._send(200, {"file": name, "doc": doc, "mtime": p.stat().st_mtime,
                                    "markdown": quest_format.render(doc), "warnings": quest_format.check(doc, picks())})
        if url.path == "/api/areas":
            return self._send(200, {"areas": world_format.areas(GAME), "props": area_format.prop_catalog(GAME)})
        if url.path == "/api/area":
            try:
                return self._send(200, area_data(q.get("scene", [""])[0]))
            except ValueError as e:
                return self._send(400, {"error": str(e)})
        if url.path == "/api/locations":
            return self._send(200, locations_data())
        if url.path == "/api/item":
            item_id = (q.get("id") or [""])[0]
            p = item_file(item_id)
            if not ITEM_ID_RE.match(item_id) or not p.exists():
                return self._send(404, {"error": "No such item: %s" % item_id})
            fields, _ = item_fields()
            it = item_format.read_item(_read(p), fields)
            return self._send(200, {"id": item_id, **it, "mtime": p.stat().st_mtime, "warnings": item_warnings(it["values"])})
        if url.path.startswith("/game/"):
            # Item pictures, for the Items tab. Only .png files inside the game folder.
            p = (GAME / url.path[len("/game/"):]).resolve()
            if p.suffix.lower() != ".png" or GAME.resolve() not in p.parents or not p.exists():
                return self._send(404, b"not found", "text/plain")
            return self._send(200, p.read_bytes(), "image/png")
        # Static files
        rel = "index.html" if url.path in ("/", "") else url.path.lstrip("/")
        p = (STATIC / rel).resolve()
        if STATIC not in p.parents or not p.exists():
            return self._send(404, b"not found", "text/plain")
        ctype = {".html": "text/html", ".js": "text/javascript", ".css": "text/css", ".svg": "image/svg+xml"}.get(p.suffix, "application/octet-stream")
        return self._send(200, p.read_bytes(), ctype + "; charset=utf-8")

    def do_POST(self):
        url = urlparse(self.path)
        body = self._body()
        if url.path == "/api/folder":
            path = body.get("path", "")
            if body.get("browse"):
                path = browse_folder(str(dialogue_dir()))
                if not path:
                    return self._send(200, {**folder_info(), "cancelled": True})
            p = Path(path).expanduser()
            if not path or not p.is_dir():
                return self._send(400, {"error": "That folder doesn't exist: %s" % path})
            set_folder(p)
            return self._send(200, folder_info())
        if url.path == "/api/render":
            doc = body.get("doc") or {}
            return self._send(200, {"markdown": fmt.render_doc(doc), "warnings": fmt.check(doc, file_index(), wiki_pages())})
        if url.path == "/api/new":
            title = body.get("title") or "Untitled"
            return self._send(200, {"doc": fmt.new_doc(title)})
        if url.path == "/api/parse":
            return self._send(200, {"doc": fmt.parse(body.get("markdown", ""))})
        if url.path == "/api/save":
            name = body.get("name", "")
            if not NAME_RE.match(name):
                return self._send(400, {"error": "A file name ends in .md and has no folders or special characters in it, e.g. trina-lost-dog-dialogue.md"})
            d = dialogue_dir()
            d.mkdir(parents=True, exist_ok=True)
            p = d / name
            if p.exists() and not body.get("force"):
                known = body.get("mtime")
                if known is None:
                    return self._send(409, {"error": "%s already exists. Open it instead, or pick another name." % name})
                if abs(p.stat().st_mtime - float(known)) > 0.001:
                    return self._send(409, {"error": "%s changed on disk since you opened it (your partner, git, or another window). Save anyway to overwrite it, or reopen it to see the other version." % name, "conflict": True})
            text = fmt.render_doc(body.get("doc") or {})
            with open(p, "w", encoding="utf-8", newline="\n") as fh:
                fh.write(text)
            # Keep the game's copy (data/dialogue/dialogue.json) up to date.
            exported = ""
            try:
                data, _ = _exporter_module().export()
                exported = "Sent %d conversations to the game." % len(data["conversations"])
            except Exception as e:  # saving still worked
                exported = "Saved, but the game export failed: %s" % e
            return self._send(200, {"name": name, "mtime": p.stat().st_mtime, "exported": exported})
        if url.path == "/api/char/render":
            doc = body.get("doc") or {}
            return self._send(200, {"markdown": pitch_format.render(doc), "warnings": pitch_format.check(doc, picks())})
        if url.path == "/api/char/new":
            return self._send(200, {"doc": pitch_format.new_doc(body.get("name") or "")})
        if url.path == "/api/char/save":
            rel = body.get("path", "")
            p = char_path(rel)
            if not p:
                return self._send(400, {"error": "A file name ends in .md and has no special characters in it, e.g. Enemies/Pitch-Warrior-Skeleton.md"})
            err = _changed_on_disk(p, body)
            if err:
                return self._send(409, err)
            p.parent.mkdir(parents=True, exist_ok=True)
            with open(p, "w", encoding="utf-8", newline="\n") as fh:
                fh.write(pitch_format.render(body.get("doc") or {}))
            _picks_cache["data"] = None
            return self._send(200, {"path": rel, "mtime": p.stat().st_mtime})
        if url.path == "/api/world/save":
            return self._send(*world_save(body))
        if url.path == "/api/area/save":
            return self._send(*area_save(body))
        if url.path == "/api/location/render":
            doc = body.get("doc") or {}
            return self._send(200, {"markdown": location_format.render(doc), "warnings": location_format.check(doc, picks())})
        if url.path == "/api/location/new":
            return self._send(200, {"doc": location_format.new_doc(body.get("name") or "")})
        if url.path == "/api/location/save":
            return self._send(*loc_save(body))
        if url.path == "/api/quest/render":
            doc = body.get("doc") or {}
            return self._send(200, {"markdown": quest_format.render(doc), "warnings": quest_format.check(doc, picks())})
        if url.path == "/api/quest/new":
            return self._send(200, {"doc": quest_format.new_doc(body.get("name") or "")})
        if url.path == "/api/quest/save":
            return self._send(*quest_save(body))
        if url.path == "/api/event/render":
            doc = body.get("doc") or {}
            return self._send(200, {"markdown": event_format.render(doc), "warnings": event_format.check(doc, picks())})
        if url.path == "/api/event/new":
            return self._send(200, {"doc": event_format.new_doc(body.get("name") or "")})
        if url.path == "/api/event/save":
            return self._send(*event_save(body))
        if url.path == "/api/timeline/edit":
            return self._send(*timeline_edit(body))
        if url.path == "/api/timeline/undo":
            return self._send(*timeline_undo())
        if url.path == "/api/item/check":
            return self._send(200, {"warnings": item_warnings(body.get("values") or {})})
        if url.path == "/api/item/save":
            item_id = body.get("id", "")
            if not ITEM_ID_RE.match(item_id):
                return self._send(400, {"error": "An item id is lowercase words joined by dashes, e.g. dented-helmet. It's the file name, and what loot and dialogue use."})
            p = item_file(item_id)
            err = _changed_on_disk(p, body)
            if err:
                return self._send(409, err)
            fields, _ = item_fields()
            old = _read(p) if p.exists() else None
            text = item_format.write_item(body.get("values") or {}, fields, old)
            with open(p, "w", encoding="utf-8", newline="\n") as fh:
                fh.write(text)
            return self._send(200, {"id": item_id, "mtime": p.stat().st_mtime, "warnings": item_warnings(body.get("values") or {})})
        return self._send(404, {"error": "unknown"})


def _changed_on_disk(p: Path, body):
    """An error if saving would overwrite a file the editor didn't open, or one that
    changed since it was opened (unless "force")."""
    if not p.exists() or body.get("force"):
        return None
    known = body.get("mtime")
    if known is None:
        return {"error": "%s already exists. Open it instead, or pick another name." % p.name}
    if abs(p.stat().st_mtime - float(known)) > 0.001:
        return {"error": "%s changed on disk since you opened it (your partner, git, or another window). Save anyway to overwrite it, or reopen it to see the other version." % p.name, "conflict": True}
    return None


def main():
    ap = argparse.ArgumentParser(description="Design Editor for Antiroguelike: dialogue, characters and items.")
    ap.add_argument("--vault", type=Path)
    ap.add_argument("--dialogue", type=Path)
    ap.add_argument("--game", type=Path)
    ap.add_argument("--port", type=int, default=8765)
    ap.add_argument("--no-browser", action="store_true")
    a = ap.parse_args()
    if a.game:
        global GAME
        GAME = a.game.resolve()
    if a.vault:
        CONFIG["vault"] = a.vault.resolve()
    load_template()
    if a.dialogue:
        set_folder(a.dialogue, remember=False)
    elif not a.vault:
        load_settings()
    server = None
    for port in range(a.port, a.port + 20):
        try:
            server = ThreadingHTTPServer(("127.0.0.1", port), Handler)
            break
        except OSError:
            continue
    if server is None:
        sys.exit("No free port found from %d." % a.port)
    url = "http://127.0.0.1:%d/" % server.server_address[1]
    print("Design Editor running at %s" % url)
    print("Dialogue files: %s" % dialogue_dir())
    print("Close this window (or press Ctrl+C) to stop it.")
    if not a.no_browser:
        threading.Timer(0.5, lambda: webbrowser.open(url)).start()
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
