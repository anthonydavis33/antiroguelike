class_name ItemPickup
extends Node2D
## Items lying on one cell (loot an enemy dropped). The player picks them up by
## stepping onto the cell; that's part of the move and costs nothing extra.
## The TurnManager makes these from DayState.ground, so they stay put for the day.

const GROUP := &"item_pickups"
const ICON := 30.0
## How far above the cell's middle the node sits (see _draw).
const LIFT := 24.0

var cell := Vector2i.ZERO
## [[item id, count]], drawn as a small pile.
var contents: Array = []
var _bob := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.4)


func _process(delta: float) -> void:
	_bob = fmod(_bob + delta * 2.5, TAU)
	queue_redraw()


func _draw() -> void:
	var n := contents.size()
	# The node sits a little above the cell's middle, so whoever stands here is drawn
	# over it (y-sort); the pile itself is drawn lower, at their feet.
	draw_set_transform(Vector2(0, LIFT + 14 + sin(_bob) * 2.0))
	draw_circle(Vector2(0, 12 - sin(_bob) * 2.0), ICON * 0.45, Color(0, 0, 0, 0.25))
	for i in n:
		var off := Vector2((i - (n - 1) / 2.0) * ICON * 0.55, -i * 3.0)
		var r := Rect2(off - Vector2(ICON, ICON) / 2.0, Vector2(ICON, ICON))
		# A soft glow so loot reads against any ground.
		draw_circle(off, ICON * 0.62, Color(1, 0.95, 0.6, 0.22))
		ItemData.draw_icon(self, str(contents[i][0]), r)
