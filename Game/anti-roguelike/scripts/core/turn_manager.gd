class_name TurnManager
extends Node
## The world clock. The player acts, then the world acts (as in ADOM or NetHack).
##
## Every player action costs steps. After each step every RouteNPC moves to where
## its route says it is at that step. When the step budget runs out the catastrophe
## happens; some steps later the demons overrun the player, who dies, and the day
## starts again with only knowledge kept (LoopState).
##
## Step numbers: step 0 is waking up. After the player's first action it is step 1.

signal steps_changed(step: int, steps_left: int)
signal catastrophe_started
signal overrun
## Emitted just before the scene restarts for the next loop.
signal loop_ending

@export var player: GridPlayer
## Steps in a day before the catastrophe. 100 for now (wiki: time-loop).
@export var step_budget := 100
## Steps between the catastrophe and the demons reaching the player. Per the GDD this
## depends on how far the area is from the Maw (longer further away), so each area
## sets its own. 10 for the sandbox.
@export var steps_to_overrun := 10
## How far the player can see, in cells either side of them, for learning NPC paths.
## Roughly the camera's view.
@export var sight_half_extents := Vector2i(5, 3)
## Reload the scene to start the next loop. Tests turn this off.
@export var auto_restart := true
## Seconds between the overrun and the restart.
@export var restart_delay := 2.5

var step := 0
var catastrophe_happened := false
var is_over := false


func _ready() -> void:
	if player:
		player.stepped.connect(_on_player_acted)
		player.is_blocked = is_cell_occupied
	for npc in npcs():
		npc.place_at_step(0)
	_observe()
	steps_changed.emit(step, steps_left())


func npcs() -> Array[RouteNPC]:
	var out: Array[RouteNPC] = []
	for n in get_tree().get_nodes_in_group(RouteNPC.GROUP):
		out.append(n as RouteNPC)
	return out


func steps_left() -> int:
	return maxi(0, step_budget - step)


## Props in this group block the cell their origin (base) stands on.
const SOLID_GROUP := &"solid"


## True if an NPC or a solid prop (group "solid") is on [param cell].
func is_cell_occupied(cell: Vector2i) -> bool:
	for npc in npcs():
		if npc.cell == cell:
			return true
	for n in get_tree().get_nodes_in_group(SOLID_GROUP):
		var p := n as Node2D
		if p and Vector2i((p.global_position / Vector2(player.cell_size)).floor()) == cell:
			return true
	return false


## Spend [param cost] steps: each one is a world turn.
func advance(cost: int = 1) -> void:
	if is_over:
		return
	for i in cost:
		step += 1
		var last := i == cost - 1
		for npc in npcs():
			npc.take_turn(step, player.cell if player else Vector2i(-9999, -9999), last)
		_observe()
		if not catastrophe_happened and step >= step_budget:
			catastrophe_happened = true
			catastrophe_started.emit()
		if step >= step_budget + steps_to_overrun:
			_die()
			break
	steps_changed.emit(step, steps_left())


func _on_player_acted(_steps_taken: int, _cell: Vector2i) -> void:
	advance(1)


## Record which NPCs the player can see right now.
func _observe() -> void:
	if player == null:
		return
	for npc in npcs():
		var d := (npc.cell - player.cell).abs()
		if d.x <= sight_half_extents.x and d.y <= sight_half_extents.y:
			LoopState.mark_seen(npc.npc_id)


func _die() -> void:
	is_over = true
	if player:
		player.input_enabled = false
	overrun.emit()
	if auto_restart:
		await get_tree().create_timer(restart_delay).timeout
		restart_loop()


## Lock in this loop's knowledge and wake up again.
func restart_loop() -> void:
	loop_ending.emit()
	LoopState.end_loop()
	get_tree().reload_current_scene()


func _unhandled_input(event: InputEvent) -> void:
	# Debug: K skips 10 steps, so a 100-step day can be tested quickly.
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_K:
		if player and player.input_enabled and not player.moving:
			advance(10)
			get_viewport().set_input_as_handled()
