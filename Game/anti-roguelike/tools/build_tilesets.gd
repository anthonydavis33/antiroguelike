extends SceneTree
## Builds the game's tile sets from the Pixellab art in art/tilesets/:
##
## Stillbrook (art/tilesets/stillbrook/):
## - stillbrook_ground.tres: the drawn ground tiles. One terrain set (Match Corners)
##   with grass, dirt, cobblestone and water. GroundAutotiler reads each tile's
##   corner terrains to pick tiles; don't paint this one by hand.
## - stillbrook_terrain_paint.tres: four plain squares, one per terrain (atlas x =
##   terrain id). This is the one you paint maps with.
## - stillbrook_building_paint.tres: 64px squares (one movement cell each) for
##   painting buildings: atlas x 0 = floor, 1 = floor with a door. BuildingBuilder
##   turns them into walls, doors and roofs.
## Cave (art/tilesets/cave/):
## - cave_ground.tres / cave_terrain_paint.tres: the same pair for the cave, with
##   terrains floor (0) and rock (1).
## World map (art/tilesets/world/):
## - world_tiles.tres: 64px world-map tiles. Atlas row = kind (0 Stillbrook,
##   1 mountains, 2 forest, 3 cave), column = one of 4 variants.
##
## Run again after re-generating a sheet:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path Game/anti-roguelike -s res://tools/build_tilesets.gd

const TILE := 32
const CORNERS := {
	"NW": TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER,
	"NE": TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER,
	"SW": TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER,
	"SE": TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER,
}

## Each ground set: its folder, terrains ([name, editor colour]; index = terrain id)
## and Wang sheets (file -> [terrain of "lower", terrain of "upper"]).
const GROUND_SETS := [
	{
		"dir": "res://art/tilesets/stillbrook/",
		"name": "stillbrook",
		"terrains": [
			["grass", Color(0.35, 0.7, 0.3)],
			["dirt", Color(0.6, 0.4, 0.2)],
			["cobblestone", Color(0.55, 0.55, 0.6)],
			["water", Color(0.2, 0.5, 0.8)],
		],
		"sheets": {
			"grass_dirt": [1, 0],
			"grass_cobblestone": [2, 0],
			"grass_water": [3, 0],
			"dirt_cobblestone": [1, 2],
		},
	},
	{
		"dir": "res://art/tilesets/cave/",
		"name": "cave",
		"terrains": [
			["floor", Color(0.55, 0.4, 0.28)],
			["rock", Color(0.3, 0.28, 0.3)],
		],
		"sheets": {
			"floor_rock": [0, 1],
		},
	},
]
const BUILDING_PAINT_OUT := "res://art/tilesets/stillbrook/stillbrook_building_paint.tres"
## Building paint squares: [name, colour]
const BUILDING_PAINT := [
	["floor", Color(0.85, 0.65, 0.35)],
	["door", Color(0.8, 0.25, 0.2)],
]
const WORLD_PNG := "res://art/tilesets/world/world_tiles.png"
const WORLD_OUT := "res://art/tilesets/world/world_tiles.tres"
const WORLD_TILE := 64


func _initialize() -> void:
	var ok := true
	for set_info: Dictionary in GROUND_SETS:
		var dir: String = set_info.dir
		ok = _save(_ground_tileset(set_info), dir + set_info.name + "_ground.tres") and ok
		ok = _save(_squares_tileset(set_info.terrains, TILE), dir + set_info.name + "_terrain_paint.tres") and ok
	ok = _save(_squares_tileset(BUILDING_PAINT, TILE * 2), BUILDING_PAINT_OUT) and ok
	ok = _save(_world_tileset(), WORLD_OUT) and ok
	quit(0 if ok else 1)


func _save(res: Resource, path: String) -> bool:
	var err := ResourceSaver.save(res, path)
	print("saved ", path, " (", error_string(err), ")")
	return err == OK


func _ground_tileset(set_info: Dictionary) -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	ts.add_terrain_set()
	ts.set_terrain_set_mode(0, TileSet.TERRAIN_MODE_MATCH_CORNERS)
	var terrains: Array = set_info.terrains
	for i in terrains.size():
		ts.add_terrain(0)
		ts.set_terrain_name(0, i, terrains[i][0])
		ts.set_terrain_color(0, i, terrains[i][1])
	var ground_dir: String = set_info.dir + "ground/"
	for sheet: String in set_info.sheets:
		var tex: Texture2D = load(ground_dir + sheet + ".png")
		var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ground_dir + sheet + ".json"))
		var src := TileSetAtlasSource.new()
		src.texture = tex
		src.texture_region_size = Vector2i(TILE, TILE)
		ts.add_source(src)
		var lower: int = set_info.sheets[sheet][0]
		var upper: int = set_info.sheets[sheet][1]
		for t: Dictionary in meta.tileset_data.tiles:
			var bb: Dictionary = t.bounding_box
			var coords := Vector2i(int(bb.x) / TILE, int(bb.y) / TILE)
			src.create_tile(coords)
			var data := src.get_tile_data(coords, 0)
			data.terrain_set = 0
			var n_upper := 0
			for c: String in CORNERS:
				var terrain := upper if t.corners[c] == "upper" else lower
				if terrain == upper:
					n_upper += 1
				data.set_terrain_peering_bit(CORNERS[c], terrain)
			data.terrain = upper if n_upper >= 2 else lower
		print("%s/%s: %d tiles" % [set_info.name, sheet, meta.tileset_data.tiles.size()])
	return ts


## One flat square per entry ([name, colour]) of [param size] px, atlas x = index,
## with a darker rim so painted cells are easy to count.
func _squares_tileset(entries: Array, size: int) -> TileSet:
	var img := Image.create(size * entries.size(), size, false, Image.FORMAT_RGBA8)
	for i in entries.size():
		var c: Color = entries[i][1]
		img.fill_rect(Rect2i(i * size, 0, size, size), c.darkened(0.35))
		img.fill_rect(Rect2i(i * size + 1, 1, size - 2, size - 2), c)
	var src := TileSetAtlasSource.new()
	src.texture = ImageTexture.create_from_image(img)
	src.texture_region_size = Vector2i(size, size)
	for i in entries.size():
		src.create_tile(Vector2i(i, 0))
	var ts := TileSet.new()
	ts.tile_size = Vector2i(size, size)
	ts.add_source(src)
	return ts


func _world_tileset() -> TileSet:
	var tex: Texture2D = load(WORLD_PNG)
	var src := TileSetAtlasSource.new()
	src.texture = tex
	src.texture_region_size = Vector2i(WORLD_TILE, WORLD_TILE)
	for y in tex.get_height() / WORLD_TILE:
		for x in tex.get_width() / WORLD_TILE:
			src.create_tile(Vector2i(x, y))
	var ts := TileSet.new()
	ts.tile_size = Vector2i(WORLD_TILE, WORLD_TILE)
	ts.add_source(src)
	return ts
