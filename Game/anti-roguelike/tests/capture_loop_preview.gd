extends SceneTree
## Renders the sandbox on loop 2 (path previews), during the catastrophe, and after
## a real restart, and saves screenshots. Needs a real renderer (not --headless):
##   Godot_v4.7.2-stable_win64_console.exe --path Game/anti-roguelike -s res://tests/capture_loop_preview.gd -- <output folder>


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "user://loop_preview"
	DirAccess.make_dir_recursive_absolute(out_dir)
	LoopState.reset()
	LoopState.loop_number = 2
	LoopState.known_paths = {&"trina": true, &"veronica": true}

	var scene: Node = load("res://scenes/sandbox.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	var tm: TurnManager = scene.get_node("TurnManager")
	tm.restart_delay = 0.5
	await create_timer(1.2).timeout
	tm.advance(2)
	await create_timer(0.5).timeout
	var cam: Camera2D = scene.get_node("Actors/Seth/Camera2D")
	cam.zoom = Vector2.ONE  # zoomed out to show both paths
	await _shot(out_dir + "/1_loop2_paths.png")
	cam.zoom = Vector2(2, 2)

	tm.step_budget = tm.step + 1
	tm.steps_to_overrun = 3
	tm.advance(1)
	await create_timer(1.6).timeout
	await _shot(out_dir + "/2_catastrophe.png")

	tm.advance(3)
	await create_timer(1.5).timeout
	print("after restart: loop ", LoopState.loop_number, ", step ", (current_scene.get_node("TurnManager") as TurnManager).step)
	await create_timer(1.2).timeout
	await _shot(out_dir + "/3_after_restart.png")
	LoopState.reset()
	quit()


func _shot(path: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(path)
	print("saved ", path)
