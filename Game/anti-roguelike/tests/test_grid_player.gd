extends SceneTree
## Headless check of the sandbox scene and GridPlayer movement.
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
	var seth: GridPlayer = sandbox.get_node("Seth")

	check(seth.cell == Vector2i(7, 4), "starts at cell (7, 4)")
	check(seth.position == Vector2(7 * 64 + 32, 4 * 64 + 32), "positioned at the cell centre")
	check(seth.texture == seth.texture_down, "faces down with the south sprite")
	check(InputMap.has_action(&"move_up"), "move actions exist")

	press(&"move_right")
	check(seth.cell == Vector2i(8, 4) and seth.texture == seth.texture_right, "right: moves and shows east sprite")
	press(&"move_up")
	check(seth.cell == Vector2i(8, 3) and seth.texture == seth.texture_up, "up: moves and shows north sprite")
	press(&"move_left")
	check(seth.cell == Vector2i(7, 3) and seth.texture == seth.texture_left, "left: moves and shows west sprite")
	press(&"move_down")
	check(seth.cell == Vector2i(7, 4) and seth.texture == seth.texture_down, "down: moves and shows south sprite")
	check(seth.steps_taken == 4, "four steps counted")

	seth.cell = Vector2i(0, 0)
	check(not seth.try_move(Vector2i.LEFT), "can't walk off the floor")
	check(seth.facing == Vector2i.LEFT, "still turns to face the blocked direction")
	check(seth.steps_taken == 4, "blocked move costs no step")

	print("%d failure(s)" % failures)
	quit(1 if failures else 0)
