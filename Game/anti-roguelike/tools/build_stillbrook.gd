extends SceneTree
## Lays out Stillbrook (wiki: starting-town) from the owner's rough sketch and saves it
## as res://scenes/areas/stillbrook.tscn, with placeholder routes for Veronica and
## Trina in data/routes/.
##
## A one-off starting point: after this, edit the scene in the editor (paint on
## TerrainPaint and BuildingPaint, move props, redraw routes with the Route Editor).
## Running it again OVERWRITES the scene and the Stillbrook routes.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path Game/anti-roguelike -s res://tools/build_stillbrook.gd
##
## Coordinates are 64px movement cells. The sketch was ~50px per cell.

const SIZE := Vector2i(38, 23)
const CELL := 64
const GRASS := 0
const DIRT := 1
const COBBLE := 2
const WATER := 3

## The river's south bank: [x, y] in cells, from the west edge to the east edge.
## Everything north of it is water.
const BANK := [[0, 1.2], [6, 1.9], [12, 3.8], [16, 4.7], [20, 5.2], [24, 5.2], [29, 6.0],
		[34, 7.2], [36, 8.4], [38, 9.5]]
## Well square: centre and radius (cobblestone).
const PLAZA_CENTRE := Vector2(3.9, 13.3)
const PLAZA_RADIUS := 3.7
## Cobblestone roads: polylines through cell coordinates, half width in cells.
const ROADS := [
	[1.0, [Vector2(4.0, 6.5), Vector2(4.0, 11.0)]],  # town hall to the well
	[1.0, [Vector2(7.0, 14.2), Vector2(12, 14.3), Vector2(17, 14.4), Vector2(21, 15.2),
			Vector2(23, 16.8), Vector2(23.8, 19), Vector2(24.0, 23.5)]],  # well to the edge of town
]
## Dirt footpaths from doors to the roads (half width 0.5 = one cell wide).
const PATHS := [
	[Vector2(11.5, 10.5), Vector2(11.5, 13.5)],  # general store
	[Vector2(6.5, 17.5), Vector2(6.5, 15.5)],  # house 1
	[Vector2(17.5, 17.5), Vector2(17.5, 14.5)],  # house 2
	[Vector2(31.5, 17.5), Vector2(31.5, 17.5), Vector2(23.5, 17.5)],  # house 3
	[Vector2(30.5, 10.5), Vector2(30.5, 13.5), Vector2(24.5, 13.5), Vector2(22.5, 15.5)],  # Seth's house
	[Vector2(24.5, 6.5), Vector2(24.5, 13.5)],  # the dock
]
## Buildings: [name, cells (Rect2i list), door cell]. Doors open onto the outside
## edge they touch (south first, see BuildingBuilder).
const BUILDINGS := [
	["Town hall", [Rect2i(1, 3, 6, 4)], Vector2i(3, 6)],
	["General store", [Rect2i(9, 6, 5, 4)], Vector2i(11, 9)],
	# L-shaped, as in the sketch: bedroom along the top, kitchen in the west wing,
	# door in the notch facing south.
	["Seth's house", [Rect2i(26, 8, 7, 2), Rect2i(26, 10, 3, 2), Rect2i(31, 10, 2, 1)], Vector2i(30, 9)],
	["House 1", [Rect2i(4, 18, 6, 3)], Vector2i(6, 18)],
	["House 2", [Rect2i(15, 18, 6, 3)], Vector2i(17, 18)],
	["House 3", [Rect2i(29, 18, 6, 3)], Vector2i(31, 18)],
]
const WELL := Vector2i(4, 13)
## Where Seth wakes up: his bed, top-right of his house (the sketch's small rectangle).
const SETH_BED := Vector2i(31, 8)
const DOCK_X := 24
const DOCK_SIZE := Vector2i(2, 4)

## Placeholder day plans: waypoints [cell, steps to wait there]. Paths between them are
## found around walls and water. Redraw with the Route Editor.
const VERONICA := [[Vector2i(27, 11), 6], [Vector2i(11, 7), 30], [Vector2i(5, 12), 4]]
const TRINA := [[Vector2i(2, 11), 2], [Vector2i(6, 11), 1], [Vector2i(7, 15), 3], [Vector2i(2, 16), 1]]

var _solid := {}


func _initialize() -> void:
	var root_node := Node2D.new()
	root_node.name = "Stillbrook"

	var tint := CanvasModulate.new()
	tint.name = "WorldTint"
	_add(root_node, root_node, tint)

	var paint := TileMapLayer.new()
	paint.name = "TerrainPaint"
	paint.tile_set = load("res://art/tilesets/stillbrook/stillbrook_terrain_paint.tres")
	var ground := GroundAutotiler.new()
	ground.name = "Ground"
	ground.tile_set = load("res://art/tilesets/stillbrook/stillbrook_ground.tres")
	ground.blocked_terrains = [WATER]
	_add(root_node, root_node, ground)
	_add(root_node, root_node, paint)
	_paint_ground(paint)
	ground.paint_layer = paint

	var decor := Node2D.new()
	decor.name = "GroundDecor"
	_add(root_node, root_node, decor)
	var dock_top := _first_land_row(DOCK_X) - DOCK_SIZE.y
	var dock := Sprite2D.new()
	dock.name = "Dock"
	dock.texture = load("res://art/tilesets/stillbrook/objects/dock.png")
	dock.centered = false
	dock.position = Vector2(DOCK_X * CELL, dock_top * CELL)
	_add(root_node, decor, dock)
	var walk_on: Array[Vector2i] = []
	for x in DOCK_SIZE.x:
		for y in DOCK_SIZE.y:
			walk_on.append(Vector2i(DOCK_X + x, dock_top + y))
	ground.walkable_cells = walk_on

	var bpaint := TileMapLayer.new()
	bpaint.name = "BuildingPaint"
	bpaint.tile_set = load("res://art/tilesets/stillbrook/stillbrook_building_paint.tres")
	_add(root_node, root_node, bpaint)
	for b: Array in BUILDINGS:
		for r: Rect2i in b[1]:
			for x in range(r.position.x, r.end.x):
				for y in range(r.position.y, r.end.y):
					bpaint.set_cell(Vector2i(x, y), 0, Vector2i(0, 0))
		bpaint.set_cell(b[2], 0, Vector2i(1, 0))
	var builder := BuildingBuilder.new()
	builder.name = "Buildings"
	_add(root_node, root_node, builder)

	var preview: Node2D = load("res://scripts/world/path_preview.gd").new()
	preview.name = "PathPreview"
	_add(root_node, root_node, preview)

	var actors := Node2D.new()
	actors.name = "Actors"
	actors.y_sort_enabled = true
	_add(root_node, root_node, actors)
	builder.paint_layer = bpaint
	builder.wall_parent = actors

	var seth: GridPlayer = load("res://scenes/characters/seth.tscn").instantiate()
	seth.bounds = Rect2i(Vector2i.ZERO, SIZE)
	seth.start_cell = SETH_BED
	_add(root_node, actors, seth)
	ground.watch = seth
	builder.watch = seth
	root_node.set_editable_instance(seth, true)
	var cam: Camera2D = seth.get_node("Camera2D")
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = SIZE.x * CELL
	cam.limit_bottom = SIZE.y * CELL

	# Props. The well, then trees and boulders on open grass, mostly at the edges.
	_prop(root_node, actors, "well", WELL)
	builder.rebuild()  # so the route finder knows where the walls are
	_scatter(root_node, actors, paint, bpaint)

	var road_end := _road_exit()

	_npc(root_node, actors, "Veronica", &"veronica", "Veronica", "veronica", Color(0.8, 0.35, 0.3),
			_route("veronica", _plan(VERONICA, ground, builder), RouteData.LoopMode.REPEAT))
	_npc(root_node, actors, "Trina", &"trina", "Trina", "trina", Color(0.95, 0.75, 0.3),
			_route("trina", _plan(TRINA, ground, builder), RouteData.LoopMode.REPEAT))

	var turns := TurnManager.new()
	turns.name = "TurnManager"
	turns.player = seth
	_add(root_node, root_node, turns)
	preview.set("turn_manager", turns)
	_hud(root_node, turns, tint)

	var exit := AreaExit.new()
	exit.name = "ExitToWorldMap"
	exit.player = seth
	exit.turn_manager = turns
	exit.id = &"world_map"
	exit.cells = Rect2i(road_end.x, SIZE.y - 1, 2, 1)
	exit.direction = Vector2i.DOWN
	exit.arrive_cell = Vector2i(road_end.x, SIZE.y - 1)
	exit.target_scene = "res://scenes/areas/world_map.tscn"
	exit.target_arrival = &"stillbrook"
	_add(root_node, root_node, exit)

	var packed := PackedScene.new()
	var err := packed.pack(root_node)
	if err == OK:
		err = ResourceSaver.save(packed, "res://scenes/areas/stillbrook.tscn")
	print("saved stillbrook.tscn: ", error_string(err))
	root_node.free()
	quit(0 if err == OK else 1)


func _add(owner_node: Node, parent: Node, n: Node) -> void:
	parent.add_child(n, true)
	n.owner = owner_node


# --- Ground ---------------------------------------------------------------

func _bank_y(x: float) -> float:
	for i in BANK.size() - 1:
		var a: Array = BANK[i]
		var b: Array = BANK[i + 1]
		if x <= b[0]:
			return lerpf(a[1], b[1], (x - a[0]) / (b[0] - a[0]))
	return BANK[-1][1]


## Paints the terrain at 32px (2x2 paint cells per movement cell) so the river and
## roads get rounder edges than whole cells would.
func _paint_ground(paint: TileMapLayer) -> void:
	for py in SIZE.y * 2:
		for px in SIZE.x * 2:
			var p := Vector2(px + 0.5, py + 0.5) / 2.0
			var t := GRASS
			if p.y < _bank_y(p.x):
				t = WATER
			else:
				for path: Array in PATHS:
					if _near_line(p, path, 0.5):
						t = DIRT
				for road: Array in ROADS:
					if _near_line(p, road[1], road[0]):
						t = COBBLE
				if p.distance_to(PLAZA_CENTRE) <= PLAZA_RADIUS:
					t = COBBLE
			paint.set_cell(Vector2i(px, py), 0, Vector2i(t, 0))


func _near_line(p: Vector2, pts: Array, half_width: float) -> bool:
	for i in pts.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])
		if p.distance_to(q) < half_width:
			return true
	return false


func _first_land_row(x: int) -> int:
	return int(ceil(_bank_y(x + 1.0) - 0.25))


## The west cell of the road where it leaves the bottom edge of the map.
func _road_exit() -> Vector2i:
	var pts: Array = ROADS[1][1]
	return Vector2i(int(floor(pts[-1].x)) - 1, SIZE.y - 1)


# --- Props ------------------------------------------------------------------

func _prop(owner_node: Node, parent: Node, prop_name: String, cell: Vector2i) -> void:
	var n: Node2D = load("res://scenes/props/%s.tscn" % prop_name).instantiate()
	n.position = Vector2(cell * CELL) + Vector2(CELL / 2.0, CELL * 0.75)
	_add(owner_node, parent, n)
	_solid[cell] = true


## Trees and boulders on grass, away from roads, doors and buildings. Thick along the
## map edges (the town sits in the forest, wiki: world-map), sparse in town.
func _scatter(owner_node: Node, parent: Node, paint: TileMapLayer, bpaint: TileMapLayer) -> void:
	var keep_clear := {}
	for y in SIZE.y:
		for x in SIZE.x:
			var c := Vector2i(x, y)
			if bpaint.get_cell_source_id(c) != -1 or not _all_grass(paint, c):
				for dx in range(-1, 2):
					for dy in range(-1, 2):
						keep_clear[c + Vector2i(dx, dy)] = true
	for b: Array in BUILDINGS:  # room to walk around doors
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				keep_clear[b[2] + Vector2i(dx, dy)] = true
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			keep_clear[SETH_BED + Vector2i(dx, dy)] = true
	for y in SIZE.y:
		for x in SIZE.x:
			var c := Vector2i(x, y)
			if keep_clear.has(c) or _solid.has(c):
				continue
			var edge := x <= 0 or x >= SIZE.x - 2 or y >= SIZE.y - 2
			var roll := float(absi(hash(c * 7919)) % 1000) / 1000.0
			if roll > (0.55 if edge else 0.07):
				continue
			var kind := "pine_tree" if absi(hash(c)) % 3 != 0 else "leafy_tree"
			if not edge and absi(hash(c * 13)) % 4 == 0:
				kind = "boulders"
			_prop(owner_node, parent, kind, c)


func _all_grass(paint: TileMapLayer, c: Vector2i) -> bool:
	for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		if paint.get_cell_atlas_coords(c * 2 + d).x != GRASS:
			return false
	return true


# --- Routes -----------------------------------------------------------------

## Turns waypoints [cell, wait] into a route that loops back to the first one.
func _plan(stops: Array, ground: GroundAutotiler, builder: BuildingBuilder) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for i in stops.size():
		var here: Vector2i = stops[i][0]
		var next: Vector2i = stops[(i + 1) % stops.size()][0]
		for w in int(stops[i][1]):
			cells.append(here)
		var path := _find_path(here, next, ground, builder)
		if path.is_empty():
			push_error("no path from %s to %s" % [here, next])
		cells.append_array(path.slice(0, path.size() - 1))
	return cells


## Breadth-first path from [param a] to [param b], both included.
func _find_path(a: Vector2i, b: Vector2i, ground: GroundAutotiler, builder: BuildingBuilder) -> Array[Vector2i]:
	var came := {a: a}
	var queue: Array[Vector2i] = [a]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if c == b:
			break
		for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var n: Vector2i = c + d
			if came.has(n) or not Rect2i(Vector2i.ZERO, SIZE).has_point(n):
				continue
			if ground.is_cell_blocked(n) or _solid.has(n) or builder.is_move_blocked(c, n):
				continue
			came[n] = c
			queue.append(n)
	var out: Array[Vector2i] = []
	if not came.has(b):
		return out
	var cur := b
	while cur != a:
		out.push_front(cur)
		cur = came[cur]
	out.push_front(a)
	return out


func _route(route_name: String, cells: Array[Vector2i], mode: RouteData.LoopMode) -> RouteData:
	var r := RouteData.new()
	r.cells = cells
	r.loop_mode = mode
	r.allow_diagonal = false
	r.notes = {0: "placeholder route (tools/build_stillbrook.gd); redraw with the Route Editor"}
	var path := "res://data/routes/stillbrook__%s.tres" % route_name
	ResourceSaver.save(r, path)
	return ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE)


func _npc(owner_node: Node, parent: Node, node_name: String, id: StringName, shown: String,
		art: String, color: Color, route: RouteData) -> void:
	var npc := RouteNPC.new()
	npc.name = node_name
	npc.npc_id = id
	npc.display_name = shown
	npc.color = color
	npc.sprite_data_path = "res://art/characters/%s/sprites.json" % art
	npc.stats = load("res://data/combat/%s.tres" % art)
	_add(owner_node, parent, npc)
	var f := RouteFollower.new()
	f.name = "RouteFollower"
	f.route = route
	_add(owner_node, npc, f)


# --- HUD --------------------------------------------------------------------

func _hud(owner_node: Node, turns: TurnManager, tint: CanvasModulate) -> void:
	var help_layer := CanvasLayer.new()
	help_layer.name = "HUD"
	_add(owner_node, owner_node, help_layer)
	var help := Label.new()
	help.name = "Help"
	help.position = Vector2(12, 8)
	help.text = "WASD / arrows: move    Space: wait    K: skip 10 steps (debug)    Yellow arrows (south road): to the world map"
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
