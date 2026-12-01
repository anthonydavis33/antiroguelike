extends SceneTree
## Screenshot of the world map as the demons spread from the Maw (the red tiles).
## Needs a real renderer (not --headless):
##   Godot_v4.7.2-stable_win64_console.exe --path Game/anti-roguelike -s res://tests/capture_demon_lands.gd -- <output folder>


func _initialize() -> void:
	OpeningScene.skip = true
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://"
	LoopState.reset()
	DayState.reset()
	DayState.arrival = &"stillbrook"
	var world: Node2D = load("res://scenes/areas/world_map.tscn").instantiate()
	var tm: TurnManager = world.get_node("TurnManager")
	tm.auto_restart = false
	root.add_child(world)
	await create_timer(0.5).timeout
	var seth: GridPlayer = world.get_node("Actors/Seth")
	seth.input_enabled = false
	(seth.get_node("Camera2D") as Camera2D).zoom = Vector2(0.6, 0.6)
	(seth.get_node("Camera2D") as Camera2D).reset_smoothing()
	tm.step = tm.step_budget + 20
	tm.steps_changed.emit(tm.step, 0)
	await create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("demon_lands.png"))
	quit(0)
