@tool
class_name BuildingBuilder
extends Node2D
## Builds houses from a simple paint layer: floors, stone walls, doors and a roof.
##
## Paint 64px squares on [member paint_layer] (tile set: stillbrook_building_paint.tres),
## one square per movement cell: "floor" (atlas x 0) for inside a building, "door"
## (atlas x 1) for a floor cell with a doorway in its outside wall. Every connected
## patch of painted cells is one building. Walls go around its edge, the roof on top.
## Works live in the editor.
##
## Put this node after the ground layers and before the y-sorted world node. Floors
## are drawn here; walls are added to [member wall_parent] so they sort with the
## player and props; roofs are drawn above everything.
##
## In game, when [member watch] (the player) stands inside a building, its roof
## fades out and its front (south) wall turns see-through.
## Walls block movement: see [method is_move_blocked].

const DIRS := {"N": Vector2i.UP, "E": Vector2i.RIGHT, "S": Vector2i.DOWN, "W": Vector2i.LEFT}
## Door side preference when a door cell has more than one outside edge.
const DOOR_ORDER := ["S", "W", "E", "N"]
const FLOOR := 0
const DOOR := 1

## The layer you paint buildings on (64px cells = movement cells).
@export var paint_layer: TileMapLayer:
	set(v):
		if paint_layer and paint_layer.changed.is_connected(_queue_rebuild):
			paint_layer.changed.disconnect(_queue_rebuild)
		paint_layer = v
		if paint_layer:
			paint_layer.changed.connect(_queue_rebuild)
		_queue_rebuild()
## The y-sorted node the player and props live in. Walls are added there so the
## player can walk in front of and behind them. Empty: walls stay under this node.
@export var wall_parent: Node2D:
	set(v):
		wall_parent = v
		_queue_rebuild()
## Folder with the kit pieces (wall_XX.png) and kit.json.
@export_dir var kit_dir := "res://art/tilesets/stillbrook/walls"
## Whose position decides which building is "entered" (usually the player). If it is
## a GridPlayer, walls also block its movement.
@export var watch: Node2D
## Show roofs while editing. Turn off to see the rooms you're painting.
@export var show_roofs_in_editor := true:
	set(v):
		show_roofs_in_editor = v
		_queue_rebuild()
## Opacity of the front wall while the player is inside.
@export_range(0.0, 1.0) var inside_wall_alpha := 0.3
## Seconds the roof takes to fade.
@export var fade_time := 0.2

## Building index per painted cell.
var building_of := {}
## Per building: {cells: Array[Vector2i], doors: {cell: side}, roof: Node2D, front: Array[Sprite2D]}
var buildings: Array[Dictionary] = []
var _kit := {}
var _textures := {}
var _floors: Node2D
var _roofs: Node2D
var _walls: Node2D
var _inside := -1
var _pending := false


func _ready() -> void:
	if not Engine.is_editor_hint():
		if paint_layer:
			paint_layer.visible = false
		if watch is GridPlayer:
			(watch as GridPlayer).move_rules.append(is_move_blocked)
		add_to_group(&"sight_rules")
	# Deferred: wall_parent may still be setting up its own children.
	_queue_rebuild()


func _enter_tree() -> void:
	if is_node_ready():
		_queue_rebuild()


func _exit_tree() -> void:
	if _walls and is_instance_valid(_walls):
		_walls.queue_free()
		_walls = null


func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or watch == null or paint_layer == null:
		return
	set_inside_cell(paint_layer.local_to_map(paint_layer.to_local(watch.global_position)))


## Tell the builder which movement cell the player is on (fades roof and front wall).
func set_inside_cell(cell: Vector2i) -> void:
	var b: int = building_of.get(cell, -1)
	if b == _inside:
		return
	if _inside >= 0:
		_fade(_inside, false)
	_inside = b
	if _inside >= 0:
		_fade(_inside, true)


## Index of the building the player is in, or -1.
func inside_building() -> int:
	return _inside


## True if a wall stands between the neighbouring movement cells [param from] and [param to].
## Crossing a building's edge is only allowed through its door.
func is_move_blocked(from: Vector2i, to: Vector2i) -> bool:
	var a: int = building_of.get(from, -1)
	var b: int = building_of.get(to, -1)
	if a == b:
		return false
	var step := to - from
	if a >= 0 and not _has_door(a, from, step):
		return true
	if b >= 0 and not _has_door(b, to, -step):
		return true
	return false


## Walls block sight too (doorways don't). For a diagonal look, sight passes if
## either way around the corner is open.
func blocks_sight_between(from: Vector2i, to: Vector2i) -> bool:
	var d := to - from
	if d.x == 0 or d.y == 0:
		return is_move_blocked(from, to)
	var via_x := from + Vector2i(d.x, 0)
	var via_y := from + Vector2i(0, d.y)
	var open_x := not is_move_blocked(from, via_x) and not is_move_blocked(via_x, to)
	var open_y := not is_move_blocked(from, via_y) and not is_move_blocked(via_y, to)
	return not (open_x or open_y)


func _has_door(b: int, cell: Vector2i, dir: Vector2i) -> bool:
	var doors: Dictionary = buildings[b].doors
	return doors.has(cell) and DIRS[doors[cell]] == dir


func _queue_rebuild() -> void:
	if _pending or not is_inside_tree():
		return
	_pending = true
	rebuild.call_deferred()


func rebuild() -> void:
	_pending = false
	_clear()
	if paint_layer == null or not _load_kit():
		return
	_find_buildings()
	_floors = Node2D.new()
	_floors.name = "Floors"
	add_child(_floors)
	_roofs = Node2D.new()
	_roofs.name = "Roofs"
	_roofs.z_index = 10
	add_child(_roofs)
	_walls = Node2D.new()
	_walls.name = "BuildingWalls"
	_walls.y_sort_enabled = true
	if wall_parent:
		wall_parent.add_child(_walls)
	else:
		y_sort_enabled = true
		add_child(_walls)
	_walls.global_position = paint_layer.global_position
	_floors.position = paint_layer.position
	_roofs.position = paint_layer.position
	for i in buildings.size():
		_build(i)
	_inside = -1


func _clear() -> void:
	for n in [_floors, _roofs, _walls]:
		if n and is_instance_valid(n):
			n.get_parent().remove_child(n)
			n.queue_free()
	_floors = null
	_roofs = null
	_walls = null
	building_of.clear()
	buildings.clear()


func _load_kit() -> bool:
	if not _kit.is_empty():
		return true
	var path := kit_dir.path_join("kit.json")
	if not FileAccess.file_exists(path):
		push_warning("BuildingBuilder: no kit.json in %s" % kit_dir)
		return false
	_kit = JSON.parse_string(FileAccess.get_file_as_string(path))
	return true


func _tex(index: int) -> Texture2D:
	if not _textures.has(index):
		_textures[index] = LitTexture.load_lit(kit_dir.path_join(_kit.file % index))
	return _textures[index]


## Groups painted cells into buildings (4-connected patches) and picks door sides.
func _find_buildings() -> void:
	var painted := {}
	for c in paint_layer.get_used_cells():
		painted[c] = paint_layer.get_cell_atlas_coords(c).x
	for start: Vector2i in painted:
		if building_of.has(start):
			continue
		var idx := buildings.size()
		var cells: Array[Vector2i] = []
		var todo: Array[Vector2i] = [start]
		building_of[start] = idx
		while not todo.is_empty():
			var c: Vector2i = todo.pop_back()
			cells.append(c)
			for d: Vector2i in DIRS.values():
				var n: Vector2i = c + d
				if painted.has(n) and not building_of.has(n):
					building_of[n] = idx
					todo.append(n)
		var doors := {}
		for c in cells:
			if painted[c] != DOOR:
				continue
			for side: String in DOOR_ORDER:
				if not painted.has(c + DIRS[side]):
					doors[c] = side
					break
		buildings.append({"cells": cells, "doors": doors, "front": [] as Array[Sprite2D]})


func _build(b: int) -> void:
	var info: Dictionary = buildings[b]
	var ts: int = _kit.tile_size
	# Each 64px movement cell is 2x2 kit tiles.
	var tiles := {}
	for c: Vector2i in info.cells:
		for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			tiles[c * 2 + d] = true
	var door_tiles := {}  # tile -> door piece index
	for c: Vector2i in info.doors:
		var side: String = info.doors[c]
		var along := Vector2i(1, 0) if side == "N" or side == "S" else Vector2i(0, 1)
		var first := c * 2
		if side == "S":
			first += Vector2i(0, 1)
		elif side == "E":
			first += Vector2i(1, 0)
		door_tiles[first] = [side, _kit.doors[side + "a"]]
		door_tiles[first + along] = [side, _kit.doors[side + "b"]]
	var roof := Node2D.new()
	roof.name = "Roof%d" % b
	roof.visible = show_roofs_in_editor or not Engine.is_editor_hint()
	_roofs.add_child(roof)
	info.roof = roof
	for t: Vector2i in tiles:
		var top_left := Vector2(t * ts)
		_add_floor(top_left)
		var missing := ""
		for side: String in ["N", "E", "S", "W"]:
			if not tiles.has(t + DIRS[side]):
				missing += side
		# Walls: one piece for the outside edges of this tile...
		var piece := -1
		if door_tiles.has(t) and missing == door_tiles[t][0]:
			piece = door_tiles[t][1]
		elif missing.length() == 1:
			piece = _kit.sides[missing]
		elif missing.length() == 2 and _kit.outer_corners.has(_corner_key(missing)):
			piece = _kit.outer_corners[_corner_key(missing)]
		elif missing.length() >= 2:
			piece = _kit.outer_multi.get(missing, -1)
		if piece >= 0:
			_add_wall(b, piece, top_left, missing)
		# ...plus a post for each inside (concave) corner.
		for corner: String in ["NE", "SE", "SW", "NW"]:
			var a: Vector2i = DIRS[corner[0]]
			var c2: Vector2i = DIRS[corner[1]]
			if tiles.has(t + a) and tiles.has(t + c2) and not tiles.has(t + a + c2):
				_add_wall(b, _kit.corners[corner], top_left, corner)
		_add_roof(roof, _roof_piece(tiles, t, missing), top_left)


## "NE" style key for two adjacent sides, or "" if they are opposite.
static func _corner_key(missing: String) -> String:
	var ns := "N" if missing.contains("N") else ("S" if missing.contains("S") else "")
	var ew := "E" if missing.contains("E") else ("W" if missing.contains("W") else "")
	return ns + ew if ns != "" and ew != "" else ""


func _roof_piece(tiles: Dictionary, t: Vector2i, missing: String) -> int:
	var r: Dictionary = _kit.roof
	match missing.length():
		0:
			for corner: String in ["NE", "SE", "SW", "NW"]:
				if not tiles.has(t + DIRS[corner[0]] + DIRS[corner[1]]):
					return r.valleys[corner]
			return r.interior
		1:
			return r.eaves[missing]
		2:
			var k := _corner_key(missing)
			if k != "":
				return r.hips[k]
			return r.ridges["EW" if missing == "NS" else "NS"]
		3:
			for side: String in ["N", "E", "S", "W"]:
				if not missing.contains(side):
					# Open on one side only: this is the end pointing away from it.
					return r.ends[{"N": "S", "S": "N", "E": "W", "W": "E"}[side]]
	return r.pyramid


func _add_floor(top_left: Vector2) -> void:
	var s := Sprite2D.new()
	# Plain texture on purpose: floors are flat, so they skip the normal map.
	s.texture = load(kit_dir.path_join(_kit.file % _kit.floor))
	s.centered = false
	s.region_enabled = true
	s.region_rect = Rect2(Vector2(_kit.floor_origin[0], _kit.floor_origin[1]), Vector2(_kit.tile_size, _kit.tile_size))
	s.position = top_left
	_floors.add_child(s)


## A wall piece. It sorts by the tile's bottom edge, except walls along the north
## edge only, which sort by the tile's top so a player inside stands in front of them.
func _add_wall(b: int, piece: int, top_left: Vector2, sides: String) -> void:
	var ts: float = _kit.tile_size
	var sort_y := top_left.y + ts
	if sides.contains("N") and not sides.contains("S"):
		sort_y = top_left.y + 12.0
	var s := Sprite2D.new()
	s.texture = _tex(piece)
	s.centered = false
	s.position = Vector2(top_left.x, sort_y)
	s.offset = Vector2(-_kit.floor_origin[0], top_left.y - sort_y - _kit.floor_origin[1])
	_walls.add_child(s)
	if sides.contains("S"):
		buildings[b].front.append(s)


func _add_roof(roof: Node2D, piece: int, top_left: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = _tex(piece)
	s.centered = false
	s.position = top_left - Vector2(_kit.floor_origin[0], _kit.floor_origin[1] + _kit.wall_height_px)
	roof.add_child(s)


func _fade(b: int, inside: bool) -> void:
	var info: Dictionary = buildings[b]
	var tw := create_tween().set_parallel()
	tw.tween_property(info.roof, "modulate:a", 0.0 if inside else 1.0, fade_time)
	for s: Sprite2D in info.front:
		tw.tween_property(s, "modulate:a", inside_wall_alpha if inside else 1.0, fade_time)
