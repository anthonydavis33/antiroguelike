extends SceneTree
## Lays out the playable world map from the text map below and saves it as
## res://scenes/areas/world_map.tscn. A placeholder layout (wiki: world-map), not a
## decided one: just enough to walk from Stillbrook to the first cave.
##
## After this, edit the scene in the editor (paint on Tiles, add places to the
## WorldMap node's `places`). Running it again OVERWRITES the scene.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path Game/anti-roguelike -s res://tools/build_world_map.gd

## One character per world tile: S Stillbrook, M mountains, F forest, C cave.
const MAP := [
	"MMMMMMMMMMMMMM",
	"MMMMMCMMMMMMMM",
	"MMFFFFFMMMFFMM",
	"MFFFFFFFFFFFFM",
	"FFFFSFFFFFFFFM",
	"FFFFFFFFFFFMMM",
	"FFFFFFFFFMMMMM",
]
## Atlas row of each kind in world_tiles.png.
const ROWS := {"S": 0, "M": 1, "F": 2, "C": 3}
const TILE := 64
## Places the player can enter: map letter -> [place id, shown name, scene, doorway id there].
const PLACES := {
	"S": [&"stillbrook", "Stillbrook", "res://scenes/areas/stillbrook.tscn", &"world_map"],
	"C": [&"first_cave", "The first cave", "res://scenes/areas/first_cave.tscn", &"world_map"],
}


func _initialize() -> void:
	var size := Vector2i(MAP[0].length(), MAP.size())
	var root_node := Node2D.new()
	root_node.name = "WorldMap"

	var tint := CanvasModulate.new()
	tint.name = "WorldTint"
	_add(root_node, root_node, tint)

	var layer := TileMapLayer.new()
	layer.name = "Tiles"
	layer.tile_set = load("res://art/tilesets/world/world_tiles.tres")
	_add(root_node, root_node, layer)

	var actors := Node2D.new()
	actors.name = "Actors"
	actors.y_sort_enabled = true
	_add(root_node, root_node, actors)
	var seth: GridPlayer = load("res://scenes/characters/seth.tscn").instantiate()
	seth.bounds = Rect2i(Vector2i.ZERO, size)
	# A small token, so the tile he stands on stays readable.
	seth.scale = Vector2(0.55, 0.55)
	_add(root_node, actors, seth)
	root_node.set_editable_instance(seth, true)
	var cam: Camera2D = seth.get_node("Camera2D")
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = size.x * TILE
	cam.limit_bottom = size.y * TILE

	var places := {}
	for y in size.y:
		for x in size.x:
			var ch: String = MAP[y][x]
			var c := Vector2i(x, y)
			# Spread the 4 variants of each kind around so repeats don't line up.
			layer.set_cell(c, 0, Vector2i((x * 7 + y * 3) % 4, ROWS[ch]))
			if PLACES.has(ch):
				var p: Array = PLACES[ch]
				places[p[0]] = {"name": p[1], "cell": c, "scene": p[2], "arrival": p[3]}
				if ch == "S":
					seth.start_cell = c

	var turns := TurnManager.new()
	turns.name = "TurnManager"
	turns.player = seth
	turns.steps_per_action = 10
	# Placeholder: how long the demons take to cover the world map (wiki: the-maw).
	turns.steps_to_overrun = 20
	_add(root_node, root_node, turns)

	var hud := _hud(root_node, turns, tint)

	var world := WorldMap.new()
	world.name = "WorldMapRules"
	world.player = seth
	world.turn_manager = turns
	world.hud = hud
	world.places = places
	_add(root_node, root_node, world)

	var packed := PackedScene.new()
	var err := packed.pack(root_node)
	if err == OK:
		err = ResourceSaver.save(packed, "res://scenes/areas/world_map.tscn")
	print("saved world_map.tscn: ", error_string(err))
	root_node.free()
	quit(0 if err == OK else 1)


func _add(owner_node: Node, parent: Node, n: Node) -> void:
	parent.add_child(n, true)
	n.owner = owner_node


func _hud(owner_node: Node, turns: TurnManager, tint: CanvasModulate) -> LoopHud:
	var help_layer := CanvasLayer.new()
	help_layer.name = "HUD"
	_add(owner_node, owner_node, help_layer)
	var help := Label.new()
	help.name = "Help"
	help.position = Vector2(12, 8)
	help.text = "WASD / arrows: move one tile (10 steps)    E / Enter: enter the tile    K: skip 10 steps (debug)"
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
	return hud as LoopHud
