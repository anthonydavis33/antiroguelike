class_name DialogueRules
extends RefCounted
## What dialogue requirements mean in the game, and what effects do
## (wiki: templates/pitches/dialogue-tags.md). Everything is checked against
## LoopState (kept forever) and DayState (today).
##
## A context is a Dictionary: {"tm": TurnManager, "npc": RouteNPC (the speaker, may be
## null), "convo": conversation id, "extra_steps": int (effects add to it)}.

## Cells counted as "nearby" (either way).
const NEARBY := 3


# --- Requirements ------------------------------------------------------------

## True if every expression in [param exprs] is met (several rows = and).
static func check_all(exprs: Array, ctx: Dictionary) -> bool:
	for e in exprs:
		if not check_expr(e, ctx):
			return false
	return true


## One expression: terms joined by and / or ("and" binds tighter than "or").
static func check_expr(expr: Dictionary, ctx: Dictionary) -> bool:
	if expr.has("raw"):
		return false
	var terms: Array = expr.get("terms", [])
	if terms.is_empty():
		return true
	var ops: Array = expr.get("ops", [])
	var any_group := false
	var group := true
	for i in terms.size():
		if i > 0 and str(ops[i - 1] if i - 1 < ops.size() else "and") == "or":
			any_group = any_group or group
			group = true
		group = group and check_term(terms[i], ctx)
	return any_group or group


static func check_term(term: Dictionary, ctx: Dictionary) -> bool:
	var ok := _term(term, ctx)
	return not ok if term.get("not", false) else ok


static func _term(term: Dictionary, ctx: Dictionary) -> bool:
	var v: Dictionary = term.get("values", {})
	var tm: TurnManager = ctx.get("tm")
	match str(term.get("tag", "")):
		"heard":
			return LoopState.heard.has(_ref(v))
		"heard_this_loop":
			return DayState.heard.has(_ref(v))
		"chose":
			return LoopState.chosen.has(_ref(v) + "#" + str(v.get("words", "")))
		"chose_this_loop":
			return DayState.chosen.has(_ref(v) + "#" + str(v.get("words", "")))
		"knows":
			return LoopState.facts.has(str(v.get("fact", "")))
		"met":
			return LoopState.met.has(str(v.get("npc", "")))
		"met_this_loop":
			return DayState.met.has(str(v.get("npc", "")))
		"seen":
			var what := str(v.get("what", ""))
			var id := what.replace("-", "_")
			return LoopState.known_paths.has(StringName(id)) or LoopState.seen_this_loop.has(StringName(id)) \
				or LoopState.visited.has(what)
		"talked":
			return int(DayState.talked.get(str(v.get("npc", "")), 0)) >= int(v.get("n", 0))
		"loop":
			return _cmp(LoopState.loop_number, str(v.get("cmp", ">=")), int(v.get("n", 0)))
		"step":
			var s := tm.step if tm else DayState.step
			return s >= int(v.get("from", 0)) and s <= int(v.get("to", 0))
		"steps_left":
			return tm != null and _cmp(tm.steps_left(), str(v.get("cmp", "<=")), int(v.get("n", 0)))
		"after_catastrophe":
			return tm != null and tm.catastrophe_happened
		"stat", "base_stat":
			var st := _player_stats(tm)
			return st != null and _cmp(int(st.get(str(v.get("stat", "strength")))), str(v.get("cmp", ">=")), int(v.get("n", 0)))
		"hp":
			return tm != null and tm.player != null and _cmp(tm.player.hp, str(v.get("cmp", ">=")), int(v.get("n", 0)))
		"hp_full":
			var st2 := _player_stats(tm)
			return st2 != null and tm.player.hp >= st2.max_hp
		"hp_half":
			var st3 := _player_stats(tm)
			return st3 != null and tm.player.hp * 2 < st3.max_hp
		"has":
			return int(DayState.items.get(str(v.get("item", "")), 0)) > 0
		"wearing", "holding":
			return DayState.equipped.values().has(str(v.get("item", "")))
		"has_n":
			return int(DayState.items.get(str(v.get("item", "")), 0)) >= int(v.get("n", 1))
		"quest_state":
			return quest_state(str(v.get("quest", ""))) == str(v.get("state", ""))
		"quest_stage":
			return DayState.quests.get(str(v.get("quest", "")), {}).get("stage", "") == str(v.get("stage", ""))
		"quest_done_ever":
			return LoopState.quests_done.has(str(v.get("quest", "")))
		"npc_at":
			var npc: RouteNPC = ctx.get("npc") as RouteNPC
			return npc != null and tm != null and tm.npc_is_at(npc, str(v.get("place", "")))
		"npc_hurt":
			var n2: RouteNPC = ctx.get("npc") as RouteNPC
			return n2 != null and n2.stats != null and n2.hp < n2.stats.max_hp
		"npc_mood":
			var n3: RouteNPC = ctx.get("npc") as RouteNPC
			return n3 != null and str(DayState.moods.get(String(n3.npc_id), "")) == str(v.get("mood", ""))
		"dead":
			var who := ":" + str(v.get("npc", ""))
			for key: String in DayState.dead:
				if key.ends_with(who):
					return true
			return false
		"nearby":
			if tm == null or tm.player == null:
				return false
			for n in tm.npcs():
				if String(n.npc_id) == str(v.get("npc", "")):
					var d := (n.cell - tm.player.cell).abs()
					return maxi(d.x, d.y) <= NEARBY
			return false
		"flag":
			var f := str(v.get("flag", ""))
			return DayState.flags.has(f) or LoopState.flags.has(f)
	push_warning("Dialogue: requirement '%s' isn't supported yet; treated as not met." % term.get("tag"))
	return false


static func _ref(v: Dictionary) -> String:
	var r: Dictionary = v.get("ref", {})
	return "%s#%s" % [r.get("file", ""), r.get("line", "")]


static func _cmp(a: int, op: String, b: int) -> bool:
	match op:
		">=": return a >= b
		"<=": return a <= b
		">": return a > b
		"<": return a < b
		"=": return a == b
	return false


static func _player_stats(tm: TurnManager) -> CombatStats:
	return tm.player.stats if tm and tm.player else null


## "not started", "started", "done" or "failed" (today).
static func quest_state(quest_id: String) -> String:
	return str(DayState.quests.get(quest_id, {}).get("state", "not started"))


# --- Effects -----------------------------------------------------------------

## Do [param term]. Returns a short line for the log ("" for none).
static func apply(term: Dictionary, ctx: Dictionary) -> String:
	var v: Dictionary = term.get("values", {})
	var tm: TurnManager = ctx.get("tm")
	var npc: RouteNPC = ctx.get("npc") as RouteNPC
	match str(term.get("tag", "")):
		"starts_quest":
			var q := str(v.get("quest", ""))
			if quest_state(q) == "not started":
				DayState.quests[q] = {"state": "started", "stage": ""}
				return "New quest: %s" % DialogueDB.quest_name(q)
		"quest_to_stage":
			var q2 := str(v.get("quest", ""))
			var entry: Dictionary = DayState.quests.get_or_add(q2, {"state": "started", "stage": ""})
			entry["stage"] = str(v.get("stage", ""))
		"ends_quest":
			var q3 := str(v.get("quest", ""))
			var how := str(v.get("how", "done"))
			DayState.quests[q3] = {"state": how, "stage": DayState.quests.get(q3, {}).get("stage", "")}
			if how == "done":
				LoopState.quests_done[q3] = true
				return "Quest complete: %s" % DialogueDB.quest_name(q3)
			return "Quest failed: %s" % DialogueDB.quest_name(q3)
		"gives", "gives_n":
			var item := str(v.get("item", ""))
			if tm and tm.inventory:
				tm.inventory.give(item, int(v.get("n", 1)))
			else:
				DayState.items[item] = int(DayState.items.get(item, 0)) + int(v.get("n", 1))
		"takes", "takes_n":
			var item2 := str(v.get("item", ""))
			DayState.items[item2] = maxi(0, int(DayState.items.get(item2, 0)) - int(v.get("n", 1)))
			if DayState.items[item2] == 0:
				DayState.items.erase(item2)
			# An item named after a follower (trinas-dog) is that follower: it stays here.
			if tm:
				tm.release_follower(StringName(item2.replace("-", "_")), npc)
		"learns":
			LoopState.facts[str(v.get("fact", ""))] = true
		"teaches_weakness", "teaches_immunity", "teaches_stats", "teaches_path", "teaches_place", "codex_note":
			# Knowledge from a conversation: kept forever and put in the codex.
			var what: String = {"teaches_weakness": "weak", "teaches_immunity": "immune", "teaches_stats": "stats",
				"teaches_path": "path", "teaches_place": "place", "codex_note": "note"}[str(term.tag)]
			var a := str(v.get("npc", v.get("place", v.get("fact", ""))))
			var b := str(v.get("type", v.get("text", "")))
			if tm:
				tm.teach(what, a, b)
			else:
				return Codex.teach(what, a, b)
		"opens":
			var r: Dictionary = v.get("ref", {})
			LoopState.flags["opened:%s#%s" % [r.get("file", ""), r.get("line", "")]] = true
		"set_flag":
			DayState.flags[str(v.get("flag", ""))] = true
		"set_flag_forever":
			LoopState.flags[str(v.get("flag", ""))] = true
		"clear_flag":
			DayState.flags.erase(str(v.get("flag", "")))
			LoopState.flags.erase(str(v.get("flag", "")))
		"set_mood":
			if npc:
				DayState.moods[String(npc.npc_id)] = str(v.get("mood", ""))
		"follows":
			if tm and npc:
				tm.make_follower(npc)
		"hostile":
			if npc:
				npc.hostile = true
		"heal":
			if tm and tm.player and tm.player.stats:
				tm.player.hp = mini(tm.player.stats.max_hp, tm.player.hp + int(v.get("n", 0)))
		"hurt":
			if tm and tm.player:
				tm.player.hp = maxi(1, tm.player.hp - int(v.get("n", 0)))
		"costs_steps":
			ctx["extra_steps"] = int(ctx.get("extra_steps", 0)) + int(v.get("n", 0))
		_:
			push_warning("Dialogue: effect '%s' isn't supported yet." % term.get("tag"))
	return ""


# --- Text ----------------------------------------------------------------------

## The words for a speaker row, picking a version by loop / time of day / visit.
static func text_for(line: Dictionary, speaker: Dictionary, heard_today: bool, ctx: Dictionary) -> String:
	var text := str(speaker.get("text", ""))
	if heard_today and line.has("again"):
		return str(line["again"])
	if not heard_today and line.has("first time"):
		text = str(line["first time"])
	var by_loop: Array = line.get("by loop", [])
	if not by_loop.is_empty():
		var best := ""
		for v: Dictionary in by_loop:
			var when := str(v.get("when", "")).strip_edges()
			var n := int(when.trim_suffix("+"))
			if (when.ends_with("+") and LoopState.loop_number >= n) or LoopState.loop_number == n:
				best = str(v.get("text", ""))
		if best == "" and LoopState.loop_number > 0:
			best = str(by_loop[-1].get("text", ""))  # the last one repeats
		text = best if best != "" else text
	var by_step: Array = line.get("by step", [])
	var tm: TurnManager = ctx.get("tm")
	for v: Dictionary in by_step:
		var parts := str(v.get("when", "")).replace("–", "-").split("-")
		if parts.size() == 2 and tm and tm.step >= int(parts[0]) and tm.step <= int(parts[1]):
			text = str(v.get("text", ""))
	return text
