extends SceneTree
## Renders Seth in every facing with each glove option and the torch, and saves one PNG.
## Needs a real renderer (not --headless):
##   Godot_v4.7.2-stable_win64_console.exe --path Game/anti-roguelike -s res://tests/capture_gear_preview.gd -- <output.png>

const SCALE := 4
const DIRS := [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT]


func _initialize() -> void:
	var out_path: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://gear_preview.png"
	var vp := SubViewport.new()
	vp.size = Vector2i(96, 96)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var seth: GridPlayer = load("res://scenes/characters/seth.tscn").instantiate()
	seth.get_node("Camera2D").queue_free()
	vp.add_child(seth)
	await process_frame
	seth.position = Vector2(48, 56)
	var gear: CharacterGear = seth.get_node("Gear")

	var sheet := Image.create(96 * 4, 96 * 3, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("7a8792"))
	for row in 3:
		for col in DIRS.size():
			seth.face(DIRS[col])
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			sheet.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(col * 96, row * 96))
		gear.cycle_gloves()
	sheet.resize(sheet.get_width() * SCALE, sheet.get_height() * SCALE, Image.INTERPOLATE_NEAREST)
	sheet.save_png(out_path)
	print("saved ", out_path)
	quit()
