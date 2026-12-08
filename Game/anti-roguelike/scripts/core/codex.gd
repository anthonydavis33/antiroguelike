class_name Codex
extends RefCounted
## The codex (wiki: knowledge-progression): what Seth has found out about creatures,
## places, items and other things, kept across loops. Pages open as he meets things
## (LoopState.seen_kinds, visited, items_known, unlocked, facts, quests_done) and fill
## in as he learns more. A page that says more than when it was last read is "new".
## Creature pages come from data/combat, items from data/items, places and notes
## from data/codex/codex.json.

const DATA := "res://data/codex/codex.json"
const TABS: Array[String] = ["Creatures", "Places", "Items", "Notes"]
## Kinds that aren't creatures to look up (the player).
const NOT_CREATURES := [&"seth"]

const TEXT := Color(0.95, 0.92, 0.85)
const DIM := Color(0.62, 0.6, 0.58)
const GOLD := Color(0.85, 0.72, 0.45)
const GOOD := Color(0.55, 0.95, 0.55)
const BAD := Color(1.0, 0.55, 0.45)

static var _data := {}
static var _stats := {}


static func data() -> Dictionary:
	if _data.is_empty() and FileAccess.file_exists(DATA):
		_data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	return _data


## Every creature kind (CombatStats by kind), from data/combat.
static func all_stats() -> Dictionary:
	if _stats.is_empty():
		for f in DirAccess.get_files_at("res://data/combat/"):
			var file := f.trim_suffix(".remap")
			if not file.ends_with(".tres"):
				continue
			var s := load("res://data/combat/" + file) as CombatStats
			if s and s.kind != &"" and not NOT_CREATURES.has(s.kind):
				_stats[s.kind] = s
	return _stats


## The pages of [param tab] as [{id, name, open}], in a fixed order.
static func pages(tab: String) -> Array:
	var out := []
	match tab:
		"Creatures":
			var kinds := all_stats().keys()
			kinds.sort()
			for k: StringName in kinds:
				out.append({"id": "creature:" + str(k), "name": creature_name(all_stats()[k]), "open": LoopState.seen_kinds.has(k)})
		"Places", "Notes":
			var group: Dictionary = data().get(tab.to_lower(), {})
			for id: String in group:
				var e: Dictionary = group[id]
				out.append({"id": tab.to_lower() + ":" + id, "name": e.get("name", id), "open": _is_open(id, str(e.get("unlock", "")))})
			if tab == "Notes":
				# Notes written by conversations and books ("codex note ...").
				for fact: String in LoopState.notes:
					if not group.has(fact):
						out.append({"id": "notes:" + fact, "name": _readable(fact), "open": true})
		"Items":
			var ids: Array = []
			for f in DirAccess.get_files_at(ItemData.DIR):
				var file := f.trim_suffix(".remap")
				if file.ends_with(".tres"):
					ids.append(file.get_basename())
			ids.sort()
			for id: String in ids:
				out.append({"id": "item:" + id, "name": ItemData.name_of(id), "open": LoopState.items_known.has(id)})
	return out


static func _is_open(id: String, unlock: String) -> bool:
	if unlock == "visited":
		# Or learned about without going there (a conversation, a book).
		return LoopState.visited.has(id) or LoopState.unlocked.has(id)
	if unlock == "unlocked":
		return LoopState.unlocked.has(id)
	if unlock.begins_with("fact:"):
		return LoopState.facts.has(unlock.substr(5))
	if unlock.begins_with("quest:"):
		return LoopState.quests_done.has(unlock.substr(6))
	return false


static func creature_name(s: CombatStats) -> String:
	var n := str(s.kind).replace("_", " ")
	if s.kind == &"trinas_dog":
		return "Trina's dog"
	return n.left(1).to_upper() + n.substr(1)


## What page [param id] says: [[text, colour], ...]. Empty for a closed page.
static func lines(id: String) -> Array:
	var out: Array = []
	var kind := id.get_slice(":", 0)
	var key := id.substr(kind.length() + 1)
	match kind:
		"creature":
			var s: CombatStats = all_stats().get(StringName(key))
			if s and LoopState.seen_kinds.has(s.kind):
				if s.description != "":
					out.append([s.description, TEXT])
				out.append(["", TEXT])
				out.append_array(known_numbers(s, -1))
		"places", "notes":
			var e: Dictionary = data().get(kind, {}).get(key, {})
			if not e.is_empty() and _is_open(key, str(e.get("unlock", ""))):
				out.append([str(e.get("text", "")), TEXT])
			if kind == "notes" and LoopState.notes.has(key):
				out.append([str(LoopState.notes[key]), TEXT])
		"item":
			var item := ItemData.find(key)
			if item and LoopState.items_known.has(key):
				var what := item.summary()
				if what != "":
					out.append([what, GOLD])
				if item.description != "":
					out.append([item.description, TEXT])
	return out


## A creature's numbers as far as the player has learned them ("?" until then).
## [param hp_now] < 0: just the maximum.
static func known_numbers(s: CombatStats, hp_now: int) -> Array:
	var out: Array = []
	var k: Dictionary = LoopState.known_stats.get(s.kind, {})
	var hp := ("HP %d / %d" % [hp_now, s.max_hp]) if hp_now >= 0 else ("HP %d" % s.max_hp)
	out.append([hp if k.has("hp") else "HP ?", TEXT if k.has("hp") else DIM])
	out.append([("Defence %d" % s.defense) if k.has("defense") else "Defence ?", TEXT if k.has("defense") else DIM])
	if k.has("attack"):
		out.append(["Attack: %s, %d %s" % [s.attack_name, s.attack_damage, s.damage_type], TEXT])
	elif k.has("hp") and not s.can_attack():
		out.append(["Doesn't fight back.", TEXT])
	else:
		out.append(["Attack: ?", DIM])
	if k.has("studied"):
		out.append(["Dodge %d%%    Crit %d%%" % [s.dodge, s.crit], TEXT])
		out.append(["Strength %d    Agility %d    Intelligence %d    Luck %d" % [s.strength, s.agility, s.intelligence, s.luck], TEXT])
	else:
		out.append(["Dodge ?    Crit ?", DIM])
	var weak: Array = k.get("weak", {}).keys()
	var immune: Array = k.get("immune", {}).keys()
	out.append(["Weak to: " + (", ".join(weak) if not weak.is_empty() else "?"), GOOD if not weak.is_empty() else DIM])
	out.append(["Immune to: " + (", ".join(immune) if not immune.is_empty() else "?"), BAD if not immune.is_empty() else DIM])
	if k.is_empty():
		out.append(["Fight one to learn more.", DIM])
	elif not k.has("studied"):
		out.append(["Defeat one to learn the rest.", DIM])
	else:
		out.append(["Weaknesses and immunities show once you've tried them.", DIM])
	return out


## Teach something without a fight (a conversation, a book). [param what]:
##   "weak" / "immune" (a = creature kind, b = damage type), "stats" (a = kind: all but
##   weaknesses and immunities), "path" (a = npc id), "place" (a = location id),
##   "note" (a = fact id, b = the words).
## Returns the line for the log, "" if it was known already.
static func teach(what: String, a: String, b := "") -> String:
	var kind := StringName(a)
	var s: CombatStats = all_stats().get(kind)
	var who := creature_name(s) if s else _readable(a)
	if s and what in ["weak", "immune", "stats"]:
		LoopState.seen_kinds[kind] = true  # told about it: its page opens
	match what:
		"weak", "immune":
			if LoopState.learn(kind, what, StringName(b)):
				return "New in the codex: %s: %s to %s  (J)" % [who, "weak" if what == "weak" else "immune", b]
		"stats":
			var any := false
			for w: String in ["hp", "defense", "attack", "studied"]:
				any = LoopState.learn(kind, w) or any
			if any:
				return "New in the codex: %s: HP, defence, attack, dodge, crit and stats  (J)" % who
		"path":
			if not LoopState.known_paths.has(kind):
				LoopState.known_paths[kind] = true
				return "You know where %s walks now." % who
		"place":
			if not LoopState.unlocked.has(a):
				LoopState.unlocked[a] = true
				var e: Dictionary = data().get("places", {}).get(a, {})
				return "New in the codex: %s  (J)" % e.get("name", _readable(a))
		"note":
			LoopState.facts[a] = true
			if LoopState.notes.get(a, "") != b:
				LoopState.notes[a] = b
				return "New in the codex: a note, %s  (J)" % _readable(a).to_lower()
	return ""


## "dog-is-in-the-cave" -> "Dog is in the cave".
static func _readable(id: String) -> String:
	var t := id.replace("-", " ").replace("_", " ")
	return t.left(1).to_upper() + t.substr(1)


## Changes whenever the page says more.
static func signature(id: String) -> String:
	return str(lines(id).map(func(l: Array) -> String: return str(l[0])).hash())


static func is_new(id: String) -> bool:
	var p := _page(id)
	return not p.is_empty() and p.open and LoopState.codex_read.get(id, "") != signature(id)


static func mark_read(id: String) -> void:
	if _page(id).get("open", false):
		LoopState.codex_read[id] = signature(id)


static func any_new(tab := "") -> bool:
	for t in TABS:
		if tab != "" and t != tab:
			continue
		for p: Dictionary in pages(t):
			if p.open and LoopState.codex_read.get(p.id, "") != signature(p.id):
				return true
	return false


static func _page(id: String) -> Dictionary:
	for t in TABS:
		for p: Dictionary in pages(t):
			if p.id == id:
				return p
	return {}
