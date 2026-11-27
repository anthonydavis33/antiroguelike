extends SceneTree
## Renders Seth's walk cycle in every facing with gear on, and saves the frames as PNGs.
## Needs a real renderer (not --headless):
##   Godot_v4.7.2-stable_win64_console.exe --path Game/anti-roguelike -s res://tests/capture_gear_preview.gd -- <output folder> [glove index 0-2]
## Writes <folder>/<dir>_<frame>.png (96x96, unscaled).

const DIRS := {"south": Vector2i.DOWN, "east": Vector2i.RIGHT, "north": Vector2i.UP, "west": Vector2i.LEFT}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "user://gear_preview"
	var glove: int = int(args[1]) if args.size() > 1 else 1
	DirAccess.make_dir_recursive_absolute(out_dir)
	var vp := SubViewport.new()
	vp.size = Vector2i(96, 96)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var seth: GridPlayer = load("res://scenes/characters/seth.tscn").instantiate()
	seth.get_node("Camera2D").queue_free()
	vp.add_child(seth)
	await process_frame
	seth.set_process(false)
	seth.position = Vector2(48, 56)
	var gear: CharacterGear = seth.get_node("Gear")
	for i in glove:
		gear.cycle_gloves()

	for dir_name: String in DIRS:
		seth.face(DIRS[dir_name])
		for i in seth.sprites.frame_count("walk", DIRS[dir_name]):
			seth.show_frame("walk", i)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			img.save_png(out_dir.path_join("%s_%d.png" % [dir_name, i]))
	print("saved frames to ", out_dir)
	quit()
