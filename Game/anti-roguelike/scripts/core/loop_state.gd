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


## The step meter is hidden until the second loop (see the wiki's time-loop page).
static func step_meter_visible() -> bool:
	return loop_number >= 2


static func knows_path(npc_id: StringName) -> bool:
	return known_paths.has(npc_id)


static func mark_seen(npc_id: StringName) -> void:
	seen_this_loop[npc_id] = true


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
