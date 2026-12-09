extends SceneTree
## Headless checks of looking at things (inspect, L; wiki: knowledge-progression):
## it costs no steps and the world waits; a monster shows its description and "?" for
## what Seth hasn't learned, then its numbers once he has (weaknesses and immunities
## included); Seth shows all his numbers; items, props and ways out are described;
## known loot and known paths show.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path Game/anti-roguelike -s res://tests/test_inspect.gd

const CAVE := "res://scenes/areas/first_cave.tscn"

var _fails := 0


func _initialize() -> void:
	OpeningScene.skip = true
	LoopState.reset()
	DayState.reset()
	Combat.rng.seed = 4
	var scene: Node2D = load(CAVE).instantiate()
	var tm: TurnManager = scene.get_node("TurnManager")
	tm.auto_restart = false
	root.add_child(scene)
	for i in 3:
		await process_frame
	var seth: GridPlayer = scene.get_node("Actors/Seth")
	seth.input_enabled = true
	seth.move_time = 0.0
	var look := tm.inspect
	_check(look != null and look.is_inside_tree(), "the player can look at things")

	# Looking is free and stops the player moving.
	var skel: RouteNPC = scene.get_node("Actors/Skeleton1")
	_place(skel, seth.cell + Vector2i(2, 0))
	var step := tm.step
	_check(look.start(), "L starts looking")
	_check(look.is_looking() and not seth.input_enabled, "Seth can't move while looking")
	_check(look.target == skel.cell, "the cursor starts on the nearest creature (%s)" % look.target)
	_check(tm.step == step, "looking costs no steps")

	# A skeleton he knows nothing about.
	var d := look.describe(skel.cell)
	var text := _text(d)
	_check(d.title == "Skeleton", "titled with its name (%s)" % d.title)
	_check(text.contains("bones"), "described (%s)" % text)
	_check(text.contains("HP ?") and text.contains("Defence ?") and text.contains("Attack: ?"), "its numbers are unknown")
	_check(text.contains("Weak to: ?") and text.contains("Immune to: ?"), "and so are its weaknesses")
	_check(not text.contains(str(skel.stats.max_hp)), "no number leaks out")
	look.stop()
	_check(not look.is_looking() and seth.input_enabled, "L / Esc stops looking")

	# Learn by fighting: hit it with fists (bludgeoning: it's weak to that), get hit.
	LoopState.learn(skel.stats.kind, "hp")
	LoopState.learn(skel.stats.kind, "defense")
	LoopState.learn(skel.stats.kind, "weak", &"bludgeoning")
	LoopState.learn(skel.stats.kind, "attack")
	text = _text(look.describe(skel.cell))
	_check(text.contains("HP %d / %d" % [skel.hp, skel.stats.max_hp]), "HP shows once learned (%s)" % text)
	_check(text.contains("Defence %d" % skel.stats.defense), "defence too")
	_check(text.contains("Attack: rusty two-handed sword, 2 slashing"), "and its attack")
	_check(text.contains("Weak to: bludgeoning"), "and what it's weak to")
	_check(text.contains("Immune to: ?"), "immunities still unknown")
	LoopState.known_loot[tm._npc_key(skel)] = {"bone-club": 1}
	_check(_text(look.describe(skel.cell)).contains("Drops: a bone club"), "known loot shows")
	LoopState.known_paths[skel.npc_id] = true
	_check(_text(look.describe(skel.cell)).contains("You know where it walks"), "a known path shows")
	skel.provoke(seth.cell, tm.step)
	_check(_text(look.describe(skel.cell)).contains("after you"), "a skeleton chasing Seth says so")

	# A demon: immune to fire once learned.
	var demon := tm.demons._spawn(seth.cell + Vector2i(0, 2), null)
	LoopState.learn(demon.stats.kind, "immune", &"fire")
	d = look.describe(demon.cell)
	_check(d.title == demon.display_name and _text(d).contains("Immune to: fire"), "%s: immune to fire (%s)" % [d.title, _text(d)])
	demon.die(false)

	# Seth himself.
	d = look.describe(seth.cell)
	text = _text(d)
	_check(d.title == "Seth" and text.contains("That's you"), "looking at Seth")
	_check(text.contains("HP %d / %d" % [seth.hp, seth.stats.max_hp]) and text.contains("Intelligence %d" % seth.stats.intelligence), "shows all his numbers")

	# Items on the ground.
	d = look.describe(Vector2i(10, 8))
	text = _text(d)
	_check(d.title == "Items on the ground" and text.contains("book of firebolt") and text.contains("teaches Firebolt"), "items lying there and what they do (%s)" % text)

	# A prop, a way out, the plain ground, rock, and too far.
	var torch: Node2D = scene.get_node("Actors/CaveTorch")
	var tc := Vector2i((torch.global_position / Vector2(seth.cell_size)).floor())
	_put(seth, tc + Vector2i(1, 1))
	_check(look.describe(tc).title == "Torch", "a prop: the cave torch (%s)" % look.describe(tc).title)
	var exit: AreaExit = scene.get_node("ExitToWorldMap")
	var ec := exit.cells.position
	_put(seth, ec + Vector2i(0, -1) if tm.terrain_allows(ec, ec + Vector2i(0, -1)) else ec + Vector2i(1, 0))
	_check(_text(look.describe(ec)).contains("world map"), "the way out says where it goes (%s)" % _text(look.describe(ec)))
	_check(look.describe(seth.cell + Vector2i(30, 0)).title == "Too far", "too far away to make out")

	# Tab goes through the things in view.
	_place(skel, seth.cell + Vector2i(1, 0))
	look.start(seth.cell)
	look._next_thing()
	_check(look.target == skel.cell, "Tab jumps to the next thing (%s)" % look.target)
	look.stop()
	print("FAILS: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _text(d: Dictionary) -> String:
	return "\n".join(d.lines.map(func(l: Array) -> String: return str(l[0])))


func _place(npc: RouteNPC, c: Vector2i) -> void:
	npc.cell = c
	npc.global_position = npc.follower.cell_to_global(c)


func _put(seth: GridPlayer, c: Vector2i) -> void:
	seth.cell = c
	seth.position = seth.cell_to_position(c)


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)
