extends SceneTree
## People are only in an area when their route says so (RouteData: here_from_step,
## here_until_step, here_requires), so one person can be in different towns at
## different times, or only once something has happened.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path Game/anti-roguelike -s res://tests/test_presence.gd

var _fails := 0


func _initialize() -> void:
	OpeningScene.skip = true
	LoopState.reset()
	DayState.reset()
	DayState.arrival = &"world_map"
	await _go("res://scenes/areas/stillbrook.tscn")
	var tm := _turns()
	var trina: RouteNPC = current_scene.get_node("Actors/Trina")
	var r := trina.route()
	_check(trina.present and tm.npcs().has(trina), "with no window she's here all day")

	# --- A step window: she arrives at step 5 and leaves after step 8 -----------------
	var saved := [r.here_from_step, r.here_until_step, r.here_requires]
	r.here_from_step = 5
	r.here_until_step = 8
	tm.refresh_presence()
	_check(not trina.present and not trina.visible and not tm.npcs().has(trina), "before step 5 she isn't here")
	_check(tm.npc_at(trina.cell) == null and not tm.is_cell_occupied(trina.cell), "and blocks nothing")
	_check(trina.cell_at(5) == r.cells[0] and trina.cell_at(6) == r.cells[1], "her route starts when she arrives")
	tm.step = 4
	tm.advance(1)
	_check(trina.present and trina.visible and trina.cell == r.cells[0], "at step 5 she appears where her route starts (%s)" % trina.cell)
	tm.advance(1)
	_check(trina.cell == r.cells[1], "and walks it from there")
	tm.advance(3)
	_check(not trina.present, "after step 8 she's gone (step %d)" % tm.step)

	# --- A requirement: only once a flag is set ------------------------------------------
	r.here_from_step = 0
	r.here_until_step = -1
	r.here_requires = "flag bandits-gone"
	var key := r.resource_path.get_file().get_basename()
	var presence: Dictionary = DialogueDB.data().get_or_add("presence", {})
	presence[key] = {"terms": [{"tag": "flag", "not": false, "values": {"flag": "bandits-gone"}}], "ops": []}
	tm.refresh_presence()
	_check(not trina.present, "not here while the flag isn't set")
	DayState.flags["bandits-gone"] = true
	tm.refresh_presence()
	_check(trina.present and trina.cell == trina.cell_at(tm.step), "here once it is, on her route at this step")
	presence.erase(key)
	tm.refresh_presence()
	_check(not trina.present, "a requirement the export doesn't have: not here")

	r.here_from_step = saved[0]
	r.here_until_step = saved[1]
	r.here_requires = saved[2]
	tm.refresh_presence()
	_check(trina.present, "back to normal")
	print("%d failure(s)" % _fails)
	quit(1 if _fails else 0)


func _go(path: String) -> void:
	change_scene_to_file(path)
	await _settle()


func _settle() -> void:
	for i in 3:
		await process_frame
	_turns().auto_restart = false
	var seth: GridPlayer = current_scene.get_node("Actors/Seth")
	seth.input_enabled = false
	seth.move_time = 0.0


func _turns() -> TurnManager:
	return current_scene.get_node("TurnManager")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
		print("FAIL: ", what)
	else:
		print("ok: ", what)
