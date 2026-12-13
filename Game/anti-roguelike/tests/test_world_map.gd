extends SceneTree
## The world map is sound, however it was edited (in Godot or the Design Editor's
## World tab): every place is on a tile, its area loads, and the doorway it arrives
## through is in that area. Wiki: world-map-travel.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path Game/anti-roguelike -s res://tests/test_world_map.gd

var _fails := 0


func _initialize() -> void:
	var packed: PackedScene = load("res://scenes/areas/world_map.tscn")
	_check(packed != null, "the world map loads")
	var map := packed.instantiate()
	var world: WorldMap = map.get_node("WorldMapRules")
	var tiles: TileMapLayer = map.get_node("Tiles")
	var used := tiles.get_used_cells()
	_check(used.size() > 0, "it has tiles (%d)" % used.size())
	var on: Dictionary = {}
	for id: StringName in world.places:
		var p: Dictionary = world.places[id]
		var cell: Vector2i = p.get("cell", Vector2i(-999, -999))
		_check(used.has(cell), "%s is on a tile (%s)" % [id, cell])
		_check(not on.has(cell), "%s has its tile to itself" % id)
		on[cell] = id
		var path := str(p.get("scene", ""))
		if not ResourceLoader.exists(path):
			_check(false, "%s's area exists (%s)" % [id, path])
			continue
		var area := (load(path) as PackedScene).instantiate()
		var doors: Array[StringName] = []
		for n in area.find_children("*", "", true, false):
			if n is AreaExit:
				doors.append((n as AreaExit).id)
		var arrival := StringName(p.get("arrival", &"world_map"))
		_check(doors.has(arrival), "%s: arrive through '%s' (doors: %s)" % [id, arrival, doors])
		area.free()
	map.free()
	print("%d failure(s)" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
	print(("ok   " if ok else "FAIL ") + what)
