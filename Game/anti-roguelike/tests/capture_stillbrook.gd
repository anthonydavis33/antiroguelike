extends SceneTree
## Checks Stillbrook's layout (water, walls, doors, the dock, NPC routes) and saves
## screenshots: the whole town, Seth waking in his house, and the dock.
## Needs a real renderer (not --headless):
##   Godot_v4.7.2-stable_win64_console.exe --path Game/anti-roguelike -s res://tests/capture_stillbrook.gd -- <output folder>

var _fails := 0
var _out := ""


func _initialize() -> void:
	OpeningScene.skip = true  # the loop-1 opening would move Seth by itself
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://"
	DayState.reset()
	var town: Node2D = load("res://scenes/areas/stillbrook.tscn").instantiate()
	var turns: TurnManager = town.get_node("TurnManager")
	turns.auto_restart = false
	root.add_child(town)
	await create_timer(1.2).timeout  # let the wake-up fade from black finish
	var seth: GridPlayer = town.get_node("Actors/Seth")
	seth.input_enabled = false
	seth.move_time = 0.0
	var ground: GroundAutotiler = town.get_node("Ground")
	var cam: Camera2D = seth.get_node("Camera2D")

	_check(seth.cell == Vector2i(31, 8), "Seth wakes in his bed")
	_check((town.get_node("Buildings") as BuildingBuilder).inside_building() >= 0, "Seth is inside his house")
	_check(not seth.can_enter(Vector2i(31, 7)), "his house's north wall blocks")
	_check(ground.is_cell_blocked(Vector2i(10, 1)), "the river is water")
	_check(not ground.is_cell_blocked(Vector2i(24, 3)), "the dock is walkable")
	_check(turns.is_cell_occupied(Vector2i(4, 13)), "the well is solid")
	for npc: RouteNPC in turns.npcs():
		var r := npc.route()
		_check(r.find_jumps().is_empty(), "%s's route has no jumps" % npc.name)
		for i in r.cells.size() - 1:
			if r.cells[i] != r.cells[i + 1] and not _free_step(seth, ground, r.cells[i], r.cells[i + 1]):
				_check(false, "%s's route goes through a wall at %s" % [npc.name, r.cells[i]])
				break
	await _shot("stillbrook_wake.png")

	# Walk out of the house: west along the bedroom to the door, then south.
	for d in [Vector2i.LEFT, Vector2i.DOWN, Vector2i.DOWN]:
		_check(seth.try_move(d), "walk out of the house (%s)" % d)
	await process_frame
	await process_frame
	_check((town.get_node("Buildings") as BuildingBuilder).inside_building() == -1, "Seth is outside")
	await _shot("stillbrook_outside.png")

	seth.cell = Vector2i(24, 4)
	seth.position = seth.cell_to_position(seth.cell)
	cam.reset_smoothing()
	await _shot("stillbrook_dock.png")

	# The whole town from above.
	var over := Camera2D.new()
	town.add_child(over)
	over.position = Vector2(38, 23) * 32.0
	var vs := root.get_visible_rect().size
	var z := minf(vs.x / (38 * 64.0), vs.y / (23 * 64.0))
	over.zoom = Vector2(z, z)
	over.make_current()
	await _shot("stillbrook_overview.png")
	print("FAILS: %d" % _fails)
	quit(1 if _fails > 0 else 0)


## A step an NPC may take: not into water and not through a wall.
func _free_step(seth: GridPlayer, ground: GroundAutotiler, a: Vector2i, b: Vector2i) -> bool:
	if ground.is_cell_blocked(b):
		return false
	for rule in seth.move_rules:
		if rule.call(a, b):
			return false
	return true


func _shot(file: String) -> void:
	await create_timer(0.35).timeout  # roof fades and camera settle
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(file))


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
		print("FAIL: ", what)
