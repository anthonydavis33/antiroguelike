@tool
class_name GridFloor
extends Node2D
## Placeholder checkerboard floor for testing movement until real tilesets exist.

@export var size_in_cells := Vector2i(16, 10):
	set(value):
		size_in_cells = value
		queue_redraw()
@export var cell_size := Vector2i(64, 64):
	set(value):
		cell_size = value
		queue_redraw()
@export var color_a := Color("5f8f43"):
	set(value):
		color_a = value
		queue_redraw()
@export var color_b := Color("6a9a4c"):
	set(value):
		color_b = value
		queue_redraw()


func _draw() -> void:
	for y in size_in_cells.y:
		for x in size_in_cells.x:
			var color := color_a if (x + y) % 2 == 0 else color_b
			draw_rect(Rect2(Vector2(x, y) * Vector2(cell_size), Vector2(cell_size)), color)


## The cells this floor covers, for limiting where a GridPlayer can walk.
func get_bounds() -> Rect2i:
	return Rect2i(Vector2i.ZERO, size_in_cells)
