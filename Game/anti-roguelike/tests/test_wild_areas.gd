extends SceneTree
## Every world-map tile can be entered (wild areas), and Interactables (the sword in
## the tree): wiki world-map-travel, interactables.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path Game/anti-roguelike -s res://tests/test_wild_areas.gd

var _fails := 0


func _initialize() -> void:
	OpeningScene.skip = true
	LoopState.reset()
	DayState.reset()

	# --- Every tile leads somewhere --------------------------------------------------
	DayState.arrival = &"stillbrook"
	await _go("res://scenes/areas/world_map.tscn")
	var world: WorldMap = current_scene.get_node("WorldMapRules")
	var tiles: TileMapLayer = current_scene.get_node("Tiles")
	var nowhere: Array[Vector2i] = []
	for c in tiles.get_used_cells():
		var id := world.place_at(c)
		var scene: String = world.places[id].scene if id != &"" else str(world.wild_area_at(c).get("scene", ""))
		if scene == "" or not ResourceLoader.exists(scene):
			nowhere.append(c)
	_check(tiles.get_used_cells().size() >= 98 and nowhere.is_empty(), "all %d tiles lead to an area (not: %s)" % [tiles.get_used_cells().size(), str(nowhere)])
	_check(world.wild_area_at(Vector2i(1, 4)).get("name") == "Forest", "a forest tile")
	_check(world.wild_area_at(Vector2i(0, 0)).get("name") == "Mountains", "a mountain tile")
	_check(world.place_at(Vector2i(7, 5)) == &"sword_glade" and world.places.sword_glade.name == "Forest",
			"the sword glade is its own area, shown as plain forest")

	# --- Into a plain forest tile and back ---------------------------------------------
	var seth := _seth()
	_put(seth, Vector2i(1, 4))
	var step := _turns().step
	_check(world.enter_here(), "E on a forest tile")
	await _settle()
	_check(current_scene.name == "Forest", "in the forest base area")
	_check(DayState.wild_tile == Vector2i(1, 4), "it knows which tile it is")
	_check(_turns().area_key().ends_with("forest.tscn@1,4"), "its records are kept per tile (%s)" % _turns().area_key())
	_check(_seth().cell == Vector2i(9, 11), "arrive at the bottom of the path")
	_check(_turns().step == step, "the clock carried over")
	_check(_turns().steps_to_overrun > 0, "the demons reach it in time (%d)" % _turns().steps_to_overrun)
	# Something dropped here stays on this tile only.
	_turns()._ground().append({"cell": Vector2i(9, 10), "items": [["gold", 1]]})
	_put(_seth(), Vector2i(17, 5))
	_check(not _seth().try_move(Vector2i.RIGHT), "walk off the east edge")
	await _settle()
	_check(current_scene.name == "WorldMap" and _seth().cell == Vector2i(1, 4), "back on the same world-map tile (%s)" % _seth().cell)
	_put(_seth(), Vector2i(2, 4))
	current_scene.get_node("WorldMapRules").enter_here()
	await _settle()
	_check(current_scene.name == "Forest" and DayState.wild_tile == Vector2i(2, 4), "another forest tile, same base")
	_check(_turns()._ground().is_empty(), "the gold dropped on the other tile isn't here")

	# --- A mountain tile ---------------------------------------------------------------
	_check(not _seth().try_move(Vector2i.DOWN), "leave by the path we came in")
	await _settle()
	_put(_seth(), Vector2i(0, 2))
	current_scene.get_node("WorldMapRules").enter_here()
	await _settle()
	_check(current_scene.name == "Mountains", "a mountain tile leads to the mountain base")

	# --- The sword in the tree -----------------------------------------------------------
	DayState.arrival = &"world_map"
	DayState.wild_tile = Vector2i(7, 5)
	await _go("res://scenes/areas/wild/sword_glade.tscn")
	_check(current_scene.name == "SwordGlade", "the glade")
	_check(current_scene.get_node_or_null("Actors/PineTree") != null, "made from the forest base (inherited)")
	var it: Interactable = current_scene.get_node("Actors/SwordInTheTree")
	var sword: Sprite2D = it.get_node("Sword")
	_check(it.cell() == Vector2i(13, 2) and sword.visible, "the sword is in the tree")
	_check(_turns().interactable_at(Vector2i(13, 2)) == it, "found by its cell")
	_check(_turns()._solid_at(Vector2i(13, 2)), "the tree blocks the way")

	seth = _seth()
	_put(seth, Vector2i(13, 3))
	seth.facing = Vector2i.UP
	var box := _turns().dialogue
	_use()
	_check(box.is_open() and box._line_id == "start", "E facing it starts its conversation")
	_check(box._name.text == "The sword", "narrated by the sword")
	_check(box._choose_by_text("Pull it out"), "try to pull it")
	_check(box._line_id == "too-heavy", "strength 1: it won't move")
	box._choose_by_text("Let go")
	_check(not box.is_open() and not DayState.items.has("knights-sword") and sword.visible, "no sword yet")

	seth.stats = seth.stats.duplicate()
	seth.stats.strength = 3
	_use()
	box._choose_by_text("Pull it out")
	_check(box._line_id == "pulled", "strength 3: it comes free")
	box._choose_by_text("Take it")
	await process_frame
	_check(int(DayState.items.get("knights-sword", 0)) == 1, "Seth has the knight's sword")
	_check(DayState.flags.has("took-tree-sword") and not sword.visible, "the sword is gone from the tree")
	_use()
	_check(box._line_id == "empty", "talking again: the empty slit in the bark")
	box.finish()

	# Inspect.
	var insp: InspectMode = null
	for n in current_scene.find_children("*", "InspectMode", true, false):
		insp = n
	if insp:
		var info: Dictionary = insp.describe(Vector2i(13, 2))
		_check(info.title == "Sword in the tree", "inspect names it (%s)" % info.title)

	# Next loop it's back.
	DayState.reset()
	DayState.arrival = &"world_map"
	DayState.wild_tile = Vector2i(7, 5)
	await _go("res://scenes/areas/wild/sword_glade.tscn")
	_check((current_scene.get_node("Actors/SwordInTheTree/Sword") as Sprite2D).visible, "a new day: the sword is back in the tree")

	print("FAILS: %d" % _fails)
	quit(1 if _fails > 0 else 0)


## Press E facing the sword.
func _use() -> void:
	_seth().input_enabled = true
	_turns()._on_interact(Vector2i(13, 2))


func _go(path: String) -> void:
	change_scene_to_file(path)
	await _settle()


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
