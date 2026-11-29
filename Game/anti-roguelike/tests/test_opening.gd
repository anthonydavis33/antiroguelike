extends SceneTree
## Headless check of the loop-1 opening in Stillbrook (scripts/story/opening_scene.gd):
## Seth wakes in his boxers, dresses at the wardrobe, kisses Veronica, her conversation
## opens, and afterwards the player has Seth. Also: the house is lit inside, and the
## opening doesn't run on loop 2.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path Game/anti-roguelike -s res://tests/test_opening.gd

var _fails := 0


func _initialize() -> void:
	OpeningScene.skip = false
	LoopState.reset()
	DayState.reset()
	change_scene_to_file("res://scenes/areas/stillbrook.tscn")
	for i in 3:
		await process_frame
	var town := current_scene
	var tm: TurnManager = town.get_node("TurnManager")
	tm.auto_restart = false
	var seth: GridPlayer = town.get_node("Actors/Seth")
	var opening: OpeningScene = town.get_node("OpeningScene")
	_check(opening.playing, "the opening plays on loop 1")
	_check(seth.sprite_data_path.contains("boxers"), "Seth wakes in his boxers")
	_check(not seth.input_enabled, "the player can't move during it")
	_check(town.get_node("Actors/Wardrobe") != null and tm.is_cell_occupied(Vector2i(32, 8)), "the wardrobe stands in the corner and blocks the way")
	_check(not town.get_node("Buildings").visible == false, "the house's floors and roof are shown")

	Engine.time_scale = 8.0
	var dressed_at := -1
	var talked := false
	for i in 600:
		await process_frame
		if dressed_at < 0 and not seth.sprite_data_path.contains("boxers"):
			dressed_at = tm.step
			_check(seth.cell == opening.dress_cell, "he dresses at the wardrobe (at %s)" % seth.cell)
		if tm.dialogue.is_open():
			talked = true
			break
	Engine.time_scale = 1.0
	_check(dressed_at > 0, "he got dressed (step %d)" % dressed_at)
	_check(talked and tm.dialogue.convo.get("owner", "") == "veronica", "Veronica's conversation opens")
	var v: RouteNPC = town.get_node("Actors/Veronica")
	var d := (v.cell - seth.cell).abs()
	_check(d.x + d.y == 1, "Seth is next to her")
	_check(DayState.flags.has("kissed-veronica"), "he kissed her good morning")
	_check(tm.step > 3, "the opening spent steps (%d)" % tm.step)
	_check(not seth.input_enabled, "still not in control while she talks")
	tm.dialogue.finish()
	await process_frame
	await process_frame
	_check(seth.input_enabled and not opening.playing, "after the conversation the player has Seth")

	# Inside, the house is dim and lit by the window and stove.
	var lighting: InteriorLighting = town.get_node("InteriorLighting")
	await create_timer(0.6).timeout
	_check(lighting.inside, "Seth is inside")
	_check((town.get_node("SunBeam") as Light2D).enabled, "sunlight comes through the window")
	_check((town.get_node("WorldTint") as CanvasModulate).color.v < 0.8, "the house is dimmer than outside")

	# Loop 2: no opening.
	LoopState.end_loop()
	DayState.reset()
	change_scene_to_file("res://scenes/areas/stillbrook.tscn")
	for i in 3:
		await process_frame
	var o2: OpeningScene = current_scene.get_node("OpeningScene")
	var s2: GridPlayer = current_scene.get_node("Actors/Seth")
	_check(not o2.playing and s2.input_enabled and not s2.sprite_data_path.contains("boxers"), "loop 2 starts with the player in control, dressed")
	print("FAILS: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
		print("FAIL: ", what)
	else:
		print("ok: ", what)
