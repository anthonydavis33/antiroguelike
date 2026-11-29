class_name OpeningScene
extends Node
## The first loop's opening (wiki: seth, "First loop (scripted)"): Seth wakes in bed in
## his boxers, walks to the wardrobe and dresses, walks to Veronica and kisses her on
## the cheek, then her morning conversation opens. When it ends the player has Seth.
##
## Only on loop 1, when waking up at step 0. Every action still spends steps (the step
## meter is hidden on loop 1). Hold Escape to speed it up.

signal finished

## Tests turn the opening off (it would move Seth on its own).
static var skip := false

@export var turn_manager: TurnManager
@export var player: GridPlayer
@export var veronica: RouteNPC
## Seth's look while he's in his boxers, and once dressed.
@export_file("*.json") var boxers_look := "res://art/characters/seth/boxers/sprites.json"
@export_file("*.json") var dressed_look := "res://art/characters/seth/sprites.json"
## Where Seth stands to dress, and which way he faces (the wardrobe).
@export var dress_cell := Vector2i(32, 9)
@export var dress_facing := Vector2i.UP
## Seconds before Seth gets up (the wake-up fade).
@export var wake_delay := 1.4

var playing := false


func _ready() -> void:
	if skip or LoopState.loop_number != 1 or DayState.arrival != &"" or DayState.step != 0:
		return
	if player == null or turn_manager == null:
		return
	playing = true
	player.input_enabled = false
	_wear_boxers()
	_run.call_deferred()


func _wear_boxers() -> void:
	player.set_look(boxers_look)
	var gear := player.get_node_or_null("Gear") as CharacterGear
	if gear and gear.held_item:
		gear.held_item.visible = false
	var overlay := player.get_node_or_null("HandOverlay") as CanvasItem
	if overlay:
		overlay.visible = false


func _dress() -> void:
	var t := create_tween()
	t.tween_property(player, "modulate", Color(1.6, 1.6, 1.6), 0.15)
	t.tween_callback(func() -> void:
		player.set_look(dressed_look)
		var gear := player.get_node_or_null("Gear") as CharacterGear
		if gear and gear.held_item:
			gear.held_item.visible = gear.item_visible)
	t.tween_property(player, "modulate", Color.WHITE, 0.25)
	await t.finished


func _run() -> void:
	await _wait(wake_delay)
	# Out of bed, to the wardrobe.
	await _walk_to(dress_cell)
	player.face(dress_facing)
	await _wait(0.4)
	await _dress()
	await _spend_step()  # dressing is equipping: a step (GDD)
	await _wait(0.3)
	# To Veronica, and a kiss on the cheek.
	if veronica and not veronica.dead:
		await _walk_next_to(veronica)
		player.face(_dir(veronica.cell - player.cell))
		veronica.face_toward(player.cell)
		await _wait(0.2)
		_float_heart()
		await _both_kiss()
		DayState.flags["kissed-veronica"] = true
		await _spend_step()
		# Her morning conversation. The player gets Seth back when it ends.
		var dialogue := turn_manager.dialogue
		if dialogue:
			var c := dialogue.pick_conversation(veronica, false)
			if not c.is_empty() and dialogue.start(c, veronica, false):
				await dialogue.finished
	_end()


func _end() -> void:
	Engine.time_scale = 1.0
	playing = false
	if not turn_manager.is_over:
		player.input_enabled = true
	finished.emit()


func _both_kiss() -> void:
	# Seth's kiss is drawn facing west and Veronica's facing east; other ways round
	# they just stand close (placeholder until the other directions exist).
	veronica.play_anim("kiss", 10.0)  # runs alongside Seth's
	if player.sprites.frame_count("kiss", player.facing) > 0:
		await player.play_anim("kiss", 10.0)
	else:
		await _wait(0.9)


func _float_heart() -> void:
	var l := Label.new()
	l.text = "♥"
	l.z_index = 40
	l.add_theme_color_override("font_color", Color(1.0, 0.4, 0.5))
	l.add_theme_color_override("font_outline_color", Color(0.25, 0.05, 0.1))
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_font_size_override("font_size", 26)
	player.get_parent().add_child(l)
	l.global_position = (player.global_position + veronica.global_position) / 2.0 + Vector2(-8, -100)
	var t := l.create_tween()
	t.tween_property(l, "position:y", l.position.y - 30, 1.2)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.6).set_delay(0.7)
	t.tween_callback(l.queue_free)


# --- Walking ------------------------------------------------------------------------

## Step by step to [param goal] (each step costs a step, as if the player walked).
func _walk_to(goal: Vector2i) -> void:
	for i in 40:
		if player.cell == goal:
			return
		var next := _first_step(player.cell, [goal])
		if next == player.cell:
			await _spend_step()
		else:
			await _step(next - player.cell)


## Walk until next to [param npc] (it may be walking too).
func _walk_next_to(npc: RouteNPC) -> void:
	for i in 40:
		var d := (npc.cell - player.cell).abs()
		if d.x + d.y == 1:
			return
		var goals: Array[Vector2i] = []
		for dir in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			goals.append(npc.cell + dir)
		var next := _first_step(player.cell, goals)
		if next == player.cell:
			await _spend_step()
		else:
			await _step(next - player.cell)


func _step(dir: Vector2i) -> void:
	if not player.try_move(dir):
		await _spend_step()
		return
	while player.moving:
		await get_tree().process_frame


func _spend_step() -> void:
	player.try_wait()
	while player.moving:
		await get_tree().process_frame


## The first cell on the shortest way from [param start] to any of [param goals].
func _first_step(start: Vector2i, goals: Array[Vector2i]) -> Vector2i:
	var came := {start: start}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty() and came.size() < 600:
		var c: Vector2i = queue.pop_front()
		if goals.has(c) and c != start:
			var cur := c
			while came[cur] != start:
				cur = came[cur]
			return cur
		for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var n: Vector2i = c + d
			if not came.has(n) and _passable(c, n):
				came[n] = c
				queue.append(n)
	return start


func _passable(a: Vector2i, b: Vector2i) -> bool:
	if player.bounds.size != Vector2i.ZERO and not player.bounds.has_point(b):
		return false
	for rule in player.move_rules:
		if rule.is_valid() and rule.call(a, b):
			return false
	return not (player.is_blocked.is_valid() and player.is_blocked.call(b))


static func _dir(d: Vector2i) -> Vector2i:
	if absi(d.x) >= absi(d.y):
		return Vector2i(signi(d.x), 0)
	return Vector2i(0, signi(d.y))


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _input(event: InputEvent) -> void:
	# Hold Escape to fast-forward the opening.
	if not playing or not (event is InputEventKey):
		return
	if (event as InputEventKey).keycode == KEY_ESCAPE:
		Engine.time_scale = 4.0 if event.pressed else 1.0
