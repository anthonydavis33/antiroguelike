extends SceneTree
## Screenshot of swappable parts: the three cave skeletons side by side, each with the
## parts picked for it in first_cave.tscn (art/characters/skeleton/parts.json).
## Needs a real renderer (not --headless):
##   Godot_v4.7.2-stable_win64_console.exe --path Game/anti-roguelike -s res://tests/capture_parts.gd -- <output folder>

func _initialize() -> void:
	OpeningScene.skip = true
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://"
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
	for pair: Array in [["Skeleton1", Vector2i(8, 10)], ["Skeleton2", Vector2i(9, 10)], ["Skeleton3", Vector2i(10, 10)]]:
		var n: RouteNPC = scene.get_node("Actors/" + pair[0])
		n.cell = pair[1]
		n.global_position = n.follower.cell_to_global(n.cell)
		n.facing = Vector2i.DOWN
		n._show("idle", 0)
	(seth.get_node("Camera2D") as Camera2D).reset_smoothing()
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("parts.png"))
	quit(0)
