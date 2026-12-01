extends SceneTree
## Screenshots of items and loot in the first cave: a skeleton's loot on the ground,
## the inventory screen, Seth holding the bone club, and on the next loop the
## skeletons' known loot shown over them.
## Needs a real renderer (not --headless):
##   Godot_v4.7.2-stable_win64_console.exe --path Game/anti-roguelike -s res://tests/capture_items.gd -- <output folder>

var _out := ""


func _initialize() -> void:
	OpeningScene.skip = true
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://"
	LoopState.reset()
	DayState.reset()
	DayState.arrival = &"world_map"
	Combat.rng.seed = 2
	var scene := await _load()
	var tm: TurnManager = scene.get_node("TurnManager")
	var seth: GridPlayer = scene.get_node("Actors/Seth")
	# Kill all three skeletons where they stand, from next to them.
	var spots := []
	for n in ["Skeleton2", "Skeleton3", "Skeleton1"]:
		var skel: RouteNPC = scene.get_node("Actors/" + n)
		skel.hp = 1
		skel.stats = skel.stats.duplicate()
		skel.stats.dodge = 0
		var next := _free_next_to(tm, skel.cell)
		_put(seth, next)
		spots.append(skel.cell)
		tm.player_attack(skel.cell)
		await create_timer(0.5).timeout
	(seth.get_node("Camera2D") as Camera2D).reset_smoothing()
	await create_timer(0.8).timeout
	await _shot("loot_on_ground.png")
	# Pick everything up and take the club.
	for c: Vector2i in spots:
		_put(seth, c)
		tm._pick_up(c)
	seth.moving = false
	tm.inventory.equip("bone-club")
	seth.moving = false
	tm.inventory.equip("leather-gloves")
	seth.moving = false
	seth.hp = 9
	tm.combat_hud.refresh()
	_put(seth, spots[2] + Vector2i.RIGHT if not tm.is_cell_occupied(spots[2] + Vector2i.RIGHT) else spots[2])
	seth.face(Vector2i.DOWN)
	(seth.get_node("Camera2D") as Camera2D).reset_smoothing()
	await create_timer(0.6).timeout
	await _shot("holding_club.png")
	var screen: InventoryScreen = tm.get_node("InventoryScreen")
	seth.input_enabled = true
	screen.open()
	screen.selected = 1
	await create_timer(0.3).timeout
	await _shot("inventory_screen.png")
	screen.close()
	scene.queue_free()
	await process_frame
	# Next loop: the skeletons are back, with what they drop shown over them.
	LoopState.end_loop()
	DayState.reset()
	DayState.arrival = &"world_map"
	scene = await _load()
	tm = scene.get_node("TurnManager")
	seth = scene.get_node("Actors/Seth")
	var skel2: RouteNPC = scene.get_node("Actors/Skeleton2")
	_put(seth, skel2.cell + Vector2i(-1, -2))
	(seth.get_node("Camera2D") as Camera2D).reset_smoothing()
	await create_timer(0.8).timeout
	await _shot("known_loot_loop2.png")
	quit(0)


func _load() -> Node2D:
	var scene: Node2D = load("res://scenes/areas/first_cave.tscn").instantiate()
	(scene.get_node("TurnManager") as TurnManager).auto_restart = false
	root.add_child(scene)
	await create_timer(0.6).timeout
	var seth: GridPlayer = scene.get_node("Actors/Seth")
	seth.input_enabled = false
	seth.move_time = 0.0
	return scene


func _free_next_to(tm: TurnManager, c: Vector2i) -> Vector2i:
	for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var n: Vector2i = c + d
		if tm.terrain_allows(c, n) and not tm.is_cell_occupied(n):
			return n
	return c + Vector2i.LEFT


func _put(seth: GridPlayer, c: Vector2i) -> void:
	seth.cell = c
	seth.position = seth.cell_to_position(c)


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(file))
