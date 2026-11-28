extends SceneTree
## Plays the first cave a few steps: checks rock and props block Seth, skeletons
## walk their routes, and saves screenshots (cave entrance, middle, the dog's room,
## a sample world map, and the sandbox with the new NPC sprites).
## Also saves res://scenes/areas/world_map_sample.tscn as an example.
## Needs a real renderer (not --headless):
##   Godot_v4.7.2-stable_win64_console.exe --path Game/anti-roguelike -s res://tests/capture_cave.gd -- <output folder>

var _fails := 0
var _out := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://"

	var cave: Node2D = load("res://scenes/areas/first_cave.tscn").instantiate()
	var turns: TurnManager = cave.get_node("TurnManager")
	turns.auto_restart = false
	root.add_child(cave)
	await process_frame
	var seth: GridPlayer = cave.get_node("Actors/Seth")
	seth.input_enabled = false
	seth.move_time = 0.0
	var skel: RouteNPC = cave.get_node("Actors/Skeleton2")

	_check(seth.cell == Vector2i(8, 12), "Seth starts at the entrance")
	_check(not seth.can_enter(Vector2i(6, 12)), "rock blocks")
	_check(seth.can_enter(Vector2i(7, 12)), "floor is open")
	_check(turns.is_cell_occupied(Vector2i(6, 10)), "a torch is solid")
	_check(turns.is_cell_occupied(Vector2i(4, 4)), "stalagmites are solid")
	_check(not turns.is_cell_occupied(Vector2i(6, 5)), "bones are not solid")
	_check(cave.get_node("Actors/TrinasDog").cell == Vector2i(15, 2), "the dog is in the back room")
	var skel_start := skel.cell
	await _shot("cave_entrance.png")

	for d in [Vector2i.UP, Vector2i.UP, Vector2i.UP]:
		_check(seth.try_move(d), "walk up the entrance tunnel")
	_check(skel.cell != skel_start, "skeleton 2 walked its route")
	_check(skel.cell == skel.planned_cell(turns.step), "skeleton 2 is where its route says")
	await _shot("cave_middle.png")

	# Jump Seth to the dog's room for a look.
	seth.cell = Vector2i(16, 2)
	seth.position = seth.cell_to_position(seth.cell)
	seth.face(Vector2i.LEFT)
	(seth.get_node("Camera2D") as Camera2D).reset_smoothing()
	await _shot("cave_dog_room.png")
	cave.queue_free()
	await process_frame

	await _world_map()
	await _sandbox()
	print("FAILS: %d" % _fails)
	quit(1 if _fails > 0 else 0)


## A small sample world map: Stillbrook by the forest, mountains, the cave tile.
func _world_map() -> void:
	const LAYOUT := [
		"MMMMMMMMMM",
		"MMMCMMFFMM",
		"MFFFFFFFFM",
		"FFFSFFFFMM",
		"FFFFFFFMMM",
	]
	var rows := {"S": 0, "M": 1, "F": 2, "C": 3}
	var map := Node2D.new()
	map.name = "WorldMapSample"
	var layer := TileMapLayer.new()
	layer.name = "Tiles"
	layer.tile_set = load("res://art/tilesets/world/world_tiles.tres")
	map.add_child(layer)
	layer.owner = map
	for y in LAYOUT.size():
		for x in LAYOUT[y].length():
			var kind: int = rows[LAYOUT[y][x]]
			layer.set_cell(Vector2i(x, y), 0, Vector2i((x * 7 + y * 3) % 4, kind))
	var packed := PackedScene.new()
	packed.pack(map)
	print("saved world_map_sample.tscn: ", error_string(ResourceSaver.save(packed, "res://scenes/areas/world_map_sample.tscn")))
	root.add_child(map)
	var cam := Camera2D.new()
	cam.position = Vector2(10 * 64, 5 * 64) / 2.0
	map.add_child(cam)
	await process_frame
	cam.make_current()
	await _shot("world_map.png")
	map.queue_free()
	await process_frame


func _sandbox() -> void:
	var sandbox: Node2D = load("res://scenes/sandbox.tscn").instantiate()
	sandbox.get_node("TurnManager").auto_restart = false
	root.add_child(sandbox)
	await process_frame
	var seth: GridPlayer = sandbox.get_node("Actors/Seth")
	seth.input_enabled = false
	seth.move_time = 0.0
	for i in 3:
		seth.try_wait()
	_check(sandbox.get_node("Actors/Veronica").get_node_or_null("Body") != null, "Veronica has a sprite")
	await _shot("sandbox_npcs.png")
	sandbox.queue_free()
	await process_frame


func _shot(file: String) -> void:
	await create_timer(0.6).timeout
	var path := _out.path_join(file)
	root.get_texture().get_image().save_png(path)
	print("saved ", path)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
		print("FAIL: ", what)
