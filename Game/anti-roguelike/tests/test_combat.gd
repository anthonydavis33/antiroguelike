extends SceneTree
## Headless checks of melee combat (wiki: combat) in the first cave and Stillbrook:
## the damage rule, bump attacks, Shift attacks on friends, skeleton vision (cone,
## rock blocks it), chasing, giving up and returning to the route, killing, dying,
## what the player learns, and the dead staying dead for the rest of the day.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path Game/anti-roguelike -s res://tests/test_combat.gd

var _fails := 0


func _initialize() -> void:
	OpeningScene.skip = true  # the loop-1 opening would move Seth by itself
	LoopState.reset()
	DayState.reset()
	_rules()
	await _cave()
	await _town()
	await _travel_keeps_the_dead()
	print("FAILS: %d" % _fails)
	quit(1 if _fails > 0 else 0)


## No dodges or crits, so every hit is predictable.
func _steady(path: String) -> CombatStats:
	var s: CombatStats = load(path).duplicate()
	s.dodge = 0
	s.crit = 0
	s.agility = 0
	s.luck = 0
	return s


func _rules() -> void:
	var seth := _steady("res://data/combat/seth.tres")
	var skel := _steady("res://data/combat/skeleton.tres")
	var hit := Combat.base_damage(seth, skel)
	_check(hit.damage == 2 and hit.note == "vulnerable", "fists: (1 + strength 1 - defence 1) x2 vulnerable = 2 (got %s)" % hit)
	_check(Combat.base_damage(skel, seth).damage == 2, "rusty sword: 2 - defence 0 = 2")
	skel.immunities = [&"bludgeoning"]
	skel.vulnerabilities = []
	_check(Combat.base_damage(seth, skel).damage == 0, "immune: 0")
	var always := _steady("res://data/combat/seth.tres")
	always.dodge = 100
	_check(Combat.resolve(skel, always).dodged, "100% dodge always dodges")
	var critter := _steady("res://data/combat/skeleton.tres")
	critter.crit = 100
	_check(Combat.resolve(critter, seth).damage == 4, "a crit doubles the damage")


func _load(path: String) -> Node2D:
	var scene: Node2D = load(path).instantiate()
	var turns: TurnManager = scene.get_node("TurnManager")
	turns.auto_restart = false
	root.add_child(scene)
	await process_frame
	var seth: GridPlayer = scene.get_node("Actors/Seth")
	seth.input_enabled = false
	seth.move_time = 0.0
	seth.stats = _steady("res://data/combat/seth.tres")
	seth.hp = seth.stats.max_hp
	for npc in turns.npcs():
		npc.move_time = 0.0
		if npc.stats:
			npc.stats = _steady(npc.stats.resource_path)
	return scene


func _put(seth: GridPlayer, c: Vector2i, facing := Vector2i.DOWN) -> void:
	seth.cell = c
	seth.position = seth.cell_to_position(c)
	seth.face(facing)


func _put_npc(npc: RouteNPC, c: Vector2i, facing: Vector2i) -> void:
	npc.cell = c
	npc.global_position = npc.follower.cell_to_global(c)
	npc.facing = facing


func _cave() -> void:
	var cave := await _load("res://scenes/areas/first_cave.tscn")
	var turns: TurnManager = cave.get_node("TurnManager")
	var seth: GridPlayer = cave.get_node("Actors/Seth")
	var skel: RouteNPC = cave.get_node("Actors/Skeleton2")
	var others: Array[RouteNPC] = [cave.get_node("Actors/Skeleton1"), cave.get_node("Actors/Skeleton3")]
	for o in others:  # out of the way for these checks
		o.hostile = false
	_check(skel.hostile and skel.hp == 8, "skeleton 2 is hostile with 8 HP")

	# Vision: a cone in front, blocked by rock.
	_put_npc(skel, Vector2i(9, 8), Vector2i.LEFT)
	_check(turns.can_see(skel, Vector2i(6, 8)), "sees 3 cells ahead")
	_check(turns.can_see(skel, Vector2i(7, 9)), "sees diagonally ahead, inside the cone")
	_check(not turns.can_see(skel, Vector2i(12, 8)), "doesn't see behind it")
	_check(turns.can_see(skel, Vector2i(10, 8)), "senses someone right behind it")
	_check(not turns.has_line_of_sight(Vector2i(9, 8), Vector2i(9, 4)), "rock blocks sight (the wall at row 7)")
	_check(not turns.vision_cells(skel).is_empty(), "has vision cells to show")

	# Bump attack: walking into a hostile attacks it, costs a step.
	_put_npc(skel, Vector2i(6, 8), Vector2i.UP)
	_put(seth, Vector2i(5, 8), Vector2i.RIGHT)
	var step0 := turns.step
	_check(not seth.try_move(Vector2i.RIGHT), "bumping doesn't move Seth")
	_check(skel.hp == 6, "the bump hit for 2 (got %d)" % skel.hp)
	_check(turns.step == step0 + 1, "an attack costs one step")
	_check(LoopState.knows_stat(&"skeleton", "hp"), "learned its HP by hitting it")
	_check(LoopState.known_stats[&"skeleton"].get("weak", {}).has(&"bludgeoning"), "learned it's weak to bludgeoning")
	_check(skel.state == RouteNPC.State.CHASE, "it noticed Seth")
	_check(seth.hp == 18, "and hit back for 2 (got %d)" % seth.hp)
	_check(LoopState.knows_stat(&"skeleton", "attack"), "learned its attack by being hit")

	# Chase: back off; it follows.
	_put(seth, Vector2i(6, 10), Vector2i.DOWN)
	_put_npc(skel, Vector2i(6, 7), Vector2i.DOWN)
	seth.try_wait()
	_check(skel.cell == Vector2i(6, 8), "it walks toward Seth (got %s)" % skel.cell)
	seth.try_wait()
	_check(skel.cell == Vector2i(6, 9), "and again (got %s)" % skel.cell)
	var hp_before := seth.hp
	seth.try_wait()
	_check(skel.cell == Vector2i(6, 9) and seth.hp == hp_before - 2, "next to Seth it attacks instead of moving")

	# Give up: Seth vanishes out of sight; after a few steps it goes back to its route.
	_put(seth, Vector2i(16, 2))
	for i in skel.give_up_steps + 1:
		seth.try_wait()
	_check(skel.state == RouteNPC.State.RETURN, "it gave up the chase (state %d)" % skel.state)
	for i in 20:
		seth.try_wait()
		if skel.state == RouteNPC.State.FOLLOW:
			break
	_check(skel.state == RouteNPC.State.FOLLOW, "it walked back to its route")
	seth.try_wait()
	_check(skel.cell == skel.planned_cell(turns.step), "and carries on along it")

	# Kill it.
	_put_npc(skel, Vector2i(9, 8), Vector2i.UP)
	skel.state = RouteNPC.State.FOLLOW
	_put(seth, Vector2i(8, 8), Vector2i.RIGHT)
	for i in 6:
		if skel.dead:
			break
		seth.try_attack(Vector2i.RIGHT)
	_check(skel.dead, "skeleton 2 dies")
	_check(not turns.npcs().has(skel), "the dead leave the turn order")
	_check(not turns.is_cell_occupied(Vector2i(9, 8)), "its cell is free")
	_check(DayState.dead.size() == 1, "today remembers it's dead")

	# Dying: Seth at 1 HP next to a hostile skeleton.
	var killer: RouteNPC = others[0]
	killer.hostile = true
	_put_npc(killer, Vector2i(4, 4), Vector2i.DOWN)
	_put(seth, Vector2i(4, 5), Vector2i.UP)
	seth.hp = 1
	var died := [false]
	turns.player_died.connect(func() -> void: died[0] = true)
	seth.try_wait()
	_check(died[0] and turns.is_over and seth.hp == 0, "Seth dies at 0 HP")
	cave.queue_free()
	await process_frame


func _town() -> void:
	DayState.reset()
	var town := await _load("res://scenes/areas/stillbrook.tscn")
	var turns: TurnManager = town.get_node("TurnManager")
	var seth: GridPlayer = town.get_node("Actors/Seth")
	var veronica: RouteNPC = town.get_node("Actors/Veronica")
	_put(seth, veronica.cell + Vector2i(0, -1), Vector2i.DOWN)
	var full := veronica.hp
	_check(not seth.try_move(Vector2i.DOWN), "walking into Veronica is blocked")
	_check(veronica.hp == full, "...and doesn't hurt her")
	seth.try_attack(Vector2i.DOWN)
	_check(veronica.hp < full, "Shift + direction attacks her on purpose (%d -> %d)" % [full, veronica.hp])
	_check(not veronica.hostile, "she doesn't fight back")
	var tree := town.get_tree().get_nodes_in_group(&"blocks_sight")
	_check(not tree.is_empty(), "trees block sight")
	town.queue_free()
	await process_frame


## Kill a skeleton, leave the cave and come back: it's still dead today.
func _travel_keeps_the_dead() -> void:
	DayState.reset()
	change_scene_to_file("res://scenes/areas/first_cave.tscn")
	await _settle()
	var skel: RouteNPC = current_scene.get_node("Actors/Skeleton1")
	skel.die(false)
	DayState.dead[current_scene.get_node("TurnManager")._npc_key(skel)] = true
	_seth().hp = 11
	current_scene.get_node("TurnManager").travel("res://scenes/areas/world_map.tscn", &"first_cave")
	await _settle()
	current_scene.get_node("TurnManager").travel("res://scenes/areas/first_cave.tscn", &"world_map")
	await _settle()
	var again: RouteNPC = current_scene.get_node("Actors/Skeleton1")
	_check(again.dead and not again.visible, "the skeleton is still dead after leaving and coming back")
	_check(_seth().hp == 11, "Seth's HP carried across areas (got %d)" % _seth().hp)


func _settle() -> void:
	for i in 3:
		await process_frame
	current_scene.get_node("TurnManager").auto_restart = false
	_seth().input_enabled = false
	_seth().move_time = 0.0


func _seth() -> GridPlayer:
	return current_scene.get_node("Actors/Seth")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
		print("FAIL: ", what)
	else:
		print("ok: ", what)
