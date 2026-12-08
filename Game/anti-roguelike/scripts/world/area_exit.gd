@tool
class_name AreaExit
extends Node2D
## A way out of an area, and the way back in.
##
## Leaving: when the player stands on one of [member cells] and tries to step
## [member direction] (off the map, or into the wall the exit is drawn on), they
## travel to [member target_scene], arriving through the doorway called
## [member target_arrival] there.
##
## Arriving: a player arriving through [member id] is placed on [member arrive_cell],
## facing away from the exit.
##
## Shown as a yellow arrow in the editor and in game (placeholder until there's art).

const GROUP := &"area_entries"

@export var player: GridPlayer
@export var turn_manager: TurnManager
## Name of this doorway. Other areas send the player here with this id.
@export var id: StringName = &"world_map"
## Cells the exit can be taken from.
@export var cells := Rect2i(0, 0, 1, 1):
	set(v):
		cells = v
		queue_redraw()
## Which way the player walks to leave.
@export var direction := Vector2i.DOWN:
	set(v):
		direction = v
		queue_redraw()
## Where the player stands when arriving through this exit.
@export var arrive_cell := Vector2i.ZERO
@export_file("*.tscn") var target_scene := "res://scenes/areas/world_map.tscn"
## Doorway id in the target scene (for the world map: the place id of this area).
@export var target_arrival: StringName = &""
@export var cell_size := Vector2i(64, 64)
## What looking at it says (inspect, L). Empty = "The way to <target area>."
@export_multiline var description := ""



## What looking at this exit says.
func describe() -> String:
	if description != "":
		return description
	var where := target_scene.get_file().get_basename().replace("_", " ")
	return "The way to the %s." % where


## Joined on entering the tree, before any _ready, so the TurnManager finds it.
func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if player:
		player.bumped.connect(_on_bumped)


## Where to put a player arriving through [param arrival_id]: {cell, facing}, or {}.
func arrival_for(arrival_id: StringName) -> Dictionary:
	if arrival_id != id:
		return {}
	return {"cell": arrive_cell, "facing": -direction}


func _on_bumped(target: Vector2i) -> void:
	if not cells.has_point(player.cell) or target - player.cell != direction:
		return
	if turn_manager and not turn_manager.is_over:
		turn_manager.travel(target_scene, target_arrival)


func _draw() -> void:
	var col := Color(1.0, 0.85, 0.2, 0.85)
	for y in range(cells.position.y, cells.end.y):
		for x in range(cells.position.x, cells.end.x):
			var centre := Vector2(Vector2i(x, y) * cell_size) + Vector2(cell_size) / 2.0
			var d := Vector2(direction)
			var tip := centre + d * cell_size.x * 0.42
			var side := Vector2(-d.y, d.x) * 9.0
			var back := tip - d * 14.0
			draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), col)
