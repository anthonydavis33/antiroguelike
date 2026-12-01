class_name SpellData
extends Resource
## One spell (wiki: combat). Saved as data/spells/<id>.tres. A spell is cast at a
## target in range like a shot (see TurnManager.player_shoot): it costs 1 step and its
## mana, flies in a straight line, and hits the first creature in the way. Its damage
## adds the caster's intelligence. All numbers are placeholders.

const DIR := "res://data/spells/"

@export var display_name := ""
@export_multiline var description := ""
@export var mana := 3
@export var damage := 3
## fire, ice, lightning or acid.
@export var damage_type: StringName = &"fire"
## Cells it reaches (no further than the screen; GDD: Ranged and Magic).
@export var range := 5
## Colour of the bolt.
@export var color := Color(1, 0.5, 0.15)

static var _cache := {}


static func find(id: String) -> SpellData:
	if _cache.has(id):
		return _cache[id]
	var path := DIR + id + ".tres"
	var s: SpellData = load(path) if ResourceLoader.exists(path) else null
	_cache[id] = s
	return s


## The shot this spell makes (see TurnManager.player_shoot), [param free] for a scroll.
func shot(id: String, free := false) -> Dictionary:
	return {
		"name": display_name, "spell": id, "damage": damage, "type": damage_type,
		"stat": &"intelligence", "range": range, "mana": 0 if free else mana,
		"look": &"bolt", "color": color,
	}
