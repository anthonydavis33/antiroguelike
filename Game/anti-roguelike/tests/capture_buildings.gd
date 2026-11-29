extends SceneTree
## Paints two houses with BuildingBuilder, checks wall blocking, saves screenshots
## (player outside, player inside, player behind a house) and saves the patch as
## res://scenes/areas/building_test.tscn as an example.
## Needs a real renderer (not --headless):
##   Godot_v4.7.2-stable_win64_console.exe --path Game/anti-roguelike -s res://tests/capture_buildings.gd -- <output folder>

const GRASS := 0
const DIRT := 1

var _fails := 0


func _initialize() -> void:
	OpeningScene.skip = true  # the loop-1 opening would move Seth by itself
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "user://"
	var root_node := Node2D.new()
	root_node.name = "BuildingTest"

	var paint := _layer("TerrainPaint", "res://art/tilesets/stillbrook/stillbrook_terrain_paint.tres")
	var ground := GroundAutotiler.new()
	ground.name = "Ground"
	ground.tile_set = load("res://art/tilesets/stillbrook/stillbrook_ground.tres")
	var bpaint := _layer("BuildingPaint", "res://art/tilesets/stillbrook/stillbrook_building_paint.tres")
	var builder := BuildingBuilder.new()
	builder.name = "Buildings"
	var world := Node2D.new()
	world.name = "World"
	world.y_sort_enabled = true
	for n: Node in [ground, paint, bpaint, builder, world]:
		root_node.add_child(n)
		n.owner = root_node
	ground.paint_layer = paint

	# 12x9 movement cells = 24x18 ground tiles. Grass with a dirt road.
	for x in 24:
		for y in 18:
			paint.set_cell(Vector2i(x, y), 0, Vector2i(DIRT if y in [12, 13] else GRASS, 0))
	ground.rebuild()
	# An L-shaped house with a door in its south wall, and a small square one.
	for c in [Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1),
			Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2),
			Vector2i(1, 3), Vector2i(2, 3), Vector2i(4, 3),
			Vector2i(1, 4), Vector2i(2, 4)]:
		bpaint.set_cell(c, 0, Vector2i(0, 0))
	bpaint.set_cell(Vector2i(4, 3), 0, Vector2i(1, 0))  # door
	for x in range(7, 10):
		for y in range(2, 5):
			bpaint.set_cell(Vector2i(x, y), 0, Vector2i(0, 0))
	bpaint.set_cell(Vector2i(8, 4), 0, Vector2i(1, 0))  # door
	builder.wall_parent = world
	builder.paint_layer = bpaint

	var tree: Node2D = load("res://scenes/props/pine_tree.tscn").instantiate()
	tree.position = Vector2(11 * 64 - 16, 7 * 64)
	world.add_child(tree)
	tree.owner = root_node

	var packed := PackedScene.new()
	packed.pack(root_node)
	print("saved scene: ", error_string(ResourceSaver.save(packed, "res://scenes/areas/building_test.tscn")))

	root.add_child(root_node)
	await process_frame
	builder.rebuild()
	bpaint.visible = false
	paint.visible = false

	# Blocking checks.
	_check(builder.buildings.size() == 2, "two buildings")
	_check(not builder.is_move_blocked(Vector2i(8, 5), Vector2i(8, 4)), "walk in through the door")
	_check(builder.is_move_blocked(Vector2i(7, 5), Vector2i(7, 4)), "south wall blocks")
	_check(builder.is_move_blocked(Vector2i(9, 3), Vector2i(10, 3)), "east wall blocks")
	_check(not builder.is_move_blocked(Vector2i(8, 3), Vector2i(8, 2)), "free inside")
	_check(not builder.is_move_blocked(Vector2i(4, 3), Vector2i(4, 4)), "L-house door")
	_check(builder.is_move_blocked(Vector2i(2, 3), Vector2i(3, 3)), "wall into the notch blocks")
	_check(not builder.is_move_blocked(Vector2i(3, 3), Vector2i(3, 4)), "the notch is outside")
	_check(not builder.is_move_blocked(Vector2i(5, 5), Vector2i(6, 5)), "outside is open")

	var seth: GridPlayer = load("res://scenes/characters/seth.tscn").instantiate()
	seth.input_enabled = false
	world.add_child(seth)
	seth.move_rules.append(builder.is_move_blocked)
	seth.cell = Vector2i(8, 5)
	seth.position = seth.cell_to_position(seth.cell)
	_check(seth.can_enter(Vector2i(8, 4)), "player may enter through the door")
	_check(seth.can_enter(Vector2i(8, 6)), "player may walk away")
	seth.cell = Vector2i(7, 5)
	_check(not seth.can_enter(Vector2i(7, 4)), "player blocked by the wall")

	var cam := Camera2D.new()
	cam.position = Vector2(12 * 64, 9 * 64) / 2.0
	cam.zoom = Vector2(1.1, 1.1)
	root_node.add_child(cam)
	await process_frame
	cam.make_current()

	await _shot(builder, seth, Vector2i(8, 5), out_dir.path_join("house_outside.png"))
	await _shot(builder, seth, Vector2i(8, 3), out_dir.path_join("house_inside.png"))
	await _shot(builder, seth, Vector2i(3, 0), out_dir.path_join("house_behind.png"))
	await _shot(builder, seth, Vector2i(2, 3), out_dir.path_join("house_inside_l.png"))
	print("FAILS: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _shot(builder: BuildingBuilder, seth: GridPlayer, cell: Vector2i, path: String) -> void:
	seth.cell = cell
	seth.position = seth.cell_to_position(cell)
	builder.set_inside_cell(cell)
	await create_timer(builder.fade_time + 0.3).timeout
	root.get_texture().get_image().save_png(path)
	print("saved ", path)


func _layer(n: String, ts: String) -> TileMapLayer:
	var l := TileMapLayer.new()
	l.name = n
	l.tile_set = load(ts)
	return l


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
		print("FAIL: ", what)
