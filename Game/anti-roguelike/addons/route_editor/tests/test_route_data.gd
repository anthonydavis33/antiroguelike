extends SceneTree
## Headless logic tests for RouteData. Run from Game/anti-roguelike:
##   godot --headless --path . -s res://addons/route_editor/tests/test_route_data.gd

const RouteDataScript := preload("res://addons/route_editor/route_data.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		failures += 1
		printerr("  FAIL ", what)


func _init() -> void:
	print("RouteData tests")
	var r = RouteDataScript.new()
	check(r.index_at_step(5) == -1, "empty route has no index")

	var walked: Array[Vector2i] = RouteDataScript.walk(Vector2i(0, 0), Vector2i(3, 1), true)
	check(walked == [Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1)], "diagonal walk")
	walked = RouteDataScript.walk(Vector2i(0, 0), Vector2i(2, 1), false)
	check(walked == [Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 1)], "orthogonal walk (x then y)")
	check(RouteDataScript.walk(Vector2i(4, 4), Vector2i(4, 4), true).is_empty(), "walk to same cell is empty")

	var cells: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 0)]
	r.cells = cells
	r.loop_mode = RouteDataScript.LoopMode.HOLD_AT_END
	check(r.cell_at_step(0) == Vector2i(0, 0), "hold: step 0")
	check(r.cell_at_step(2) == Vector2i(2, 0), "hold: step 2")
	check(r.cell_at_step(99) == Vector2i(2, 0), "hold: past the end stays on last cell")
	check(r.cell_at_step(-3) == Vector2i(0, 0), "negative step clamps to start")

	r.loop_mode = RouteDataScript.LoopMode.REPEAT
	check(r.cell_at_step(4) == Vector2i(0, 0), "repeat: step 4 wraps to first cell")
	check(r.cell_at_step(5) == Vector2i(1, 0), "repeat: step 5")
	check(r.find_jumps() == [4], "repeat: wrap from (2,0) to (0,0) is a jump")

	var pp: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
	r.cells = pp
	r.loop_mode = RouteDataScript.LoopMode.PING_PONG
	var seq: Array[Vector2i] = []
	for s in 7:
		seq.append(r.cell_at_step(s))
	check(seq == [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], "ping-pong sequence")
	check(r.find_jumps().is_empty(), "ping-pong route has no jumps")

	var jumpy: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 1), Vector2i(3, 1)]
	r.cells = jumpy
	r.loop_mode = RouteDataScript.LoopMode.HOLD_AT_END
	r.allow_diagonal = true
	check(r.find_jumps() == [2], "diagonal allowed: only the 2-cell move is a jump")
	r.allow_diagonal = false
	check(r.find_jumps() == [1, 2], "diagonal off: diagonal move is a jump too")

	r.notes = {2: "opens the shop"}
	check(r.note_at_step(2) == "opens the shop" and r.note_at_step(1) == "", "notes lookup")
	check(r.summary("res://data/routes/x.tres").contains("step 2 at cell (3, 1): opens the shop"), "summary lists notes")

	var walkway: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 0), Vector2i(1, 1)]
	r.cells = walkway
	r.notes = {}
	r.facings = {2: Vector2i.UP}
	check(r.facing_at_step(2) == Vector2i.UP and r.facing_at_step(1) == Vector2i.ZERO, "facings lookup")
	check(r.facing_after(0, Vector2i.LEFT) == Vector2i.LEFT, "facing before any move is the start facing")
	check(r.facing_after(1) == Vector2i.RIGHT, "faces the way it walked")
	check(r.facing_after(2) == Vector2i.UP, "a turn overrides it")
	check(r.facing_after(3) == Vector2i.DOWN, "the next move faces the new way")
	check(r.summary().contains("step 2 at cell (1, 0): faces up"), "summary lists turns")
	r.loop_mode = RouteDataScript.LoopMode.REPEAT
	check(r.facing_at_step(6) == Vector2i.UP, "repeat: turns repeat with the route")

	if failures == 0:
		print("All RouteData tests passed.")
	else:
		printerr("%d RouteData test(s) failed." % failures)
	quit(1 if failures else 0)
