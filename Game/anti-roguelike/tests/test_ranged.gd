extends SceneTree
## Headless checks of bows, spells and scrolls (wiki: combat; GDD: Ranged and Magic):
## aiming shows where a shot goes and whether it hits; shots cost a step, fly in a
## straight line, stop at walls, hit the first creature in the way, and use agility
## (bows) or intelligence (spells); spells cost mana, which comes back slowly; a
## spellbook teaches a spell for the day; a scroll casts once without mana.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path Game/anti-roguelike -s res://tests/test_ranged.gd

const CAVE := "res://scenes/areas/first_cave.tscn"

var _fails := 0


func _initialize() -> void:
	OpeningScene.skip = true
	LoopState.reset()
	DayState.reset()
	Combat.rng.seed = 5
	var scene: Node2D = load(CAVE).instantiate()
	var tm: TurnManager = scene.get_node("TurnManager")
	tm.auto_restart = false
	root.add_child(scene)
	await process_frame
	await process_frame
	await process_frame
	var seth: GridPlayer = scene.get_node("Actors/Seth")
	seth.input_enabled = true
	seth.move_time = 0.0
	var inv := tm.inventory
	var aim := tm.aim
	_check(aim != null and aim.is_inside_tree(), "the player can aim")
	_check(seth.mana == seth.stats.max_mana_total() and seth.mana == 6 + 2 * seth.stats.intelligence, "Seth starts with full mana: 6 + 2 per intelligence (%d)" % seth.mana)

	# The book and scrolls placed in the cave: pick them up.
	_check(_ground_has(tm, Vector2i(10, 8), "book-of-firebolt"), "a spellbook and scrolls lie in the cave")
	_put(seth, Vector2i(9, 8))
	seth.try_move(Vector2i.RIGHT)
	_check(inv.count("book-of-firebolt") == 1 and inv.count("scroll-of-frost-shard") == 2, "Seth picks them up")
	seth.try_move(Vector2i.LEFT)
	_check(seth.cell == Vector2i(9, 8), "back at (9, 8)")

	# The bow.
	var skel: RouteNPC = scene.get_node("Actors/Skeleton2")
	_place(skel, Vector2i(5, 8))
	skel.stats = skel.stats.duplicate()
	skel.stats.dodge = 0
	skel.stats.crit = 0
	seth.stats.crit = 0
	_check(not tm.aim_bow(), "no bow in hand: F does nothing")
	inv.give("shortbow")
	_check(inv.equip("shortbow"), "equip the shortbow")
	_check(tm.aim_bow() and aim.is_aiming() and not seth.input_enabled, "F aims it; Seth can't move while aiming")
	_check(aim.target == skel.cell, "the cursor starts on the skeleton in reach (%s)" % aim.target)
	var pv := tm.shot_preview(skel.cell, aim.shot)
	_check(pv.hit == skel and pv.cells.back() == skel.cell, "the path shows it will hit the skeleton (%s)" % pv.text)
	var far := tm.shot_preview(Vector2i(15, 8), aim.shot)
	_check(not far.in_reach and far.hit == null, "beyond 5 cells: out of range (%s)" % far.text)
	var wall := tm.shot_preview(Vector2i(4, 11), aim.shot)
	_check(wall.blocked and wall.hit == null, "into the rock: blocked (%s)" % wall.text)
	var hp := skel.hp
	var step := tm.step
	_check(aim.fire(), "shoot")
	_check(tm.step == step + 1, "a shot costs 1 step")
	var arrow := 2 + seth.stats.agility - skel.stats.defense
	_check(skel.hp == hp - arrow or skel.dead, "the arrow hits for 2 piercing + agility - defence = %d (hp %d -> %d)" % [arrow, hp, skel.hp])
	_check(skel.state == RouteNPC.State.CHASE, "and the skeleton comes for Seth")
	_check(not aim.is_aiming() and seth.input_enabled, "aiming ends")

	# The first creature in the way takes the hit.
	var other: RouteNPC = scene.get_node("Actors/Skeleton1")
	_place(other, Vector2i(7, 8))
	pv = tm.shot_preview(Vector2i(5, 8), {"range": 5})
	_check(pv.hit == other and pv.text.begins_with("Will hit"), "a creature in the way is hit first (%s)" % pv.text)
	_place(other, Vector2i(3, 3))

	# A spellbook teaches a spell for the day; spells cost mana and add intelligence.
	await _settle(seth)
	_check(not tm.aim_spell(), "no spell known yet")
	step = tm.step
	_check(inv.use("book-of-firebolt"), "read the book of firebolt")
	_check(DayState.spells.has("firebolt") and tm.step == step + 1 and inv.count("book-of-firebolt") == 1, "learned Firebolt for 1 step; the book is kept")
	await _settle(seth)
	_place(skel, Vector2i(5, 8))
	hp = skel.hp
	var mana := seth.mana
	_check(tm.aim_spell() and aim.shot.name == "Firebolt", "C aims Firebolt")
	_check(aim.fire(), "cast it")
	_check(seth.mana == mana - 3, "it costs 3 mana (%d -> %d)" % [mana, seth.mana])
	var bolt := 4 + seth.stats.intelligence - skel.stats.defense
	_check(skel.dead or skel.hp == hp - bolt, "4 fire + intelligence - defence = %d (hp %d -> %d)" % [bolt, hp, skel.hp])
	await _settle(seth)
	seth.mana = 1
	_check(not tm.aim_spell() and not aim.is_aiming(), "not enough mana: can't cast")

	# Mana comes back: 1 point every 5 steps.
	var m := seth.mana
	for i in 5:
		await _settle(seth)
		seth.try_wait()
	_check(seth.mana == m + 1, "mana comes back slowly (%d -> %d)" % [m, seth.mana])

	# A scroll: casts once, no mana, then it's gone. A demon immune to fire teaches that.
	await _settle(seth)
	# Clear the line: the skeletons step aside.
	for n in ["Skeleton1", "Skeleton2", "Skeleton3"]:
		var k: RouteNPC = scene.get_node("Actors/" + n)
		if not k.dead:
			k.die(false)
	var demon := tm.demons._spawn(Vector2i(6, 8), null)
	demon.stats = demon.stats.duplicate()
	demon.stats.dodge = 0
	m = seth.mana
	var scrolls := inv.count("scroll-of-frost-shard")
	_check(inv.use("scroll-of-frost-shard") and aim.is_aiming() and aim.shot.has("scroll"), "reading a scroll aims its spell")
	aim.target = demon.cell
	var dhp := demon.hp
	_check(aim.fire(), "cast the frost shard")
	_check(seth.mana == m and inv.count("scroll-of-frost-shard") == scrolls - 1, "no mana spent; the scroll is used up")
	_check(demon.hp < dhp, "the cinder demon is weak to ice (%d -> %d)" % [dhp, demon.hp])
	_check(LoopState.knows_stat(&"cinder_demon", "weak") or LoopState.known_stats.get(&"cinder_demon", {}).has("weak"), "and Seth learns it")
	await _settle(seth)
	seth.mana = seth.stats.max_mana_total()
	DayState.spells["firebolt"] = true
	_check(tm.aim_spell(), "aim Firebolt at the demon")
	aim.target = demon.cell
	dhp = demon.hp
	aim.fire()
	_check(demon.hp == dhp or demon.dead, "fire does nothing to it")
	_check(LoopState.known_stats.get(demon.stats.kind, {}).get("immune", {}).has(&"fire"), "Seth learns it's immune to fire")

	# Cancel.
	await _settle(seth)
	mana = seth.mana
	step = tm.step
	tm.aim_spell()
	aim.cancel()
	_check(not aim.is_aiming() and seth.input_enabled and seth.mana == mana and tm.step == step, "Esc cancels: nothing spent")
	print("FAILS: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _ground_has(tm: TurnManager, c: Vector2i, id: String) -> bool:
	for e: Dictionary in tm._ground():
		if e.cell == c:
			for it: Array in e.items:
				if it[0] == id:
					return true
	return false


func _place(npc: RouteNPC, c: Vector2i) -> void:
	npc.cell = c
	npc.global_position = npc.follower.cell_to_global(c)


func _put(seth: GridPlayer, c: Vector2i) -> void:
	seth.cell = c
	seth.position = seth.cell_to_position(c)


func _settle(seth: GridPlayer) -> void:
	seth.moving = false
	await process_frame


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)
