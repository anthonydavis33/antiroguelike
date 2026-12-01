extends SceneTree
## Headless checks of the inventory, equipment and loot (wiki: inventory-and-equipment):
## the starting torch, skeletons dropping their loot, picking it up, equipping (1 step)
## and taking off (free), drinking a potion, the inventory screen, loot staying on the
## ground for the day, everything resetting with the loop, and the loot being known
## next loop.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path Game/anti-roguelike -s res://tests/test_items.gd

const CAVE := "res://scenes/areas/first_cave.tscn"

var _fails := 0


func _initialize() -> void:
	OpeningScene.skip = true
	LoopState.reset()
	DayState.reset()
	Combat.rng.seed = 3
	await _day_one()
	await _next_loop()
	print("FAILS: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _load(path: String) -> Node2D:
	var scene: Node2D = load(path).instantiate()
	var tm: TurnManager = scene.get_node("TurnManager")
	tm.auto_restart = false
	root.add_child(scene)
	await process_frame
	await process_frame
	var seth: GridPlayer = scene.get_node("Actors/Seth")
	seth.input_enabled = true
	seth.move_time = 0.0
	return scene


func _day_one() -> void:
	var scene := await _load(CAVE)
	var tm: TurnManager = scene.get_node("TurnManager")
	var seth: GridPlayer = scene.get_node("Actors/Seth")
	var inv := tm.inventory
	_check(inv != null, "the player has an inventory")
	_check(inv.count("torch") == 1 and inv.equipped_in(&"main_hand") == "torch", "the day starts with the torch in hand")
	var gear: CharacterGear = seth.get_node("Gear")
	_check(gear.item_visible and gear.held_item.visible, "and it shows in his hand")
	_check(seth.stats.attack_name == "fists", "the torch isn't a weapon: he still fights with his fists")
	_check(not gear.prototype_keys, "the G / H prototype keys are off where there's an inventory")

	# Kill a skeleton: it drops its loot on its cell.
	var skel: RouteNPC = scene.get_node("Actors/Skeleton1")
	var spot := _free_next_to(tm, skel.cell)
	_put(seth, spot)
	skel.hp = 1
	skel.stats = skel.stats.duplicate()
	skel.stats.dodge = 0
	var log := []
	tm.combat_message.connect(func(t: String) -> void: log.append(t))
	var where := skel.cell
	tm.player_attack(where)
	_check(skel.dead, "the skeleton dies")
	_check(log.any(func(t: String) -> bool: return t.contains("drops a bone club")), "it drops a bone club (%s)" % str(log))
	_check(_pickups_at(where) == 1, "which lies on its cell")
	var key := tm._npc_key(skel)
	_check(LoopState.known_loot.get(key, {}).has("bone-club"), "Seth remembers what it drops")

	# Step onto it: picked up as part of the move.
	var step := tm.step
	seth.try_move(where - seth.cell)
	await process_frame
	_check(seth.cell == where, "Seth steps onto the loot")
	_check(inv.count("bone-club") == 1, "and picks up the bone club")
	_check(tm.step == step + 1, "for the cost of the move only (%d -> %d)" % [step, tm.step])
	_check(_pickups_at(where) == 0 and not tm._ground().any(func(e: Dictionary) -> bool: return e.cell == where), "it's gone from the ground")
	_check(log.any(func(t: String) -> bool: return t.contains("You pick up a bone club")), "and the log says so")

	# Equip it: 1 step, and it's his weapon now (the torch leaves his hand).
	await _settle(seth)
	step = tm.step
	_check(inv.equip("bone-club"), "equip the bone club")
	_check(tm.step == step + 1, "equipping costs 1 step")
	_check(seth.stats.attack_name == "bone club" and seth.stats.attack_damage == 3 and seth.stats.damage_type == &"bludgeoning", "he attacks with it: 3 bludgeoning")
	_check(inv.equipped_in(&"main_hand") == "bone-club" and inv.count("torch") == 1, "it replaces the torch in his hand; the torch is still carried")
	await _settle(seth)
	step = tm.step
	_check(inv.unequip(&"main_hand"), "take it off")
	_check(tm.step == step and seth.stats.attack_name == "fists", "free, and back to fists")

	# Gloves: defence and the glove colours.
	inv.give("leather-gloves")
	var def := seth.stats.defense
	_check(inv.equip("leather-gloves"), "put on leather gloves")
	_check(seth.stats.defense == def + 1, "+1 defence (%d -> %d)" % [def, seth.stats.defense])
	_check(not gear._tones.is_empty(), "and his hands are recoloured")
	_check(DialogueRules.check_term({"tag": "wearing", "values": {"item": "leather-gloves"}}, {"tm": tm}), "dialogue sees what he's wearing")

	# A potion: heals, costs a step, is used up.
	await _settle(seth)
	inv.give("healing-potion")
	_check(not inv.use("healing-potion"), "no drinking a potion when not hurt")
	seth.hp = 5
	step = tm.step
	_check(inv.use("healing-potion"), "drink it when hurt")
	_check(seth.hp == 13 and tm.step == step + 1 and inv.count("healing-potion") == 0, "heals 8 for a step, and it's gone (hp %d)" % seth.hp)

	# The inventory screen.
	await _settle(seth)
	var screen: InventoryScreen = tm.get_node("InventoryScreen")
	_check(screen.open() and screen.is_open() and not seth.input_enabled, "I opens the inventory; Seth can't move meanwhile")
	var list := inv.items()
	screen.selected = list.find(list.filter(func(e: Array) -> bool: return e[0] == "bone-club")[0])
	step = tm.step
	screen.act()
	_check(inv.equipped_in(&"main_hand") == "bone-club" and tm.step == step + 1, "E on an item in the screen equips it (1 step)")
	screen.close()
	_check(not screen.is_open() and seth.input_enabled, "closing gives control back")

	# Another skeleton dies out of the player's sight: its loot still drops, but isn't learned.
	var far: RouteNPC = scene.get_node("Actors/Skeleton3")
	_put(seth, Vector2i(1, 12) if not tm.is_cell_occupied(Vector2i(1, 12)) else Vector2i(2, 12))
	var demon := tm.demons._spawn(_free_next_to(tm, far.cell), far)
	far.hp = 1
	far.stats = far.stats.duplicate()
	far.stats.dodge = 0
	var seen := tm._in_view(far.cell)
	tm.demon_attack(demon, far)
	_check(far.dead and _pickups_at(far.cell) == 1, "loot drops wherever it dies")
	_check(seen or not LoopState.known_loot.has(tm._npc_key(far)), "unseen, what it drops stays unknown")

	# Leave and come back the same day: items carried, loot still lying there, dead stay dead.
	var far_cell := far.cell
	DayState.step = tm.step
	DayState.arrival = &""
	scene.queue_free()
	await process_frame
	scene = await _load(CAVE)
	tm = scene.get_node("TurnManager")
	await process_frame
	_check(tm.inventory.count("bone-club") == 1 and tm.inventory.equipped_in(&"main_hand") == "bone-club", "items and equipment stay with Seth through the day")
	_check((scene.get_node("Actors/Seth") as GridPlayer).stats.attack_name == "bone club", "still armed after changing area")
	_check(_pickups_at(far_cell) == 1, "loot left on the ground is still there")
	_check(_pickups_at(where) == 0, "and what he picked up doesn't come back")
	scene.queue_free()
	await process_frame


## Next loop: everything is gone except the torch, and Seth knows what Skeleton1 drops.
func _next_loop() -> void:
	LoopState.end_loop()
	DayState.reset()
	var scene := await _load(CAVE)
	var tm: TurnManager = scene.get_node("TurnManager")
	var inv := tm.inventory
	_check(inv.items() == [["torch", 1]], "a new day: only the torch again (%s)" % str(inv.items()))
	_check(tm._ground().size() == 1 and get_nodes_in_group_count() == 1, "no loot lying around, only the items placed in the cave (%d)" % tm._ground().size())
	var skel: RouteNPC = scene.get_node("Actors/Skeleton1")
	_check(not skel.dead, "the skeleton is back")
	_check(LoopState.known_loot.get(tm._npc_key(skel), {}).has("bone-club"), "and Seth knows it drops a bone club (shown over it)")
	scene.queue_free()
	await process_frame


func get_nodes_in_group_count() -> int:
	return get_nodes_in_group(ItemPickup.GROUP).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size()


func _pickups_at(c: Vector2i) -> int:
	return get_nodes_in_group(ItemPickup.GROUP).filter(func(n: Node) -> bool: return n.cell == c and not n.is_queued_for_deletion()).size()


func _free_next_to(tm: TurnManager, c: Vector2i) -> Vector2i:
	for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var n: Vector2i = c + d
		if tm.terrain_allows(c, n) and not tm.is_cell_occupied(n) and n != tm.player.cell:
			return n
	return c + Vector2i.LEFT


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
