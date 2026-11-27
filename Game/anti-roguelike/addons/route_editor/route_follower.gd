@tool
class_name RouteFollower
extends Node
## Put this under a character (any Node2D). It moves its parent along a RouteData.
##
## The game's turn manager calls `apply_step(step)` once per world turn.
## In the editor, the Route Editor dock uses this node to draw and preview routes.

signal step_applied(step: int, cell: Vector2i)

## The route to follow. The Route Editor dock can create one for you.
@export var route: RouteData:
	set(value):
		route = value
		update_configuration_warnings()

## Optional: a TileMapLayer whose grid the route uses. If empty, `cell_size` is used
## with cell (0, 0) at the world origin.
@export var tile_map: TileMapLayer:
	set(value):
		tile_map = value
		update_configuration_warnings()

## Grid cell size in pixels, used when no tile_map is set.
@export var cell_size: Vector2 = Vector2(64, 64)

## Move to step 0 when the game starts.
@export var snap_on_ready: bool = true

var current_step: int = 0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if snap_on_ready and route and not route.is_empty():
		apply_step(0)


## Place the parent where the route says it is at `step`.
func apply_step(step: int) -> void:
	current_step = step
	var body := get_parent() as Node2D
	if body == null or route == null or route.is_empty():
		return
	var cell := route.cell_at_step(step)
	body.global_position = cell_to_global(cell)
	step_applied.emit(step, cell)


## The cell the parent is standing on right now.
func current_cell() -> Vector2i:
	var body := get_parent() as Node2D
	return global_to_cell(body.global_position) if body else Vector2i.ZERO


## Center of a grid cell, in global coordinates.
func cell_to_global(cell: Vector2i) -> Vector2:
	if tile_map:
		return tile_map.to_global(tile_map.map_to_local(cell))
	return (Vector2(cell) + Vector2(0.5, 0.5)) * cell_size


## Grid cell containing a global position.
func global_to_cell(pos: Vector2) -> Vector2i:
	if tile_map:
		return tile_map.local_to_map(tile_map.to_local(pos))
	return Vector2i((pos / cell_size).floor())


## Size of one cell in global units (for drawing).
func grid_cell_size() -> Vector2:
	if tile_map and tile_map.tile_set:
		return Vector2(tile_map.tile_set.tile_size) * tile_map.global_transform.get_scale()
	return cell_size


func _get_configuration_warnings() -> PackedStringArray:
	var w: PackedStringArray = []
	if not get_parent() is Node2D:
		w.append("RouteFollower must be a child of a Node2D (the character it moves).")
	if route == null:
		w.append("No route yet. Select this node and use the Route Editor dock to create one.")
	elif not route.find_jumps().is_empty():
		w.append("Route has jumps of more than one cell. See the Route Editor dock.")
	return w
