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

	# --- gear prototype ---
	var gear: CharacterGear = seth.get_node("Gear")
	var mat := seth.material as ShaderMaterial
	var hand: Marker2D = seth.get_node("HandR")
	var item: Sprite2D = hand.get_node("HeldItem")
	seth.face(Vector2i.DOWN)
	check(mat.get_shader_parameter("region_mask") == gear.mask_down, "down: south hand mask on the shader")
	check(hand.position == gear.hand_down and not hand.show_behind_parent, "down: torch in right hand, in front")
	var overlay: Sprite2D = seth.get_node("HandOverlay")
	check(overlay.visible and overlay.texture == seth.texture, "down: hand drawn over the torch handle")
	seth.face(Vector2i.UP)
	check(mat.get_shader_parameter("region_mask") == gear.mask_up, "up: north hand mask on the shader")
	check(hand.position == gear.hand_up and hand.show_behind_parent, "up: torch moves to the hand, behind the body")
	check(not overlay.visible, "up: no hand overlay needed")
	check(mat.get_shader_parameter("recolor_on") == false, "starts with bare hands")
	press(&"cycle_gloves")
	check(mat.get_shader_parameter("recolor_on") == true and gear.describe().begins_with("leather"), "G: leather gloves")
	press(&"cycle_gloves")
	check(gear.describe().begins_with("iron"), "G again: iron gauntlets")
	press(&"cycle_gloves")
	check(mat.get_shader_parameter("recolor_on") == false, "G again: back to bare hands")
	press(&"toggle_held_item")
	check(not item.visible and not overlay.visible, "H: torch and hand overlay hidden")
	press(&"toggle_held_item")
	check(item.visible, "H again: torch shown")

	print("%d failure(s)" % failures)
	quit(1 if failures else 0)
