extends SceneTree
## Screenshots of looking at things (L): a skeleton Seth knows nothing about, the same
## skeleton once he has fought it (and seen what it drops), and the items on the floor.
## Needs a real renderer (not --headless):
##   Godot_v4.7.2-stable_win64_console.exe --path Game/anti-roguelike -s res://tests/capture_inspect.gd -- <output folder>

var _out := ""


func _initialize() -> void:
	OpeningScene.skip = true
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://"
	LoopState.reset()
	DayState.reset()
	DayState.arrival = &"world_map"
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
	skel.cell = Vector2i(7, 9)
	skel.global_position = skel.follower.cell_to_global(skel.cell)
	(seth.get_node("Camera2D") as Camera2D).reset_smoothing()
	await create_timer(0.4).timeout
	tm.inspect.start(skel.cell)
	await create_timer(0.3).timeout
	await _shot("inspect_unknown.png")
	var kind := skel.stats.kind
	for w: String in ["hp", "defense", "attack"]:
		LoopState.learn(kind, w)
	LoopState.learn(kind, "weak", &"bludgeoning")
	LoopState.known_loot[tm._npc_key(skel)] = skel.loot.duplicate()
	skel.hp = 5
	skel.overlay.queue_redraw()
	tm.inspect._refresh()
	await create_timer(0.3).timeout
	await _shot("inspect_known.png")
	tm.inspect.target = Vector2i(10, 8)
	tm.inspect._refresh()
	await create_timer(0.3).timeout
	await _shot("inspect_items.png")
	quit(0)


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(file))
