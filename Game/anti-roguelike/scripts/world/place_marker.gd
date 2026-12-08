@tool
class_name PlaceMarker
extends Node2D
## A named spot in an area, for dialogue: "when seth reaches <place>" and
## "npc at <place>" (wiki: dialogue tags). Put it in the area scene and list its cells.
## Shown as a dashed box in the editor only.

const GROUP := &"places"

## The name used in dialogue, e.g. "front door of Seth's house". Case doesn't matter.
@export var place_name := "":
	set(v):
		place_name = v
		queue_redraw()
## Other names for the same spot.
@export var aliases: PackedStringArray = []
## Cells that count as this place.
@export var cells: Array[Vector2i] = []:
	set(v):
		cells = v
		queue_redraw()
@export var cell_size := Vector2i(64, 64)
## What looking at these cells says (inspect, L). Empty = nothing extra.
@export_multiline var description := ""


func _enter_tree() -> void:
	add_to_group(GROUP)


## True if [param name] is this place (any of its names, ignoring case and "the").
func is_called(name: String) -> bool:
	var want := _norm(name)
	if want == _norm(place_name):
		return true
	for a in aliases:
		if want == _norm(a):
			return true
	return false


func has_cell(c: Vector2i) -> bool:
	return cells.has(c)


static func _norm(s: String) -> String:
	var t := s.to_lower().strip_edges().replace("’", "'")
	if t.begins_with("the "):
		t = t.substr(4)
	return t


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	for c in cells:
		var r := Rect2(Vector2(c * cell_size) - global_position, Vector2(cell_size))
		draw_dashed_line(r.position, r.position + Vector2(r.size.x, 0), Color(0.5, 0.9, 1.0), 2.0, 6.0)
		draw_dashed_line(r.position + Vector2(0, r.size.y), r.end, Color(0.5, 0.9, 1.0), 2.0, 6.0)
		draw_dashed_line(r.position, r.position + Vector2(0, r.size.y), Color(0.5, 0.9, 1.0), 2.0, 6.0)
		draw_dashed_line(r.position + Vector2(r.size.x, 0), r.end, Color(0.5, 0.9, 1.0), 2.0, 6.0)
	if not cells.is_empty():
		draw_string(ThemeDB.fallback_font, Vector2(cells[0] * cell_size) - global_position + Vector2(4, 14), place_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.5, 0.9, 1.0))
