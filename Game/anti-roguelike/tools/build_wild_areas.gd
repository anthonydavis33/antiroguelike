extends SceneTree
## Lays out the shared base areas of the world map's terrains (wiki: world-map-travel)
## and saves them in res://scenes/areas/wild/:
##   forest.tscn, mountains.tscn: any world-map tile without its own area uses its
##     terrain's base (WorldMap.wild_areas).
##   sword_glade.tscn: an example tile with its own area, made from the forest base
##     (an inherited scene): an old sword stuck in a tree (an Interactable).
##
## A one-off starting point, like build_first_cave.gd: after this, edit the scenes in
## the editor. To give a tile its own area: in the editor, Scene > New Inherited Scene
## from forest.tscn or mountains.tscn, add things, save it in scenes/areas/wild/, and
## add it to WorldMapRules' "places" in world_map.tscn with its tile.
## Running this again OVERWRITES all three scenes.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path Game/anti-roguelike -s res://tools/build_wild_areas.gd

const CELL := 64
const GRASS := 0
const DIRT := 1
const COBBLE := 2

## One character per 64px movement cell. Ground: "." the base terrain, "," path,
## "g" grass. Props stand on the base terrain: P pine, L leafy tree, O boulders,
## p pebbles. S: where Seth arrives (bottom of the path).
## Leaving: walk off the map at any of the four path ends, back to the world map.
const FOREST := [
	"PPPPPPPP,,PPPPPPPP",
	"PP.L....,,....P.PP",
	"P..P..p.,,..L....P",
	"P.L.....,,....P..P",
	"P....P..,,.p.....P",
	",,,,,,,,,,,,,,,,,,",
	",,,,,,,,,,,,,,,,,,",
	"P..p....,,...L...P",
	"P.P..L..,,.....P.P",
	"P.......,,..O....P",
	"PP..O...,,...P..PP",
	"PPPPPPPP,S,PPPPPPP",
]
const MOUNTAINS := [
	"OOOOOOOO,,OOOOOOOO",
	"OO..p...,,..O..pOO",
	"O.gg...O,,......PO",
	"O.gO....,,..p.gg.O",
	"OP.....p,,...gg..O",
	",,,,,,,,,,,,,,,,,,",
	",,,,,,,,,,,,,,,,,,",
	"O..O....,,...p..PO",
	"O.p..gg.,,.O.....O",
	"OP...gg.,,....O..O",
	"OO..O...,,.p...OOO",
	"OOOOOOOO,S,OOOOOOO",
]

## The example tile: [cell of the tree, item it gives]. Its conversation is a
## placeholder in data/dialogue/placeholders/sword-in-the-tree-placeholder.md.
const SWORD_TREE := Vector2i(13, 2)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://scenes/areas/wild")
	var ok := _build("Forest", FOREST, GRASS, DIRT, "res://scenes/areas/wild/forest.tscn",
			"WASD / arrows: move    Space: wait    E: use / talk    Yellow arrows: back to the world map")
	ok = ok and _build("Mountains", MOUNTAINS, DIRT, COBBLE, "res://scenes/areas/wild/mountains.tscn",
			"WASD / arrows: move    Space: wait    E: use / talk    Yellow arrows: back to the world map")
	ok = ok and _sword_glade()
	quit(0 if ok else 1)


func _build(root_name: String, map: Array, base: int, path: int, out: String, help_text: String) -> bool:
	var size := Vector2i(map[0].length(), map.size())
	var root_node := Node2D.new()
	root_node.name = root_name

	var tint := CanvasModulate.new()
	tint.name = "WorldTint"
	_add(root_node, root_node, tint)

	var paint := TileMapLayer.new()
	paint.name = "TerrainPaint"
	paint.tile_set = load("res://art/tilesets/stillbrook/stillbrook_terrain_paint.tres")
	var ground := GroundAutotiler.new()
	ground.name = "Ground"
	ground.tile_set = load("res://art/tilesets/stillbrook/stillbrook_ground.tres")
	_add(root_node, root_node, ground)
	_add(root_node, root_node, paint)
	ground.paint_layer = paint

	var preview: Node2D = load("res://scripts/world/path_preview.gd").new()
	preview.name = "PathPreview"
	_add(root_node, root_node, preview)

	var actors := Node2D.new()
	actors.name = "Actors"
	actors.y_sort_enabled = true
	_add(root_node, root_node, actors)

	var seth: GridPlayer = load("res://scenes/characters/seth.tscn").instantiate()
	seth.bounds = Rect2i(Vector2i.ZERO, size)
	_add(root_node, actors, seth)
	ground.watch = seth
	root_node.set_editable_instance(seth, true)
	var cam: Camera2D = seth.get_node("Camera2D")
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = size.x * CELL
	cam.limit_bottom = size.y * CELL

	for y in size.y:
		for x in size.x:
			var ch: String = map[y][x]
			var c := Vector2i(x, y)
			var t := base
			if ch == "," or ch == "S":
				t = path
			elif ch == "g":
				t = GRASS
			_paint_cell(paint, c, t)
			var at := Vector2(c * CELL) + Vector2(CELL / 2.0, CELL * 0.75)
			match ch:
				"P": _prop(root_node, actors, "pine_tree", at)
				"L": _prop(root_node, actors, "leafy_tree", at)
				"O": _prop(root_node, actors, "boulders", at)
				"p": _prop(root_node, actors, "pebbles", at)
				"S": seth.start_cell = c

	var turns := TurnManager.new()
	turns.name = "TurnManager"
	turns.player = seth
	turns.location_id = TurnManager.WILD
	_add(root_node, root_node, turns)
	preview.set("turn_manager", turns)

	_hud(root_node, turns, tint, help_text)

	# Ways out: the four ends of the paths. Arriving (from the world map) is at the
	# bottom one; all of them go back to the tile the player came in from.
	var exits := [
		["ExitToWorldMap", &"world_map", Rect2i(8, size.y - 1, 3, 1), Vector2i.DOWN],
		["ExitNorth", &"north", Rect2i(8, 0, 2, 1), Vector2i.UP],
		["ExitWest", &"west", Rect2i(0, 5, 1, 2), Vector2i.LEFT],
		["ExitEast", &"east", Rect2i(size.x - 1, 5, 1, 2), Vector2i.RIGHT],
	]
	for e: Array in exits:
		var exit := AreaExit.new()
		exit.name = e[0]
		exit.player = seth
		exit.turn_manager = turns
		exit.id = e[1]
		exit.cells = e[2]
		exit.direction = e[3]
		exit.arrive_cell = seth.start_cell if e[1] == &"world_map" else (e[2] as Rect2i).position
		exit.target_scene = "res://scenes/areas/world_map.tscn"
		exit.target_arrival = WorldMap.WILD_ARRIVAL
		exit.description = "Back out to the world map."
		_add(root_node, root_node, exit)

	var err := _save(root_node, out)
	root_node.free()
	return err == OK


## The example tile: the forest base plus an old sword stuck in a tree. Written as
## text, since a scene made in a script can't be saved as inheriting another.
func _sword_glade() -> bool:
	var at := Vector2(SWORD_TREE * CELL) + Vector2(CELL / 2.0, CELL * 0.75)
	var text := """[gd_scene format=3]

[ext_resource type="PackedScene" path="res://scenes/areas/wild/forest.tscn" id="1_base"]
[ext_resource type="PackedScene" path="res://scenes/props/leafy_tree.tscn" id="2_tree"]
[ext_resource type="Script" path="res://scripts/world/interactable.gd" id="3_use"]
[ext_resource type="Texture2D" path="res://art/props/tree_sword.png" id="4_sword"]

[node name="SwordGlade" instance=ExtResource("1_base")]

[node name="OldTree" parent="Actors" instance=ExtResource("2_tree")]
position = Vector2(%s, %s)
metadata/inspect_name = "Old tree"
metadata/inspect_text = "A broad old tree."

[node name="SwordInTheTree" type="Node2D" parent="Actors"]
position = Vector2(%s, %s)
script = ExtResource("3_use")
npc_id = &"sword_in_the_tree"
display_name = "Sword in the tree"
conversations = PackedStringArray("sword-in-the-tree-placeholder")
description = "An old sword, driven deep into the trunk. Moss grows on the guard."
gone_flag = "took-tree-sword"
hide_when_gone = Array[NodePath]([NodePath("Sword")])

[node name="Sword" type="Sprite2D" parent="Actors/SwordInTheTree"]
position = Vector2(-28, -37)
texture = ExtResource("4_sword")
centered = false
""" % [at.x, at.y, at.x, at.y + 1]
	var f := FileAccess.open("res://scenes/areas/wild/sword_glade.tscn", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	print("saved res://scenes/areas/wild/sword_glade.tscn")
	return true


func _save(root_node: Node, out: String) -> Error:
	var packed := PackedScene.new()
	var err := packed.pack(root_node)
	if err == OK:
		err = ResourceSaver.save(packed, out)
	print("saved %s: %s" % [out, error_string(err)])
	return err


func _add(owner_node: Node, parent: Node, n: Node) -> void:
	parent.add_child(n, true)
	n.owner = owner_node


func _paint_cell(paint: TileMapLayer, cell: Vector2i, terrain: int) -> void:
	for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		paint.set_cell(cell * 2 + d, 0, Vector2i(terrain, 0))


func _prop(owner_node: Node, parent: Node, prop_name: String, pos: Vector2) -> void:
	var n: Node2D = load("res://scenes/props/%s.tscn" % prop_name).instantiate()
	n.position = pos
	_add(owner_node, parent, n)


func _hud(owner_node: Node, turns: TurnManager, tint: CanvasModulate, help_text: String) -> void:
	var help_layer := CanvasLayer.new()
	help_layer.name = "HUD"
	_add(owner_node, owner_node, help_layer)
	var help := Label.new()
	help.name = "Help"
	help.position = Vector2(12, 8)
	help.text = help_text
	_add(owner_node, help_layer, help)

	var hud := CanvasLayer.new()
	hud.name = "LoopHud"
	hud.layer = 2
	hud.set_script(load("res://scripts/ui/loop_hud.gd"))
	_add(owner_node, owner_node, hud)
	var meter := Label.new()
	meter.name = "StepMeter"
	meter.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	meter.offset_left = -320
	meter.offset_top = 8
	meter.offset_right = -12
	meter.offset_bottom = 34
	meter.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	meter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_add(owner_node, hud, meter)
	var msg := Label.new()
	msg.name = "Message"
	msg.anchor_top = 0.75
	msg.anchor_right = 1.0
	msg.anchor_bottom = 0.75
	msg.offset_bottom = 30
	msg.grow_horizontal = Control.GROW_DIRECTION_BOTH
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_add(owner_node, hud, msg)
	var fade := ColorRect.new()
	fade.name = "Fade"
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.color = Color(0, 0, 0, 0)
	_add(owner_node, hud, fade)
	hud.set("turn_manager", turns)
	hud.set("world_tint", tint)
