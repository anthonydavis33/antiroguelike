extends SceneTree
## Walks Seth from Stillbrook out to the world map, along to the
## cave tile, into the first cave and back out, checking the day's clock carries
## over, he arrives at the right doorway, and a loop restart wakes him at home.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path Game/anti-roguelike -s res://tests/test_area_travel.gd

var _fails := 0


func _initialize() -> void:
	OpeningScene.skip = true  # the loop-1 opening would move Seth by itself
	LoopState.reset()
	DayState.reset()

	await _go("res://scenes/areas/stillbrook.tscn")
	var seth := _seth()
	_check(current_scene.name == "Stillbrook", "starts in Stillbrook")
	_check(seth.cell == Vector2i(31, 8), "wakes in his bed")
	# Walk to the exit arrows on the south road and off the bottom of the map.
	_put(seth, Vector2i(23, 21))
	_check(seth.try_move(Vector2i.DOWN), "step onto the exit cell")
	var step_before := _turns().step
	_check(not seth.try_move(Vector2i.DOWN), "can't walk off the map...")
	await _settle()
	_check(current_scene.name == "WorldMap", "...it leads to the world map")
	seth = _seth()
	_check(seth.cell == Vector2i(4, 4), "arrive on Stillbrook's tile (got %s)" % seth.cell)
	_check(_turns().step == step_before, "the clock carried over (%d)" % _turns().step)

	# World map moves cost 10 steps each.
	for d in [Vector2i.UP, Vector2i.UP, Vector2i.RIGHT, Vector2i.UP]:
		seth.try_move(d)
	_check(seth.cell == Vector2i(5, 1), "walked to the cave tile")
	_check(_turns().step == step_before + 40, "4 world moves = 40 steps (%d)" % _turns().step)
	var world: WorldMap = current_scene.get_node("WorldMapRules")
	_check(world.place_at(seth.cell) == &"first_cave", "the cave tile is a place")
	var at_cave := _turns().step
	world.enter_here()
	await _settle()
	_check(current_scene.name == "FirstCave", "E enters the cave")
	seth = _seth()
	_check(seth.cell == Vector2i(8, 12), "arrive at the cave entrance")
	_check(_turns().step == at_cave, "cave clock = world map clock")
	var skel: RouteNPC = current_scene.get_node("Actors/Skeleton2")
	_check(skel.cell == skel.planned_cell(at_cave), "skeletons are where their routes say at this step")

	_check(not seth.try_move(Vector2i.DOWN), "walk back out of the tunnel")
	await _settle()
	_check(current_scene.name == "WorldMap", "back on the world map")
	_check(_seth().cell == Vector2i(5, 1), "standing on the cave tile")

	# Dying wakes you at home with a fresh clock.
	_turns().restart_loop()
	await _settle()
	_check(current_scene.name == "Stillbrook", "a new loop wakes up in Stillbrook")
	_check(_turns().step == 0 and LoopState.loop_number == 2, "fresh day, loop 2")
	_check(_seth().cell == Vector2i(31, 8), "in Seth's bed")

	# Entering Stillbrook from the world map puts Seth on the south road.
	DayState.arrival = &"world_map"
	await _go("res://scenes/areas/stillbrook.tscn")
	_check(_seth().cell == Vector2i(23, 22), "arrive on Stillbrook's south road (got %s)" % _seth().cell)

	# Arriving after the catastrophe keeps it going.
	DayState.step = 152
	DayState.arrival = &"first_cave"
	await _go("res://scenes/areas/world_map.tscn")
	await process_frame
	_check(_turns().catastrophe_happened, "the catastrophe follows you into a new area")

	print("FAILS: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _go(path: String) -> void:
	change_scene_to_file(path)
	await _settle()


## Let a scene change finish and switch the new scene to test mode.
func _settle() -> void:
	for i in 3:
		await process_frame
	_turns().auto_restart = false
	var seth := _seth()
	seth.input_enabled = false
	seth.move_time = 0.0


func _turns() -> TurnManager:
	return current_scene.get_node("TurnManager")


func _seth() -> GridPlayer:
	return current_scene.get_node("Actors/Seth")


func _put(seth: GridPlayer, c: Vector2i) -> void:
	seth.cell = c
	seth.position = seth.cell_to_position(c)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
		print("FAIL: ", what)
	else:
		print("ok: ", what)
