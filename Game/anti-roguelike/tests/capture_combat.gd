extends SceneTree
## Screenshots of a fight in the first cave: on loop 2 (skeleton paths known, so their
## vision cones show), Seth trades blows with a skeleton (health bar, floating numbers,
## combat log, HP).
## Needs a real renderer (not --headless):
##   Godot_v4.7.2-stable_win64_console.exe --path Game/anti-roguelike -s res://tests/capture_combat.gd -- <output folder>

var _out := ""


func _initialize() -> void:
	OpeningScene.skip = true  # the loop-1 opening would move Seth by itself
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://"
	LoopState.reset()
	DayState.reset()
	# Loop 2: the skeletons were seen last loop, so their paths and vision show.
	for id in [&"skeleton_1", &"skeleton_2", &"skeleton_3"]:
		LoopState.mark_seen(id)
	LoopState.end_loop()
	DayState.arrival = &"world_map"  # skip the wake-up message

	var cave: Node2D = load("res://scenes/areas/first_cave.tscn").instantiate()
	var turns: TurnManager = cave.get_node("TurnManager")
	turns.auto_restart = false
	root.add_child(cave)
	await create_timer(1.2).timeout
	var seth: GridPlayer = cave.get_node("Actors/Seth")
	seth.input_enabled = false
	await _shot("combat_vision.png")

	# Walk up the tunnel into skeleton 2's patrol and fight it.
	var skel: RouteNPC = cave.get_node("Actors/Skeleton2")
	for i in 30:
		if skel.state == RouteNPC.State.CHASE:
			break
		await _act(func() -> void: seth.try_move(Vector2i.UP) if seth.cell.y > 9 else seth.try_wait())
	for i in 8:
		var d := skel.cell - seth.cell
		if absi(d.x) + absi(d.y) == 1:
			await _act(func() -> void: seth.try_attack(d))
		else:
			await _act(func() -> void: seth.try_wait())
		if skel.hp <= 4 or skel.dead:
			break
	await _shot("combat_fight.png")
	print("skeleton hp %d, seth hp %d" % [skel.hp, seth.hp])
	quit(0)


func _act(f: Callable) -> void:
	f.call()
	await create_timer(0.45).timeout


func _shot(file: String) -> void:
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(file))
