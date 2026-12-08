extends SceneTree
## Headless checks of dialogue and the lost dog quest (data/dialogue/dialogue.json):
## talking to Veronica, steps for new lines only, locked and "?" choices, Trina's quest,
## the dog following Seth across areas, handing it over, and Veronica stopping Seth at
## the door on loop 2.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path Game/anti-roguelike -s res://tests/test_dialogue.gd

const TOWN := "res://scenes/areas/stillbrook.tscn"
const CAVE := "res://scenes/areas/first_cave.tscn"
const VERONICA := "Pitch-Veronica-Base-Dialogue"

var _fails := 0


func _initialize() -> void:
	OpeningScene.skip = true  # the loop-1 opening would move Seth by itself
	LoopState.reset()
	DayState.reset()
	DialogueDB.reload()
	_check(DialogueDB.for_npc(&"veronica").size() >= 2, "Veronica has her conversations")
	_check(DialogueDB.for_npc(&"trina").size() >= 1, "Trina has a conversation")
	await _veronica()
	_back()
	await _quest()
	await _no_kiss()
	print("FAILS: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _go(path: String) -> void:
	change_scene_to_file(path)
	for i in 4:
		await process_frame
	var tm := _tm()
	tm.auto_restart = false
	_seth().move_time = 0.0
	for n in tm.npcs():
		n.move_time = 0.0


func _tm() -> TurnManager:
	return current_scene.get_node("TurnManager")


func _seth() -> GridPlayer:
	return current_scene.get_node("Actors/Seth")


func _box() -> DialogueBox:
	return _tm().dialogue


func _npc(id: StringName) -> RouteNPC:
	for n in _tm().npcs():
		if n.npc_id == id:
			return n
	return null


## Stand next to [param npc] (on [param side] of it), facing it, and press E.
func _talk(npc: RouteNPC, side := Vector2i.UP) -> void:
	var seth := _seth()
	seth.cell = npc.cell + side
	seth.previous_cell = seth.cell
	seth.position = seth.cell_to_position(seth.cell)
	seth.face(-side)
	_tm()._on_interact(npc.cell)


func _buttons() -> Array:
	return _box()._choices.get_children().filter(func(b: Node) -> bool: return not b.is_queued_for_deletion())


func _labels() -> Array:
	return _buttons().map(func(b: Button) -> String: return b.text)


## Pick the choice whose text contains [param words].
func _choose(words: String) -> bool:
	for b: Button in _buttons():
		if b.text.contains(words) and not b.disabled:
			b.pressed.emit()
			return true
	print("  (no choice '%s' in %s)" % [words, _labels()])
	return false


func _veronica() -> void:
	await _go(TOWN)
	var tm := _tm()
	var v := _npc(&"veronica")
	_check(v != null and tm.dialogue != null, "Stillbrook has Veronica and a dialogue box")
	_talk(v)
	_check(_box().is_open() and _box().convo.id == VERONICA, "E next to Veronica opens her morning chat")
	_check(_box()._text.text.contains("Morning, love"), "her first line is shown")
	_check(not _seth().input_enabled, "Seth can't move while talking")
	await process_frame
	for key in [KEY_S, KEY_S, KEY_W]:
		var ev := InputEventKey.new()
		ev.keycode = key
		ev.pressed = true
		root.push_input(ev)
	var focused := root.gui_get_focus_owner()
	_check(focused is Button and (focused as Button).text.begins_with("2."), "S, S, W moves the selection to the second choice (%s)" % [(focused as Button).text if focused is Button else focused])
	_check(not _seth().cell != _seth().previous_cell, "and doesn't move Seth")
	# Owner's lines (raw/dialogue-pitches/Pitch-Veronica-Base-Dialogue.md): kissing her is a
	# choice on the first line that leads "back", so the conversation carries on.
	_check(_choose("Kiss Veronica"), "pick 'Kiss Veronica'")
	_check(_box().is_open() and _box()._line_id == "start" and DayState.flags.has("kissed-veronica"), "the kiss sets the flag and she keeps talking")
	_check(not _labels().any(func(t: String) -> bool: return t.contains("Kiss Veronica")), "the kiss isn't offered twice")
	_check(_choose("Just a bad dream"), "pick 'Just a bad dream'")
	var dream := _labels()
	_check(not dream.any(func(t: String) -> bool: return t.contains("Same with me")), "loop 1: the loop-2 choice is hidden (%s)" % [dream])
	_choose("keep an eye out")
	_check(_box().is_open() and _box()._line_id == "start", "'back' returns to her first line")
	_choose("I have to go")
	_check(not _box().is_open(), "the conversation ends")
	_check(tm.step == 2, "two new lines cost two steps (step %d)" % tm.step)
	_check(LoopState.heard.has(VERONICA + "#dream"), "heard lines are remembered")
	# Again: start is heard already (free), town-news is new.
	_talk(_npc(&"veronica"))
	_choose("Anything happening in town")
	_choose("have a chat with her")
	_check(tm.step == 3, "only the new line costs a step (step %d)" % tm.step)
	_check(LoopState.facts.has("dog-went-toward-the-mountains"), "she taught Seth a fact")
	# She can be talked to all day (no step window any more).
	tm.advance(20)
	_talk(_npc(&"veronica"))
	_check(_box().is_open(), "she still talks after step 15")
	_box().finish()


## "-> back" returns to the line before and its choices, still talking.
func _back() -> void:
	var say := func(t: String) -> Array: return [{"name": "Veronica", "npc": "veronica", "text": t}]
	var c := {"id": "test-back", "owner": "veronica", "starts": [], "requires": [], "order": ["start", "dream"], "lines": {
		"start": {"speakers": say.call("Morning."), "choices": [
			{"text": "About that dream...", "kind": "say", "target": "dream"},
			{"text": "Bye.", "kind": "say", "target": "end"}]},
		"dream": {"speakers": say.call("The fire again?"), "choices": [
			{"text": "Never mind.", "kind": "say", "target": "back"}]},
	}}
	var step := _tm().step
	_box().start(c, _npc(&"veronica"), false)
	_choose("About that dream")
	_choose("Never mind")
	_check(_box().is_open() and _box()._line_id == "start", "'back' returns to the first line, still talking")
	_check(_labels().any(func(t: String) -> bool: return t.contains("About that dream")), "with its choices shown again")
	_choose("Bye")
	_check(not _box().is_open() and _tm().step == step + 2, "going back costs no extra step (%d -> %d)" % [step, _tm().step])


func _quest() -> void:
	var tm := _tm()
	var trina := _npc(&"trina")
	_talk(trina)
	_check(_box().is_open() and _box().convo.owner == "trina", "Trina talks")
	_check(_choose("Veronica saw a black dog"), "the choice unlocked by Veronica's town news is there")
	_choose("go and get him")
	_choose("Back soon")
	_check(DialogueRules.quest_state("lost-dog-quest") == "started", "the quest is started")
	_check(tm.quest_hud._label.text.contains("Lost Dog"), "the quest shows on screen")
	_talk(_npc(&"trina"))
	_check(_box()._line_id == "waiting", "talking again: 'Did you find him yet?'")
	_box().finish()

	# To the cave: the dog follows Seth.
	DayState.arrival = &"world_map"
	tm.travel(CAVE, &"world_map")
	for i in 5:
		await process_frame
	await _go(CAVE)
	var dog := _npc(&"trinas_dog")
	_check(dog != null, "the dog is in the cave")
	_talk(dog, Vector2i.LEFT if _seth().can_enter(dog.cell + Vector2i.LEFT) else Vector2i.UP)
	_check(_box().is_open() and _box().convo.owner == "trinas_dog", "E on the dog")
	_choose("get you home")
	_check(dog.following and DayState.items.has("trinas-dog"), "the dog follows Seth")
	var before := dog.cell
	var seth := _seth()
	for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if seth.try_move(d):
			break
	_check(dog.cell == seth.previous_cell or dog.cell == before, "it steps where Seth was (dog %s, Seth was %s)" % [dog.cell, seth.previous_cell])

	# Back to town (through the world map), the dog comes along.
	_tm().travel(TOWN, &"world_map")
	for i in 5:
		await process_frame
	await _go(TOWN)
	await process_frame
	var town_dog := _npc(&"trinas_dog")
	_check(town_dog != null and town_dog.following, "the dog arrives in Stillbrook with Seth")
	if town_dog:
		_check((town_dog.cell - _seth().cell).abs().x + (town_dog.cell - _seth().cell).abs().y <= 2, "next to Seth")
	_talk(_npc(&"trina"))
	_check(_box()._line_id == "returned", "Trina sees her dog")
	_choose("Keep him close")
	_check(DialogueRules.quest_state("lost-dog-quest") == "done", "quest done")
	_check(LoopState.quests_done.has("lost-dog-quest"), "remembered as done in any loop")
	_check(town_dog and not town_dog.following and not DayState.items.has("trinas-dog"), "the dog stays with Trina")
	_check(_tm().quest_hud._label.text.contains("✓"), "the quest shows as done")


func _no_kiss() -> void:
	# Loop 2, waking up: Veronica stops Seth at the front door.
	LoopState.end_loop()
	DayState.reset()
	await _go(TOWN)
	var tm := _tm()
	var v := _npc(&"veronica")
	var seth := _seth()
	# Put Veronica next to the door and Seth just inside it.
	v.cell = Vector2i(29, 9)
	seth.cell = Vector2i(31, 9)
	seth.position = seth.cell_to_position(seth.cell)
	seth.try_move(Vector2i.LEFT)
	_check(seth.cell == Vector2i(30, 9), "Seth steps onto the door")
	_check(_box().is_open() and _box().convo.id == "Pitch-Veronica-NoKiss-Dialogue", "Veronica stops him at the door")
	_check(_box().forced, "he can't walk away from it")
	_check(_box()._text.text.contains("morning kiss"), "'Where's my morning kiss?'")
	var labels := _labels()
	_check(labels.any(func(t: String) -> bool: return t.contains("? ")), "loop 2: choices never picked show '?' (%s)" % [labels])
	_check(labels.any(func(t: String) -> bool: return t.contains("*Say Nothing*") and not t.contains("**")), "a choice written in bold shows as an action, without the asterisks (%s)" % [labels])
	# Owner's flow: Seth goes back in and kisses her (her morning chat offers the kiss).
	_choose("Be right there")
	_check(not _box().is_open() and not DayState.flags.has("kissed-veronica"), "no kiss yet")
	_talk(v, Vector2i.RIGHT)
	_check(_box()._hint.text.contains("Heard before: free") and _box()._hint.text.contains("This talk: free"), "a line heard last loop says it's free (%s)" % _box()._hint.text)
	_check(_labels().any(func(t: String) -> bool: return t.ends_with("(free)")), "choices picked before say they're free (%s)" % [_labels()])
	_check(_choose("Kiss Veronica"), "back inside, her chat offers the kiss")
	_check(DayState.flags.has("kissed-veronica"), "kissing her sets the flag")
	_box().finish()
	seth.cell = Vector2i(30, 9)
	seth.previous_cell = seth.cell
	seth.position = seth.cell_to_position(seth.cell)
	seth.try_move(Vector2i.DOWN)
	_check(seth.cell == Vector2i(30, 10) and not _box().is_open(), "kissed, he leaves the house and she lets him go")

	# Another morning: he walks out without the kiss, and she's upset.
	LoopState.end_loop()
	DayState.reset()
	await _go(TOWN)
	seth = _seth()
	seth.cell = Vector2i(30, 9)
	seth.previous_cell = seth.cell
	seth.position = seth.cell_to_position(seth.cell)
	seth.try_move(Vector2i.DOWN)
	_check(_box().is_open() and _box().convo.id == "veronica-upset-dialogue", "leaving without the kiss: 'Fine. Go.'")
	_choose("Leave")
	_check(DayState.moods.get("veronica", "") == "upset", "she's upset for the rest of the day")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
		print("FAIL: ", what)
	else:
		print("ok: ", what)
