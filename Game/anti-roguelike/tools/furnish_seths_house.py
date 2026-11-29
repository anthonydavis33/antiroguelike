"""Furnish Seth's house in Stillbrook and light it (one-off; run from the repo root).

    python Game/anti-roguelike/tools/furnish_seths_house.py

- Writes a prop scene per piece in scenes/props/house/ (Sprite2D with a CanvasTexture:
  the art plus its normal map, so 2D lights shade it).
- Adds them to scenes/areas/stillbrook.tscn under Actors, plus the window's sun beam,
  the stove's glow, InteriorLighting and the loop-1 OpeningScene.
Placement avoids the cells on Veronica's route. Re-running is safe: it skips what's there.
"""
import re
from pathlib import Path

GAME = Path(__file__).resolve().parent.parent
CELL = 64

# name, png, size (w, h), solid, floor-level (drawn under characters), (x, y) position
# in pixels (the sprite's bottom-centre unless floor-level, then its centre)
PROPS = [
    ("Bed", "bed", (64, 128), False, True, (31 * CELL + 32, 9 * CELL)),
    ("Rug", "rug", (128, 64), False, True, (30 * CELL, 8 * CELL + 32)),
    ("Wardrobe", "wardrobe", (64, 112), True, False, (32 * CELL + 32, 8 * CELL + 56)),
    ("StoveCounter", "stove_counter", (64, 96), True, False, (26 * CELL + 32, 11 * CELL + 56)),
    ("KitchenTable", "kitchen_table", (64, 80), True, False, (28 * CELL + 32, 11 * CELL + 56)),
    ("HousePlant", "house_plant", (64, 80), True, False, (32 * CELL + 32, 10 * CELL + 56)),
    # On the north wall: sorts just after the wall (BuildingBuilder: top + 12) so it draws over it.
    ("Window", "window", (64, 64), False, False, (30 * CELL, 8 * CELL + 18)),
]
WINDOW_CENTRE = (30 * CELL, 8 * CELL - 38)
STOVE = (26 * CELL + 32, 11 * CELL + 10)


def prop_scene(node, png, size, solid, floor):
    w, h = size
    offset = "Vector2(0, 0)" if floor else "Vector2(0, %d)" % (-h // 2 if node != "Window" else -46 - 0)
    if node == "Window":
        offset = "Vector2(0, -56)"
    groups = ' groups=["solid"]' if solid else ""
    z = ""  # floor-level props go under the FloorDecor node instead
    return """[gd_scene load_steps=4 format=3]

[ext_resource type="Texture2D" path="res://art/props/house/{png}.png" id="1_tex"]
[ext_resource type="Texture2D" path="res://art/props/house/{png}_n.png" id="2_nrm"]

[sub_resource type="CanvasTexture" id="CanvasTexture_lit"]
diffuse_texture = ExtResource("1_tex")
normal_texture = ExtResource("2_nrm")

[node name="{node}" type="Sprite2D"{groups}]{z}
texture = SubResource("CanvasTexture_lit")
offset = {offset}
""".format(png=png, node=node, groups=groups, z=z, offset=offset)


def main():
    out = GAME / "scenes" / "props" / "house"
    out.mkdir(parents=True, exist_ok=True)
    for node, png, size, solid, floor, _ in PROPS:
        (out / (png + ".tscn")).write_text(prop_scene(node, png, size, solid, floor), encoding="utf-8")

    path = GAME / "scenes" / "areas" / "stillbrook.tscn"
    s = path.read_text(encoding="utf-8")
    if 'name="Wardrobe"' in s:
        print("already furnished")
        return
    # Show floors and roofs again (the node was hidden by accident in the editor).
    s = re.sub(r'(\[node name="Buildings"[^\n]*\]\n)visible = false\n', r"\1", s)

    ext = []
    for i, (node, png, *_rest) in enumerate(PROPS):
        ext.append('[ext_resource type="PackedScene" path="res://scenes/props/house/%s.tscn" id="h%d_%s"]' % (png, i, png))
    ext += [
        '[ext_resource type="Script" path="res://scripts/world/sun_beam.gd" id="h20_sun"]',
        '[ext_resource type="Script" path="res://scripts/world/interior_lighting.gd" id="h21_interior"]',
        '[ext_resource type="Script" path="res://scripts/story/opening_scene.gd" id="h22_opening"]',
    ]
    last = list(re.finditer(r"^\[ext_resource[^\n]*\]\n", s, re.M))[-1]
    s = s[:last.end()] + "\n".join(ext) + "\n" + s[last.end():]

    # A radial glow texture for the stove.
    first_sub = re.search(r"^\[sub_resource", s, re.M)
    glow = """[sub_resource type="Gradient" id="Gradient_glow"]
offsets = PackedFloat32Array(0, 1)
colors = PackedColorArray(1, 1, 1, 1, 1, 1, 1, 0)

[sub_resource type="GradientTexture2D" id="GradientTexture2D_glow"]
gradient = SubResource("Gradient_glow")
width = 256
height = 256
fill = 1
fill_from = Vector2(0.5, 0.5)
fill_to = Vector2(1, 0.5)

"""
    at = first_sub.start() if first_sub else re.search(r"^\[node", s, re.M).start()
    s = s[:at] + glow + s[at:]

    nodes = []
    for i, (node, png, size, solid, floor, (x, y)) in enumerate(PROPS):
        nodes.append('[node name="%s" parent="Actors" unique_id=%d instance=ExtResource("h%d_%s")]\nposition = Vector2(%d, %d)\n'
                     % (node, 1910000000 + i, i, png, x, y))
    nodes.append("""[node name="SunBeam" type="PointLight2D" parent="." unique_id=1910000020]
position = Vector2(%d, %d)
color = Color(1, 0.9, 0.68, 1)
energy = 1.3
height = 60.0
script = ExtResource("h20_sun")
window_width = 40.0
floor_width = 90.0
length = 170.0
lean = 70.0
""" % WINDOW_CENTRE)
    nodes.append("""[node name="StoveGlow" type="PointLight2D" parent="." unique_id=1910000021]
position = Vector2(%d, %d)
color = Color(1, 0.6, 0.32, 1)
energy = 0.9
height = 40.0
texture = SubResource("GradientTexture2D_glow")
texture_scale = 1.4
""" % STOVE)
    nodes.append("""[node name="HouseFill" type="PointLight2D" parent="." unique_id=1910000022]
position = Vector2(%d, %d)
color = Color(1, 0.86, 0.7, 1)
energy = 0.35
height = 90.0
texture = SubResource("GradientTexture2D_glow")
texture_scale = 2.6
""" % (29 * CELL + 32, 9 * CELL + 32))
    nodes.append("""[node name="InteriorLighting" type="Node" parent="." unique_id=1910000023 node_paths=PackedStringArray("buildings", "tint", "turn_manager", "lights")]
script = ExtResource("h21_interior")
buildings = NodePath("../Buildings")
tint = NodePath("../WorldTint")
turn_manager = NodePath("../TurnManager")
lights = [NodePath("../SunBeam"), NodePath("../StoveGlow"), NodePath("../HouseFill")]
""")
    nodes.append("""[node name="OpeningScene" type="Node" parent="." unique_id=1910000024 node_paths=PackedStringArray("turn_manager", "player", "veronica")]
script = ExtResource("h22_opening")
turn_manager = NodePath("../TurnManager")
player = NodePath("../Actors/Seth")
veronica = NodePath("../Actors/Veronica")
""")
    s = s.rstrip("\n") + "\n\n" + "\n".join(nodes)
    path.write_text(s, encoding="utf-8")
    print("furnished")


if __name__ == "__main__":
    main()
