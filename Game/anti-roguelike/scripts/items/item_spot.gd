@tool
class_name ItemSpot
extends Node2D
## Items placed in an area by hand (wiki: inventory-and-equipment), the same every
## loop. Put one in a scene on the cell where the items lie and fill in [member items].
## On the first visit of the day the TurnManager lays them on the ground there
## (DayState.ground); the player picks them up by stepping onto the cell.

const GROUP := &"item_spots"

## {item id: count} (data/items).
@export var items := {}
## Cell size of the area's grid.
@export var cell_size := Vector2i(64, 64)


func _enter_tree() -> void:
	add_to_group(GROUP)


## The cell this spot is on.
func cell() -> Vector2i:
	return Vector2i((global_position / Vector2(cell_size)).floor())


func _draw() -> void:
	# A marker in the editor only; in the game the ground items show instead.
	if Engine.is_editor_hint():
		draw_rect(Rect2(Vector2(-24, -24), Vector2(48, 48)), Color(1, 0.85, 0.3, 0.7), false, 2.0)
		draw_string(ThemeDB.fallback_font, Vector2(-22, -28), ", ".join(items.keys()), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 0.85, 0.3))
