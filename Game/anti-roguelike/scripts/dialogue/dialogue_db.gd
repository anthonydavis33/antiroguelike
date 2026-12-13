class_name DialogueDB
extends RefCounted
## Every conversation in the game, read from data/dialogue/dialogue.json.
##
## That file is made from the dialogue pitches (raw/dialogue-pitches) by
## tools/dialogue_editor/export_dialogue.py. The Dialogue Editor runs it on every save.

const PATH := "res://data/dialogue/dialogue.json"

static var _data := {}
static var _loaded := false


static func data() -> Dictionary:
	if not _loaded:
		reload()
	return _data


static func reload() -> void:
	_loaded = true
	_data = {}
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		push_warning("No dialogue data at %s (run tools/dialogue_editor/export_dialogue.py)." % PATH)
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		_data = parsed
	else:
		push_warning("Couldn't read %s." % PATH)


static func conversations() -> Dictionary:
	return data().get("conversations", {})


static func conversation(id: String) -> Dictionary:
	return conversations().get(id, {})


## When a route applies (RouteData.here_requires), as a requirement expression, by route
## file name ("stillbrook__trina"). null if the export has none for it.
static func presence(route_name: String) -> Variant:
	return data().get("presence", {}).get(route_name, null)


## Conversations whose first speaker is [param npc_id], in file order.
static func for_npc(npc_id: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c: Dictionary in conversations().values():
		if c.get("owner", "") == String(npc_id):
			out.append(c)
	return out


## The quest's display name ("The Lost Dog"), without notes in brackets.
static func quest_name(quest_id: String) -> String:
	var q: Dictionary = data().get("quests", {}).get(quest_id, {})
	var n: String = q.get("name", quest_id)
	return n.split(" (")[0].strip_edges()
