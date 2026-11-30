extends SceneTree
## Screenshots of the demons after the catastrophe in Stillbrook: the first ones
## arriving, then Seth punching one mid-swing (attack animation).
## Needs a real renderer (not --headless):
##   Godot_v4.7.2-stable_win64_console.exe --path Game/anti-roguelike -s res://tests/capture_demons.gd -- <output folder>

var _out := ""


func _initialize() -> void:
	OpeningScene.skip = true
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://"
	LoopState.reset()
	DayState.reset()
	DayState.arrival = &"world_map"  # no wake-up message
	var town: Node2D = load("res://scenes/areas/stillbrook.tscn").instantiate()
	var tm: TurnManager = town.get_node("TurnManager")
	tm.auto_restart = false
	root.add_child(town)
	await create_timer(1.0).timeout
	var seth: GridPlayer = town.get_node("Actors/Seth")
	seth.input_enabled = false
	seth.cell = Vector2i(18, 12)
	seth.position = seth.cell_to_position(seth.cell)
	(seth.get_node("Camera2D") as Camera2D).reset_smoothing()
	seth.stats = seth.stats.duplicate()
	seth.stats.max_hp = 999
	seth.hp = 999
	tm.step = tm.step_budget - 1
	tm.advance(1)
	# Bring every demon close, so they show together.
	for i in 22:
		tm.advance(1)
	await create_timer(1.0).timeout
	await _shot("demons_arriving.png")
	for i in 4:
		tm.advance(1)
	await create_timer(0.6).timeout
	for d in tm.demons.spawned:
		var off := d.cell - seth.cell
		if absi(off.x) + absi(off.y) == 1:
			seth.try_attack(off)
			break
	await create_timer(0.2).timeout
	await _shot("demons_punch.png")
	quit(0)


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(file))
