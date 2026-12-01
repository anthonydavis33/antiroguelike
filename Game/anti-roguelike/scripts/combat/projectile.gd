class_name Projectile
extends Node2D
## An arrow or a spell bolt flying from the shooter to where the shot stops, then a
## small burst. Only a visual: the hit is resolved at once (TurnManager.player_shoot).
## Placeholder look, drawn in code.

## Seconds per cell of flight.
const SECONDS_PER_CELL := 0.035

var look: StringName = &"arrow"
var color := Color.WHITE
var _dir := Vector2.RIGHT
var _burst := 0.0


## Fly from [param from] to [param to] (positions in [param parent]).
static func launch(parent: Node, from: Vector2, to: Vector2, shot: Dictionary) -> Projectile:
	var p := Projectile.new()
	p.look = shot.get("look", &"arrow")
	p.color = shot.get("color", Color.WHITE)
	p.position = from + Vector2(0, -20)
	p._dir = (to - from).normalized() if to != from else Vector2.RIGHT
	p.z_index = 35
	p.z_as_relative = false
	parent.add_child(p)
	var t := p.create_tween()
	t.tween_property(p, "position", to + Vector2(0, -20), maxf(0.08, from.distance_to(to) / 64.0 * SECONDS_PER_CELL))
	t.tween_property(p, "_burst", 1.0, 0.25)
	t.tween_callback(p.queue_free)
	return p


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _burst > 0.0:
		var r := 6.0 + 18.0 * _burst
		draw_circle(Vector2.ZERO, r, Color(color, 0.6 * (1.0 - _burst)))
		return
	if look == &"bolt":
		draw_circle(Vector2.ZERO, 9.0, Color(color, 0.35))
		draw_circle(Vector2.ZERO, 5.0, color)
		draw_line(Vector2.ZERO, -_dir * 18.0, Color(color, 0.5), 4.0)
	else:
		var tail := -_dir * 22.0
		draw_line(tail, Vector2.ZERO, Color(0.45, 0.3, 0.18), 2.0)
		draw_line(tail, tail + _dir.rotated(2.5) * -6.0, Color(0.9, 0.9, 0.85), 2.0)
		draw_line(tail, tail + _dir.rotated(-2.5) * -6.0, Color(0.9, 0.9, 0.85), 2.0)
		draw_colored_polygon(PackedVector2Array([_dir * 5.0, _dir.rotated(2.2) * 4.0, _dir.rotated(-2.2) * 4.0]), Color(0.8, 0.8, 0.85))
