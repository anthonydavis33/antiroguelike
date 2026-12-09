class_name WorldMap
extends Node
## The overworld (wiki: world-map, world-map-travel). The player walks tile to tile
## (the TurnManager here charges 10 steps a move) and presses E / Enter to step
## into the tile they stand on at player level.
##
## Every tile can be entered. A tile listed in [member places] has its own area;
## any other uses the shared base area of its terrain ([member wild_areas]), which
## the TurnManager there treats as that tile (DayState.wild_tile).
## Also the doorway list for arrivals: coming out of an area puts the player back on
## that area's tile.

const GROUP := &"area_entries"

@export var player: GridPlayer
@export var turn_manager: TurnManager
## Shows the "press E" hints.
@export var hud: LoopHud
## Place id -> {"name": String, "cell": Vector2i, "scene": String, "arrival": StringName}.
## "arrival" is the doorway id in that scene (an AreaExit.id).
@export var places: Dictionary = {}
## Terrain (row in the world tileset: 0 village, 1 mountains, 2 forest, 3 cave
## entrance) -> {"name": shown on the tile, "scene": its base area}.
@export var wild_areas: Dictionary = {
	0: {"name": "Farmland", "scene": "res://scenes/areas/wild/forest.tscn"},
	1: {"name": "Mountains", "scene": "res://scenes/areas/wild/mountains.tscn"},
	2: {"name": "Forest", "scene": "res://scenes/areas/wild/forest.tscn"},
	3: {"name": "Rocky slopes", "scene": "res://scenes/areas/wild/mountains.tscn"},
}
## Doorway id the base areas send the player back through: the tile they went into.
const WILD_ARRIVAL := &"wild"

var _showing_hint := false


## Joined on entering the tree, before any _ready, so the TurnManager finds it.
func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	if player:
		player.stepped.connect(_on_stepped)
	_hint.call_deferred()
	_add_demon_lands.call_deferred()


## The red over the tiles the demons have covered, just above the tiles (under Seth).
func _add_demon_lands() -> void:
	var tiles := get_parent().get_node_or_null("Tiles") as TileMapLayer
	if tiles == null or turn_manager == null:
		return
	var lands := DemonLands.new()
	lands.name = "DemonLands"
	lands.turn_manager = turn_manager
	lands.tiles = tiles
	tiles.add_sibling(lands)


## Arriving from an area: stand on its tile.
func arrival_for(arrival_id: StringName) -> Dictionary:
	if places.has(arrival_id):
		return {"cell": places[arrival_id].cell, "facing": Vector2i.DOWN}
	if arrival_id == WILD_ARRIVAL and DayState.wild_tile.x >= 0:
		return {"cell": DayState.wild_tile, "facing": Vector2i.DOWN}
	return {}


## The place id on [param cell], or &"".
func place_at(cell: Vector2i) -> StringName:
	for id: StringName in places:
		if places[id].cell == cell:
			return id
	return &""


## The base area for [param cell]'s terrain: {"name", "scene"}, or {}.
func wild_area_at(cell: Vector2i) -> Dictionary:
	var tiles := get_parent().get_node_or_null("Tiles") as TileMapLayer
	if tiles == null or tiles.get_cell_source_id(cell) < 0:
		return {}
	return wild_areas.get(tiles.get_cell_atlas_coords(cell).y, {})


## Step into the tile the player stands on. Returns false if there's nowhere to go.
func enter_here() -> bool:
	var id := place_at(player.cell)
	if id != &"":
		# A tile's own area made from a base area also comes back here as "wild".
		DayState.wild_tile = player.cell
		turn_manager.travel(places[id].scene, places[id].arrival)
		return true
	var wild := wild_area_at(player.cell)
	if wild.is_empty() or not ResourceLoader.exists(str(wild.scene)):
		if hud:
			hud.show_message("Nothing to explore on this tile yet.", 2.0)
		return false
	DayState.wild_tile = player.cell
	turn_manager.travel(str(wild.scene), &"world_map")
	return true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") and player and player.input_enabled and not player.moving:
		enter_here()
		get_viewport().set_input_as_handled()


func _on_stepped(_steps: int, _cell: Vector2i) -> void:
	_hint()


func _hint() -> void:
	if hud == null or player == null:
		return
	var id := place_at(player.cell)
	var wild := wild_area_at(player.cell) if id == &"" else {}
	if id != &"":
		hud.show_message("%s  (E: enter)" % places[id].name, 0.0)
		_showing_hint = true
	elif not wild.is_empty():
		hud.show_message("%s  (E: explore)" % wild.name, 0.0)
		_showing_hint = true
	elif _showing_hint:
		# Clear only our own hint, not e.g. the catastrophe message.
		hud.show_message("", 0.0)
		_showing_hint = false
