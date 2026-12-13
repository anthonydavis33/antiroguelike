extends SceneTree
## Every area scene is sound, however it was edited (in Godot or the Design Editor's
## Areas tab): it loads, its ground is painted and rebuilds into edge tiles, its props
## are real, and every doorway leads to a scene (and a doorway there) that exists.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path Game/anti-roguelike -s res://tests/test_area_scenes.gd

var _fails := 0


func _initialize() -> void:
	for path in _areas("res://scenes/areas"):
		var packed := load(path) as PackedScene
		if packed == null:
			_check(false, "%s loads" % path)
			continue
		var area := packed.instantiate()
		var short := path.trim_prefix("res://scenes/areas/")
		var paint := area.get_node_or_null("TerrainPaint") as TileMapLayer
		var ground := area.get_node_or_null("Ground") as GroundAutotiler
		if paint and ground:
			ground.paint_layer = paint
			ground.rebuild()
			_check(paint.get_used_cells().size() > 0 and ground.get_used_cells().size() >= paint.get_used_cells().size(),
					"%s: ground painted (%d) and rebuilt (%d)" % [short, paint.get_used_cells().size(), ground.get_used_cells().size()])
		var exits := 0
		for n in area.find_children("*", "", true, false):
			if n is AreaExit:
				exits += 1
				var e := n as AreaExit
				_check(e.cells.size.x > 0 and e.cells.size.y > 0, "%s: doorway %s has cells" % [short, e.id])
				_check(ResourceLoader.exists(e.target_scene), "%s: doorway %s leads to %s" % [short, e.id, e.target_scene])
				if not e.target_scene.ends_with("world_map.tscn") and e.target_arrival != &"" and ResourceLoader.exists(e.target_scene):
					var there := (load(e.target_scene) as PackedScene).instantiate()
					var ids: Array[StringName] = []
					for m in there.find_children("*", "", true, false):
						if m is AreaExit:
							ids.append((m as AreaExit).id)
					_check(ids.has(e.target_arrival), "%s: doorway %s arrives through '%s' there (%s)" % [short, e.id, e.target_arrival, ids])
					there.free()
		var actors := area.get_node_or_null("Actors")
		if actors:
			for c in actors.get_children():
				if c.scene_file_path.begins_with("res://scenes/props/"):
					_check(c is Sprite2D and (c as Sprite2D).texture != null, "%s: prop %s has its picture" % [short, c.name])
		print("     %s: %d doorway(s)" % [short, exits])
		area.free()
	print("%d failure(s)" % _fails)
	quit(1 if _fails > 0 else 0)


func _areas(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tscn") and f != "world_map.tscn":
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_areas(dir.path_join(d)))
	return out


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
	if not ok or not what.contains(": prop "):
		print(("ok   " if ok else "FAIL ") + what)
