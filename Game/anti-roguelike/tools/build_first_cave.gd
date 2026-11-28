extends SceneTree
## Lays out the first cave (wiki: first-cave) from the text map below and saves it as
## res://scenes/areas/first_cave.tscn, with skeleton patrol routes in data/routes/.
##
## This is a one-off starting point: after this, edit the scene in the editor
## (paint on TerrainPaint, move props, redraw routes with the Route Editor).
## Running it again OVERWRITES the scene and the cave routes.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path Game/anti-roguelike -s res://tools/build_first_cave.gd

## One character per 64px movement cell:
## # rock   . floor   M stalagmites (solid)   B bones   T torch (solid)
## S Seth's start   D Trina's dog
## Leaving: walk down off the bottom of the entrance tunnel (an AreaExit) to the world map.
const MAP := [
	"####################",
	"############....T###",
	"###T....####...D..##",
	"##.......###......##",
	"##..M.....#....B..##",
	"##....B.......M...##",
	"###......###.....###",
	"####....#####..#####",
	"####...........#####",
	"#####..B...M...#####",
	"######T...T#########",
	"#######...##########",
	"#######.S.##########",
]
const FLOOR := 0
const ROCK := 1
const CELL := 64

## Skeleton patrols: [name, loop mode, cells]. Hand-made placeholders until the
## owner draws the real ones (wiki: skeleton, first-cave).
const PATROLS := [
	["skeleton_1", RouteData.LoopMode.REPEAT, [
		Vector2i(3, 3), Vector2i(4, 3), Vector2i(5, 3), Vector2i(6, 3), Vector2i(7, 3), Vector2i(8, 3),
		Vector2i(8, 4), Vector2i(8, 5), Vector2i(7, 5), Vector2i(6, 5), Vector2i(5, 5), Vector2i(4, 5),
		Vector2i(3, 5), Vector2i(3, 4)]],
	["skeleton_2", RouteData.LoopMode.PING_PONG, [
		Vector2i(5, 8), Vector2i(6, 8), Vector2i(7, 8), Vector2i(8, 8), Vector2i(9, 8), Vector2i(10, 8),
		Vector2i(11, 8), Vector2i(12, 8), Vector2i(13, 8), Vector2i(14, 8)]],
	["skeleton_3", RouteData.LoopMode.REPEAT, [
		Vector2i(12, 3), Vector2i(13, 3), Vector2i(14, 3), Vector2i(15, 3), Vector2i(16, 3), Vector2i(17, 3),
		Vector2i(17, 4), Vector2i(17, 5), Vector2i(16, 5), Vector2i(15, 5), Vector2i(15, 4), Vector2i(14, 4),
		Vector2i(13, 4), Vector2i(12, 4)]],
]


func _initialize() -> void:
	var size := Vector2i(MAP[0].length(), MAP.size())
	var root_node := Node2D.new()
	root_node.name = "FirstCave"

	var tint := CanvasModulate.new()
	tint.name = "WorldTint"
	tint.color = Color(0.36, 0.34, 0.42)
	_add(root_node, root_node, tint)

	var paint := TileMapLayer.new()
	paint.name = "TerrainPaint"
	paint.tile_set = load("res://art/tilesets/cave/cave_terrain_paint.tres")
	var ground := GroundAutotiler.new()
	ground.name = "Ground"
	ground.tile_set = load("res://art/tilesets/cave/cave_ground.tres")
	ground.blocked_terrains = [ROCK]
	ground.sight_blocking_terrains = [ROCK]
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
	# Seth's scene has its own camera; keep it inside the cave. (Editable children,
	# so the scene saves these limits.)
	root_node.set_editable_instance(seth, true)
	var cam: Camera2D = seth.get_node("Camera2D")
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = size.x * CELL
	cam.limit_bottom = size.y * CELL
	var lamp := PointLight2D.new()
	lamp.name = "Lantern"
	lamp.texture = _light_texture()
	lamp.texture_scale = 2.5
	lamp.color = Color(1, 0.85, 0.65)
	lamp.energy = 0.45
	_add(root_node, seth, lamp)

	for y in size.y:
		for x in size.x:
			var ch: String = MAP[y][x]
			var c := Vector2i(x, y)
			_paint_cell(paint, c, ROCK if ch == "#" else FLOOR)
			var base := Vector2(c * CELL) + Vector2(CELL / 2.0, CELL * 0.75)
			match ch:
				"M": _prop(root_node, actors, "stalagmites", base)
				"B": _prop(root_node, actors, "bones", base)
				"T": _prop(root_node, actors, "cave_torch", base)
				"S": seth.start_cell = c
				"D": _npc(root_node, actors, "TrinasDog", "trinas_dog", "Trina's dog", "trinas-dog",
						Color(0.15, 0.15, 0.18), _route("trinas_dog", RouteData.LoopMode.HOLD_AT_END, [c]))

	for p: Array in PATROLS:
		var n: String = p[0]
		_npc(root_node, actors, n.to_pascal_case(), StringName(n), "Skeleton", "skeleton",
				Color(0.9, 0.88, 0.78), _route(n, p[1], p[2]))

	var turns := TurnManager.new()
	turns.name = "TurnManager"
	turns.player = seth
	_add(root_node, root_node, turns)
	preview.set("turn_manager", turns)

	_hud(root_node, turns, tint)

	# The way out: walk down off the bottom of the entrance tunnel to the world map.
	var exit := AreaExit.new()
	exit.name = "ExitToWorldMap"
	exit.player = seth
	exit.turn_manager = turns
	exit.id = &"world_map"
	exit.cells = Rect2i(7, size.y - 1, 3, 1)
	exit.direction = Vector2i.DOWN
	exit.arrive_cell = seth.start_cell
	exit.target_scene = "res://scenes/areas/world_map.tscn"
	exit.target_arrival = &"first_cave"
	_add(root_node, root_node, exit)

	var packed := PackedScene.new()
	var err := packed.pack(root_node)
	if err == OK:
		err = ResourceSaver.save(packed, "res://scenes/areas/first_cave.tscn")
	print("saved first_cave.tscn: ", error_string(err))
	root_node.free()
	quit(0 if err == OK else 1)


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


func _route(route_name: String, mode: RouteData.LoopMode, cells: Array) -> RouteData:
	var r := RouteData.new()
	var typed: Array[Vector2i] = []
	typed.assign(cells)
	r.cells = typed
	r.loop_mode = mode
	r.allow_diagonal = false
	r.notes = {0: "placeholder route (tools/build_first_cave.gd); redraw with the Route Editor"}
	var path := "res://data/routes/first_cave__%s.tres" % route_name
	ResourceSaver.save(r, path)
	# Reload so the scene links the route file instead of embedding a copy.
	return ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE)


func _npc(owner_node: Node, parent: Node, node_name: String, id: StringName, shown: String,
		art: String, color: Color, route: RouteData) -> void:
	var npc := RouteNPC.new()
	npc.name = node_name
	npc.npc_id = id
	npc.display_name = shown
	npc.color = color
	npc.sprite_data_path = "res://art/characters/%s/sprites.json" % art
	npc.stats = load("res://data/combat/%s.tres" % art.replace("-", "_"))
	npc.hostile = art == "skeleton"
	_add(owner_node, parent, npc)
	var f := RouteFollower.new()
	f.name = "RouteFollower"
	f.route = route
	_add(owner_node, npc, f)


func _light_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 256
	t.height = 256
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1, 0.5)
	return t


func _hud(owner_node: Node, turns: TurnManager, tint: CanvasModulate) -> void:
	var help_layer := CanvasLayer.new()
	help_layer.name = "HUD"
	_add(owner_node, owner_node, help_layer)
	var help := Label.new()
	help.name = "Help"
	help.position = Vector2(12, 8)
	help.text = "WASD / arrows: move    Space: wait    H: torch    K: skip 10 steps (debug)    Yellow arrows: to the world map"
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
