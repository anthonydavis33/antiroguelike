class_name Inventory
extends Node
## The player's inventory and equipment (wiki: inventory-and-equipment). The TurnManager
## makes one for the player. What's carried and equipped lives in DayState, so it
## crosses areas within the day and resets with the loop.
##
## Equipping costs 1 step; unequipping is free; using an item (drinking a potion)
## costs 1 step (GDD: Steps). Picking up is part of the move onto the item.
## Equipped items change the player's combat stats: their bonuses are added to the
## base stats, and a weapon replaces the player's attack (fists).

signal changed

## The starting kit, given once a day: {item id: equip it}.
const STARTING_KIT := {"torch": true}

var player: GridPlayer
var turn_manager: TurnManager
## The player's own stats, before equipment.
var base_stats: CombatStats


func _ready() -> void:
	if player == null:
		return
	base_stats = player.stats
	var gear := _gear()
	if gear:
		gear.prototype_keys = false
	if not DayState.kit_given:
		DayState.kit_given = true
		for id: String in STARTING_KIT:
			give(id)
			if STARTING_KIT[id]:
				var item := ItemData.find(id)
				if item:
					DayState.equipped[item.slot] = id
	apply()


## How many of [param id] the player carries (equipped ones included).
func count(id: String) -> int:
	return int(DayState.items.get(id, 0))


## Carried items as [[id, count]], in the order they were picked up.
func items() -> Array:
	var out := []
	for id: String in DayState.items:
		out.append([id, int(DayState.items[id])])
	return out


func give(id: String, n := 1) -> void:
	if n <= 0:
		return
	DayState.items[id] = count(id) + n
	if not LoopState.items_known.has(id) and ItemData.find(id):
		LoopState.items_known[id] = true
		if turn_manager:
			turn_manager._codex_changed()
	changed.emit()


## Take [param n] of [param id] away. Unequips it if the last one goes.
func take(id: String, n := 1) -> void:
	var left := maxi(0, count(id) - n)
	if left == 0:
		DayState.items.erase(id)
		for s: StringName in DayState.equipped.keys():
			if DayState.equipped[s] == id:
				DayState.equipped.erase(s)
		apply()
	else:
		DayState.items[id] = left
	changed.emit()


## The item id in [param slot], or "".
func equipped_in(slot: StringName) -> String:
	return str(DayState.equipped.get(slot, ""))


func is_equipped(id: String) -> bool:
	return DayState.equipped.values().has(id)


## Equip [param id] (costs a step). False if it can't be equipped or the player can't
## act right now.
func equip(id: String) -> bool:
	var item := ItemData.find(id)
	if item == null or not item.is_equippable() or count(id) == 0 or is_equipped(id):
		return false
	if not _spend_step():
		return false
	DayState.equipped[item.slot] = id
	apply()
	_say("You equip the %s." % item.display_name)
	changed.emit()
	return true


## Take off whatever is in [param slot] (free).
func unequip(slot: StringName) -> bool:
	if not DayState.equipped.has(slot):
		return false
	var id := equipped_in(slot)
	DayState.equipped.erase(slot)
	apply()
	_say("You take off the %s." % ItemData.name_of(id))
	changed.emit()
	return true


## Use (drink) [param id] (costs a step). False if it can't be used now.
## Reading a book: 1 step the first time ever, free once it has been read in any
## loop (the player remembers it; wiki: skills).
func _read(id: String) -> bool:
	var item := ItemData.find(id)
	if LoopState.read.has(id):
		_say("You read the %s again (free: you've read it before)." % item.display_name)
		return true
	if not _spend_step():
		return false
	LoopState.read[id] = true
	_say("You read the %s." % item.display_name)
	return true


## What E does to [param id] on the inventory screen and what it costs, e.g.
## "E: read again (free)". Every action that costs nothing says so.
func action_hint(id: String) -> String:
	var item := ItemData.find(id)
	if item == null:
		return ""
	if is_equipped(id):
		return "E: take off (free)"
	if item.is_equippable():
		return "E: equip (1 step)"
	if item.casts_spell != &"":
		return "E: aim it (1 step when cast; used up)"
	if item.teaches_spell != &"" or not item.teaches.is_empty():
		if item.teaches_spell != &"" and DayState.spells.has(str(item.teaches_spell)):
			return "Already learned today"
		return "E: read again (free)" if LoopState.read.has(id) else "E: read (1 step)"
	if item.is_usable():
		return "E: use (1 step)"
	return ""


func use(id: String) -> bool:
	var item := ItemData.find(id)
	if item == null or not item.is_usable() or count(id) == 0:
		return false
	if item.casts_spell != &"":
		# A scroll: aim its spell; reading it (the shot) costs the step, and uses it up.
		var sp := SpellData.find(str(item.casts_spell))
		if sp == null or turn_manager == null or turn_manager.aim == null:
			return false
		var shot := sp.shot(str(item.casts_spell), true)
		shot["scroll"] = id
		return turn_manager.aim.start(shot)
	if item.teaches_spell != &"":
		var spell := SpellData.find(str(item.teaches_spell))
		if spell == null:
			return false
		if DayState.spells.has(str(item.teaches_spell)):
			_say("You already know %s." % spell.display_name)
			return false
		if not _read(id):
			return false
		DayState.spells[str(item.teaches_spell)] = true
		_say("You learn %s (%d mana). C to cast it." % [spell.display_name, spell.mana])
		changed.emit()
		return true
	if not item.teaches.is_empty():
		# A book of knowledge: what it says is kept forever.
		if not _read(id):
			return false
		var learned := false
		for row: String in item.teaches:
			var p := row.split(":", true, 2)
			if turn_manager and p.size() >= 2:
				learned = turn_manager.teach(p[0], p[1], p[2] if p.size() > 2 else "") or learned
		if not learned:
			_say("Nothing you didn't know.")
		changed.emit()
		return true
	if item.heal > 0 and player.hp >= player.stats.max_hp:
		_say("You're not hurt.")
		return false
	if item.heal == 0 and item.restore_mana > 0 and player.mana >= player.stats.max_mana_total():
		_say("Your mana is full.")
		return false
	if not _spend_step():
		return false
	var before := player.hp
	var mana_before := player.mana
	player.hp = mini(player.stats.max_hp, player.hp + item.heal)
	player.mana = mini(player.stats.max_mana_total(), player.mana + item.restore_mana)
	DayState.player_hp = player.hp
	DayState.player_mana = player.mana
	take(id)
	if item.heal > 0:
		_say("You drink the %s and heal %d." % [item.display_name, player.hp - before])
	else:
		_say("You drink the %s: +%d mana." % [item.display_name, player.mana - mana_before])
	return true


## Rebuild the player's stats and look from what's equipped.
func apply() -> void:
	if base_stats == null:
		return
	var s: CombatStats = base_stats.duplicate()
	for slot: StringName in DayState.equipped:
		var item := ItemData.find(str(DayState.equipped[slot]))
		if item == null:
			continue
		for k: String in ["max_hp", "defense", "dodge", "crit", "strength", "agility", "intelligence", "luck"]:
			# (max_hp only here; mana comes from intelligence.)
			s.set(k, int(s.get(k)) + int(item.get(k)))
		if item.is_weapon:
			s.attack_name = item.attack_name
			s.attack_damage = item.attack_damage
			s.damage_type = item.damage_type
			s.finesse = item.finesse
	player.stats = s
	player.hp = mini(player.hp, s.max_hp)
	player.mana = mini(player.mana, s.max_mana_total())
	_show_on_sprite()


func _show_on_sprite() -> void:
	var gear := _gear()
	if gear == null:
		return
	var hands := ItemData.find(equipped_in(&"hands"))
	if hands and hands.tone_mid.a > 0.0:
		gear.set_glove_tones({"dark": hands.tone_dark, "mid": hands.tone_mid, "light": hands.tone_light})
	else:
		gear.set_glove_tones({})
	var held := ItemData.find(equipped_in(&"main_hand"))
	gear.set_held(held.held_texture if held else null, held.held_offset if held else Vector2.ZERO)


func _gear() -> CharacterGear:
	return player.get_node_or_null("Gear") as CharacterGear if player else null


func _spend_step() -> bool:
	if turn_manager and turn_manager.is_over:
		return false
	return player.try_wait()


func _say(text: String) -> void:
	if turn_manager:
		turn_manager.combat_message.emit(text)
