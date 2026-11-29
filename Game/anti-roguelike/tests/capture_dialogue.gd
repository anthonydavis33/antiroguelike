extends SceneTree
## Screenshots of dialogue in Stillbrook: Veronica's morning chat, and Trina's quest
## with the quest list showing.
## Needs a real renderer (not --headless):
##   Godot_v4.7.2-stable_win64_console.exe --path Game/anti-roguelike -s res://tests/capture_dialogue.gd -- <output folder>

var _out := ""


func _initialize() -> void:
	OpeningScene.skip = true  # the loop-1 opening would move Seth by itself
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://"
	LoopState.reset()
	DayState.reset()
	DayState.arrival = &"world_map"  # skip the wake-up message
	var town: Node2D = load("res://scenes/areas/stillbrook.tscn").instantiate()
	root.add_child(town)
	await create_timer(1.2).timeout
	var tm: TurnManager = town.get_node("TurnManager")
	tm.auto_restart = false
	var seth: GridPlayer = town.get_node("Actors/Seth")
	var v: RouteNPC = town.get_node("Actors/Veronica")
	_stand(seth, v.cell + Vector2i.RIGHT, Vector2i.LEFT)
	tm._on_interact(v.cell)
	await _shot("dialogue_veronica.png")
	tm.dialogue._choose_by_text("Anything happening")
	await _shot("dialogue_town_news.png")
	tm.dialogue.finish()

	LoopState.heard["Pitch-Veronica-Base-Dialogue#town-news"] = true
	var trina: RouteNPC = town.get_node("Actors/Trina")
	_stand(seth, trina.cell + Vector2i.UP, Vector2i.DOWN)
	await create_timer(0.3).timeout
	tm._on_interact(trina.cell)
	await _shot("dialogue_trina.png")
	tm.dialogue._choose_by_text("I'll find him")
	tm.dialogue._choose_by_text("Back soon")
	await create_timer(0.3).timeout
	await _shot("dialogue_quest_started.png")
	quit(0)


func _stand(seth: GridPlayer, c: Vector2i, facing: Vector2i) -> void:
	seth.cell = c
	seth.previous_cell = c
	seth.position = seth.cell_to_position(c)
	seth.face(facing)


func _shot(file: String) -> void:
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(file))
