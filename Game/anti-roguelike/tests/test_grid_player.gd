extends SceneTree
## Headless check of the sandbox scene, GridPlayer movement/walk cycle and the gear prototype.
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --path Game/anti-roguelike -s res://tests/test_grid_player.gd

var failures := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		print("  ok   ", msg)
	else:
		failures += 1
		printerr("  FAIL ", msg)


func press(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	root.get_viewport().push_input(ev)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	root.get_viewport().push_input(up)


func _initialize() -> void:
	var sandbox: Node = load("res://scenes/sandbox.tscn").instantiate()
	root.add_child(sandbox)
	await process_frame
	var seth: GridPlayer = sandbox.get_node("Actors/Seth")
	var walk_time := seth.move_time
	seth.move_time = 0.0  # instant steps for the logic checks

	check(seth.sprites.frame_count("idle", Vector2i.DOWN) == 1, "sprite data: 1 idle frame per facing")
	for d: Vector2i in [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
		check(seth.sprites.frame_count("walk", d) == 4, "sprite data: 4 walk frames facing %s" % d)
	check(seth.cell == Vector2i(7, 4), "starts at cell (7, 4)")
	check(seth.position == Vector2(7 * 64 + 32, 4 * 64 + 32), "positioned at the cell centre")
	check(seth.texture == seth.texture_for(Vector2i.DOWN), "faces down with the south idle sprite")
	check(InputMap.has_action(&"move_up"), "move actions exist")

	press(&"move_right")
	check(seth.cell == Vector2i(8, 4) and seth.texture == seth.texture_for(Vector2i.RIGHT), "right: moves and shows east sprite")
	press(&"move_up")
	check(seth.cell == Vector2i(8, 3) and seth.texture == seth.texture_for(Vector2i.UP), "up: moves and shows north sprite")
	press(&"move_left")
	check(seth.cell == Vector2i(7, 3) and seth.texture == seth.texture_for(Vector2i.LEFT), "left: moves and shows west sprite")
	press(&"move_down")
	check(seth.cell == Vector2i(7, 4) and seth.texture == seth.texture_for(Vector2i.DOWN), "down: moves and shows south sprite")
	check(seth.steps_taken == 4, "four steps counted")

	seth.cell = Vector2i(0, 0)
	seth.position = seth.cell_to_position(seth.cell)
	check(not seth.try_move(Vector2i.LEFT), "can't walk off the floor")
	check(seth.facing == Vector2i.LEFT, "still turns to face the blocked direction")
	check(seth.steps_taken == 4, "blocked move costs no step")

	# --- walk cycle ---
	seth.move_time = walk_time
	var shown: Array = []
	var record := func(anim: String, _d: Vector2i, i: int) -> void: shown.append("%s%d" % [anim, i])
	seth.frame_shown.connect(record)
	check(seth.try_move(Vector2i.RIGHT), "walk: step starts")
	check(seth.moving and not seth.try_move(Vector2i.RIGHT), "walk: can't start another step mid-step")
	await create_timer(walk_time + 0.15).timeout
	seth.frame_shown.disconnect(record)
	check(shown.has("walk0") and shown.has("walk1") and shown.has("walk2") and shown.has("walk3"), "walk: all 4 walk frames shown (%s)" % [shown])
	check(not seth.moving and seth.current_anim == "idle", "walk: back to idle after the step")
	check(seth.position == seth.cell_to_position(Vector2i(1, 0)), "walk: ends exactly on the next cell")
	seth.move_time = 0.0

	# --- gear prototype ---
	var gear: CharacterGear = seth.get_node("Gear")
	var mat := seth.material as ShaderMaterial
	var hand: Marker2D = seth.get_node("HandR")
	var item: Sprite2D = hand.get_node("HeldItem")
	var overlay: Sprite2D = seth.get_node("HandOverlay")
	seth.face(Vector2i.DOWN)
	var idle_down := seth.sprites.strip("idle", Vector2i.DOWN)
	check(mat.get_shader_parameter("region_mask") == idle_down.hand_masks[0], "down: idle hand mask on the shader")
	check(hand.position == idle_down.hand_points[0] and not hand.show_behind_parent, "down: torch in right hand, in front")
	check(overlay.visible and overlay.texture == seth.texture, "down: hand drawn over the torch handle")
	var walk_down := seth.sprites.strip("walk", Vector2i.DOWN)
	seth.show_frame("walk", 2)
	check(mat.get_shader_parameter("region_mask") == walk_down.hand_masks[2], "walk frame 2: that frame's hand mask")
	check(hand.position == walk_down.hand_points[2], "walk frame 2: torch follows that frame's hand")
	check(overlay.texture == walk_down.frames[2], "walk frame 2: overlay uses the same frame")
	seth.face(Vector2i.UP)
	check(hand.show_behind_parent, "up: torch behind the body")
	check(not overlay.visible, "up: no hand overlay needed")
	check(mat.get_shader_parameter("recolor_on") == false, "starts with bare hands")
	press(&"cycle_gloves")
	check(mat.get_shader_parameter("recolor_on") == true and gear.describe().begins_with("leather"), "G: leather gloves")
	press(&"cycle_gloves")
	check(gear.describe().begins_with("iron"), "G again: iron gauntlets")
	press(&"cycle_gloves")
	check(mat.get_shader_parameter("recolor_on") == false, "G again: back to bare hands")
	seth.face(Vector2i.DOWN)
	press(&"toggle_held_item")
	check(not item.visible and not overlay.visible, "H: torch and hand overlay hidden")
	press(&"toggle_held_item")
	check(item.visible and overlay.visible, "H again: torch shown")

	print("%d failure(s)" % failures)
	quit(1 if failures else 0)
