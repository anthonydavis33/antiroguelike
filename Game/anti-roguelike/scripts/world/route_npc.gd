class_name RouteNPC
extends Node2D
## An NPC or enemy that walks a hand-made route, one cell per world turn.
##
## Needs a RouteFollower child (draw its route with the Route Editor). The
## TurnManager calls take_turn() once per step. With [member sprite_data_path] set
## it shows its sprites (idle, and a walk cycle while moving); without, it draws a
## coloured placeholder with the first letter of its name.
##
## Combat (wiki: combat): with [member stats] set it has hit points and can be hurt.
## A [member hostile] one watches a cone in front of it; when it sees the player it
## leaves its route to chase and attack. If it loses sight of the player for
## [member give_up_steps] steps it walks back to where it left its route and carries
## on from there.

const GROUP := &"route_npcs"

enum State { FOLLOW, CHASE, RETURN }

## Stable id used to remember what the player knows about this NPC across loops.
@export var npc_id: StringName = &""
@export var display_name := ""
## Placeholder body colour, also used for its path preview.
@export var color := Color(0.8, 0.5, 0.7)
## Seconds one step's move takes. 0 = jump instantly.
@export var move_time := 0.32
## sprites.json written by tools/import_pixellab_character.py (idle and walk frames).
@export_file("*.json") var sprite_data_path := ""
## Which way it faces before its first move (unless its route turns it at step 0).
@export var start_facing := Vector2i.DOWN

@export_group("Combat")
## Combat numbers (data/combat/*.tres). Empty = can't be hurt.
@export var stats: CombatStats
## Attacks the player on sight. Walking into a hostile NPC attacks it.
@export var hostile := false
## How far it sees, in cells, in a cone in front of it.
@export var vision_range := 5
## Steps without seeing the player before it gives up the chase.
@export var give_up_steps := 3
## Frames per second of its "attack" animation, when its sprites have one.
@export var attack_fps := 14.0
## What it drops when it dies, the same every loop: {item id: count} (data/items).
@export var loot := {}
## Quest id that fails if this character dies while it's going (Trina's dog:
## lost-dog-quest).
@export var fails_quest := ""

var cell := Vector2i.ZERO
## In this area right now. A route can say when (RouteData: here_from_step,
## here_until_step, here_requires); the TurnManager hides it when it isn't, and then
## it takes no turns, can't be talked to and blocks nothing.
var present := true
## Steps this NPC has lost to being blocked. It walks route step (world step - delay),
## so after a block it carries on from where it stopped (GDD: Steps).
var delay := 0
var facing := Vector2i.DOWN
## Hit points left.
var hp := 0
var dead := false
var state := State.FOLLOW
## The area's TurnManager, set by it. Answers what this NPC can see and where it can step.
var world: TurnManager
## Steps since it last saw the player while chasing.
var lost_steps := 0
var last_seen := Vector2i.ZERO
## Where and at which route step it left its route to chase.
var left_cell := Vector2i.ZERO
var left_route_step := 0
var overlay: NpcOverlay
## Following the player (dialogue: "npc follows seth"), one step behind them.
var following := false
## True for a turn in which the player stood in its way.
var blocked_this_turn := false
## Hunting (the demons after the catastrophe): no route; it always knows where the
## player is and walks the shortest way to them, attacking when next to them.
var hunter := false
## What a hunter is after: another character, or null for the player. When its prey
## dies it hunts the player.
var hunt_target: RouteNPC
var sprites: CharacterSprites
var _tween: Tween
var _frames_tween: Tween
var _body: Sprite2D
## Its swappable parts (a CharacterLook child), if it has one.
var look: CharacterLook

@onready var follower: RouteFollower = $RouteFollower


func _ready() -> void:
	add_to_group(GROUP)
	if npc_id == &"":
		npc_id = StringName(name.to_snake_case())
	facing = start_facing
	if sprite_data_path:
		sprites = CharacterSprites.load_from(sprite_data_path)
		look = _find_look()
		var back := Node2D.new()
		back.name = "PartsBehind"
		add_child(back)
		_body = Sprite2D.new()
		_body.name = "Body"
		add_child(_body)
		var front := Node2D.new()
		front.name = "PartsFront"
		add_child(front)
		if look:
			look.setup(_body, back, front)
			# Parts it wears that drop (a dented helmet) join its loot.
			var worn := look.drops()
			if not worn.is_empty():
				loot = loot.duplicate()
				for id: String in worn:
					loot[id] = int(loot.get(id, 0)) + int(worn[id])
		_show("idle", 0)
	if stats:
		hp = stats.max_hp
	overlay = NpcOverlay.new()
	overlay.name = "Overlay"
	add_child(overlay)
	place_at_step(0)


func _find_look() -> CharacterLook:
	for c in get_children():
		if c is CharacterLook:
			return c
	return null


func route() -> RouteData:
	return follower.route if follower else null


## The cell the route says this NPC is on at [param step].
func cell_at(step: int) -> Vector2i:
	var r := route()
	return r.cell_at_step(r.route_step(step)) if r and not r.is_empty() else cell


## Where this NPC will be at world step [param step], counting the steps it lost to blocks.
func planned_cell(step: int) -> Vector2i:
	return cell_at(step - delay)


## Jump straight to where the route says it is at [param step]. Clears any delay.
func place_at_step(step: int) -> void:
	if follower == null:
		return
	delay = 0
	state = State.FOLLOW
	cell = cell_at(step)
	global_position = follower.cell_to_global(cell)
	var r := route()
	facing = r.facing_after(r.route_step(step), start_facing) if r and not r.is_empty() else start_facing
	_show("idle", 0)
	queue_redraw()


## One world turn. If the player stands on the next cell the NPC is blocked: it
## stays put and falls one step behind, then continues its path from there.
func take_turn(step: int, player_cell: Vector2i, animate := true) -> void:
	if dead:
		return
	blocked_this_turn = false
	if hunter and world and world.player:
		_hunt_turn(player_cell, animate)
		return
	if following and world and world.player:
		_follow_turn(player_cell, animate)
		return
	if hostile and world and stats and stats.can_attack():
		if _fight_turn(step, player_cell, animate):
			return
	var target := planned_cell(step)
	if target == player_cell and target != cell:
		delay += 1
		blocked_this_turn = true
		return
	if target != cell:
		_move_to(target, animate)
	_turn_as_planned(step)


## Turn the way the route says at this step (Route Editor turns), if it says one.
func _turn_as_planned(step: int) -> void:
	var r := route()
	if r == null or r.is_empty():
		return
	var turn := r.facing_at_step(r.route_step(step - delay))
	if turn == Vector2i.ZERO or turn == facing:
		return
	facing = turn
	if _frames_tween == null or not _frames_tween.is_running():
		_show("idle", 0)  # a walk that's playing shows the new facing when it ends
	queue_redraw()


## Shot or struck from afar: a hostile NPC knows where the player is and comes for them.
func provoke(player_cell: Vector2i, step: int) -> void:
	if not hostile or hunter or dead or stats == null or not stats.can_attack():
		return
	if state == State.FOLLOW:
		left_cell = cell
		left_route_step = step - delay
		overlay.alert()
	state = State.CHASE
	lost_steps = 0
	last_seen = player_cell
	face_toward(player_cell)


## Chasing, attacking or walking back. Returns false when it's just on its route.
func _fight_turn(step: int, player_cell: Vector2i, animate: bool) -> bool:
	var sees := world.can_see(self, player_cell)
	if sees:
		if state == State.FOLLOW:
			left_cell = cell
			left_route_step = step - 1 - delay
			overlay.alert()
		state = State.CHASE
		lost_steps = 0
		last_seen = player_cell
	elif state == State.CHASE:
		lost_steps += 1
		if lost_steps > give_up_steps:
			state = State.RETURN
			overlay.lost()
	match state:
		State.CHASE:
			if (player_cell - cell).abs().x + (player_cell - cell).abs().y == 1:
				_face(player_cell - cell)
				world.npc_attack(self)
				return true
			_step_toward(last_seen, animate)
			return true
		State.RETURN:
			if cell == left_cell:
				# Back on its route: carry on from where it left it.
				state = State.FOLLOW
				delay = step - left_route_step
				return false
			_step_toward(left_cell, animate)
			return true
	return false


## Hunting: attack the player if next to them, else take the next step of the
## shortest way to them. If other creatures block every way, it heads for the
## nearest gap as though they weren't there.
func _hunt_turn(player_cell: Vector2i, animate: bool) -> void:
	state = State.CHASE
	if hunt_target and (not is_instance_valid(hunt_target) or hunt_target.dead or not hunt_target.is_in_group(GROUP)):
		hunt_target = null  # its prey is dead (or gone): the player is next
	var goal := hunt_target.cell if hunt_target else player_cell
	var d := (goal - cell).abs()
	if d.x + d.y == 1:
		_face(goal - cell)
		if stats and stats.can_attack():
			if hunt_target:
				world.demon_attack(self, hunt_target)
			else:
				world.npc_attack(self)
		return
	var next := world.next_step(self, goal, TurnManager.HUNT_SEARCH_LIMIT)
	if next == cell:
		next = world.next_step(self, goal, TurnManager.HUNT_SEARCH_LIMIT, true)
	if next != cell:
		_move_to(next, animate)


## Following: step onto the cell the player just left, or toward them if that's no good.
func _follow_turn(player_cell: Vector2i, animate: bool) -> void:
	var d := (player_cell - cell).abs()
	if cell != player_cell and d.x + d.y == 1:
		_face(player_cell - cell)
		return  # right behind them already
	var prev := world.player.previous_cell
	var pd := (prev - cell).abs()
	if prev != player_cell and pd.x + pd.y <= 1 and (cell == player_cell or not world.is_cell_occupied(prev)):
		if prev != cell:
			_move_to(prev, animate)
		return
	var next := world.next_step(self, player_cell)
	if next != cell:
		_move_to(next, animate)


## Play [param anim] (e.g. "kiss") once in the current facing, then stand idle. Await it.
func play_anim(anim: String, fps := 8.0) -> void:
	if sprites == null:
		return
	var n := sprites.frame_count(anim, facing)
	for i in n:
		_show(anim, i)
		await get_tree().create_timer(1.0 / fps).timeout
	_show("idle", 0)


## Turn to look at [param target] (someone talking to it).
func face_toward(target: Vector2i) -> void:
	if target != cell:
		_face(target - cell)


func _step_toward(goal: Vector2i, animate: bool) -> void:
	var next := world.next_step(self, goal)
	if next != cell:
		_move_to(next, animate)


func _face(delta: Vector2i) -> void:
	facing = Vector2i(signi(delta.x), 0) if absi(delta.x) >= absi(delta.y) else Vector2i(0, signi(delta.y))
	_show("idle", 0)
	queue_redraw()


func _move_to(target: Vector2i, animate: bool) -> void:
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


## Take a resolved hit (Combat.resolve). Returns true if it died.
func take_hit(result: Dictionary) -> bool:
	hp = maxi(0, hp - int(result.damage))
	overlay.queue_redraw()
	if result.damage > 0:
		var t := create_tween()
		t.tween_property(self, "modulate", Color(1, 0.45, 0.45), 0.08)
		t.tween_property(self, "modulate", Color.WHITE, 0.2)
	if hp <= 0:
		die()
		return true
	return false


## Attack toward [param direction]: its attack animation (if it has one) with a small
## lunge, or just a short lunge.
func lunge(direction: Vector2i) -> void:
	var home := follower.cell_to_global(cell)
	if _tween:
		_tween.kill()
	var n := sprites.frame_count("attack", facing) if sprites else 0
	_tween = create_tween()
	_tween.tween_property(self, "global_position", home + Vector2(direction) * (8.0 if n > 0 else 14.0), 0.1)
	_tween.tween_property(self, "global_position", home, 0.18)
	if n > 0:
		_play_frames("attack", attack_fps)


## Killed: leaves the turn order and fades away.
func die(animate := true) -> void:
	dead = true
	remove_from_group(GROUP)
	if animate:
		var t := create_tween()
		t.tween_property(self, "modulate:a", 0.0, 0.5)
		t.tween_callback(hide)
	else:
		hide()


func _show(anim: String, index: int, direction := Vector2i.ZERO) -> void:
	if _body == null:
		return
	var dir := facing if direction == Vector2i.ZERO else direction
	var frames: Array = sprites.strip(anim, dir).get("frames", [])
	if frames.is_empty():
		frames = sprites.strip("idle", dir).get("frames", [])
	if not frames.is_empty():
		_body.texture = frames[clampi(index, 0, frames.size() - 1)]
	if look:
		look.show_frame(anim if not sprites.strip(anim, dir).is_empty() else "idle", index, dir)


## Play [param anim] once in the current facing (not awaited), then stand idle.
func _play_frames(anim: String, fps: float) -> void:
	if _body == null:
		return
	if _frames_tween:
		_frames_tween.kill()
	var dir := facing
	_frames_tween = create_tween()
	for i in sprites.frame_count(anim, dir):
		_frames_tween.tween_callback(_show.bind(anim, i, dir))
		_frames_tween.tween_interval(1.0 / fps)
	_frames_tween.tween_callback(_show.bind("idle", 0))


func _play_walk() -> void:
	if _body == null:
		return
	if _frames_tween:
		_frames_tween.kill()
	var dir := facing
	var n := sprites.frame_count("walk", dir)
	_show("walk", 0, dir)
	_frames_tween = create_tween()
	for i in range(1, n):
		_frames_tween.tween_interval(move_time / n)
		_frames_tween.tween_callback(_show.bind("walk", i, dir))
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
