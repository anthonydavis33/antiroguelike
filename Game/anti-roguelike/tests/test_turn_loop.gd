extends SceneTree
## Headless check of the turn/step/loop core: world turns, NPC routes, blocking,
## the step budget, catastrophe and overrun, and knowledge carried into loop 2.
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --path Game/anti-roguelike -s res://tests/test_turn_loop.gd

var failures := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		print("  ok   ", msg)
	else:
		failures += 1
		printerr("  FAIL ", msg)


func load_sandbox() -> Node:
	var sandbox: Node = load("res://scenes/sandbox.tscn").instantiate()
	sandbox.get_node("TurnManager").auto_restart = false
	root.add_child(sandbox)
	await process_frame
	var seth: GridPlayer = sandbox.get_node("Actors/Seth")
	seth.move_time = 0.0  # instant moves for logic checks
	for npc: RouteNPC in sandbox.get_node("TurnManager").npcs():
		npc.move_time = 0.0
	return sandbox


func _initialize() -> void:
	OpeningScene.skip = true  # the loop-1 opening would move Seth by itself
	LoopState.reset()
	var sandbox: Node = await load_sandbox()
	var tm: TurnManager = sandbox.get_node("TurnManager")
	var seth: GridPlayer = sandbox.get_node("Actors/Seth")
	var veronica: RouteNPC = sandbox.get_node("Actors/Veronica")
	var trina: RouteNPC = sandbox.get_node("Actors/Trina")
	var hud: LoopHud = sandbox.get_node("LoopHud")
	var preview: PathPreview = sandbox.get_node("PathPreview")

	print("Loop 1")
	check(LoopState.loop_number == 1, "first loop")
	check(not hud.step_meter.visible, "step meter hidden on the first loop")
	check(tm.step == 0 and tm.step_budget == 150, "day starts at step 0 of 150")
	check(veronica.cell == Vector2i(2, 2) and trina.cell == Vector2i(10, 3), "NPCs start on their route's first cell")

	seth.try_move(Vector2i.RIGHT)
	check(tm.step == 1, "a move costs 1 step")
	check(trina.cell == trina.route().cell_at_step(1), "NPCs take their route step after the player acts")
	seth.try_wait()
	check(tm.step == 2 and seth.cell == Vector2i(8, 4), "waiting costs 1 step and doesn't move")
	var gear: CharacterGear = seth.get_node("Gear")
	gear.toggle_held_item()
	check(tm.step == 2, "unequipping (putting the torch away) is free")
	gear.toggle_held_item()
	check(tm.step == 3, "equipping (torch out) costs 1 step")
	gear.cycle_gloves()
	check(tm.step == 4 and gear.glove_index == 1, "putting gloves on costs 1 step")
	gear.glove_index = 2
	gear.cycle_gloves()
	check(tm.step == 4 and gear.glove_index == 0, "taking gloves off is free")
	tm.step = 2  # back to where the route checks below expect
	for npc: RouteNPC in tm.npcs():
		npc.place_at_step(2)

	# Trina's route goes (10,3) -> (11,3) at step 3. Stand in her way.
	seth.cell = Vector2i(11, 3)
	tm.advance(1)
	check(tm.step == 3 and trina.cell == Vector2i(10, 3), "an NPC waits when the player blocks its next cell")
	seth.cell = Vector2i(11, 5)
	tm.advance(1)
	check(trina.cell == Vector2i(11, 3) and trina.delay == 1, "once unblocked she continues her path from where she stopped")
	tm.advance(1)
	check(trina.cell == Vector2i(12, 3), "and stays one step behind her route")
	seth.cell = Vector2i(12, 4)
	var before := tm.step
	check(not seth.try_move(Vector2i.UP), "the player can't walk into an NPC")
	check(tm.step == before, "a blocked move costs no step")

	check(LoopState.seen_this_loop.has(&"trina"), "an NPC near the player is seen")
	LoopState.seen_this_loop.erase(&"veronica")
	tm.sight_half_extents = Vector2i(1, 1)
	tm.advance(1)
	check(not LoopState.seen_this_loop.has(&"veronica"), "an NPC out of sight is not seen")
	check(preview.preview_for(trina, tm.step).is_empty(), "no path preview during the first loop")

	var counts := {"catastrophe": 0, "overrun": 0}
	tm.catastrophe_started.connect(func() -> void: counts.catastrophe += 1)
	tm.overrun.connect(func() -> void: counts.overrun += 1)
	tm.step_budget = tm.step + 3
	tm.steps_to_overrun = 2
	tm.advance(2)
	check(counts.catastrophe == 0 and tm.steps_left() == 1, "1 step left, no catastrophe yet")
	tm.advance(1)
	check(counts.catastrophe == 1 and tm.steps_left() == 0, "catastrophe when the budget runs out")
	tm.advance(1)
	check(counts.overrun == 0 and not tm.is_over, "the player can still act after the catastrophe")
	tm.advance(1)
	check(counts.overrun == 1 and tm.is_over, "the demons overrun the player")
	check(not seth.input_enabled, "the player can't act once overrun")
	var final_step := tm.step
	tm.advance(5)
	check(tm.step == final_step and counts.catastrophe == 1, "nothing happens after death")

	print("Loop 2")
	LoopState.end_loop()
	check(LoopState.loop_number == 2, "death starts loop 2")
	check(LoopState.knows_path(&"trina") and not LoopState.knows_path(&"veronica"), "only seen NPCs' paths are learned")
	sandbox.queue_free()
	await process_frame
	sandbox = await load_sandbox()
	tm = sandbox.get_node("TurnManager")
	seth = sandbox.get_node("Actors/Seth")
	veronica = sandbox.get_node("Actors/Veronica")
	trina = sandbox.get_node("Actors/Trina")
	hud = sandbox.get_node("LoopHud")
	preview = sandbox.get_node("PathPreview")
	check(tm.step == 0 and seth.cell == Vector2i(7, 4) and trina.cell == Vector2i(10, 3), "the world resets: step 0, everyone back at the start")
	check(seth.input_enabled, "the player can act again")
	check(hud.step_meter.visible and hud.step_meter.text == "Steps left: 150 / 150", "step meter shown from loop 2")

	var p := preview.preview_for(trina, 0)
	var cells: Array = p.map(func(e: Dictionary) -> Vector2i: return e.cell)
	check(cells == [Vector2i(11, 3), Vector2i(12, 3), Vector2i(13, 3), Vector2i(13, 4), Vector2i(13, 5), Vector2i(13, 6), Vector2i(13, 7)],
		"known path: the cells of the next 10 steps, waits shown once")
	var fading := true
	for i in range(1, p.size()):
		fading = fading and p[i].alpha < p[i - 1].alpha and p[i].alpha > 0.0
	check(fading, "the highlight fades with distance")
	check(not cells.has(trina.cell_at(11)), "nothing past 10 steps ahead")
	check(preview.next_direction(trina, 0) == Vector2i.RIGHT, "arrow points where she goes next")
	check(preview.preview_for(veronica, 0).is_empty(), "an unseen NPC's path stays unknown")

	# Route turns (Route Editor): Trina turns to face up at route step 3, after her move to (11,3).
	var turned: RouteData = trina.route().duplicate()
	turned.facings = {3: Vector2i.UP}
	trina.follower.route = turned
	trina.place_at_step(0)
	seth.cell = Vector2i(7, 6)
	tm.advance(3)
	check(trina.cell == Vector2i(11, 3) and trina.facing == Vector2i.UP, "an NPC turns the way its route says (facing %s)" % trina.facing)
	tm.advance(1)
	check(trina.facing == Vector2i.RIGHT, "and faces where it walks again on its next move")
	trina.place_at_step(3)
	check(trina.facing == Vector2i.UP, "placing it mid-route restores the turn")

	LoopState.reset()
	print("%d failure(s)" % failures)
	quit(1 if failures else 0)
