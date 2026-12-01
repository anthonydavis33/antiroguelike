class_name DemonLands
extends Node2D
## On the world map, the land the demons have covered since the catastrophe (wiki:
## the-catastrophe, world-map-travel): each tile turns red once the demon front from
## the Maw (MawFront) reaches it, spreading outward step by step.
##
## A placeholder look. Later these tiles get their own corrupted art (post-mvp).

## The red laid over a covered tile.
@export var tint := Color(0.75, 0.05, 0.02, 0.45)
## Seconds a newly covered tile takes to turn red.
@export var fade_time := 0.6

var turn_manager: TurnManager
## The world map's tiles: which cells to cover and where they are.
var tiles: TileMapLayer
## Covered cells -> how red they are so far (0..1).
var covered := {}


func _ready() -> void:
	if turn_manager:
		turn_manager.steps_changed.connect(func(_s: int, _l: int) -> void: refresh())
	refresh()


## Cover every tile the front has reached by now.
func refresh() -> void:
	var maw := MawFront.get_default()
	if maw == null or turn_manager == null or tiles == null:
		return
	var elapsed := turn_manager.step - turn_manager.step_budget
	if elapsed < 0:
		return
	var fresh := false
	for c: Vector2i in tiles.get_used_cells():
		if not covered.has(c) and maw.tiles_from_maw(c) * maw.steps_per_tile <= elapsed:
			covered[c] = 0.0 if is_inside_tree() and fade_time > 0.0 else 1.0
			fresh = true
	if fresh:
		set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	var done := true
	for c: Vector2i in covered:
		if covered[c] < 1.0:
			covered[c] = minf(1.0, covered[c] + delta / fade_time)
			done = false
	queue_redraw()
	if done:
		set_process(false)


## True if the demons have covered [param c].
func is_covered(c: Vector2i) -> bool:
	return covered.has(c)


func _draw() -> void:
	if tiles == null or tiles.tile_set == null:
		return
	var size := Vector2(tiles.tile_set.tile_size)
	for c: Vector2i in covered:
		var at := tiles.to_global(tiles.map_to_local(c)) - global_position - size / 2.0
		draw_rect(Rect2(at, size), Color(tint, tint.a * covered[c]))
