class_name TurnManager
extends Node
## The world clock. The player acts, then the world acts (as in ADOM or NetHack).
##
## Every player action costs steps. After each step every RouteNPC moves to where
## its route says it is at that step. When the step budget runs out the catastrophe
## happens; some steps later the demons overrun the player, who dies, and the day
## starts again with only knowledge kept (LoopState).
##
## Step numbers: step 0 is waking up. After the player's first action it is step 1.
##
## The clock carries across areas through DayState: [method travel] stores it and
## the next area's TurnManager picks it up, placing the player at the doorway they
## came through (AreaExit, WorldMap). NPCs are placed where their routes say they
## are at that step, so the world stays the same whichever way you arrive.

signal steps_changed(step: int, steps_left: int)
signal catastrophe_started
signal overrun
## Emitted just before the scene restarts for the next loop.
signal loop_ending
## Emitted when the player is killed in combat (the day then restarts, as after an overrun).
signal player_died
## A line for the combat log.
signal combat_message(text: String)
## Quests changed (dialogue started, advanced or finished one).
signal quests_changed

## Nodes in this group can block sight: blocks_sight(cell) and/or
## blocks_sight_between(from, to) (GroundAutotiler, BuildingBuilder).
const SIGHT_RULES_GROUP := &"sight_rules"
## Props in this group block sight on the cell they stand on (trees).
const BLOCKS_SIGHT_GROUP := &"blocks_sight"
## How many cells an enemy searches for a way to its goal.
const PATH_SEARCH_LIMIT := 400
## Hunting demons search the whole area.
const HUNT_SEARCH_LIMIT := 4000

@export var player: GridPlayer
## Steps in a day before the catastrophe. 150 for now (wiki: time-loop).
@export var step_budget := 150
## Steps between the catastrophe and the overrun (death), whether or not the demons
## have caught the player by then. It depends on how far the player is from the Maw
## (wiki: the-maw): areas listed in the Maw data (MawFront) get theirs from it, and on
## the world map it follows the tile the player stands on. This value is only used
## where the Maw data doesn't say.
@export var steps_to_overrun := 40
## How far the player can see, in cells either side of them, for learning NPC paths.
## Roughly the camera's view.
@export var sight_half_extents := Vector2i(5, 3)
## Reload the scene to start the next loop. Tests turn this off.
@export var auto_restart := true
## Seconds between the overrun and the restart.
@export var restart_delay := 2.5
## Steps each player action costs here. 1 at player level; 10 on the world map
## (wiki: world-map-travel).
@export var steps_per_action := 1
## Where the player wakes up when the day restarts. Empty = the project's main scene.
@export_file("*.tscn") var wake_scene := ""
## Give the player an inventory here (I / Tab). Off in the old sandbox, where the
## G / H gear prototype keys still work.
@export var use_inventory := true
## The wiki location this area is (e.g. "first-cave"), for "seen [[first-cave]]" in dialogue.
## "wild" for a terrain's shared base area (WorldMap.wild_areas): it stands for
## whichever world-map tile the player went into (DayState.wild_tile).
@export var location_id := ""

const WILD := "wild"

var step := 0
var catastrophe_happened := false
var is_over := false
var combat_hud: CombatHud
var dialogue: DialogueBox
var quest_hud: QuestHud
## Spawns the demons after the catastrophe (not on the world map).
var demons: DemonSpawner
## The player's inventory and equipment.
var inventory: Inventory
## Aiming bows and spells (F / C).
var aim: AimMode
## Looking at things (L): created in areas, not on the world map.
var inspect: InspectMode
## The codex screen (J).
var codex: CodexScreen
## What the player learned during the current action, told in one line: {kind: [what]}.
var _new_knowledge := {}
## Steps between each point of mana coming back. Placeholder.
const MANA_REGEN_STEPS := 5
var _travelling := false


func _ready() -> void:
	step = DayState.step
	if player:
		player.stepped.connect(_on_player_acted)
		player.bumped.connect(_on_player_bumped)
		player.attack_requested.connect(_on_attack_requested)
		player.interact_requested.connect(_on_interact)
		player.is_blocked = _player_blocked
		_place_arriving_player()
		if player.stats:
			if DayState.player_hp >= 0:
				player.hp = DayState.player_hp
			combat_hud = CombatHud.new()
			combat_hud.name = "CombatHud"
			combat_hud.turn_manager = self
			add_child(combat_hud)
			combat_message.connect(combat_hud.add_line)
		dialogue = DialogueBox.new()
		dialogue.name = "DialogueBox"
		dialogue.turn_manager = self
		add_child(dialogue)
		dialogue.finished.connect(func(_id: String) -> void:
			_refresh_interactables()
			refresh_presence())  # a conversation can change who is here (a flag, a quest)
		quest_hud = QuestHud.new()
		quest_hud.name = "QuestHud"
		add_child(quest_hud)
		quests_changed.connect(quest_hud.refresh)
		if player.stats and use_inventory:
			inventory = Inventory.new()
			inventory.name = "Inventory"
			inventory.player = player
			inventory.turn_manager = self
			add_child(inventory)
			if combat_hud:
				# Max HP and HP change with equipment and potions.
				inventory.changed.connect(combat_hud.refresh)
			if DayState.player_mana >= 0:
				player.mana = mini(DayState.player_mana, player.stats.max_mana_total())
			else:
				player.mana = player.stats.max_mana_total()
			if steps_per_action == 1:  # not on the world map
				aim = AimMode.new()
				aim.name = "AimMode"
				aim.turn_manager = self
				player.get_parent().add_child.call_deferred(aim)
			var screen := InventoryScreen.new()
			screen.name = "InventoryScreen"
			screen.inventory = inventory
			add_child(screen)
		if player.stats:
			codex = CodexScreen.new()
			codex.name = "CodexScreen"
			codex.turn_manager = self
			add_child(codex)
		if steps_per_action == 1 and player.stats:
			inspect = InspectMode.new()
			inspect.name = "InspectMode"
			inspect.turn_manager = self
			player.get_parent().add_child.call_deferred(inspect)
		if steps_per_action == 1:
			demons = DemonSpawner.new()
			demons.name = "DemonSpawner"
			demons.turn_manager = self
			add_child(demons)
		_time_the_demons()
	if location_id != "" and location_id != WILD:
		LoopState.visited[location_id] = true
	_codex_changed.call_deferred()
	_take_away_departed()
	for npc in all_npcs():
		npc.world = self
		npc.place_at_step(step)
		if npc.overlay:
			npc.overlay.queue_redraw()  # it can show known loot now that it knows the world
		var key := _npc_key(npc)
		if DayState.dead.has(key):
			npc.die(false)
		elif DayState.npc_hp.has(key):
			npc.hp = DayState.npc_hp[key]
	refresh_presence()
	_spawn_followers.call_deferred()
	_lay_out_ground_items.call_deferred()
	_observe()
	steps_changed.emit(step, steps_left())
	if step >= step_budget:
		# Arrived after the catastrophe: the HUD connects after us, so tell it next frame.
		catastrophe_happened = true
		catastrophe_started.emit.call_deferred()
		if step >= step_budget + steps_to_overrun:
			_die.call_deferred()


## Put the player on the doorway named by DayState.arrival, if this area has it.
func _place_arriving_player() -> void:
	if DayState.arrival == &"":
		return
	for n in get_tree().get_nodes_in_group(&"area_entries"):
		var spot: Dictionary = n.arrival_for(DayState.arrival)
		if spot.is_empty():
			continue
		player.cell = spot.cell
		player.position = player.cell_to_position(player.cell)
		player.face(spot.facing)
		var cam := player.get_node_or_null("Camera2D") as Camera2D
		if cam:
			cam.reset_smoothing.call_deferred()
		return
	push_warning("No doorway called '%s' here; the player stays at the start cell." % DayState.arrival)


## Leave for another area, keeping today's clock. [param arrival] names the doorway
## the player comes in through there.
func travel(scene_path: String, arrival: StringName) -> void:
	if _travelling or is_over:
		return
	_travelling = true
	if player:
		player.input_enabled = false
		if player.stats:
			DayState.player_hp = player.hp
			DayState.player_mana = player.mana
	DayState.step = step
	DayState.arrival = arrival
	for npc in npcs():
		if npc.following:
			var e := _follower_entry(npc.npc_id)
			if not e.is_empty():
				e["hp"] = npc.hp
			continue
		if npc.stats and npc.hp < npc.stats.max_hp:
			DayState.npc_hp[_npc_key(npc)] = npc.hp
	get_tree().change_scene_to_file.call_deferred(scene_path)


## The NPCs in this area right now (not the ones whose route says they're elsewhere).
func npcs() -> Array[RouteNPC]:
	var out: Array[RouteNPC] = []
	for n in get_tree().get_nodes_in_group(RouteNPC.GROUP):
		if (n as RouteNPC).present:
			out.append(n as RouteNPC)
	return out


## Every NPC placed in this area, here now or not.
func all_npcs() -> Array[RouteNPC]:
	var out: Array[RouteNPC] = []
	for n in get_tree().get_nodes_in_group(RouteNPC.GROUP):
		out.append(n as RouteNPC)
	return out


## Show the NPCs whose route says they're here now, hide the rest (a step window on the
## route, or a requirement: RouteData.here_*). One who arrives appears where their route
## starts.
func refresh_presence() -> void:
	for npc in all_npcs():
		var r := npc.route()
		var here := true
		if r and not npc.following and not npc.hunter:
			here = r.here_at_step(step)
			if here and r.here_requires.strip_edges() != "":
				var expr: Variant = DialogueDB.presence(r.resource_path.get_file().get_basename())
				var ctx := {"tm": self, "npc": npc, "convo": "", "extra_steps": 0}
				here = expr is Dictionary and DialogueRules.check_expr(expr as Dictionary, ctx)
		if here == npc.present:
			continue
		npc.present = here
		npc.visible = here
		if here and not npc.dead:
			npc.place_at_step(step)


## When the demons from the Maw reach this area, from the Maw data (MawFront): the
## further the area's world-map tile is from the Maw, the later.
func _time_the_demons() -> void:
	var maw := MawFront.get_default()
	if maw == null:
		return
	if steps_per_action > 1:
		_follow_the_front()
		return
	var tile := DayState.wild_tile
	if location_id != WILD:
		if not maw.area_tiles.has(location_id):
			return
		tile = maw.area_tiles[location_id]
	elif tile.x < 0:
		return
	steps_to_overrun = maw.overrun_steps(tile)
	if demons:
		demons.arrive_steps = maw.arrive_steps(tile)
		demons.maw_direction = maw.direction(tile)


## On the world map the demons cover the land tile by tile, out from the Maw: the
## overrun comes when they reach the player's tile.
func _follow_the_front() -> void:
	if steps_per_action == 1 or player == null:
		return
	var maw := MawFront.get_default()
	if maw:
		steps_to_overrun = maw.arrive_steps(player.cell)


func steps_left() -> int:
	return maxi(0, step_budget - step)


## Props in this group block the cell their origin (base) stands on.
const SOLID_GROUP := &"solid"


## What blocks the player: like is_cell_occupied, but someone following them doesn't
## (the player swaps places with them).
func _player_blocked(cell: Vector2i) -> bool:
	for npc in npcs():
		if npc.cell == cell and not npc.following:
			return true
	return _solid_at(cell)


func _solid_at(cell: Vector2i) -> bool:
	for n in get_tree().get_nodes_in_group(SOLID_GROUP):
		var p := n as Node2D
		if p and Vector2i((p.global_position / Vector2(player.cell_size)).floor()) == cell:
			return true
	return false


## True if an NPC or a solid prop (group "solid") is on [param cell].
func is_cell_occupied(cell: Vector2i) -> bool:
	for npc in npcs():
		if npc.cell == cell:
			return true
	for n in get_tree().get_nodes_in_group(SOLID_GROUP):
		var p := n as Node2D
		if p and Vector2i((p.global_position / Vector2(player.cell_size)).floor()) == cell:
			return true
	return false


## Spend [param cost] steps: each one is a world turn.
func advance(cost: int = 1) -> void:
	if is_over:
		return
	for i in cost:
		step += 1
		var last := i == cost - 1
		for npc in npcs():
			npc.take_turn(step, player.cell if player else Vector2i(-9999, -9999), last)
			if is_over:
				break
		refresh_presence()
		if is_over:
			break
		_observe()
		_follow_the_front()
		if player and player.stats and step % MANA_REGEN_STEPS == 0 and player.mana < player.stats.max_mana_total():
			player.mana += 1
			DayState.player_mana = player.mana
			if combat_hud:
				combat_hud.refresh()
		if not catastrophe_happened and step >= step_budget:
			catastrophe_happened = true
			LoopState.unlocked["the-maw"] = true
			_codex_changed()
			catastrophe_started.emit()
		if step >= step_budget + steps_to_overrun:
			_die()
			break
	steps_changed.emit(step, steps_left())


func _on_player_acted(_steps_taken: int, cell: Vector2i) -> void:
	_pick_up(cell)
	advance(steps_per_action)
	_check_forced_dialogue()


## Record which NPCs the player can see right now.
func _observe() -> void:
	if player == null:
		return
	for npc in npcs():
		var d := (npc.cell - player.cell).abs()
		if d.x <= sight_half_extents.x and d.y <= sight_half_extents.y:
			LoopState.mark_seen(npc.npc_id)
			if npc.stats and not LoopState.seen_kinds.has(npc.stats.kind) and not Codex.NOT_CREATURES.has(npc.stats.kind):
				LoopState.seen_kinds[npc.stats.kind] = true
				_codex_changed()


# --- What the player learns (wiki: knowledge-progression) ----------------------

## Learn [param what] about [param kind] (LoopState.learn). Something new is told in
## the log at the end of the action (see _tell_learned) and marks the codex.
func _learn(kind: StringName, what: String, detail: StringName = &"") -> bool:
	if not LoopState.learn(kind, what, detail):
		return false
	var words := {"hp": "HP", "defense": "defence", "attack": "attack", "studied": "dodge, crit and stats"}
	var text: String = ("weak to %s" % detail) if what == "weak" else (("immune to %s" % detail) if what == "immune" else words.get(what, what))
	_new_knowledge.get_or_add(kind, []).append(text)
	return true


## "New in the codex: Skeleton: HP, defence (J)". Called at the end of an action.
func _tell_learned() -> void:
	if _new_knowledge.is_empty():
		return
	for kind: StringName in _new_knowledge:
		var s: CombatStats = Codex.all_stats().get(kind)
		var n := Codex.creature_name(s) if s else str(kind)
		combat_message.emit("New in the codex: %s: %s  (J)" % [n, ", ".join(_new_knowledge[kind])])
	_new_knowledge.clear()
	_codex_changed()


## Teach something without a fight (Codex.teach): told in the log, marks the codex.
func teach(what: String, a: String, b := "") -> bool:
	var line := Codex.teach(what, a, b)
	if line != "":
		combat_message.emit(line)
	_codex_changed()
	return line != ""


func _codex_changed() -> void:
	if codex:
		codex.refresh_hint()


## [param npc] died (by the player's hand or not). A quest that needed it alive fails.
func _on_npc_died(npc: RouteNPC) -> void:
	if npc.fails_quest != "":
		var q := npc.fails_quest
		var state := DialogueRules.quest_state(q)
		if state == "started":
			DayState.quests[q] = {"state": "failed", "stage": DayState.quests.get(q, {}).get("stage", "")}
			combat_message.emit("Quest failed: %s" % DialogueDB.quest_name(q))
			quests_changed.emit()


# --- Combat -----------------------------------------------------------------

## The living NPC on [param c], or null.
func npc_at(c: Vector2i) -> RouteNPC:
	for npc in npcs():
		if npc.cell == c:
			return npc
	return null


func _npc_key(npc: RouteNPC) -> String:
	return DayState.npc_key(area_key(), npc.npc_id)


## This area's key in the day's records (items on the ground, NPCs left behind): its
## scene, plus the world-map tile for a shared base area, so each tile keeps its own.
func area_key() -> String:
	var scene := get_parent().scene_file_path if get_parent() else ""
	if location_id == WILD:
		scene += "@%d,%d" % [DayState.wild_tile.x, DayState.wild_tile.y]
	return scene


## Walking into a hostile NPC attacks it.
func _on_player_bumped(target: Vector2i) -> void:
	var npc := npc_at(target)
	if npc and npc.hostile and not is_over:
		player_attack(target)


func _on_attack_requested(target: Vector2i) -> void:
	if not is_over:
		player_attack(target)


## The player attacks the cell [param target] (next to them). Costs one step; then
## the world takes its turn.
func player_attack(target: Vector2i) -> void:
	if player == null or player.stats == null or player.moving:
		return
	var npc := npc_at(target)
	if npc == null:
		combat_message.emit("You swing at nothing.")
	elif npc.stats == null:
		combat_message.emit("You can't hurt %s." % _the(npc))
	else:
		_player_hits(npc, player.stats, "your " + player.stats.attack_name)
	player.spend_attack(target - player.cell)


## The player hits [param npc] with [param attack] (their stats, or a shot's), called
## [param with_what] in messages ("your fists", "your Firebolt"). What the player
## learns about the enemy, the messages, and death and loot are the same for every
## kind of attack.
func _player_hits(npc: RouteNPC, attack: CombatStats, with_what: String) -> void:
	var r := Combat.resolve(attack, npc.stats)
	var kind := npc.stats.kind
	_learn(kind, "hp")
	var what := _the(npc)
	if r.dodged:
		combat_message.emit("%s dodges %s." % [_cap(what), with_what])
		_float(npc.global_position, "dodge", Color(0.8, 0.85, 1.0))
	else:
		_learn(kind, "defense")
		var extra := ""
		if r.note == "vulnerable":
			_learn(kind, "weak", r.type)
			extra = " Weak to %s!" % r.type
		elif r.note == "immune":
			_learn(kind, "immune", r.type)
			extra = " Immune to %s." % r.type
		var crit := "Critical! " if r.crit else ""
		combat_message.emit("%sYou hit %s with %s for %d.%s" % [crit, what, with_what, r.damage, extra])
		_float(npc.global_position, ("%d!" if r.crit else "%d") % r.damage, Color(1, 0.9, 0.4) if r.crit else Color.WHITE)
	if npc.take_hit(r):
		DayState.dead[_npc_key(npc)] = true
		DayState.npc_hp.erase(_npc_key(npc))
		_forget_follower(npc.npc_id)
		combat_message.emit("%s falls." % _cap(what))
		# Beating one teaches everything but its weaknesses and immunities: those are
		# learned only by trying them.
		for w: String in ["defense", "attack", "studied"]:
			_learn(kind, w)
		_drop_loot(npc, true)
		_on_npc_died(npc)
	elif not npc.hostile and not r.dodged:
		combat_message.emit("%s cries out in pain." % _cap(what))
	_tell_learned()


# --- Bows and spells (wiki: combat; GDD: Ranged and Magic) --------------------------

## Aim the equipped bow (F). False if there's none.
func aim_bow() -> bool:
	if aim == null:
		return false
	var bow := ItemData.find(inventory.equipped_in(&"main_hand")) if inventory else null
	if bow == null or not bow.is_ranged():
		combat_message.emit("You have no bow in hand.")
		return false
	return aim.start(bow.shot())


## Aim a spell learned today (C). False if none.
func aim_spell() -> bool:
	if aim == null:
		return false
	var first := next_spell("")
	if first.is_empty():
		combat_message.emit("You don't know any spells.")
		return false
	return aim.start(first)


## The shot of the spell learned after [param after] (or the first), or {}.
func next_spell(after: String) -> Dictionary:
	var ids: Array = DayState.spells.keys()
	if ids.is_empty():
		return {}
	var i := (ids.find(after) + 1) % ids.size()
	var sp := SpellData.find(str(ids[i]))
	return sp.shot(str(ids[i])) if sp else {}


## Where a shot at [param target] would go: {cells (it passes through), end (where it
## stops), hit (the creature it hits, or null), blocked, in_reach, text}.
func shot_preview(target: Vector2i, shot: Dictionary) -> Dictionary:
	var out := {"cells": [], "end": player.cell, "hit": null, "blocked": false, "in_reach": true, "text": ""}
	if target == player.cell:
		out.text = "Pick a target"
		out.in_reach = false
		return out
	var pts := _line(player.cell, target)
	var reach := int(shot.get("range", 1))
	for i in range(1, pts.size()):
		var c := pts[i]
		var d := c - player.cell
		if maxi(absi(d.x), absi(d.y)) > reach:
			out.in_reach = false
			out.text = "Out of range (%d)" % reach
			return out
		if _sight_blocked_between(pts[i - 1], c) or _blocks_sight(c) or (player.bounds.size != Vector2i.ZERO and not player.bounds.has_point(c)):
			out.blocked = true
			out.text = "Blocked"
			return out
		out.cells.append(c)
		out.end = c
		var npc := npc_at(c)
		if npc and not npc.following:
			out.hit = npc
			if c != target:
				out.text = "Will hit %s first" % _the(npc)
			else:
				out.text = "Will hit %s" % _the(npc)
			if npc.stats and LoopState.knows_stat(npc.stats.kind, "hp"):
				out.text += " (%d / %d HP)" % [npc.hp, npc.stats.max_hp]
			return out
	out.text = "Nothing there"
	return out


## Shoot [param shot] at [param target]: costs 1 step (and its mana), flies in a
## straight line and hits the first creature in the way. Damage is the shot's plus
## agility (bows) or intelligence (spells). An enemy that's shot comes for the player.
## False if the player can't act or hasn't the mana.
func player_shoot(target: Vector2i, shot: Dictionary) -> bool:
	if is_over or player == null or player.stats == null or player.moving or target == player.cell:
		return false
	var cost := int(shot.get("mana", 0))
	if cost > player.mana:
		combat_message.emit("Not enough mana.")
		return false
	player.mana -= cost
	DayState.player_mana = player.mana
	if shot.has("scroll"):
		inventory.take(str(shot.scroll))
	var pv := shot_preview(target, shot)
	var dir := target - player.cell
	var facing := Vector2i(signi(dir.x), 0) if absi(dir.x) >= absi(dir.y) else Vector2i(0, signi(dir.y))
	Projectile.launch(player.get_parent(), player.cell_to_position(player.cell), player.cell_to_position(pv.end), shot)
	var npc: RouteNPC = pv.hit
	if npc == null:
		combat_message.emit("Your %s %s." % [shot.name, "hits the wall" if pv.blocked else "flies wide"])
	elif npc.stats == null:
		combat_message.emit("Your %s can't hurt %s." % [shot.name, _the(npc)])
	else:
		var s: CombatStats = player.stats.duplicate()
		s.attack_name = str(shot.name)
		s.attack_damage = int(shot.damage)
		s.damage_type = StringName(shot.type)
		s.finesse = shot.get("stat") == &"agility"
		s.magic = shot.get("stat") == &"intelligence"
		_player_hits(npc, s, "your " + str(shot.name))
		if not npc.dead:
			npc.provoke(player.cell, step)
	player.spend_shot(facing)
	if combat_hud:
		combat_hud.refresh()
	return true


## [param npc] attacks the player (it is next to them).
func npc_attack(npc: RouteNPC) -> void:
	if player == null or player.stats == null or is_over:
		return
	npc.lunge(player.cell - npc.cell)
	var r := Combat.resolve(npc.stats, player.stats)
	if r.dodged:
		combat_message.emit("You dodge %s." % _the(npc))
		_float(player.global_position, "dodge", Color(0.8, 0.85, 1.0))
	else:
		_learn(npc.stats.kind, "attack")
		_tell_learned()
		player.hp = maxi(0, player.hp - int(r.damage))
		var crit := "Critical! " if r.crit else ""
		combat_message.emit("%s%s hits you with its %s for %d." % [crit, _cap(_the(npc)), npc.stats.attack_name, r.damage])
		_float(player.global_position, ("-%d!" if r.crit else "-%d") % r.damage, Color(1, 0.45, 0.4))
	if combat_hud:
		combat_hud.refresh()
	if player.hp <= 0:
		_killed()


## [param demon] attacks [param target], another character next to it. Enemies that
## can fight strike back. Told in the combat log only if the player can see it.
func demon_attack(demon: RouteNPC, target: RouteNPC) -> void:
	if is_over or target.dead:
		return
	demon.lunge(target.cell - demon.cell)
	var seen := _in_view(target.cell) or _in_view(demon.cell)
	var died := false
	if target.stats == null:
		died = target.take_hit({"damage": maxi(1, target.hp)})
		if seen:
			combat_message.emit("%s strikes down %s." % [_cap(_the(demon)), _the(target)])
	else:
		var r := Combat.resolve(demon.stats, target.stats)
		died = target.take_hit(r)
		if seen:
			if r.dodged:
				combat_message.emit("%s dodges %s." % [_cap(_the(target)), _the(demon)])
				_float(target.global_position, "dodge", Color(0.8, 0.85, 1.0))
			else:
				combat_message.emit("%s hits %s for %d." % [_cap(_the(demon)), _the(target), r.damage])
				_float(target.global_position, "-%d" % r.damage, Color(1, 0.45, 0.4))
	if died:
		DayState.dead[_npc_key(target)] = true
		DayState.npc_hp.erase(_npc_key(target))
		_forget_follower(target.npc_id)
		if seen:
			combat_message.emit("%s falls." % _cap(_the(target)))
		_drop_loot(target, seen)
		_on_npc_died(target)
		return
	# Fighters hit back.
	if target.hostile and not target.hunter and target.stats and target.stats.can_attack() and demon.stats:
		target.face_toward(demon.cell)
		target.lunge(demon.cell - target.cell)
		var back := Combat.resolve(target.stats, demon.stats)
		if seen and not back.dodged:
			combat_message.emit("%s hits %s for %d." % [_cap(_the(target)), _the(demon), back.damage])
		if demon.take_hit(back) and seen:
			combat_message.emit("%s falls." % _cap(_the(demon)))


# --- Loot ---------------------------------------------------------------------

## [param npc] died: its loot falls on its cell (the same every loop). If the player
## saw it, they remember what it drops for the next loops (LoopState.known_loot).
func _drop_loot(npc: RouteNPC, seen: bool) -> void:
	if npc.loot.is_empty():
		return
	var contents := []
	for id in npc.loot:
		contents.append([str(id), int(npc.loot[id])])
	if seen:
		LoopState.known_loot[_npc_key(npc)] = npc.loot.duplicate()
		var names := contents.map(func(e: Array) -> String: return ItemData.describe_count(e[0], e[1]))
		combat_message.emit("%s drops %s." % [_cap(_the(npc)), _and_list(names)])
	_ground().append({"cell": npc.cell, "items": contents})
	_add_pickup(npc.cell, contents)


## What lies on the ground in this area today (DayState.ground).
func _ground() -> Array:
	return DayState.ground.get_or_add(area_key(), [])


## Put back the items lying here today (after leaving and coming back).
func _lay_out_ground_items() -> void:
	var scene := area_key()
	if not DayState.seeded.has(scene):
		# First visit today: the items placed in this area (ItemSpot) are lying there.
		DayState.seeded[scene] = true
		for spot in get_tree().get_nodes_in_group(ItemSpot.GROUP):
			var contents := []
			for id in spot.items:
				contents.append([str(id), int(spot.items[id])])
			if not contents.is_empty():
				_ground().append({"cell": spot.cell(), "items": contents})
	for e: Dictionary in _ground():
		_add_pickup(e.cell, e.items)


func _add_pickup(c: Vector2i, contents: Array) -> void:
	if player == null:
		return
	var p := ItemPickup.new()
	p.name = "Loot"
	p.cell = c
	p.contents = contents
	player.get_parent().add_child(p)
	p.position = player.cell_to_position(c) - Vector2(0, ItemPickup.LIFT)


## The player stepped onto [param c]: pick up whatever lies there.
func _pick_up(c: Vector2i) -> void:
	if inventory == null:
		return
	var ground := _ground()
	for i in range(ground.size() - 1, -1, -1):
		var e: Dictionary = ground[i]
		if e.cell != c:
			continue
		var names := []
		for it: Array in e.items:
			inventory.give(it[0], it[1])
			names.append(ItemData.describe_count(it[0], it[1]))
		ground.remove_at(i)
		combat_message.emit("You pick up %s." % _and_list(names))
	for p in get_tree().get_nodes_in_group(ItemPickup.GROUP):
		if p.cell == c:
			p.remove_from_group(ItemPickup.GROUP)
			p.queue_free()


## "a, b and c".
static func _and_list(names: Array) -> String:
	if names.size() <= 1:
		return "".join(names)
	return ", ".join(names.slice(0, names.size() - 1)) + " and " + str(names[-1])


## True if the player can see [param c] (roughly the screen).
func _in_view(c: Vector2i) -> bool:
	if player == null:
		return false
	var d := (c - player.cell).abs()
	return d.x <= sight_half_extents.x + 4 and d.y <= sight_half_extents.y + 2


## "the skeleton" for creatures, just the name for named characters (Veronica).
func _the(npc: RouteNPC) -> String:
	var n := npc.display_name if npc.display_name else str(npc.npc_id)
	if npc.stats and npc.stats.named:
		return n
	return "the " + n.to_lower()


func _cap(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


## Text floating up from [param at] (world position): damage, "dodge".
func _float(at: Vector2, text: String, col: Color) -> void:
	var host := get_parent() as Node2D
	if host == null:
		return
	var l := Label.new()
	l.text = text
	l.z_index = 40
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.1))
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_font_size_override("font_size", 22)
	host.add_child(l)
	l.global_position = at + Vector2(-12, -96)
	var t := l.create_tween()
	t.tween_property(l, "position:y", l.position.y - 28, 0.8)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.3)
	t.tween_callback(l.queue_free)


func _killed() -> void:
	if is_over:
		return
	is_over = true
	player.input_enabled = false
	combat_message.emit("You die.")
	player_died.emit()
	if auto_restart:
		await get_tree().create_timer(restart_delay).timeout
		restart_loop()


# --- Dialogue, places and followers --------------------------------------------

## E: talk to whoever the player faces, or use the thing they face (or stand on).
func _on_interact(target: Vector2i) -> void:
	if is_over or dialogue == null or dialogue.is_open() or player.moving or not player.input_enabled:
		return
	var npc := npc_at(target)
	if npc and not npc.hostile:
		dialogue.talk_to(npc)
		return
	if npc:
		return
	var thing := interactable_at(target)
	if thing == null:
		thing = interactable_at(player.cell)
	if thing:
		dialogue.talk_to(thing)


## The Interactable on [param cell], or null.
func interactable_at(cell: Vector2i) -> Interactable:
	for n in get_tree().get_nodes_in_group(Interactable.GROUP):
		var it := n as Interactable
		if it and it.is_inside_tree() and it.cell() == cell:
			return it
	return null


func _refresh_interactables() -> void:
	for n in get_tree().get_nodes_in_group(Interactable.GROUP):
		(n as Interactable).refresh()


## Conversations the NPC starts: when the player reaches a place, or blocks them.
func _check_forced_dialogue() -> void:
	if dialogue == null or dialogue.is_open() or is_over or player == null:
		return
	var moved := player.previous_cell != player.cell
	for c: Dictionary in DialogueDB.conversations().values():
		var starts: Array = c.get("starts", [])
		if starts.is_empty():
			continue
		var owner: RouteNPC = null
		for n in npcs():
			if String(n.npc_id) == str(c.get("owner", "")):
				owner = n
		if owner == null:
			continue
		var trigger := false
		var forces := false
		for t: Dictionary in starts:
			match str(t.get("tag", "")):
				"start_reaches":
					trigger = trigger or (moved and place_has(str(t.get("values", {}).get("place", "")), player.cell))
				"start_blocked":
					trigger = trigger or owner.blocked_this_turn
				"start_forces":
					forces = true
		if not trigger:
			continue
		var x := {"tm": self, "npc": owner, "convo": c.get("id", ""), "extra_steps": 0}
		if dialogue.can_start(c, x) and not dialogue.entry_line(c, x).is_empty():
			dialogue.start(c, owner, forces)
			return


## True if [param cell] is part of the place called [param place_name] (PlaceMarker).
func place_has(place_name: String, cell: Vector2i) -> bool:
	for m in get_tree().get_nodes_in_group(PlaceMarker.GROUP):
		if m.is_called(place_name) and m.has_cell(cell):
			return true
	return false


## True if [param npc] is at [param place_name]: a PlaceMarker, or the cell of a note
## on its route with that text (Route Editor notes, e.g. "opens the shop").
func npc_is_at(npc: RouteNPC, place_name: String) -> bool:
	if place_has(place_name, npc.cell):
		return true
	var r := npc.route()
	if r:
		for k in r.notes:
			if PlaceMarker._norm(str(r.notes[k])) == PlaceMarker._norm(place_name) and r.cell_at_step(int(k)) == npc.cell:
				return true
	return false


## [param npc] follows the player from now on, also to other areas (today).
func make_follower(npc: RouteNPC) -> void:
	npc.following = true
	npc.state = RouteNPC.State.FOLLOW
	var e := _follower_entry(npc.npc_id)
	if e.is_empty():
		DayState.followers.append({
			"npc_id": String(npc.npc_id), "display_name": npc.display_name, "color": npc.color,
			"sprite_data_path": npc.sprite_data_path,
			"stats_path": npc.stats.resource_path if npc.stats else "",
			"hp": npc.hp, "origin": _npc_key(npc), "fails_quest": npc.fails_quest,
		})
		e = DayState.followers[-1]
	e["following"] = true


## The follower called [param npc_id] stops following and stays where it is today
## (handed over in dialogue: "takes trinas-dog").
func release_follower(npc_id: StringName, _near: RouteNPC) -> void:
	for npc in npcs():
		if npc.npc_id == npc_id and npc.following:
			npc.following = false
			var e := _follower_entry(npc_id)
			e["following"] = false
			e["scene"] = area_key()
			e["cell"] = npc.cell
			e["hp"] = npc.hp


func _follower_entry(npc_id: StringName) -> Dictionary:
	for e in DayState.followers:
		if e.get("npc_id", "") == String(npc_id):
			return e
	return {}


func _forget_follower(npc_id: StringName) -> void:
	for i in range(DayState.followers.size() - 1, -1, -1):
		if DayState.followers[i].get("npc_id", "") == String(npc_id):
			DayState.followers.remove_at(i)


## NPCs that left this area with the player (or settled elsewhere) aren't here any more.
func _take_away_departed() -> void:
	for npc in all_npcs():
		var key := _npc_key(npc)
		for e in DayState.followers:
			if e.get("origin", "") == key:
				npc.remove_from_group(RouteNPC.GROUP)
				npc.queue_free()
				break


## Followers walk in with the player; ones that settled here are back where they stayed.
func _spawn_followers() -> void:
	if player == null:
		return
	var here := area_key()
	for e in DayState.followers:
		var at := Vector2i.ZERO
		if e.get("following", false):
			if steps_per_action != 1:
				continue  # not on the world map
			at = _free_cell_near(player.cell)
		elif e.get("scene", "") == here:
			at = e.get("cell", Vector2i.ZERO)
		else:
			continue
		var n := RouteNPC.new()
		n.name = str(e.npc_id).to_pascal_case()
		n.npc_id = StringName(e.npc_id)
		n.display_name = e.get("display_name", "")
		n.color = e.get("color", Color.WHITE)
		n.sprite_data_path = e.get("sprite_data_path", "")
		if e.get("stats_path", "") != "":
			n.stats = load(e.stats_path)
		var f := RouteFollower.new()
		f.name = "RouteFollower"
		f.snap_on_ready = false
		n.add_child(f)
		n.cell = at
		player.get_parent().add_child(n)
		n.cell = at
		n.global_position = f.cell_to_global(at)
		n.hp = int(e.get("hp", n.hp))
		n.fails_quest = e.get("fails_quest", "")
		n.following = e.get("following", false)
		n.world = self


func _free_cell_near(c: Vector2i) -> Vector2i:
	for d in [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		var n: Vector2i = c + d
		if npc_can_step(c, n):
			return n
	return c


# --- Sight and enemy movement ----------------------------------------------

## True if [param npc] can see [param target]: in the cone in front of it, within its
## vision range, with nothing blocking sight. It also senses anyone right next to it.
func can_see(npc: RouteNPC, target: Vector2i) -> bool:
	var d := target - npc.cell
	if d == Vector2i.ZERO:
		return false
	if absi(d.x) + absi(d.y) == 1:
		return not _sight_blocked_between(npc.cell, target)
	if not _in_cone(npc, d):
		return false
	return has_line_of_sight(npc.cell, target)


## In the vision cone: within range, in front, at most as far to the side as ahead (90 degrees).
func _in_cone(npc: RouteNPC, d: Vector2i) -> bool:
	if Vector2(d).length() > npc.vision_range + 0.01:
		return false
	var f := npc.facing
	var forward := d.x * f.x + d.y * f.y
	var lateral := absi(d.x * f.y - d.y * f.x)
	return forward >= 1 and lateral <= forward


## Every cell [param npc] can see right now (for showing its vision).
func vision_cells(npc: RouteNPC) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var r := npc.vision_range
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			var c := npc.cell + Vector2i(x, y)
			if player and player.bounds.size != Vector2i.ZERO and not player.bounds.has_point(c):
				continue
			if _in_cone(npc, Vector2i(x, y)) and not _blocks_sight(c) and has_line_of_sight(npc.cell, c):
				out.append(c)
	return out


## True if nothing blocks the straight line from [param a] to [param b].
func has_line_of_sight(a: Vector2i, b: Vector2i) -> bool:
	var pts := _line(a, b)
	for i in range(1, pts.size()):
		if _sight_blocked_between(pts[i - 1], pts[i]):
			return false
		if pts[i] != b and _blocks_sight(pts[i]):
			return false
	return true


## The cells on a straight line from [param a] to [param b] (Bresenham), both included.
func _line(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var d := (b - a).abs()
	var sx := signi(b.x - a.x)
	var sy := signi(b.y - a.y)
	var err := d.x - d.y
	var c := a
	while true:
		out.append(c)
		if c == b:
			break
		var e2 := 2 * err
		if e2 > -d.y:
			err -= d.y
			c.x += sx
		if e2 < d.x:
			err += d.x
			c.y += sy
	return out


func _blocks_sight(c: Vector2i) -> bool:
	for rule in get_tree().get_nodes_in_group(SIGHT_RULES_GROUP):
		if rule.has_method(&"blocks_sight") and rule.blocks_sight(c):
			return true
	for n in get_tree().get_nodes_in_group(BLOCKS_SIGHT_GROUP):
		var p := n as Node2D
		if p and p.visible and Vector2i((p.global_position / Vector2(player.cell_size)).floor()) == c:
			return true
	return false


func _sight_blocked_between(a: Vector2i, b: Vector2i) -> bool:
	for rule in get_tree().get_nodes_in_group(SIGHT_RULES_GROUP):
		if rule.has_method(&"blocks_sight_between") and rule.blocks_sight_between(a, b):
			return true
	return false


## True if the ground lets anyone step from [param a] to [param b]: inside the area, no
## wall, water, rock or solid prop. Ignores who is standing there.
func terrain_allows(a: Vector2i, b: Vector2i) -> bool:
	if player:
		if player.bounds.size != Vector2i.ZERO and not player.bounds.has_point(b):
			return false
		for rule in player.move_rules:
			if rule.is_valid() and rule.call(a, b):
				return false
	return not _solid_at(b)


## True if an NPC may step from [param a] to the neighbouring cell [param b]: inside the
## area, no wall, water or rock (the same rules as the player), nobody standing there.
func npc_can_step(a: Vector2i, b: Vector2i) -> bool:
	if player:
		if player.bounds.size != Vector2i.ZERO and not player.bounds.has_point(b):
			return false
		if b == player.cell:
			return false
		for rule in player.move_rules:
			if rule.is_valid() and rule.call(a, b):
				return false
	return not is_cell_occupied(b)


## The next cell on the shortest way for [param npc] toward [param goal] (the goal may
## be the player's cell). Its own cell if there's no way or the goal is next to it.
## [param through_crowds]: plan as if other NPCs weren't there (only the first step
## must be free).
func next_step(npc: RouteNPC, goal: Vector2i, limit := PATH_SEARCH_LIMIT, through_crowds := false) -> Vector2i:
	var start := npc.cell
	var came := {start: start}
	var queue: Array[Vector2i] = [start]
	var found := false
	var can := func(a: Vector2i, b: Vector2i) -> bool:
		return terrain_allows(a, b) if through_crowds else npc_can_step(a, b)
	while not queue.is_empty() and not found and came.size() < limit:
		var c: Vector2i = queue.pop_front()
		for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var n: Vector2i = c + d
			if came.has(n):
				continue
			# The goal may be someone's cell (the player, or a demon's prey).
			if n == goal and (n == player.cell or terrain_allows(c, n)):
				came[n] = c
				found = true
				break
			if not can.call(c, n):
				continue
			came[n] = c
			queue.append(n)
	if not found:
		return start
	var cur := goal
	while came[cur] != start:
		cur = came[cur]
	return cur if npc_can_step(start, cur) else start


func _die() -> void:
	is_over = true
	if player:
		player.input_enabled = false
	overrun.emit()
	if auto_restart:
		await get_tree().create_timer(restart_delay).timeout
		restart_loop()


## Lock in this loop's knowledge and wake up again.
func restart_loop() -> void:
	loop_ending.emit()
	LoopState.end_loop()
	DayState.reset()
	var home := wake_scene if wake_scene else str(ProjectSettings.get_setting("application/run/main_scene"))
	get_tree().change_scene_to_file(home)


func _unhandled_input(event: InputEvent) -> void:
	# Debug: K skips 10 steps, so a long day can be tested quickly.
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_K:
		if player and player.input_enabled and not player.moving:
			advance(10)
			get_viewport().set_input_as_handled()
