class_name LoopState
extends RefCounted
## What survives the time loop. Everything else (the scene, items, gold, equipment)
## is rebuilt when the day restarts; only this knowledge carries over.
##
## Static, so it lives across scene reloads without an autoload.
## Saving it to disk comes later.

## 1 on the very first day, 2 after the first death, and so on.
static var loop_number := 1
## NPC ids whose walking path the player has learned in an earlier loop.
static var known_paths := {}
## NPC ids seen during the current loop. Becomes known when the loop ends.
static var seen_this_loop := {}
## What the player has learned about each kind of enemy or NPC by fighting it, by
## CombatStats.kind: {"hp": true, "defense": true, "attack": true,
## "weak": {type: true}, "immune": {type: true}}. Learned at once and kept forever
## (GDD: an enemy's stats are revealed by fighting it).
static var known_stats := {}

# --- Dialogue knowledge, kept forever (GDD: the dialogue that's been said carries over) ---
## Lines heard in any loop ("conversation#line"): free to read again.
static var heard := {}
## Choices picked in any loop ("conversation#line#choice words"). Others show "?".
static var chosen := {}
## Facts learned (player learns x), NPC ids talked to, flags set "forever".
static var facts := {}
static var met := {}
static var flags := {}
## Quests finished in any loop.
static var quests_done := {}
## Areas visited (wiki location ids, e.g. first-cave).
static var visited := {}
## What each character drops when it dies, once the player has seen it drop
## (GDD: on loop 2 you see what they drop): {DayState npc key: {item id: count}}.
static var known_loot := {}

# --- Codex (wiki: knowledge-progression) ---
## Kinds of creature seen (CombatStats.kind): their codex page is open.
static var seen_kinds := {}
## Items held at least once (item id): their codex page is open.
static var items_known := {}
## Codex pages opened by events rather than visits, e.g. "the-maw" once the
## catastrophe has been seen.
static var unlocked := {}
## What each codex page said when the player last read it (page id: signature), so
## pages with something new can be marked.
static var codex_read := {}
## Notes written in the codex by dialogue or books: {fact id: words}.
static var notes := {}
## Books read in any loop (item id): reading one again costs no step.
static var read := {}


## The step meter is hidden until the second loop (see the wiki's time-loop page).
static func step_meter_visible() -> bool:
	return loop_number >= 2


static func knows_path(npc_id: StringName) -> bool:
	return known_paths.has(npc_id)


static func mark_seen(npc_id: StringName) -> void:
	seen_this_loop[npc_id] = true


static func knows_stat(kind: StringName, what: String) -> bool:
	return known_stats.get(kind, {}).has(what)


## Remember [param what] ("hp", "defense", "attack") about [param kind]. With
## [param detail], files it under that: learn("skeleton", "weak", &"bludgeoning").
static func learn(kind: StringName, what: String, detail: StringName = &"") -> bool:
	if kind == &"":
		return false
	var k: Dictionary = known_stats.get_or_add(kind, {})
	if detail == &"":
		if k.has(what):
			return false
		k[what] = true
		return true
	var sub: Dictionary = k.get_or_add(what, {})
	if sub.has(detail):
		return false
	sub[detail] = true
	return true


## Called when the player dies: lock in this loop's knowledge and start the next day.
static func end_loop() -> void:
	for id in seen_this_loop:
		known_paths[id] = true
	seen_this_loop.clear()
	loop_number += 1


## Forget everything (new game, tests).
static func reset() -> void:
	loop_number = 1
	known_paths.clear()
	seen_this_loop.clear()
	known_stats.clear()
	for d in [heard, chosen, facts, met, flags, quests_done, visited, known_loot, seen_kinds, items_known, unlocked, codex_read, notes, read]:
		d.clear()
