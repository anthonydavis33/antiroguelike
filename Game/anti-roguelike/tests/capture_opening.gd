extends SceneTree
## Screenshots of the loop-1 opening in Seth's house: waking in his boxers in the
## window's sunlight, dressing at the wardrobe, the kiss, and Veronica's conversation.
## Also the house from outside (roof on, daylight).
## Needs a real renderer (not --headless):
##   Godot_v4.7.2-stable_win64_console.exe --path Game/anti-roguelike -s res://tests/capture_opening.gd -- <output folder>

var _out := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://"
	OpeningScene.skip = false
	LoopState.reset()
	DayState.reset()
	change_scene_to_file("res://scenes/areas/stillbrook.tscn")
	await create_timer(1.3).timeout
	var town := current_scene
	(town.get_node("TurnManager") as TurnManager).auto_restart = false
	var seth: GridPlayer = town.get_node("Actors/Seth")
	var tm: TurnManager = town.get_node("TurnManager")
	await _shot("opening_1_wake.png")
	while seth.sprite_data_path.contains("boxers"):
		await process_frame
	await create_timer(0.3).timeout
	await _shot("opening_2_dressed.png")
	while not DayState.flags.has("kissed-veronica") and not tm.dialogue.is_open():
		await process_frame
		if seth.current_anim == "kiss" and seth.current_frame == 4:
			await _shot("opening_3_kiss.png")
			break
	while not tm.dialogue.is_open():
		await process_frame
	await create_timer(0.3).timeout
	await _shot("opening_4_talk.png")
	tm.dialogue.finish()
	# Outside, looking at the house.
	seth.cell = Vector2i(30, 12)
	seth.position = seth.cell_to_position(seth.cell)
	await create_timer(1.0).timeout
	await _shot("opening_5_outside.png")
	quit(0)


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(file))
