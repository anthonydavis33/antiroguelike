extends SceneTree
## Screenshots of the wild base areas and the sword glade (zoomed out), for checking.
## Needs a real renderer (not --headless):
##   Godot_v4.7.2-stable_win64_console.exe --path Game/anti-roguelike -s res://tests/capture_wild.gd -- <output folder>

func _initialize() -> void:
	OpeningScene.skip = true
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://"
	for pair: Array in [["forest", Vector2i(2, 4)], ["mountains", Vector2i(0, 2)], ["sword_glade", Vector2i(7, 5)]]:
		LoopState.reset()
		DayState.reset()
		DayState.arrival = &"world_map"
		DayState.wild_tile = pair[1]
		change_scene_to_file("res://scenes/areas/wild/%s.tscn" % pair[0])
		for i in 3:
			await process_frame
		var tm: TurnManager = current_scene.get_node("TurnManager")
		tm.auto_restart = false
		var seth: GridPlayer = current_scene.get_node("Actors/Seth")
		var cam: Camera2D = seth.get_node("Camera2D")
		if pair[0] == "sword_glade":
			seth.cell = Vector2i(13, 3)
			seth.position = seth.cell_to_position(seth.cell)
			seth.facing = Vector2i.UP
		else:
			cam.zoom = Vector2(0.55, 0.55)
			cam.limit_right = 100000
			cam.limit_bottom = 100000
			cam.limit_left = -100000
			cam.limit_top = -100000
			seth.position = Vector2(9 * 64, 6 * 64)
		cam.reset_smoothing()
		await create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("wild_%s.png" % pair[0]))
	quit(0)
