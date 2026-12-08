extends SceneTree
## Headless checks of knowledge without fighting (wiki: knowledge-progression):
## conversation effects ("player learns [[skeleton]] is weak to bludgeoning", "player
## learns the stats of ...", "... the path of ...", "... about [[the-maw]]",
## "codex note ...") and books of knowledge (the torn journal in the cave). All kept
## forever, told in the log and put in the codex.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path Game/anti-roguelike -s res://tests/test_teaching.gd

const CAVE := "res://scenes/areas/first_cave.tscn"

var _fails := 0


func _initialize() -> void:
	OpeningScene.skip = true
	LoopState.reset()
	DayState.reset()
	var scene: Node2D = load(CAVE).instantiate()
	var tm: TurnManager = scene.get_node("TurnManager")
	tm.auto_restart = false
	root.add_child(scene)
	for i in 3:
		await process_frame
	var seth: GridPlayer = scene.get_node("Actors/Seth")
	seth.input_enabled = true
	seth.move_time = 0.0
	var log := []
	tm.combat_message.connect(func(t: String) -> void: log.append(t))
	var ctx := {"tm": tm}

	# Conversation effects, as the exporter writes them (npc ids, page ids).
	DialogueRules.apply({"tag": "teaches_immunity", "values": {"npc": "cinder_demon", "type": "fire"}}, ctx)
	_check(LoopState.known_stats.get(&"cinder_demon", {}).get("immune", {}).has(&"fire"), "told: cinder demons are immune to fire")
	_check(log.any(func(t: String) -> bool: return t.contains("Cinder demon: immune to fire")), "the log says so (%s)" % str(log))
	DialogueRules.apply({"tag": "teaches_weakness", "values": {"npc": "magma_brute", "type": "ice"}}, ctx)
	_check(LoopState.known_stats.get(&"magma_brute", {}).get("weak", {}).has(&"ice"), "told a weakness")
	DialogueRules.apply({"tag": "teaches_stats", "values": {"npc": "hollow_stalker"}}, ctx)
	_check(LoopState.knows_stat(&"hollow_stalker", "studied") and LoopState.knows_stat(&"hollow_stalker", "hp"), "told a creature's numbers")
	_check(not LoopState.known_stats[&"hollow_stalker"].has("weak"), "but not its weaknesses")
	DialogueRules.apply({"tag": "teaches_path", "values": {"npc": "veronica"}}, ctx)
	_check(LoopState.knows_path(&"veronica"), "told where someone walks")
	DialogueRules.apply({"tag": "teaches_place", "values": {"place": "the-maw"}}, ctx)
	_check(_open("Places", "places:the-maw"), "told about the Maw: its codex page opens")
	DialogueRules.apply({"tag": "codex_note", "values": {"fact": "bram-owes-seth", "text": "Bram owes Seth a favour."}}, ctx)
	_check(LoopState.facts.has("bram-owes-seth") and _open("Notes", "notes:bram-owes-seth"), "a codex note: the fact, and a Notes page")
	_check(Codex.lines("notes:bram-owes-seth")[0][0] == "Bram owes Seth a favour.", "with the words")
	_check(codex_hint(tm), "the 'something new' hint shows")
	log.clear()
	DialogueRules.apply({"tag": "teaches_immunity", "values": {"npc": "cinder_demon", "type": "fire"}}, ctx)
	_check(log.is_empty(), "hearing it again says nothing new")
	_check(_open("Creatures", "creature:cinder_demon"), "being told about a creature opens its page, unseen")

	# A book of knowledge: the torn journal by the bones in the cave.
	var at := Vector2i(7, 9)
	var lies := false
	for e: Dictionary in tm._ground():
		if e.cell == at and e.items.any(func(it: Array) -> bool: return it[0] == "torn-journal"):
			lies = true
	_check(lies, "the torn journal lies in the cave")
	tm.inventory.give("torn-journal")
	var step := tm.step
	log.clear()
	_check(tm.inventory.use("torn-journal"), "read it")
	_check(tm.step == step + 1 and tm.inventory.count("torn-journal") == 1, "1 step; the journal is kept")
	_check(LoopState.knows_stat(&"skeleton", "studied") and LoopState.known_stats[&"skeleton"].get("weak", {}).has(&"bludgeoning"), "it teaches the skeletons' numbers and their weakness")
	_check(_open("Notes", "notes:skeleton-journal"), "and leaves a note in the codex")
	_check(log[0].begins_with("You read the torn journal") and log.size() >= 3, "the log tells it (%s)" % str(log))
	seth.moving = false
	await process_frame
	log.clear()
	_check(tm.inventory.action_hint("torn-journal") == "E: read again (free)", "the inventory says rereading is free")
	step = tm.step
	tm.inventory.use("torn-journal")
	_check(log.has("Nothing you didn't know."), "reading it again: nothing new")
	_check(tm.step == step and log[0].contains("free"), "and it costs no step (%s)" % str(log))
	_check(tm.inventory.action_hint("healing-potion") == "E: use (1 step)", "other actions say what they cost")

	# Kept across loops.
	scene.queue_free()
	await process_frame
	LoopState.end_loop()
	DayState.reset()
	_check(LoopState.knows_stat(&"skeleton", "studied") and LoopState.notes.has("skeleton-journal") and LoopState.unlocked.has("the-maw"), "all kept next loop")
	_check(LoopState.read.has("torn-journal"), "and that the journal was read: free to read next loop")
	print("FAILS: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func codex_hint(tm: TurnManager) -> bool:
	return tm.codex._hint.visible


func _open(tab: String, id: String) -> bool:
	for p: Dictionary in Codex.pages(tab):
		if p.id == id:
			return p.open
	return false


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)
