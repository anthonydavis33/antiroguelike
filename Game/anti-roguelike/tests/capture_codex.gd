extends SceneTree
## Screenshots of the codex (J): the "something new" hint after a fight, and the
## creature page of a skeleton Seth has beaten.
## Needs a real renderer (not --headless):
##   Godot_v4.7.2-stable_win64_console.exe --path Game/anti-roguelike -s res://tests/capture_codex.gd -- <output folder>

var _out := ""


func _initialize() -> void:
	OpeningScene.skip = true
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://"
	LoopState.reset()
	DayState.reset()
	DayState.arrival = &"world_map"
	LoopState.visited["starting-town"] = true
	LoopState.visited["world-map"] = true
	var scene: Node2D = load("res://scenes/areas/first_cave.tscn").instantiate()
	var tm: TurnManager = scene.get_node("TurnManager")
	tm.auto_restart = false
	root.add_child(scene)
	await create_timer(0.6).timeout
	var seth: GridPlayer = scene.get_node("Actors/Seth")
	seth.cell = Vector2i(9, 8)
	seth.position = seth.cell_to_position(seth.cell)
	seth.input_enabled = true
	seth.moving = false
	var skel: RouteNPC = scene.get_node("Actors/Skeleton2")
	skel.cell = Vector2i(8, 8)
	skel.global_position = skel.follower.cell_to_global(skel.cell)
	skel.hp = 1
	skel.stats = skel.stats.duplicate()
	skel.stats.dodge = 0
	(seth.get_node("Camera2D") as Camera2D).reset_smoothing()
	await create_timer(0.3).timeout
	tm._observe()
	tm.player_attack(skel.cell)
	await create_timer(0.8).timeout
	await _shot("codex_hint.png")
	seth.moving = false
	seth.input_enabled = true
	tm.codex.open()
	await create_timer(0.2).timeout
	await _shot("codex_creature.png")
	tm.codex.tab = 1
	tm.codex.selected = 0
	tm.codex._view.queue_redraw()
	await create_timer(0.2).timeout
	await _shot("codex_places.png")
	quit(0)


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(file))
