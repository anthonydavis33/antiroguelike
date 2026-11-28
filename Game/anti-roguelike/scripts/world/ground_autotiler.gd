@tool
class_name GroundAutotiler
extends TileMapLayer
## Draws Wang (corner) ground tiles from a simple terrain paint layer ("dual grid").
##
## You paint plain terrain squares (grass, dirt, cobblestone, water) on
## [member paint_layer]; this layer, shifted half a tile up and left, shows the
## matching transition tiles. Each tile here takes its 4 corners from the 4 paint
## cells around it, so painted shapes get clean edges. Works live in the editor.
##
## Every Pixellab sheet joins two terrains. Where a corner set has no sheet
## (e.g. water touching dirt), the rarer terrain is drawn as grass instead, so keep
## a strip of grass between terrains that have no sheet together.
## Terrain ids come from the paint tile's atlas x (Stillbrook: 0 grass, 1 dirt,
## 2 cobblestone, 3 water; cave: 0 floor, 1 rock).
##
## Terrains listed in [member blocked_terrains] block movement: a 64px movement cell
## is blocked if any of its four 32px paint cells is one of them.

const N_NW := TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER
const N_NE := TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER
const N_SW := TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER
const N_SE := TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER

## The layer you paint terrain on (tile set: stillbrook_terrain_paint.tres).
@export var paint_layer: TileMapLayer:
	set(v):
		if paint_layer and paint_layer.changed.is_connected(_queue_rebuild):
			paint_layer.changed.disconnect(_queue_rebuild)
		paint_layer = v
		if paint_layer:
			paint_layer.changed.connect(_queue_rebuild)
		_queue_rebuild()

## Terrain drawn instead where no sheet joins a mix of terrains (grass in Stillbrook).
@export var fallback_terrain := 0
## Terrain ids that can't be walked on (Stillbrook: water 3; cave: rock 1).
@export var blocked_terrains: Array[int] = []
## Terrain ids that block sight (cave rock). Enemies can't see through them.
@export var sight_blocking_terrains: Array[int] = []
## Movement cells that can be walked on even over blocked terrain: docks, bridges.
@export var walkable_cells: Array[Vector2i] = []
## The player. Its moves are checked against [member blocked_terrains].
@export var watch: GridPlayer
## Movement cell size in pixels (2x2 paint cells).
@export var move_cell_size := 64

## "nw,ne,sw,se" -> Array of [source_id, atlas_coords]
var _lookup := {}
var _pending := false


func _ready() -> void:
	if not Engine.is_editor_hint():
		if paint_layer:
			paint_layer.visible = false
		if watch and not blocked_terrains.is_empty():
			watch.move_rules.append(is_move_blocked)
		if not sight_blocking_terrains.is_empty():
			add_to_group(&"sight_rules")
	rebuild()


## True if movement cell [param cell] has blocked terrain in it.
func is_cell_blocked(cell: Vector2i) -> bool:
	if paint_layer == null or cell in walkable_cells:
		return false
	var per := maxi(1, move_cell_size / paint_layer.tile_set.tile_size.x)
	for x in per:
		for y in per:
			if terrain_at(cell * per + Vector2i(x, y)) in blocked_terrains:
				return true
	return false


## True if movement cell [param cell] has sight-blocking terrain in it (TurnManager sight).
func blocks_sight(cell: Vector2i) -> bool:
	if paint_layer == null or sight_blocking_terrains.is_empty():
		return false
	var per := maxi(1, move_cell_size / paint_layer.tile_set.tile_size.x)
	for x in per:
		for y in per:
			if terrain_at(cell * per + Vector2i(x, y)) in sight_blocking_terrains:
				return true
	return false


## Move rule for GridPlayer.move_rules: blocked if [param to] has blocked terrain.
func is_move_blocked(_from: Vector2i, to: Vector2i) -> bool:
	return is_cell_blocked(to)


## Terrain id painted at paint cell [param cell], or -1 if nothing is painted there.
func terrain_at(cell: Vector2i) -> int:
	if paint_layer == null or paint_layer.get_cell_source_id(cell) == -1:
		return -1
	return paint_layer.get_cell_atlas_coords(cell).x


func _queue_rebuild() -> void:
	if _pending or not is_inside_tree():
		return
	_pending = true
	rebuild.call_deferred()


func rebuild() -> void:
	_pending = false
	if paint_layer == null or tile_set == null:
		return
	if _lookup.is_empty():
		_build_lookup()
	clear()
	position = paint_layer.position - Vector2(tile_set.tile_size) / 2.0
	var todo := {}
	for p in paint_layer.get_used_cells():
		for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			todo[p + d] = true
	for v: Vector2i in todo:
		var corners := [terrain_at(v + Vector2i(-1, -1)), terrain_at(v + Vector2i(0, -1)),
				terrain_at(v + Vector2i(-1, 0)), terrain_at(v)]
		var tile: Array = _pick(corners, v)
		if not tile.is_empty():
			set_cell(v, tile[0], tile[1])


func _pick(corners: Array, v: Vector2i) -> Array:
	# Unpainted corners (map edges) copy the most common painted terrain.
	var painted := corners.filter(func(t: int) -> bool: return t >= 0)
	if painted.is_empty():
		return []
	var fill: int = _most_common(painted)
	corners = corners.map(func(t: int) -> int: return t if t >= 0 else fill)
	for _attempt in 4:
		var key := "%d,%d,%d,%d" % corners
		if _lookup.has(key):
			var options: Array = _lookup[key]
			return options[absi(hash(v)) % options.size()]
		# No sheet for this mix: draw the rarest other terrain as the fallback.
		var rare := _least_common_other(corners, fallback_terrain)
		corners = corners.map(func(t: int) -> int: return fallback_terrain if t == rare else t)
	return []


func _build_lookup() -> void:
	for i in tile_set.get_source_count():
		var id := tile_set.get_source_id(i)
		var src := tile_set.get_source(id) as TileSetAtlasSource
		if src == null:
			continue
		for t in src.get_tiles_count():
			var coords := src.get_tile_id(t)
			var data := src.get_tile_data(coords, 0)
			if data.terrain_set != 0:
				continue
			var key := "%d,%d,%d,%d" % [data.get_terrain_peering_bit(N_NW), data.get_terrain_peering_bit(N_NE),
					data.get_terrain_peering_bit(N_SW), data.get_terrain_peering_bit(N_SE)]
			if not _lookup.has(key):
				_lookup[key] = []
			_lookup[key].append([id, coords])


static func _most_common(values: Array) -> int:
	var best := -1
	var best_n := 0
	for v: int in values:
		var n := values.count(v)
		if n > best_n:
			best = v
			best_n = n
	return best


static func _least_common_other(values: Array, fallback: int) -> int:
	var best := fallback
	var best_n := 99
	for v: int in values:
		if v == fallback:
			continue
		var n := values.count(v)
		if n < best_n:
			best = v
			best_n = n
	return best
