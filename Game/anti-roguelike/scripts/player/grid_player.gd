class_name GridPlayer
extends Sprite2D
## A player-controlled character that moves one grid cell per key press
## (up/down/left/right only) and shows the sprite for the direction it faces.
## No animation yet: the facing sprite just swaps.
##
## Controls: WASD or the arrow keys. Holding a key repeats at the OS key-repeat rate.

## Emitted after every move. In the full game each move costs one step (see the wiki's turn-and-step-system).
signal stepped(steps_taken: int, cell: Vector2i)
## Emitted whenever the facing direction changes.
signal facing_changed(direction: Vector2i)

## Input actions and their default keys. Created at runtime if the project's
## Input Map doesn't define them, so they can later be rebound in Project Settings.
const DEFAULT_KEYS := {
	&"move_up": [KEY_W, KEY_UP],
	&"move_down": [KEY_S, KEY_DOWN],
	&"move_left": [KEY_A, KEY_LEFT],
	&"move_right": [KEY_D, KEY_RIGHT],
}
const ACTION_DIRECTIONS := {
	&"move_up": Vector2i.UP,
	&"move_down": Vector2i.DOWN,
	&"move_left": Vector2i.LEFT,
	&"move_right": Vector2i.RIGHT,
}

@export var cell_size := Vector2i(64, 64)
## Cell the character starts on.
@export var start_cell := Vector2i.ZERO
## Cells the character may enter. A zero-size rect means no limit.
@export var bounds := Rect2i()

@export_group("Facing sprites")
@export var texture_down: Texture2D
@export var texture_up: Texture2D
@export var texture_left: Texture2D
@export var texture_right: Texture2D

var cell := Vector2i.ZERO
var facing := Vector2i.DOWN
var steps_taken := 0


func _ready() -> void:
	ensure_input_actions()
	centered = true
	cell = start_cell
	position = cell_to_position(cell)
	_apply_facing_texture()


func _unhandled_input(event: InputEvent) -> void:
	for action: StringName in ACTION_DIRECTIONS:
		if event.is_action_pressed(action, true):
			try_move(ACTION_DIRECTIONS[action])
			get_viewport().set_input_as_handled()
			return


## Turn to face [param direction] and step one cell that way if the cell is allowed.
## Returns true if the character moved.
func try_move(direction: Vector2i) -> bool:
	face(direction)
	var target := cell + direction
	if not can_enter(target):
		return false
	cell = target
	position = cell_to_position(cell)
	steps_taken += 1
	stepped.emit(steps_taken, cell)
	return true


func face(direction: Vector2i) -> void:
	if direction == facing:
		return
	facing = direction
	_apply_facing_texture()
	facing_changed.emit(facing)


## Override or extend later for walls, NPCs and doors.
func can_enter(target: Vector2i) -> bool:
	if bounds.size == Vector2i.ZERO:
		return true
	return bounds.has_point(target)


func cell_to_position(c: Vector2i) -> Vector2:
	return Vector2(c * cell_size) + Vector2(cell_size) / 2.0


func texture_for(direction: Vector2i) -> Texture2D:
	match direction:
		Vector2i.UP:
			return texture_up
		Vector2i.LEFT:
			return texture_left
		Vector2i.RIGHT:
			return texture_right
		_:
			return texture_down


func _apply_facing_texture() -> void:
	var tex := texture_for(facing)
	if tex:
		texture = tex


static func ensure_input_actions() -> void:
	for action: StringName in DEFAULT_KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key: Key in DEFAULT_KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
