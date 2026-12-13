"""Tests for world_format.py (the World tab): reading and writing Godot's world map scene.

    python tools/dialogue_editor/test_world.py
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import world_format as wf  # noqa: E402

GAME = Path(__file__).resolve().parents[2] / "Game" / "anti-roguelike"
fails = 0


def check(ok, what):
    global fails
    if not ok:
        fails += 1
    print(("ok   " if ok else "FAIL ") + what)


scene = (GAME / "scenes" / "areas" / "world_map.tscn").read_text(encoding="utf-8")
script = (GAME / "scripts" / "world" / "world_map.gd").read_text(encoding="utf-8")
w = wf.read(scene, script)
check(len(w["cells"]) > 0 and {"first_cave", "stillbrook"} <= {p["id"] for p in w["places"]}, "reads tiles and places")
check(w["wild"][2]["name"] == "Forest", "terrain rows lead to their base areas")
check(wf.write(scene, w["cells"], w["places"]) == scene, "writing it back unchanged leaves the scene byte for byte")

cells = w["cells"] + [{"x": -2, "y": 9, "ax": 3, "ay": 2}]
places = w["places"] + [{"id": "north_watch", "name": 'The "North" Watch', "cell": [-2, 9], "scene": "res://scenes/areas/north_watch.tscn", "arrival": "world_map"}]
s2 = wf.write(scene, cells, places)
w2 = wf.read(s2)
check({(c["x"], c["y"]) for c in w2["cells"]} == {(c["x"], c["y"]) for c in cells}, "a new tile, at negative x")
check(next(p for p in w2["places"] if p["id"] == "north_watch")["name"] == 'The "North" Watch', "a new place, quotes kept")
check(s2.replace(s2[s2.index("tile_map_data"):s2.index("\n", s2.index("tile_map_data"))], "") .count("[node") == scene.count("[node"), "nothing else in the scene changes")
s3 = wf.write(s2, w2["cells"], [])
check(wf.read(s3)["places"] == [] and wf.write(s3, w["cells"], w["places"]) == scene, "no places, and back")

for bad, why in ((places + [dict(places[-1], id="other")], "two places on one tile"),
                 (w["places"] + [dict(places[-1], id="North Watch")], "a bad id"),
                 (w["places"] + [dict(places[-1], scene="")], "a place with no area")):
    try:
        wf.write(scene, cells, bad)
        check(False, "refused: " + why)
    except ValueError:
        check(True, "refused: " + why)

areas = {a["file"]: a for a in wf.areas(GAME)}
check("world_map" in areas["scenes/areas/stillbrook.tscn"]["doors"] and areas["scenes/areas/stillbrook.tscn"]["location"] == "starting-town", "areas: doors and wiki location")
check(areas["scenes/areas/wild/sword_glade.tscn"]["base"].endswith("forest.tscn"), "areas: an area made from a base")
na = wf.new_area_text("res://scenes/areas/wild/forest.tscn", "NorthWatch", "north-watch")
check('instance=ExtResource("1_base")' in na and 'location_id = "north-watch"' in na, "a new area from a base")

maw = (GAME / "data" / "world" / "maw_front.tres").read_text(encoding="utf-8")
m2 = wf.set_maw_tiles(maw, {"north-watch": (-2, 9)})
check('"north-watch": Vector2i(-2, 9)' in m2 and '"starting-town": Vector2i(4, 4)' in m2, "the demons know the new tile")
check(wf.set_maw_tiles(maw, {"starting-town": (4, 4)}) == maw, "an unchanged tile leaves the Maw file alone")

print("%d failure(s)" % fails)
