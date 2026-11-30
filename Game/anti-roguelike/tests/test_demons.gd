extends SceneTree
## Headless checks of the demons after the catastrophe (DemonSpawner) and the attack
## animations: demons appear out of sight when the budget runs out, walk the whole
## way to the player in about 30 steps, attack them, more come in waves, the same
## demons appear in the same places every loop, and the overrun still ends the day.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path Game/anti-roguelike -s res://tests/test_demons.gd

const TOWN := "res://scenes/areas/stillbrook.tscn"

var _fails := 0


func _initialize() -> void:
	OpeningScene.skip = true
	LoopState.reset()
	DayState.reset()
	Combat.rng.seed = 1
	var first := await _run_day()
	LoopState.end_loop()
	DayState.reset()
	var again := await _run_day()
	_check(first == again, "the same demons appear in the same places next loop (%s / %s)" % [first, again])
	await _everyone_is_hunted()
	await _attack_animations()
	print("FAILS: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _load(path: String) -> Node2D:
	var scene: Node2D = load(path).instantiate()
	var tm: TurnManager = scene.get_node("TurnManager")
	tm.auto_restart = false
	root.add_child(scene)
	await process_frame
	await process_frame
	return scene


## Stand in the middle of Stillbrook through the catastrophe. Returns where the first
## wave appeared.
func _run_day() -> Array:
	var scene := await _load(TOWN)
	var tm: TurnManager = scene.get_node("TurnManager")
	var seth: GridPlayer = scene.get_node("Actors/Seth")
	seth.input_enabled = false
	seth.move_time = 0.0
	seth.cell = Vector2i(18, 12)
	seth.position = seth.cell_to_position(seth.cell)
	seth.stats = seth.stats.duplicate()
	seth.stats.max_hp = 999
	seth.hp = 999
	var spawner := tm.demons
	_check(spawner != null, "every area at player level has a demon spawner")
	_check(tm.steps_to_overrun == 40, "the overrun comes 40 steps after the catastrophe")
	tm.step = tm.step_budget - 1
	tm.advance(1)
	_check(tm.catastrophe_happened, "catastrophe")
	var mine := spawner.spawned.filter(func(d: RouteNPC) -> bool: return d.hunt_target == null)
	_check(mine.size() == 2, "the first wave hunting Seth is 2 demons (%d)" % mine.size())
	var where := []
	for d: RouteNPC in mine:
		var off := (d.cell - seth.cell).abs()
		_check(off.x > tm.sight_half_extents.x or off.y > tm.sight_half_extents.y, "%s appears out of sight (%s)" % [d.display_name, d.cell])
		_check(d.hunter and d.hostile and d.stats != null and d.sprites != null, "%s hunts, has stats and art" % d.display_name)
		where.append(d.cell)
	_check(mine[0].display_name != mine[1].display_name, "different kinds of demon")
	for npc in tm.npcs():
		var off := (npc.cell - seth.cell).abs()
		if not npc.hunter and off.x <= spawner.bystander_range and off.y <= spawner.bystander_range:
			_check(spawner.hunted.has(npc.npc_id) and spawner.hunted[npc.npc_id].hunt_target == npc, "%s, near Seth, has a demon of its own" % npc.npc_id)
	# Wait in place until a demon is next to Seth.
	var reached := -1
	for i in 40:
		tm.advance(1)
		for d in spawner.spawned:
			var off := (d.cell - seth.cell).abs()
			if not d.dead and d.hunt_target == null and off.x + off.y == 1 and reached < 0:
				reached = tm.step - tm.step_budget
		if reached >= 0 or tm.is_over:
			break
	_check(reached >= 20 and reached <= 34, "the first demon reaches the player in about 30 steps (%d)" % reached)
	_check(spawner._living() >= 4, "more demons come in waves (%d)" % spawner._living())
	_check(spawner._living() <= spawner.max_demons, "but no more than %d hunt Seth" % spawner.max_demons)
	var hp := seth.hp
	for i in 3:
		tm.advance(1)
	_check(seth.hp < hp, "the demons attack (hp %d -> %d)" % [hp, seth.hp])
	while not tm.is_over and tm.step < tm.step_budget + 60:
		tm.advance(1)
	_check(tm.is_over and tm.step == tm.step_budget + tm.steps_to_overrun, "the overrun still ends the day at +40 (step %d)" % tm.step)
	scene.queue_free()
	await process_frame
	return where


## The demons attack everyone: Veronica near Seth gets a demon of her own, which kills
## her and then comes for Seth; in the cave, skeletons fight back.
func _everyone_is_hunted() -> void:
	DayState.reset()
	var scene := await _load(TOWN)
	var tm: TurnManager = scene.get_node("TurnManager")
	var seth: GridPlayer = scene.get_node("Actors/Seth")
	var veronica: RouteNPC = scene.get_node("Actors/Veronica")
	seth.input_enabled = false
	seth.move_time = 0.0
	seth.stats = seth.stats.duplicate()
	seth.stats.max_hp = 999
	seth.hp = 999
	tm.step = tm.step_budget - 1
	for npc in tm.npcs():
		npc.place_at_step(tm.step)
	seth.cell = veronica.cell + Vector2i(0, 3)
	while tm.is_cell_occupied(seth.cell):
		seth.cell += Vector2i.DOWN
	seth.position = seth.cell_to_position(seth.cell)
	tm.advance(1)
	var spawner := tm.demons
	_check(spawner.hunted.has(&"veronica"), "Veronica, near Seth, has a demon after her")
	var hers: RouteNPC = spawner.hunted.get(&"veronica")
	var log := []
	tm.combat_message.connect(func(t: String) -> void: log.append(t))
	for i in 60:
		tm.advance(1)
		if veronica.dead:
			break
	_check(veronica.dead, "her demon kills her (step +%d)" % (tm.step - tm.step_budget))
	_check(DayState.dead.has(tm._npc_key(veronica)), "and she stays dead today")
	_check(log.any(func(t: String) -> bool: return t.contains("Veronica")), "Seth sees it happen in the combat log")
	tm.advance(1)
	_check(hers.dead or hers.hunt_target == null, "then her demon comes for Seth")
	scene.queue_free()
	await process_frame

	# The cave: a skeleton strikes back at the demon that attacks it.
	DayState.reset()
	scene = await _load("res://scenes/areas/first_cave.tscn")
	tm = scene.get_node("TurnManager")
	seth = scene.get_node("Actors/Seth")
	seth.input_enabled = false
	seth.move_time = 0.0
	var skel: RouteNPC = scene.get_node("Actors/Skeleton1")
	var demon: RouteNPC = tm.demons._spawn(skel.cell + Vector2i(1, 0) if not tm.is_cell_occupied(skel.cell + Vector2i(1, 0)) else skel.cell + Vector2i(-1, 0), skel)
	demon.stats = demon.stats.duplicate()
	demon.stats.dodge = 0
	var skel_hp := skel.hp
	var demon_hp := demon.hp
	tm.demon_attack(demon, skel)
	_check(skel.hp < skel_hp or skel.dead, "the demon hurts the skeleton")
	_check(skel.dead or demon.hp < demon_hp, "a skeleton fights back (demon hp %d -> %d)" % [demon_hp, demon.hp])
	scene.queue_free()
	await process_frame


func _attack_animations() -> void:
	DayState.reset()
	var scene := await _load(TOWN)
	var seth: GridPlayer = scene.get_node("Actors/Seth")
	seth.input_enabled = false
	for d in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT]:
		_check(seth.sprites.frame_count("attack", d) == 6, "Seth has a 6-frame attack facing %s" % d)
	var shown := []
	seth.frame_shown.connect(func(anim: String, _d: Vector2i, _i: int) -> void: shown.append(anim))
	seth.spend_attack(Vector2i.RIGHT)
	await create_timer(0.8).timeout
	_check(shown.has("attack"), "attacking plays the attack animation")
	_check(not seth.moving and seth.current_anim == "idle", "then he stands idle and can act again")
	var skel := CharacterSprites.load_from("res://art/characters/skeleton/sprites.json")
	_check(skel.frame_count("attack", Vector2i.DOWN) > 0, "the skeleton has an attack animation")
	scene.queue_free()
	await process_frame


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)
