class_name GridPlayer
extends Sprite2D
## A player-controlled character that moves one grid cell per step (up/down/left/right
## only). Each step slides to the next cell while playing the walk cycle for the
## facing direction; standing still shows the idle frame.
##
## Controls: WASD or the arrow keys (hold to keep walking); Space waits one step;
## E / Enter interacts (e.g. enters a place on the world map). Walking into an enemy
## attacks it; Shift + a direction attacks whatever is there, friend or foe.

## Emitted after every action that costs a step (a move or a wait). The TurnManager
## listens to this to run the world's turn (see the wiki's turn-and-step-system).
signal stepped(steps_taken: int, cell: Vector2i)
## Emitted when the player tries to step onto [param target] and can't (a wall, the
## edge of the map...). AreaExit listens to this.
signal bumped(target: Vector2i)
## Emitted when the player attacks the cell [param target] on purpose (Shift +
## direction). The TurnManager resolves it.
signal attack_requested(target: Vector2i)
## Emitted when the player presses E / Enter, with the cell they face (talking to
## someone). The TurnManager starts a conversation if someone is there.
signal interact_requested(target: Vector2i)
## Emitted whenever the facing direction changes.
signal facing_changed(direction: Vector2i)
## Emitted whenever a new sprite frame is shown (CharacterGear follows this).
signal frame_shown(anim: String, direction: Vector2i, index: int)

## Input actions and their default keys. Created at runtime if the project's
## Input Map doesn't define them, so they can later be rebound in Project Settings.
const DEFAULT_KEYS := {
	&"move_up": [KEY_W, KEY_UP],
	&"move_down": [KEY_S, KEY_DOWN],
	&"move_left": [KEY_A, KEY_LEFT],
	&"move_right": [KEY_D, KEY_RIGHT],
	&"wait": [KEY_SPACE],
	&"interact": [KEY_E, KEY_ENTER],
	&"force_attack": [KEY_SHIFT],
}
const ACTION_DIRECTIONS := {
	&"move_up": Vector2i.UP,
	&"move_down": Vector2i.DOWN,
	&"move_left": Vector2i.LEFT,
	&"move_right": Vector2i.RIGHT,
}

## JSON written by tools/build_sprite_data.py (frames, hand masks, hand points).
@export_file("*.json") var sprite_data_path := ""
@export var cell_size := Vector2i(64, 64)
## Cell the character starts on.
@export var start_cell := Vector2i.ZERO
## Cells the character may enter. A zero-size rect means no limit.
@export var bounds := Rect2i()
## Seconds one step takes, walk cycle included. 0 = jump instantly, no walk frames.
@export var move_time := 0.32
## Combat numbers (data/combat/seth.tres). Empty = can't fight or be hurt.
@export var stats: CombatStats
## Frames per second of the "attack" animation, when the sprites have one.
@export var attack_fps := 14.0

var sprites: CharacterSprites
var cell := Vector2i.ZERO
## Where the player stood before their last action (followers step there).
var previous_cell := Vector2i.ZERO
var facing := Vector2i.DOWN
var steps_taken := 0
var moving := false
var current_anim := "idle"
var current_frame := 0
## False while the player can't act (e.g. dead at the end of a loop).
var input_enabled := true
## Hit points left. The TurnManager carries them between areas (DayState.player_hp).
var hp := 0
## Mana for spells (stats.max_mana_total()).
var mana := 0
## Optional extra rule for blocked cells, e.g. TurnManager.is_cell_occupied (NPCs).
var is_blocked: Callable
## Rules for walls and terrain between cells: each is (from, to) -> true if blocked,
## e.g. BuildingBuilder.is_move_blocked or GroundAutotiler.is_move_blocked.
var move_rules: Array[Callable] = []

var _tween: Tween


func _ready() -> void:
	ensure_input_actions()
	centered = true
	sprites = CharacterSprites.load_from(sprite_data_path) if sprite_data_path else CharacterSprites.new()
	cell = start_cell
	previous_cell = cell
	position = cell_to_position(cell)
	if stats:
		hp = stats.max_hp
		mana = stats.max_mana_total()
	show_frame("idle", 0)


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if event.is_action_pressed(&"interact"):
		# Not marked handled: the world map also uses E to enter places.
		interact_requested.emit(cell + facing)
		return
	if event.is_action_pressed(&"wait"):
		try_wait()
		get_viewport().set_input_as_handled()
		return
	for action: StringName in ACTION_DIRECTIONS:
		if event.is_action_pressed(action):
			if Input.is_action_pressed(&"force_attack"):
				try_attack(ACTION_DIRECTIONS[action])
			else:
				try_move(ACTION_DIRECTIONS[action])
			get_viewport().set_input_as_handled()
			return


func _process(_delta: float) -> void:
	# Keep walking while a direction key is held.
	if moving or not input_enabled or Input.is_action_pressed(&"force_attack"):
		return
	for action: StringName in ACTION_DIRECTIONS:
		if Input.is_action_pressed(action):
			try_move(ACTION_DIRECTIONS[action])
			return


## Turn to face [param direction] and step one cell that way if the cell is allowed.
## Returns true if the character moved.
func try_move(direction: Vector2i) -> bool:
	if moving:
		return false
	face(direction)
	var target := cell + direction
	if not can_enter(target):
		bumped.emit(target)
		return false
	previous_cell = cell
	cell = target
	steps_taken += 1
	stepped.emit(steps_taken, cell)
	var walk_frames := sprites.frame_count("walk", facing)
	if move_time <= 0.0 or walk_frames == 0:
		position = cell_to_position(cell)
		show_frame("idle", 0)
		return true
	moving = true
	show_frame("walk", 0)
	_tween = create_tween()
	_tween.tween_property(self, "position", cell_to_position(cell), move_time)
	_tween.finished.connect(_on_step_finished)
	# Frame changes as callbacks: they all fire in order even if a slow frame skips past them.
	var frames_tween := create_tween()
	for i in range(1, walk_frames):
		frames_tween.tween_interval(move_time / walk_frames)
		frames_tween.tween_callback(show_frame.bind("walk", i))
	return true


## Attack the next cell in [param direction] on purpose, whoever is there.
func try_attack(direction: Vector2i) -> bool:
	if moving:
		return false
	face(direction)
	attack_requested.emit(cell + direction)
	return true


## Spend one step on an attack toward [param direction]: the attack animation (if the
## character has one for this facing) with a small lunge, else just a quick lunge and back.
func spend_attack(direction: Vector2i) -> void:
	face(direction)
	previous_cell = cell
	steps_taken += 1
	stepped.emit(steps_taken, cell)
	if move_time <= 0.0:
		return
	moving = true
	var home := cell_to_position(cell)
	var n := sprites.frame_count("attack", facing)
	var length := maxf(move_time, n / attack_fps) if n > 0 else move_time
	var reach := 8.0 if n > 0 else 14.0
	_tween = create_tween()
	_tween.tween_property(self, "position", home + Vector2(direction) * reach, length * 0.35)
	_tween.tween_property(self, "position", home, length * 0.65)
	_tween.finished.connect(_on_step_finished)
	if n > 0:
		var frames_tween := create_tween()
		for i in n:
			frames_tween.tween_callback(show_frame.bind("attack", i))
			frames_tween.tween_interval(1.0 / attack_fps)


## Spend one step on a shot (bow or spell) toward [param direction]: a small recoil.
func spend_shot(direction: Vector2i) -> void:
	face(direction)
	previous_cell = cell
	steps_taken += 1
	stepped.emit(steps_taken, cell)
	if move_time <= 0.0:
		return
	moving = true
	var home := cell_to_position(cell)
	_tween = create_tween()
	_tween.tween_property(self, "position", home - Vector2(direction) * 5.0, move_time * 0.3)
	_tween.tween_property(self, "position", home, move_time * 0.7)
	_tween.finished.connect(_on_step_finished)


## Spend one step standing still. Takes as long as a move, so the world's turn can play out.
func try_wait() -> bool:
	if moving:
		return false
	previous_cell = cell
	steps_taken += 1
	stepped.emit(steps_taken, cell)
	if move_time > 0.0:
		moving = true
		_tween = create_tween()
		_tween.tween_interval(move_time)
		_tween.finished.connect(func() -> void: moving = false)
	return true


func face(direction: Vector2i) -> void:
	if direction == facing:
		return
	facing = direction
	if not moving:
		show_frame("idle", 0)
	facing_changed.emit(facing)


## True if the character may step from its cell onto [param target].
func can_enter(target: Vector2i) -> bool:
	if bounds.size != Vector2i.ZERO and not bounds.has_point(target):
		return false
	for rule in move_rules:
		if rule.is_valid() and rule.call(cell, target):
			return false
	if is_blocked.is_valid() and is_blocked.call(target):
		return false
	return true


func cell_to_position(c: Vector2i) -> Vector2:
	return Vector2(c * cell_size) + Vector2(cell_size) / 2.0


## The idle sprite for a facing.
func texture_for(direction: Vector2i) -> Texture2D:
	var frames: Array = sprites.strip("idle", direction).get("frames", [])
	return frames[0] if frames.size() > 0 else null


func show_frame(anim: String, index: int) -> void:
	var frames: Array = sprites.strip(anim, facing).get("frames", [])
	if frames.is_empty():
		return
	current_anim = anim
	current_frame = clampi(index, 0, frames.size() - 1)
	texture = frames[current_frame]
	frame_shown.emit(current_anim, facing, current_frame)


## Change how the character looks (another sprites.json, e.g. Seth in his boxers).
func set_look(json_path: String) -> void:
	sprite_data_path = json_path
	sprites = CharacterSprites.load_from(json_path)
	show_frame("idle", 0)


## Play [param anim] (e.g. "kiss") once in the current facing, then stand idle.
## Await it. Does nothing (returns at once) if there are no frames for this facing.
func play_anim(anim: String, fps := 8.0) -> void:
	var n := sprites.frame_count(anim, facing)
	for i in n:
		show_frame(anim, i)
		await get_tree().create_timer(1.0 / fps).timeout
	show_frame("idle", 0)


func _on_step_finished() -> void:
	moving = false
	show_frame("idle", 0)


static func ensure_input_actions() -> void:
	for action: StringName in DEFAULT_KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key: Key in DEFAULT_KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
