"""An area scene (Game/anti-roguelike/scenes/areas/**.tscn), for the Areas tab.

What the editor changes, as text, leaving everything else in the scene as it is:
  - terrain: the TerrainPaint layer's 32px cells (the Ground layer's edge tiles are
    rebuilt from it by GroundAutotiler whenever the scene loads, in game and in Godot);
  - props: instances of scenes/props/**.tscn under Actors (add, move, remove);
  - doorways: AreaExit nodes (add, change, remove).
People, Seth, Interactables and everything else are shown, not changed.

An inherited area (made from a base, like sword_glade from forest) shows the base's
terrain, props and doorways; props and doorways it adds are its own, and painting
its terrain writes an override of the base's TerrainPaint in it.
"""

import re
from pathlib import Path

from world_format import decode_cells, encode_cells

CELL = 64     # a movement cell
PAINT = 32    # a terrain paint cell
PROP_OFFSET = (32, 48)  # where a prop stands in its cell (centre, near the bottom)
NODE_HDR = re.compile(r"^\[node (.*)\]$", re.M)
TERRAIN_NAMES = {
    "stillbrook_terrain_paint.tres": ["Grass", "Dirt", "Cobblestone", "Water"],
    "cave_terrain_paint.tres": ["Floor", "Rock"],
}


def _attr(hdr, key):
    m = re.search(r'\b%s="([^"]*)"' % key, hdr)
    return m.group(1) if m else ""


def _inst(hdr):
    m = re.search(r'instance=ExtResource\("([^"]+)"\)', hdr)
    return m.group(1) if m else ""


def nodes(text):
    """[{name, type, parent, instance, hdr, body, start, end}] in file order; start..end
    is the whole block (header to the next section)."""
    out = []
    secs = [m.start() for m in re.finditer(r"^\[", text, re.M)] + [len(text)]
    for i, start in enumerate(secs[:-1]):
        line_end = text.index("\n", start) if "\n" in text[start:] else len(text)
        line = text[start:line_end]
        m = NODE_HDR.match(line)
        if not m:
            continue
        hdr = m.group(1)
        out.append({"name": _attr(hdr, "name"), "type": _attr(hdr, "type"), "parent": _attr(hdr, "parent"),
                    "instance": _inst(hdr), "hdr": hdr, "body": text[line_end + 1:secs[i + 1]],
                    "start": start, "end": secs[i + 1]})
    return out


def ext_resources(text):
    """{id: (type, path)}"""
    return {m.group(3): (m.group(1), m.group(2)) for m in re.finditer(
        r'^\[ext_resource type="([^"]+)"[^\n]*?path="([^"]+)"[^\n]*?id="([^"]+)"\]', text, re.M)}


def _prop(body, key):
    m = re.search(r"^%s = (.*)$" % re.escape(key), body, re.M)
    return m.group(1) if m else None


def _vec(v, default=(0, 0)):
    m = re.match(r"Vector2i?\(([-\d.e]+), ([-\d.e]+)\)", v or "")
    return (float(m.group(1)), float(m.group(2))) if m else default


def _rect(v):
    m = re.match(r"Rect2i\((-?\d+), (-?\d+), (-?\d+), (-?\d+)\)", v or "")
    return [int(x) for x in m.groups()] if m else [0, 0, 1, 1]


def _str(v):
    if v is None:
        return ""
    v = v.strip()
    if v.startswith("&"):
        v = v[1:]
    if len(v) >= 2 and v[0] == v[-1] == '"':
        v = re.sub(r"\\(.)", r"\1", v[1:-1])
    return v


def _q(s):
    return '"%s"' % str(s).replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")


def res_to_path(game: Path, res: str) -> Path:
    return game / res[len("res://"):]


# --- The props you can place --------------------------------------------------------------

def prop_catalog(game: Path):
    out = []
    for p in sorted((game / "scenes" / "props").rglob("*.tscn")):
        text = p.read_text(encoding="utf-8")
        ns = nodes(text)
        if not ns:
            continue
        root = ns[0]
        ext = ext_resources(text)
        tex = next((path for t, path in ext.values() if t == "Texture2D" and not path.endswith("_n.png")), "")
        if not tex:
            continue
        off = _vec(_prop(root["body"], "offset"))
        groups = re.search(r"groups=\[([^\]]*)\]", root["hdr"])
        g = re.findall(r'"([^"]+)"', groups.group(1)) if groups else []
        out.append({"scene": "res://" + p.relative_to(game).as_posix(), "node": root["name"],
                    "name": _str(_prop(root["body"], "metadata/inspect_name")) or root["name"],
                    "texture": tex, "offset": list(off), "centered": _prop(root["body"], "centered") != "false",
                    "solid": "solid" in g, "blocks_sight": "blocks_sight" in g,
                    "group": p.parent.name if p.parent.name != "props" else ""})
    return out


# --- Reading an area ------------------------------------------------------------------------

def _tileset_terrains(game: Path, paint_res: str):
    """Terrain swatches from the paint tile set: [{id, name, color}]."""
    path = res_to_path(game, paint_res)
    text = path.read_text(encoding="utf-8") if path.exists() else ""
    names = TERRAIN_NAMES.get(path.name, [])
    w = re.search(r'"width": (\d+)', text)
    data = re.search(r'"data": PackedByteArray\(([^)]*)\)', text)
    count = len(re.findall(r"^(\d+):0/0 = 0$", text, re.M))
    out = []
    px = [int(x) for x in data.group(1).split(", ")[: int(w.group(1)) * 4]] if (w and data) else []
    for i in range(count):
        col = "#888"
        if px and (i * PAINT + PAINT // 2) * 4 + 3 < len(px):
            o = (i * PAINT + PAINT // 2) * 4
            col = "#%02x%02x%02x" % tuple(px[o:o + 3])
        out.append({"id": i, "name": names[i] if i < len(names) else "Terrain %d" % i, "color": col})
    return out


def _ground_tiles(game: Path, ground_res: str):
    """Edge tiles of the ground tile set: [{tex, x, y, key: "nw,ne,sw,se"}] (GroundAutotiler's lookup)."""
    path = res_to_path(game, ground_res)
    if not path.exists():
        return []
    text = path.read_text(encoding="utf-8")
    ext = ext_resources(text)
    out = []
    for m in re.finditer(r'^\[sub_resource type="TileSetAtlasSource"[^\n]*\]\n((?:(?!\[)[^\n]*\n)*)', text, re.M):
        body = m.group(1)
        tex = re.search(r'^texture = ExtResource\("([^"]+)"\)', body, re.M)
        if not tex:
            continue
        tex_path = ext.get(tex.group(1), ("", ""))[1]
        tiles = {}
        for coords, corner, v in re.findall(r"^(\d+:\d+)/0/terrains_peering_bit/(\w+_corner) = (\d+)$", body, re.M):
            tiles.setdefault(coords, {})[corner] = int(v)
        sets = dict(re.findall(r"^(\d+:\d+)/0/terrain_set = (\d+)$", body, re.M))
        for coords, bits in tiles.items():
            if sets.get(coords, "0") != "0" or len(bits) < 4:
                continue
            x, y = (int(c) for c in coords.split(":"))
            out.append({"tex": tex_path, "x": x, "y": y, "key": "%d,%d,%d,%d" % (
                bits["top_left_corner"], bits["top_right_corner"], bits["bottom_left_corner"], bits["bottom_right_corner"])})
    return out


def read(game: Path, res: str, _own=True):
    path = res_to_path(game, res)
    text = path.read_text(encoding="utf-8")
    ext = ext_resources(text)
    ns = nodes(text)
    root = ns[0] if ns else {"hdr": "", "instance": ""}
    base_res = ext.get(root.get("instance", ""), ("", ""))[1] if root.get("instance") else ""
    area = read(game, base_res, False) if base_res else {
        "terrain": {}, "buildings": {}, "has_buildings": False, "props": [], "others": [], "exits": [], "terrains": [], "ground": [],
        "fallback": 0, "blocked": [], "sight": [], "paint_tileset": "", "ground_tileset": "", "location": ""}
    if base_res:
        for k in ("props", "others", "exits"):
            for it in area[k]:
                it["base"] = True
    for n in ns:
        if n["name"] in ("TerrainPaint", "BuildingPaint") and n["parent"] == ".":
            field = "terrain" if n["name"] == "TerrainPaint" else "buildings"
            if field == "buildings":
                area["has_buildings"] = True
            data = _prop(n["body"], "tile_map_data")
            if data:
                cells = decode_cells(_str(data.replace("PackedByteArray(", "").rstrip(")")))
                area[field] = {k: v[0] for k, v in cells.items()}
            ts = _prop(n["body"], "tile_set")
            if ts and n["name"] == "TerrainPaint":
                area["paint_tileset"] = ext[re.search(r'"([^"]+)"', ts).group(1)][1]
        if n["name"] == "Ground" and n["parent"] == ".":
            ts = _prop(n["body"], "tile_set")
            if ts:
                area["ground_tileset"] = ext[re.search(r'"([^"]+)"', ts).group(1)][1]
            fb = _prop(n["body"], "fallback_terrain")
            if fb is not None:
                area["fallback"] = int(fb)
            for key, field in (("blocked_terrains", "blocked"), ("sight_blocking_terrains", "sight")):
                bl = _prop(n["body"], key)
                if bl is not None:
                    area[field] = _int_list(bl)
        if n["name"] == "TurnManager" and n["parent"] == ".":
            loc = _prop(n["body"], "location_id")
            if loc is not None:
                area["location"] = _str(loc)
    for n in ns:
        scr = re.search(r'^script = ExtResource\("([^"]+)"\)', n["body"], re.M)
        scr_path = ext.get(scr.group(1), ("", ""))[1] if scr else ""
        if scr_path.endswith("/area_exit.gd"):
            b = n["body"]
            area["exits"].append({"node": n["name"], "id": _str(_prop(b, "id")) or "world_map",
                                  "cells": _rect(_prop(b, "cells")), "direction": [int(v) for v in _vec(_prop(b, "direction"), (0, 1))],
                                  "arrive": [int(v) for v in _vec(_prop(b, "arrive_cell"))],
                                  "target_scene": _str(_prop(b, "target_scene")) or "res://scenes/areas/world_map.tscn",
                                  "target_arrival": _str(_prop(b, "target_arrival")),
                                  "description": _str(_prop(b, "description"))})
            continue
        if n["parent"] != "Actors":
            continue
        pos = _vec(_prop(n["body"], "position"))
        inst = ext.get(n["instance"], ("", ""))[1] if n["instance"] else ""
        if inst.startswith("res://scenes/props/"):
            area["props"].append({"node": n["name"], "scene": inst, "x": pos[0], "y": pos[1]})
        elif not _prop(n["body"], "position") and any(p["node"] == n["name"] for p in area["props"]):
            continue  # an override of a base prop with no move
        else:
            kind = "seth" if inst.endswith("/seth.tscn") else ("thing" if scr_path.endswith("interactable.gd") else
                                                              "person" if scr_path else "other")
            label = _str(_prop(n["body"], "display_name")) or _str(_prop(n["body"], "npc_id")) or n["name"]
            existing = next((o for o in area["others"] if o["node"] == n["name"]), None)
            if existing:
                existing.update({"x": pos[0], "y": pos[1]})
            else:
                area["others"].append({"node": n["name"], "x": pos[0], "y": pos[1], "kind": kind, "label": label})
    if _own:
        area["terrains"] = _tileset_terrains(game, area["paint_tileset"]) if area["paint_tileset"] else []
        area["ground"] = _ground_tiles(game, area["ground_tileset"]) if area["ground_tileset"] else []
        area["terrain"] = [{"x": x, "y": y, "t": t} for (x, y), t in sorted(area["terrain"].items())]
        area["buildings"] = [{"x": x, "y": y, "t": t} for (x, y), t in sorted(area["buildings"].items())]
        area["base"] = base_res
        area["scene"] = res
        area["name"] = root.get("name", path.stem) if root else path.stem
        area["mtime"] = path.stat().st_mtime
    return area


# --- Writing an area ------------------------------------------------------------------------

def _set_line(body, key, value):
    """Set (or remove, if value is None) `key = value` in a node body."""
    pat = re.compile(r"^%s = .*\n" % re.escape(key), re.M)
    if value is None:
        return pat.sub("", body, count=1)
    line = "%s = %s\n" % (key, value)
    if pat.search(body):
        return pat.sub(lambda _m: line, body, count=1)
    trail = len(body) - len(body.rstrip("\n"))
    core = body.rstrip("\n")
    return (core + "\n" if core else "") + line + "\n" * max(trail - 1, 1)


def _add_ext(text, typ, path, used_ids):
    ext = ext_resources(text)
    for i, (t, p) in ext.items():
        if p == path:
            return text, i
    stem = re.sub(r"[^a-z0-9]+", "_", Path(path).stem.lower())
    n = 1
    while "%d_%s" % (n, stem) in used_ids or "%d_%s" % (n, stem) in ext:
        n += 1
    new_id = "%d_%s" % (n, stem)
    used_ids.add(new_id)
    line = '[ext_resource type="%s" path="%s" id="%s"]\n' % (typ, path, new_id)
    last = list(re.finditer(r"^\[ext_resource [^\n]*\]\n", text, re.M))
    if last:
        at = last[-1].end()
        return text[:at] + line + text[at:], new_id
    first = text.index("\n") + 1
    return text[:first] + "\n" + line + text[first:], new_id


def _vec_s(x, y):
    def f(v):
        v = float(v)
        return ("%d" % v) if v == int(v) else repr(v)
    return "Vector2(%s, %s)" % (f(x), f(y))


def _int_list(v):
    return [int(x) for x in re.findall(r"-?\d+", v.split("(", 1)[-1])] if "(" in v else []


def _int_array(vals):
    return "Array[int]([%s])" % ", ".join(str(int(v)) for v in sorted(set(vals)))


def _set_node_prop(text, node_name, key, value):
    """Set key on a direct child of the root, adding an override node in an inherited scene."""
    ns = nodes(text)
    n = next((x for x in ns if x["name"] == node_name and x["parent"] == "."), None)
    if n is None:
        if value is None:
            return text
        return _insert(text, ns[0]["end"], '[node name="%s" parent="."]\n%s = %s\n\n' % (node_name, key, value))
    block = text[n["start"]:n["end"]]
    hdr_end = block.index("\n") + 1
    body = _set_line(block[hdr_end:], key, value)
    if not body.strip() and "type=" not in n["hdr"] and "instance=" not in n["hdr"]:
        return text[:n["start"]] + text[n["end"]:]
    return text[:n["start"]] + block[:hdr_end] + body + text[n["end"]:]


def write(game: Path, res: str, terrain, props, exits, blocked=None, sight=None, buildings=None) -> str:
    """The scene text with new terrain [{x,y,t}], own props [{node?, scene, x, y}] and own
    doorways [{node?, id, cells, direction, arrive, target_scene, target_arrival, description}]."""
    path = res_to_path(game, res)
    text = path.read_text(encoding="utf-8")
    cur = read(game, res)
    ns = nodes(text)
    root = ns[0]
    inherited = bool(cur["base"])
    used_ids = set()

    ids = [e.get("id", "") for e in cur["exits"] if e.get("base")] + [e["id"] for e in exits]
    for e in exits:
        if not re.match(r"^[a-z][a-z0-9_]*$", e.get("id", "")):
            raise ValueError("A doorway's id is lowercase words joined by _ (e.g. north_gate), not %r." % e.get("id"))
    dup = {i for i in ids if ids.count(i) > 1}
    if dup:
        raise ValueError("Two doorways are called %s." % ", ".join(sorted(dup)))
    for p in props:
        if not str(p.get("scene", "")).startswith("res://scenes/props/") or not res_to_path(game, p["scene"]).exists():
            raise ValueError("No prop %s." % p.get("scene"))

    # Which own nodes stay, by name.
    own_props = {p["node"]: p for p in cur["props"] if not p.get("base")}
    own_exits = {e["node"]: e for e in cur["exits"] if not e.get("base")}
    keep_props = {p["node"]: p for p in props if p.get("node") in own_props}
    keep_exits = {e["node"]: e for e in exits if e.get("node") in own_exits}
    gone = set(own_props) - set(keep_props) | (set(own_exits) - set(keep_exits))

    # Rebuild the node section by section (from the end, so offsets stay right).
    pieces = []
    pos = 0
    for n in ns:
        under = n["parent"].split("/")
        is_gone = (n["parent"] == "Actors" and n["name"] in gone) or (n["parent"] == "." and n["name"] in gone) or \
            (len(under) >= 2 and under[0] == "Actors" and under[1] in gone) or (n["parent"] in gone)
        pieces.append(text[pos:n["start"]])
        block = text[n["start"]:n["end"]]
        if is_gone:
            pos = n["end"]
            continue
        hdr_end = block.index("\n") + 1
        hdr, body = block[:hdr_end], block[hdr_end:]
        if n["parent"] == "Actors" and n["name"] in keep_props:
            p, was = keep_props[n["name"]], own_props[n["name"]]
            if (float(p["x"]), float(p["y"])) != (float(was["x"]), float(was["y"])):
                body = _set_line(body, "position", _vec_s(p["x"], p["y"]))
        if n["name"] in keep_exits and n["parent"] == "." and _exit_changed(keep_exits[n["name"]], own_exits[n["name"]]):
            body = _exit_body(body, keep_exits[n["name"]])
        pieces.append(hdr + body)
        pos = n["end"]
    pieces.append(text[pos:])
    text = "".join(pieces)

    # Painted layers: terrain (32px) and buildings (64px: floor 0, door 1). In an
    # inherited area they're an override of the base's layer, kept only if it differs.
    base = read(game, cur["base"]) if inherited else None
    for cells, node, field in ((terrain, "TerrainPaint", "terrain"), (buildings, "BuildingPaint", "buildings")):
        if cells is None or _terrain_key(cells) == _terrain_key(cur[field]):
            continue
        if field == "buildings" and not cur["has_buildings"]:
            raise ValueError("This area has no BuildingPaint layer to paint houses on (add one in Godot, like Stillbrook's).")
        value = 'PackedByteArray("%s")' % _encode_terrain(cells)
        if inherited and _terrain_key(cells) == _terrain_key(base[field]):
            value = None
        text = _set_node_prop(text, node, "tile_map_data", value)

    # Which terrains block walking and sight (GroundAutotiler), only if changed.
    base_ground = base if inherited else {"blocked": [], "sight": []}
    for vals, key, field in ((blocked, "blocked_terrains", "blocked"), (sight, "sight_blocking_terrains", "sight")):
        if vals is None or sorted(set(vals)) == sorted(set(cur[field])):
            continue
        if inherited:  # an override: none needed when it matches the base
            same = sorted(set(vals)) == sorted(set(base_ground[field]))
            value = None if same else _int_array(vals)
        else:  # the default is an empty list
            value = _int_array(vals) if vals else None
        text = _set_node_prop(text, "Ground", key, value)

    # New props, after the last node under Actors (or Actors itself).
    taken = {n["name"] for n in nodes(text) if n["parent"] == "Actors"} | {p["node"] for p in cur["props"]} | {o["node"] for o in cur["others"]}
    adds = []
    for p in props:
        if p.get("node") in own_props:
            continue
        text, eid = _add_ext(text, "PackedScene", p["scene"], used_ids)
        base_name = _prop_node_name(game, p["scene"])
        name, i = base_name, 1
        while name in taken:
            i += 1
            name = "%s%d" % (base_name, i)
        taken.add(name)
        adds.append('[node name="%s" parent="Actors" instance=ExtResource("%s")]\nposition = %s\n\n' % (name, eid, _vec_s(p["x"], p["y"])))
    if adds:
        ns3 = nodes(text)
        under = [n for n in ns3 if n["parent"] == "Actors" or n["parent"].startswith("Actors/")]
        anchor = under[-1] if under else next((n for n in ns3 if n["name"] == "Actors" and n["parent"] == "."), ns3[0])
        at = _after(text, anchor)
        text = _insert(text, at, "".join(adds))

    # New doorways, at the end of the nodes.
    new_exits = [e for e in exits if e.get("node") not in own_exits]
    if new_exits:
        text, sid = _add_ext(text, "Script", "res://scripts/world/area_exit.gd", used_ids)
        seth = "Actors/Seth"
        names = {n["name"] for n in nodes(text) if n["parent"] == "."} | {e["node"] for e in cur["exits"]}
        blocks = []
        for e in new_exits:
            name = "Exit" + "".join(w.capitalize() for w in e["id"].split("_"))
            while name in names:
                name += "2"
            names.add(name)
            body = 'script = ExtResource("%s")\nplayer = NodePath("../%s")\nturn_manager = NodePath("../TurnManager")\n\n' % (sid, seth)
            blocks.append('[node name="%s" type="Node2D" parent="." node_paths=PackedStringArray("player", "turn_manager")]\n%s' % (name, _exit_body(body, e)))
        ns4 = nodes(text)
        at = ns4[-1]["end"] if ns4 else len(text)
        m = re.search(r"^\[editable path=", text, re.M)
        if m and m.start() < at:
            at = m.start()
        text = _insert(text, at, "".join(blocks))
    # Props no longer used drop their scene reference; the file ends as it did.
    for eid, (typ, path_) in ext_resources(text).items():
        if typ == "PackedScene" and path_.startswith("res://scenes/props/") and 'ExtResource("%s")' % eid not in text:
            text = re.sub(r'^\[ext_resource [^\n]*id="%s"\]\n' % re.escape(eid), "", text, flags=re.M)
    orig = path.read_text(encoding="utf-8")
    ends = len(orig) - len(orig.rstrip("\n"))
    return text.rstrip("\n") + "\n" * max(ends, 1)


def _terrain_key(terrain):
    return sorted((int(c["x"]), int(c["y"]), int(c["t"])) for c in terrain)


EXIT_KEYS = ("id", "cells", "direction", "arrive", "target_scene", "target_arrival", "description")


def _exit_changed(new, old):
    return any(list(new.get(k) or []) != list(old.get(k) or []) if isinstance(old.get(k), list) else (new.get(k) or "") != (old.get(k) or "")
               for k in EXIT_KEYS)


def _insert(text, at, blocks):
    """Put node blocks at [at], each separated by a blank line."""
    before = text[:at]
    if before and not before.endswith("\n\n"):
        before = before.rstrip("\n") + "\n\n"
    after = text[at:]
    if not after:
        blocks = blocks.rstrip("\n") + "\n"
    return before + blocks + after


def _after(text, node):
    return node["end"]


def _encode_terrain(terrain):
    return encode_cells({(int(c["x"]), int(c["y"])): (int(c["t"]), 0) for c in terrain})


def _exit_body(body, e):
    rect = e.get("cells") or [0, 0, 1, 1]
    d = e.get("direction") or [0, 1]
    a = e.get("arrive") or [0, 0]
    body = _set_line(body, "id", None if e["id"] == "world_map" else "&%s" % _q(e["id"]))
    body = _set_line(body, "cells", "Rect2i(%d, %d, %d, %d)" % tuple(int(v) for v in rect))
    body = _set_line(body, "direction", None if list(d) == [0, 1] else "Vector2i(%d, %d)" % (int(d[0]), int(d[1])))
    body = _set_line(body, "arrive_cell", None if list(a) == [0, 0] else "Vector2i(%d, %d)" % (int(a[0]), int(a[1])))
    ts = e.get("target_scene") or "res://scenes/areas/world_map.tscn"
    body = _set_line(body, "target_scene", None if ts == "res://scenes/areas/world_map.tscn" else _q(ts))
    body = _set_line(body, "target_arrival", "&%s" % _q(e["target_arrival"]) if e.get("target_arrival") else None)
    body = _set_line(body, "description", _q(e["description"]) if e.get("description") else None)
    return body


def _prop_node_name(game, scene_res):
    text = res_to_path(game, scene_res).read_text(encoding="utf-8")
    ns = nodes(text)
    return ns[0]["name"] if ns else Path(scene_res).stem.title().replace("_", "")
