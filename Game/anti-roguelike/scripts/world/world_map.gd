class_name WorldMap
extends Node
## The overworld (wiki: world-map, world-map-travel). The player walks tile to tile
## (the TurnManager here charges 10 steps a move) and presses E / Enter to step
## into the tile they stand on at player level.
##
## Only tiles listed in [member places] have an area yet; the rest say so.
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
	return {}


## The place id on [param cell], or &"".
func place_at(cell: Vector2i) -> StringName:
	for id: StringName in places:
		if places[id].cell == cell:
			return id
	return &""


## Step into the tile the player stands on. Returns false if there's nothing there yet.
func enter_here() -> bool:
	var id := place_at(player.cell)
	if id == &"":
		if hud:
			hud.show_message("Nothing to explore on this tile yet.", 2.0)
		return false
	turn_manager.travel(places[id].scene, places[id].arrival)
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
	if id != &"":
		hud.show_message("%s  (E: enter)" % places[id].name, 0.0)
		_showing_hint = true
	elif _showing_hint:
		# Clear only our own hint, not e.g. the catastrophe message.
		hud.show_message("", 0.0)
		_showing_hint = false
