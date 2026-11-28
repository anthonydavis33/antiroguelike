extends SceneTree
## Builds the Stillbrook ground tile sets from the Pixellab Wang sheets in
## art/tilesets/stillbrook/ground/ (each sheet + its metadata .json):
## - stillbrook_ground.tres: the drawn tiles. One terrain set (Match Corners) with
##   four terrains: grass, dirt, cobblestone, water. GroundAutotiler reads each
##   tile's corner terrains to pick tiles; don't paint this one by hand.
## - stillbrook_terrain_paint.tres: four plain squares, one per terrain (atlas x =
##   terrain id). This is the one you paint maps with.
## - stillbrook_building_paint.tres: 64px squares (one movement cell each) for
##   painting buildings: atlas x 0 = floor, 1 = floor with a door. BuildingBuilder
##   turns them into walls, doors and roofs.
##
## Run again after re-generating a sheet:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path Game/anti-roguelike -s res://tools/build_town_tileset.gd

const DIR := "res://art/tilesets/stillbrook/ground/"
const OUT := "res://art/tilesets/stillbrook/stillbrook_ground.tres"
const PAINT_OUT := "res://art/tilesets/stillbrook/stillbrook_terrain_paint.tres"
const BUILDING_PAINT_OUT := "res://art/tilesets/stillbrook/stillbrook_building_paint.tres"
## Building paint squares: [name, colour]
const BUILDING_PAINT := [
	["floor", Color(0.85, 0.65, 0.35)],
	["door", Color(0.8, 0.25, 0.2)],
]
const TILE := 32

## Terrain index -> [name, editor colour]
const TERRAINS := [
	["grass", Color(0.35, 0.7, 0.3)],
	["dirt", Color(0.6, 0.4, 0.2)],
	["cobblestone", Color(0.55, 0.55, 0.6)],
	["water", Color(0.2, 0.5, 0.8)],
]
## Sheet file -> [terrain of "lower", terrain of "upper"]
const SHEETS := {
	"grass_dirt": [1, 0],
	"grass_cobblestone": [2, 0],
	"grass_water": [3, 0],
	"dirt_cobblestone": [1, 2],
}
const CORNERS := {
	"NW": TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER,
	"NE": TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER,
	"SW": TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER,
	"SE": TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER,
}


func _initialize() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	ts.add_terrain_set()
	ts.set_terrain_set_mode(0, TileSet.TERRAIN_MODE_MATCH_CORNERS)
	for i in TERRAINS.size():
		ts.add_terrain(0)
		ts.set_terrain_name(0, i, TERRAINS[i][0])
		ts.set_terrain_color(0, i, TERRAINS[i][1])

	for sheet: String in SHEETS:
		var tex: Texture2D = load(DIR + sheet + ".png")
		var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + sheet + ".json"))
		var src := TileSetAtlasSource.new()
		src.texture = tex
		src.texture_region_size = Vector2i(TILE, TILE)
		var source_id := ts.add_source(src)
		var lower: int = SHEETS[sheet][0]
		var upper: int = SHEETS[sheet][1]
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
		print("%s: %d tiles" % [sheet, meta.tileset_data.tiles.size()])

	var err := ResourceSaver.save(ts, OUT)
	print("saved ", OUT, " (", error_string(err), ")")
	var err2 := ResourceSaver.save(_paint_tileset(), PAINT_OUT)
	print("saved ", PAINT_OUT, " (", error_string(err2), ")")
	var err3 := ResourceSaver.save(_squares_tileset(BUILDING_PAINT, TILE * 2), BUILDING_PAINT_OUT)
	print("saved ", BUILDING_PAINT_OUT, " (", error_string(err3), ")")
	quit(0 if err == OK and err2 == OK and err3 == OK else 1)


## Four flat squares in each terrain's editor colour, with a darker rim so painted
## cells are easy to count.
func _paint_tileset() -> TileSet:
	return _squares_tileset(TERRAINS, TILE)


## One flat square per entry ([name, colour]) of [param size] px, atlas x = index.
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
