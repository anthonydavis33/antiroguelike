extends SceneTree
## Headless checks of the codex and what fighting teaches (wiki: knowledge-progression):
## pages open as Seth meets things and fill in as he learns; beating an enemy teaches
## everything but its weaknesses and immunities, which only trying them shows; new
## knowledge is told in the log and marked until read. Also the lost dog quest: it
## fails as soon as the dog dies, and Trina's reward is her lucky charm.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path Game/anti-roguelike -s res://tests/test_codex.gd

const CAVE := "res://scenes/areas/first_cave.tscn"

var _fails := 0


func _initialize() -> void:
	OpeningScene.skip = true
	LoopState.reset()
	DayState.reset()
	Combat.rng.seed = 7
	var scene: Node2D = load(CAVE).instantiate()
	var tm: TurnManager = scene.get_node("TurnManager")
	tm.auto_restart = false
	root.add_child(scene)
	for i in 3:
		await process_frame
	var seth: GridPlayer = scene.get_node("Actors/Seth")
	seth.input_enabled = true
	seth.move_time = 0.0
	var codex := tm.codex
	_check(codex != null, "there's a codex")
	_check(_page("Places", "places:first-cave").open and not _page("Places", "places:the-maw").open, "the cave's page is open; the Maw's isn't yet")
	_check(_page("Items", "item:torch").open and not _page("Items", "item:shortbow").open, "the torch is known; the shortbow isn't")
	_check(Codex.is_new("places:first-cave") and codex._hint.visible, "a new page is marked, and the hint shows")

	# Seeing a skeleton opens its page.
	var skel: RouteNPC = scene.get_node("Actors/Skeleton1")
	_place(skel, seth.cell + Vector2i(1, 0))
	tm._observe()
	_check(_page("Creatures", "creature:skeleton").open, "seeing a skeleton opens its page")
	_check(not _page("Creatures", "creature:magma_brute").open, "demons not seen yet stay ???")
	var text := _text(Codex.lines("creature:skeleton"))
	_check(text.contains("HP ?") and text.contains("Fight one to learn more"), "nothing known yet (%s)" % text)

	# Hit it: HP, defence, and (fists are bludgeoning) its weakness.
	var log := []
	tm.combat_message.connect(func(t: String) -> void: log.append(t))
	skel.stats = skel.stats.duplicate()
	skel.stats.dodge = 0
	var kind := skel.stats.kind
	seth.stats.crit = 0
	skel.hp = 20
	tm.player_attack(skel.cell)
	_check(LoopState.knows_stat(kind, "hp") and LoopState.knows_stat(kind, "defense"), "a hit teaches HP and defence")
	_check(LoopState.known_stats[kind].get("weak", {}).has(&"bludgeoning"), "and that it's weak to bludgeoning")
	_check(log.any(func(t: String) -> bool: return t.begins_with("New in the codex: Skeleton") and t.contains("weak to bludgeoning")), "the log says so (%s)" % str(log))
	_check(not LoopState.knows_stat(kind, "studied"), "dodge and crit still unknown")
	text = _text(Codex.lines("creature:skeleton"))
	_check(text.contains("Dodge ?") and text.contains("Defeat one to learn the rest"), "the page says how to learn the rest")

	# Beat it: everything but weaknesses and immunities.
	await _settle(seth)
	skel.hp = 1
	log.clear()
	tm.player_attack(skel.cell)
	_check(skel.dead, "the skeleton falls")
	_check(LoopState.knows_stat(kind, "attack") and LoopState.knows_stat(kind, "studied"), "beating it teaches its attack, dodge, crit and stats")
	text = _text(Codex.lines("creature:skeleton"))
	_check(text.contains("Dodge 5%") and text.contains("Attack: rusty two-handed sword"), "the page shows them (%s)" % text)
	_check(text.contains("Immune to: ?"), "immunities still only by trying")
	_check(Codex.is_new("creature:skeleton"), "the page is marked new")

	# Reading the codex: free; reading a page clears its mark.
	await _settle(seth)
	var step := tm.step
	_check(codex.open() and codex.is_open() and not seth.input_enabled, "J opens the codex")
	codex.tab = Codex.TABS.find("Creatures")
	var list := Codex.pages("Creatures")
	codex.selected = list.find(list.filter(func(p: Dictionary) -> bool: return p.id == "creature:skeleton")[0])
	codex._read_selected()
	_check(not Codex.is_new("creature:skeleton"), "reading the page clears its mark")
	codex.close()
	_check(not codex.is_open() and seth.input_enabled and tm.step == step, "closing it; no steps spent")
	LoopState.learn(kind, "immune", &"fire")
	_check(Codex.is_new("creature:skeleton"), "something new on a read page marks it again")

	# The lost dog: fails the moment the dog dies.
	await _settle(seth)
	DayState.quests["lost-dog-quest"] = {"state": "started", "stage": ""}
	var dog: RouteNPC = scene.get_node("Actors/TrinasDog")
	_check(dog.fails_quest == "lost-dog-quest", "the dog's death fails the quest")
	_place(dog, seth.cell + Vector2i(0, 1))
	dog.hp = 1
	dog.stats = dog.stats.duplicate()
	dog.stats.dodge = 0
	log.clear()
	tm.player_attack(dog.cell)
	_check(dog.dead and DialogueRules.quest_state("lost-dog-quest") == "failed", "killing the dog fails the quest at once")
	_check(log.any(func(t: String) -> bool: return t.begins_with("Quest failed")), "and the log says so")

	# The reward: Trina gives her lucky charm (the placeholder conversation's effect).
	DayState.quests["lost-dog-quest"] = {"state": "started", "stage": ""}
	var conv: Dictionary = DialogueDB.data().conversations
	var gives := false
	for cid: String in conv:
		for line_id: String in conv[cid].get("lines", {}):
			for ch: Dictionary in conv[cid].lines[line_id].get("choices", []):
				for e: Dictionary in ch.get("effects", []):
					if e.tag == "gives" and e["values"].get("item") == "lucky-charm":
						gives = true
						for e2: Dictionary in ch.effects:
							if e2.tag != "takes":
								DialogueRules.apply(e2, {"tm": tm})
	_check(gives, "returning the dog gives the lucky charm")
	_check(tm.inventory.count("lucky-charm") == 1 and DialogueRules.quest_state("lost-dog-quest") == "done", "Seth has it and the quest is done")
	_check(_page("Items", "item:lucky-charm").open and _page("Notes", "notes:lost-dog-reward").open, "the charm and the quest's reward are in the codex")
	var luck := seth.stats.luck
	tm.inventory.equip("lucky-charm")
	_check(seth.stats.luck == luck + 1, "worn: +1 luck")

	# The Maw opens with the catastrophe.
	await _settle(seth)
	for n in ["Skeleton2", "Skeleton3"]:
		(scene.get_node("Actors/" + n) as RouteNPC).die(false)
	seth.hp = 999
	tm.advance(tm.step_budget - tm.step)
	_check(_page("Places", "places:the-maw").open, "the catastrophe opens the Maw's page")
	print("FAILS: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _page(tab: String, id: String) -> Dictionary:
	for p: Dictionary in Codex.pages(tab):
		if p.id == id:
			return p
	return {}


func _text(lines: Array) -> String:
	return "\n".join(lines.map(func(l: Array) -> String: return str(l[0])))


func _place(npc: RouteNPC, c: Vector2i) -> void:
	npc.cell = c
	npc.global_position = npc.follower.cell_to_global(c)


func _settle(seth: GridPlayer) -> void:
	seth.moving = false
	await process_frame


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)
