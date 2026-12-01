extends SceneTree
## Screenshots of bows and spells in the first cave: aiming the bow at a skeleton (the
## path shows it will hit), a spell aimed into the rock (blocked), an arrow in flight,
## and the shortbow lying in Seth's house.
## Needs a real renderer (not --headless):
##   Godot_v4.7.2-stable_win64_console.exe --path Game/anti-roguelike -s res://tests/capture_ranged.gd -- <output folder>

var _out := ""


func _initialize() -> void:
	OpeningScene.skip = true
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://"
	LoopState.reset()
	DayState.reset()
	DayState.arrival = &"world_map"
	var scene := await _load("res://scenes/areas/first_cave.tscn")
	var tm: TurnManager = scene.get_node("TurnManager")
	var seth: GridPlayer = scene.get_node("Actors/Seth")
	_put(seth, Vector2i(10, 8))
	tm.inventory.give("shortbow")
	seth.input_enabled = true
	seth.moving = false
	tm.inventory.equip("shortbow")
	seth.moving = false
	var skel: RouteNPC = scene.get_node("Actors/Skeleton2")
	skel.cell = Vector2i(6, 8)
	skel.global_position = skel.follower.cell_to_global(skel.cell)
	(seth.get_node("Camera2D") as Camera2D).reset_smoothing()
	await create_timer(0.4).timeout
	tm.aim_bow()
	await create_timer(0.3).timeout
	await _shot("aim_bow.png")
	tm.aim.fire()
	await create_timer(0.07).timeout
	await _shot("arrow_flying.png")
	await create_timer(0.6).timeout
	seth.moving = false
	DayState.spells["firebolt"] = true
	seth.input_enabled = true
	tm.aim_spell()
	tm.aim.target = Vector2i(13, 11)
	tm.aim._refresh()
	await create_timer(0.3).timeout
	await _shot("aim_blocked.png")
	tm.aim.cancel()
	scene.queue_free()
	await process_frame
	DayState.reset()
	scene = await _load("res://scenes/areas/stillbrook.tscn")
	seth = scene.get_node("Actors/Seth")
	(seth.get_node("Camera2D") as Camera2D).reset_smoothing()
	await create_timer(0.8).timeout
	await _shot("bow_in_house.png")
	quit(0)


func _load(path: String) -> Node2D:
	var scene: Node2D = load(path).instantiate()
	(scene.get_node("TurnManager") as TurnManager).auto_restart = false
	root.add_child(scene)
	await create_timer(0.6).timeout
	var seth: GridPlayer = scene.get_node("Actors/Seth")
	seth.move_time = 0.0
	return scene


func _put(seth: GridPlayer, c: Vector2i) -> void:
	seth.cell = c
	seth.position = seth.cell_to_position(c)


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(file))
