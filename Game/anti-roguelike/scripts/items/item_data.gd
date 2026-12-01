class_name ItemData
extends Resource
## One kind of item (wiki: inventory-and-equipment). Saved as data/items/<id>.tres;
## the file name is the id that inventories, loot and dialogue ("gives bone-club")
## use. All numbers are placeholders until the owner tunes them.

const DIR := "res://data/items/"

## Where it's worn or held. "" = not equippable (gold, potions, quest items).
## main_hand: weapons and other things held in the right hand (the torch).
## Shown on the sprite: head, chest, hands, legs, feet (+ main_hand).
## Not shown: necklace, earring, ring, waist.
const SLOTS: Array[StringName] = [&"main_hand", &"head", &"chest", &"hands", &"legs", &"feet", &"necklace", &"earring", &"ring", &"waist"]

@export var display_name := ""
@export_multiline var description := ""
@export var slot: StringName = &""
## Stacks in one inventory line (gold, potions).
@export var stackable := false
## Icon for the inventory and ground. Null = a placeholder drawn in code.
@export var icon: Texture2D
## Placeholder icon colour when there's no icon art.
@export var color := Color(0.7, 0.7, 0.7)

@export_group("Weapon (main_hand)")
## True if it replaces the wearer's attack (fists).
@export var is_weapon := false
@export var attack_name := ""
@export var attack_damage := 0
@export var damage_type: StringName = &"bludgeoning"
@export var finesse := false
## Drawn in the right hand (like the torch). Null = nothing shown.
@export var held_texture: Texture2D
## Where the held texture hangs from the hand point.
@export var held_offset := Vector2(-3, -15)

@export_group("Bonuses while equipped")
@export var max_hp := 0
@export var defense := 0
@export var dodge := 0
@export var crit := 0
@export var strength := 0
@export var agility := 0
@export var intelligence := 0
@export var luck := 0

@export_group("Look while equipped")
## Hands: recolours the hands (dark, mid, light tones), like the glove prototype.
@export var tone_dark := Color(0, 0, 0, 0)
@export var tone_mid := Color(0, 0, 0, 0)
@export var tone_light := Color(0, 0, 0, 0)

@export_group("Use")
## Hit points restored when used (drunk). 0 = it can't be used.
@export var heal := 0

static var _cache := {}


## The item with id [param id] (data/items/<id>.tres), or null if there's no such file
## (e.g. "trinas-dog", which is a character carried as a quest item).
static func find(id: String) -> ItemData:
	if _cache.has(id):
		return _cache[id]
	var path := DIR + id + ".tres"
	var item: ItemData = load(path) if ResourceLoader.exists(path) else null
	_cache[id] = item
	return item


## How [param id] is shown: its display name, or the id made readable.
static func name_of(id: String) -> String:
	var item := find(id)
	if item and item.display_name != "":
		return item.display_name
	return id.replace("-", " ").replace("_", " ")


## "a bone club", "5 gold".
static func describe_count(id: String, count: int) -> String:
	var n := name_of(id)
	if count != 1:
		return "%d %s" % [count, n]
	return ("an " if n.substr(0, 1).to_lower() in ["a", "e", "i", "o", "u"] else "a ") + n


func is_equippable() -> bool:
	return slot != &""


func is_usable() -> bool:
	return heal > 0


## One line of what it does: "3 bludgeoning", "+1 defence", "heals 8".
func summary() -> String:
	var parts: Array[String] = []
	if is_weapon:
		parts.append("%d %s%s" % [attack_damage, damage_type, ", finesse" if finesse else ""])
	for k: String in ["max_hp", "defense", "dodge", "crit", "strength", "agility", "intelligence", "luck"]:
		var v: int = get(k)
		if v != 0:
			parts.append("%+d %s" % [v, {"max_hp": "max HP", "defense": "defence"}.get(k, k)])
	if heal > 0:
		parts.append("heals %d" % heal)
	return ", ".join(parts)


## Draw this item's icon (or a placeholder) in [param rect] on [param canvas].
static func draw_icon(canvas: CanvasItem, id: String, rect: Rect2) -> void:
	var item := find(id)
	if item and item.icon:
		canvas.draw_texture_rect(item.icon, rect, false)
		return
	var col := item.color if item else Color(0.6, 0.6, 0.6)
	canvas.draw_rect(rect.grow(-rect.size.x * 0.12), col)
	canvas.draw_rect(rect.grow(-rect.size.x * 0.12), Color(0.1, 0.08, 0.1), false, 2.0)
	var font := ThemeDB.fallback_font
	var fs := int(rect.size.y * 0.5)
	canvas.draw_string(font, rect.position + Vector2(rect.size.x * 0.3, rect.size.y * 0.68), name_of(id).substr(0, 1).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.1, 0.08, 0.1))
