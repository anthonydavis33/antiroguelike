"""The world map scene (Game/anti-roguelike/scenes/areas/world_map.tscn), for the World tab.

Reads and writes only two things in it, as text, leaving the rest of the scene as it is:
  - the Tiles layer's cells (`tile_map_data`, Godot's packed format: a 2-byte version,
    then 12 bytes a cell: x, y (int16), source, atlas x, atlas y, alternative (uint16));
  - WorldMapRules' `places`: {id: {name, cell, scene, arrival}}, the tiles with their own area.
Also: the base areas of each terrain (`wild_areas`, from the scene or the script's
defaults), the game's area scenes and their doorways, and new areas made from a base
(an inherited scene, like sword_glade.tscn).
"""

import base64
import re
import struct
from pathlib import Path

TILE_RE = re.compile(r'(^\[node name="Tiles" type="TileMapLayer"[^\n]*\n(?:(?!\[)[^\n]*\n)*?)tile_map_data = PackedByteArray\("([^"]*)"\)', re.M)
PLACES_RE = re.compile(r'^places = \{(?:\}|\n((?:&"[^"]+": \{\n(?:"[^\n]*\n)*\},?\n)*)\})\n', re.M)
ID_RE = re.compile(r"^[a-z][a-z0-9_]*$")


def decode_cells(b64: str):
    """{(x, y): (atlas x, atlas y)} from a TileMapLayer's tile_map_data."""
    raw = base64.b64decode(b64) if b64 else b""
    cells = {}
    for i in range((len(raw) - 2) // 12):
        x, y, _src, ax, ay, _alt = struct.unpack_from("<hhHHHH", raw, 2 + i * 12)
        cells[(x, y)] = (ax, ay)
    return cells


def encode_cells(cells) -> str:
    out = bytearray(struct.pack("<H", 0))
    for (x, y), (ax, ay) in sorted(cells.items(), key=lambda kv: (kv[0][1], kv[0][0])):
        out += struct.pack("<hhHHHH", x, y, 0, ax, ay, 0)
    return base64.b64encode(bytes(out)).decode("ascii")


def parse_places(text: str):
    m = PLACES_RE.search(text)
    out = []
    if not m:
        return out
    for pm in re.finditer(r'^&"([^"]+)": \{\n(.*?)^\}', m.group(1) or "", re.M | re.S):
        body = pm.group(2)

        def val(key):
            v = re.search(r'^"%s": (.*?),?$' % key, body, re.M)
            return v.group(1) if v else ""
        cell = re.match(r"Vector2i\((-?\d+), (-?\d+)\)", val("cell"))
        out.append({"id": pm.group(1), "name": _unq(val("name")), "scene": _unq(val("scene")),
                    "arrival": val("arrival").lstrip("&").strip('"') or "world_map",
                    "cell": [int(cell.group(1)), int(cell.group(2))] if cell else [0, 0]})
    return out


def _unq(v):
    v = v.strip()
    if len(v) >= 2 and v[0] == v[-1] == '"':
        v = re.sub(r'\\(.)', r'\1', v[1:-1])
    return v


def _q(s):
    return '"%s"' % str(s).replace("\\", "\\\\").replace('"', '\\"')


def render_places(places) -> str:
    blocks = []
    for p in sorted(places, key=lambda p: p["id"]):
        blocks.append('&"%s": {\n"arrival": &%s,\n"cell": Vector2i(%d, %d),\n"name": %s,\n"scene": %s\n}' % (
            p["id"], _q(p.get("arrival") or "world_map"), int(p["cell"][0]), int(p["cell"][1]), _q(p["name"]), _q(p["scene"])))
    return ("places = {\n" + ",\n".join(blocks) + "\n}\n") if blocks else "places = {}\n"


def wild_areas(scene_text: str, script_text: str):
    """{terrain row: {name, scene}}: the scene's own value, else the script's default."""
    src = scene_text if re.search(r"^wild_areas = \{", scene_text, re.M) else script_text
    m = re.search(r"wild_areas[^=]*= \{(.*?)\n\}", src, re.S)
    out = {}
    for row, name, scene in re.findall(r'(\d+): \{"name": "([^"]*)", "scene": "([^"]*)"\}', m.group(1) if m else ""):
        out[int(row)] = {"name": name, "scene": scene}
    return out


def read(scene_text: str, script_text: str = ""):
    m = TILE_RE.search(scene_text)
    cells = decode_cells(m.group(2) if m else "")
    return {"cells": [{"x": x, "y": y, "ax": ax, "ay": ay} for (x, y), (ax, ay) in sorted(cells.items())],
            "places": parse_places(scene_text), "wild": wild_areas(scene_text, script_text)}


def write(scene_text: str, cells, places) -> str:
    """The scene with new tiles and places. cells: [{x, y, ax, ay}]."""
    seen = set()
    for p in places:
        if not ID_RE.match(p.get("id", "")):
            raise ValueError("A place id is lowercase words joined by _ (e.g. north_watch), not %r." % p.get("id"))
        if p["id"] in seen:
            raise ValueError("Two places are called %s." % p["id"])
        seen.add(p["id"])
        if not str(p.get("scene", "")).startswith("res://"):
            raise ValueError("%s needs an area scene." % p["id"])
    at = {}
    for p in places:
        c = tuple(p["cell"])
        if c in at:
            raise ValueError("%s and %s are both on tile %d, %d." % (at[c], p["id"], c[0], c[1]))
        at[c] = p["id"]
    data = {(int(c["x"]), int(c["y"])): (int(c["ax"]), int(c["ay"])) for c in cells}
    m = TILE_RE.search(scene_text)
    if not m:
        raise ValueError("The world map scene has no Tiles layer with tiles in it.")
    text = scene_text[:m.start(2)] + encode_cells(data) + scene_text[m.end(2):]
    pm = PLACES_RE.search(text)
    if pm:
        text = text[:pm.start()] + render_places(places) + text[pm.end():]
    else:
        hm = re.search(r'^hud = NodePath\("[^"]*"\)\n', text, re.M)
        if not hm:
            raise ValueError("Couldn't find the WorldMapRules node to put the places on.")
        text = text[:hm.end()] + render_places(places) + text[hm.end():]
    return text


# --- The game's areas ------------------------------------------------------------------

def areas(game: Path):
    """Area scenes a place can lead to: [{scene, name, location, doors, base}]."""
    out = []
    root = game / "scenes" / "areas"
    for p in sorted(root.rglob("*.tscn")):
        if p.stem in ("world_map",):
            continue
        text = p.read_text(encoding="utf-8")
        res = "res://" + p.relative_to(game).as_posix()
        name = re.search(r'^\[node name="([^"]+)"', text, re.M)
        loc = re.search(r'^location_id = "([^"]*)"', text, re.M)
        base = re.search(r'^\[node name="[^"]+" instance=ExtResource\("([^"]+)"\)\]', text, re.M)
        base_path = ""
        if base:
            bm = re.search(r'^\[ext_resource type="PackedScene"[^\n]*path="([^"]+)" id="%s"\]' % re.escape(base.group(1)), text, re.M)
            base_path = bm.group(1) if bm else ""
        doors = ["world_map"] + [d for d in re.findall(r'^id = &"([^"]+)"', text, re.M) if d != "world_map"]
        out.append({"scene": res, "name": name.group(1) if name else p.stem, "location": loc.group(1) if loc else "",
                    "doors": doors, "base": base_path, "file": p.relative_to(game).as_posix()})
    return out


def new_area_text(base_scene: str, node_name: str, location_id: str = "") -> str:
    """An area made from a base area (inherited scene), to dress in Godot."""
    out = ["[gd_scene format=3]", "", '[ext_resource type="PackedScene" path="%s" id="1_base"]' % base_scene, "",
           '[node name="%s" instance=ExtResource("1_base")]' % node_name, ""]
    if location_id:
        out += ['[node name="TurnManager" parent="."]', 'location_id = "%s"' % location_id, ""]
    return "\n".join(out)


def set_maw_tiles(maw_text: str, tiles) -> str:
    """MawFront.area_tiles {location id: tile}: when the demons reach each area."""
    m = re.search(r"^area_tiles = \{\n(.*?)^\}\n", maw_text, re.M | re.S)
    cur = dict(re.findall(r'^"([^"]+)": (Vector2i\(-?\d+, -?\d+\))', m.group(1), re.M)) if m else {}
    for loc, (x, y) in tiles.items():
        cur[loc] = "Vector2i(%d, %d)" % (x, y)
    block = "area_tiles = {\n" + ",\n".join('"%s": %s' % (k, v) for k, v in sorted(cur.items())) + "\n}\n"
    if m:
        return maw_text[:m.start()] + block + maw_text[m.end():]
    return maw_text.rstrip("\n") + "\n" + block
