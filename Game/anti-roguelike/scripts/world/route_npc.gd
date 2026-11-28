class_name RouteNPC
extends Node2D
## An NPC or enemy that walks a hand-made route, one cell per world turn.
##
## Needs a RouteFollower child (draw its route with the Route Editor). The
## TurnManager calls take_turn() once per step. With [member sprite_data_path] set
## it shows its sprites (idle, and a walk cycle while moving); without, it draws a
## coloured placeholder with the first letter of its name.

const GROUP := &"route_npcs"

## Stable id used to remember what the player knows about this NPC across loops.
@export var npc_id: StringName = &""
@export var display_name := ""
## Placeholder body colour, also used for its path preview.
@export var color := Color(0.8, 0.5, 0.7)
## Seconds one step's move takes. 0 = jump instantly.
@export var move_time := 0.32
## sprites.json written by tools/import_pixellab_character.py (idle and walk frames).
@export_file("*.json") var sprite_data_path := ""
## Which way it faces before its first move.
@export var start_facing := Vector2i.DOWN

var cell := Vector2i.ZERO
## Steps this NPC has lost to being blocked. It walks route step (world step - delay),
## so after a block it carries on from where it stopped (GDD: Steps).
var delay := 0
var facing := Vector2i.DOWN
var sprites: CharacterSprites
var _tween: Tween
var _frames_tween: Tween
var _body: Sprite2D

@onready var follower: RouteFollower = $RouteFollower


func _ready() -> void:
	add_to_group(GROUP)
	if npc_id == &"":
		npc_id = StringName(name.to_snake_case())
	facing = start_facing
	if sprite_data_path:
		sprites = CharacterSprites.load_from(sprite_data_path)
		_body = Sprite2D.new()
		_body.name = "Body"
		add_child(_body)
		_show("idle", 0)
	place_at_step(0)


func route() -> RouteData:
	return follower.route if follower else null


## The cell the route says this NPC is on at [param step].
func cell_at(step: int) -> Vector2i:
	var r := route()
	return r.cell_at_step(step) if r and not r.is_empty() else cell


## Where this NPC will be at world step [param step], counting the steps it lost to blocks.
func planned_cell(step: int) -> Vector2i:
	return cell_at(step - delay)


## Jump straight to where the route says it is at [param step]. Clears any delay.
func place_at_step(step: int) -> void:
	if follower == null:
		return
	delay = 0
	cell = cell_at(step)
	global_position = follower.cell_to_global(cell)


## One world turn. If the player stands on the next cell the NPC is blocked: it
## stays put and falls one step behind, then continues its path from there.
func take_turn(step: int, player_cell: Vector2i, animate := true) -> void:
	var target := planned_cell(step)
	if target == player_cell and target != cell:
		delay += 1
		return
	if target == cell:
		return
	var delta := target - cell
	facing = Vector2i(signi(delta.x), 0) if absi(delta.x) >= absi(delta.y) else Vector2i(0, signi(delta.y))
	cell = target
	var to := follower.cell_to_global(cell)
	if _tween:
		_tween.kill()
	if animate and move_time > 0.0:
		_tween = create_tween()
		_tween.tween_property(self, "global_position", to, move_time)
		_play_walk()
	else:
		global_position = to
		_show("idle", 0)
	queue_redraw()


func _show(anim: String, index: int) -> void:
	if _body == null:
		return
	var frames: Array = sprites.strip(anim, facing).get("frames", [])
	if frames.is_empty():
		frames = sprites.strip("idle", facing).get("frames", [])
	if not frames.is_empty():
		_body.texture = frames[clampi(index, 0, frames.size() - 1)]


func _play_walk() -> void:
	if _body == null:
		return
	if _frames_tween:
		_frames_tween.kill()
	var n := sprites.frame_count("walk", facing)
	_show("walk", 0)
	_frames_tween = create_tween()
	for i in range(1, n):
		_frames_tween.tween_interval(move_time / n)
		_frames_tween.tween_callback(_show.bind("walk", i))
	_frames_tween.tween_interval(move_time / maxi(n, 1))
	_frames_tween.tween_callback(_show.bind("idle", 0))


func _draw() -> void:
	if _body:
		return
	# Placeholder body: a rounded block with a head and the first letter of the name.
	var body := Rect2(-14, -6, 28, 30)
	draw_rect(body, color.darkened(0.15))
	draw_circle(Vector2(0, -14), 11, color)
	draw_rect(body, Color(0.1, 0.08, 0.1), false, 2.0)
	draw_arc(Vector2(0, -14), 11, 0, TAU, 24, Color(0.1, 0.08, 0.1), 2.0)
	# A dot on the side the NPC faces.
	draw_circle(Vector2(facing) * Vector2(8, 6) + Vector2(0, -14), 2.5, Color(0.1, 0.08, 0.1))
	var font := ThemeDB.fallback_font
	var letter := display_name.left(1) if display_name else "?"
	draw_string(font, Vector2(-5, 16), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
