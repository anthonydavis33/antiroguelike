extends SceneTree
## Paints a small test patch on the terrain paint layer (GroundAutotiler draws the
## ground), adds props, saves a
## screenshot, and saves the patch as res://scenes/areas/tile_test.tscn as an example.
## Needs a real renderer (not --headless):
##   Godot_v4.7.2-stable_win64_console.exe --path Game/anti-roguelike -s res://tests/capture_town_tiles.gd -- <output png>

const GRASS := 0
const DIRT := 1
const COBBLE := 2
const WATER := 3


func _initialize() -> void:
	OpeningScene.skip = true  # the loop-1 opening would move Seth by itself
	var args := OS.get_cmdline_user_args()
	var out_png: String = args[0] if args.size() > 0 else "user://tile_test.png"
	var root_node := Node2D.new()
	root_node.name = "TileTest"
	var paint := TileMapLayer.new()
	paint.name = "TerrainPaint"
	paint.tile_set = load("res://art/tilesets/stillbrook/stillbrook_terrain_paint.tres")
	var ground := GroundAutotiler.new()
	ground.name = "Ground"
	ground.tile_set = load("res://art/tilesets/stillbrook/stillbrook_ground.tres")
	root_node.add_child(ground)
	root_node.add_child(paint)
	ground.owner = root_node
	paint.owner = root_node
	ground.paint_layer = paint

	var w := 40
	var h := 24
	_paint(paint, Rect2i(0, 0, w, h), GRASS)
	# A river winding down the right side.
	for y in h:
		var x0 := 28 + int(round(sin(y * 0.35) * 2.0))
		_paint(paint, Rect2i(x0, y, 4, 1), WATER)
	# A dirt path from the left edge straight into a cobblestone square.
	_paint(paint, Rect2i(0, 11, 15, 2), DIRT)
	_paint(paint, Rect2i(14, 7, 9, 10), COBBLE)
	ground.rebuild()

	var props := Node2D.new()
	props.name = "Props"
	props.y_sort_enabled = true
	root_node.add_child(props)
	props.owner = root_node
	_prop(props, "well", Vector2(18.5, 12.5), root_node)
	for p: Vector2 in [Vector2(3, 4), Vector2(6, 3), Vector2(4, 20), Vector2(24, 21)]:
		_prop(props, "pine_tree", p, root_node)
	for p: Vector2 in [Vector2(10, 5), Vector2(11, 19)]:
		_prop(props, "leafy_tree", p, root_node)
	_prop(props, "boulders", Vector2(25, 4), root_node)
	_prop(props, "pebbles", Vector2(26, 15), root_node)

	var packed := PackedScene.new()
	packed.pack(root_node)
	DirAccess.make_dir_recursive_absolute("res://scenes/areas")
	print("saved scene: ", error_string(ResourceSaver.save(packed, "res://scenes/areas/tile_test.tscn")))

	root.add_child(root_node)
	paint.visible = false
	var cam := Camera2D.new()
	cam.position = Vector2(w * 32, h * 32) / 2.0
	cam.zoom = Vector2(0.9, 0.9)  # the whole 40x24-tile patch in a 1152x648 window
	root_node.add_child(cam)
	await process_frame
	cam.make_current()
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png(out_png)
	print("saved ", out_png)
	quit()


func _paint(layer: TileMapLayer, r: Rect2i, terrain: int) -> void:
	for x in range(r.position.x, r.end.x):
		for y in range(r.position.y, r.end.y):
			layer.set_cell(Vector2i(x, y), 0, Vector2i(terrain, 0))


func _prop(parent: Node, name: String, tile: Vector2, owner_node: Node) -> void:
	var n: Node2D = load("res://scenes/props/%s.tscn" % name).instantiate()
	n.position = tile * 32.0
	parent.add_child(n)
	n.owner = owner_node
