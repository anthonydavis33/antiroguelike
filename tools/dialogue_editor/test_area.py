"""Tests for area_format.py (the Areas tab): reading and writing area scenes.
Works on a copy of the game's scenes, never the real ones.

    python tools/dialogue_editor/test_area.py
"""
import shutil
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import area_format as af  # noqa: E402

GAME = Path(__file__).resolve().parents[2] / "Game" / "anti-roguelike"
fails = 0


def check(ok, what):
    global fails
    if not ok:
        fails += 1
    print(("ok   " if ok else "FAIL ") + what)


def own(a):
    return [p for p in a["props"] if not p.get("base")], [e for e in a["exits"] if not e.get("base")]


tmp = Path(tempfile.mkdtemp())
try:
    shutil.copytree(GAME / "scenes", tmp / "scenes")
    shutil.copytree(GAME / "art" / "tilesets", tmp / "art" / "tilesets")
    FOREST, GLADE, TOWN = "res://scenes/areas/wild/forest.tscn", "res://scenes/areas/wild/sword_glade.tscn", "res://scenes/areas/stillbrook.tscn"

    # Reading
    for res in (FOREST, GLADE, TOWN, "res://scenes/areas/first_cave.tscn", "res://scenes/areas/wild/mountains.tscn"):
        a = af.read(tmp, res)
        p, e = own(a)
        text = af.res_to_path(tmp, res).read_text(encoding="utf-8")
        check(af.write(tmp, res, a["terrain"], p, e, a["blocked"], a["sight"]) == text, "unchanged %s is written back byte for byte" % res[19:])
    f = af.read(tmp, FOREST)
    check(len(f["terrain"]) == 864 and [t["name"] for t in f["terrains"]] == ["Grass", "Dirt", "Cobblestone", "Water"], "forest terrain and its kinds")
    check(len(f["ground"]) > 0 and all(len(g["key"].split(",")) == 4 for g in f["ground"]), "the edge tiles' corners")
    check({e["id"] for e in f["exits"]} == {"world_map", "north", "west", "east"}, "forest doorways")
    town = af.read(tmp, TOWN)
    check({"Veronica", "Trina"} <= {o["label"] for o in town["others"]} and town["blocked"] == [3], "people shown, water blocks in town")
    g = af.read(tmp, GLADE)
    check(g["base"] == FOREST and [p["node"] for p in g["props"] if not p.get("base")] == ["OldTree"], "the glade's own prop, the rest from the base")
    check(any(o["kind"] == "thing" for o in g["others"]), "the sword in the tree is a thing, not a prop")
    cat = af.prop_catalog(tmp)
    check({"Pine tree", "Boulders", "Well"} <= {c["name"] for c in cat} and next(c for c in cat if c["name"] == "Pine tree")["blocks_sight"], "the props you can place")

    # Editing the forest: paint, move, remove, add, doorway, blocking.
    p, e = own(f)
    terrain = [dict(c) for c in f["terrain"]]
    for c in terrain:
        if 6 <= c["x"] <= 9 and 14 <= c["y"] <= 17:
            c["t"] = 3
    terrain.append({"x": 40, "y": 0, "t": 0})
    pine = next(x for x in p if x["node"] == "PineTree")
    pine["x"], pine["y"] = 160, 176
    p = [x for x in p if x["node"] != "PineTree2"] + [{"scene": "res://scenes/props/well.tscn", "x": 672, "y": 240}]
    e.append({"id": "to_town", "cells": [3, 11, 2, 1], "direction": [0, 1], "arrive": [3, 10],
              "target_scene": TOWN, "target_arrival": "world_map", "description": "A track to town."})
    text = af.write(tmp, FOREST, terrain, p, e, [3], [])
    af.res_to_path(tmp, FOREST).write_text(text, encoding="utf-8")
    f2 = af.read(tmp, FOREST)
    names = {x["node"] for x in f2["props"]}
    check(sum(1 for c in f2["terrain"] if c["t"] == 3) == 16 and len(f2["terrain"]) == 865, "painted a pond and a new cell")
    check(next(x for x in f2["props"] if x["node"] == "PineTree")["x"] == 160 and "PineTree2" not in names and "Well" in names, "moved, removed and added props")
    check('[node name="Well" parent="Actors" instance=ExtResource("1_well")]' in text and 'path="res://scenes/props/well.tscn" id="1_well"' in text, "a new prop brings its scene in")
    d = next(x for x in f2["exits"] if x["id"] == "to_town")
    check(d["target_scene"] == TOWN and d["target_arrival"] == "world_map" and d["cells"] == [3, 11, 2, 1] and d["node"] == "ExitToTown", "a new doorway")
    check(f2["blocked"] == [3], "water blocks walking here now")
    p2, e2 = own(f2)
    e2 = [x for x in e2 if x["id"] != "north"]
    t3 = af.write(tmp, FOREST, f2["terrain"], p2, e2, None, None)
    check('id = &"north"' not in t3 and 'name="ExitNorth"' not in t3, "a doorway removed")
    t4 = af.write(tmp, FOREST, f2["terrain"], p2, [dict(x, id="north_gate") if x["id"] == "north" else x for x in own(f2)[1]], None, None)
    check('id = &"north_gate"' in t4 and t4.count("[node") == text.count("[node"), "a doorway renamed in place")

    # The glade: painting overrides the base only here; back to the base leaves no override.
    g_text = af.res_to_path(tmp, GLADE).read_text(encoding="utf-8")
    gp, ge = own(af.read(tmp, GLADE))
    gt = [dict(c, t=2) if c["y"] == 4 else c for c in af.read(tmp, GLADE)["terrain"]]
    t5 = af.write(tmp, GLADE, gt, gp + [{"scene": "res://scenes/props/boulders.tscn", "x": 992, "y": 560}], ge, None, None)
    check('[node name="TerrainPaint" parent="."]' in t5 and "Boulders" in t5 and "\n\n[node name=\"Boulders" in t5, "the glade overrides its ground and adds a prop")
    af.res_to_path(tmp, GLADE).write_text(t5, encoding="utf-8")
    g2 = af.read(tmp, GLADE)
    gp2, ge2 = own(g2)
    back = af.write(tmp, GLADE, af.read(tmp, FOREST)["terrain"], [x for x in gp2 if x["node"] == "OldTree"], ge2, None, None)
    check(back == g_text, "the glade back as it was")

    # Houses (Stillbrook's BuildingPaint): a new 3x3 one with a door; only that line changes.
    t_text = af.res_to_path(tmp, TOWN).read_text(encoding="utf-8")
    tp, te = own(town)
    houses = town["buildings"] + [{"x": x, "y": y, "t": 1 if (x, y) == (15, 16) else 0} for x in (14, 15, 16) for y in (14, 15, 16)]
    t6 = af.write(tmp, TOWN, town["terrain"], tp, te, None, None, houses)
    changed = [a for a, b in zip(t_text.splitlines(), t6.splitlines()) if a != b]
    check(len(changed) == 1 and changed[0].startswith("tile_map_data") and len(t6.splitlines()) == len(t_text.splitlines()), "a new house changes only the building layer")
    af.res_to_path(tmp, TOWN).write_text(t6, encoding="utf-8")
    check(len(af.read(tmp, TOWN)["buildings"]) == len(town["buildings"]) + 9, "the house reads back")
    try:
        af.write(tmp, FOREST, af.read(tmp, FOREST)["terrain"], *own(af.read(tmp, FOREST)), None, None, [{"x": 1, "y": 1, "t": 0}])
        check(False, "refused: houses where there's no building layer")
    except ValueError:
        check(True, "refused: houses where there's no building layer")

    for bad, why in (([{"id": "Bad Id", "cells": [0, 0, 1, 1]}], "a bad doorway id"),
                     ([{"id": "world_map", "cells": [0, 0, 1, 1]}], "a second world_map doorway")):
        try:
            af.write(tmp, GLADE, g["terrain"], gp, ge + bad, None, None)
            check(False, "refused: " + why)
        except ValueError:
            check(True, "refused: " + why)
    try:
        af.write(tmp, FOREST, f["terrain"], [{"scene": "res://scenes/areas/stillbrook.tscn", "x": 0, "y": 0}], [], None, None)
        check(False, "refused: a scene that isn't a prop")
    except ValueError:
        check(True, "refused: a scene that isn't a prop")
finally:
    shutil.rmtree(tmp)

print("%d failure(s)" % fails)
