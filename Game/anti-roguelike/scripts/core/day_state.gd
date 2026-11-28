class_name DayState
extends RefCounted
## What carries over between areas within ONE day (one loop): the clock, and where
## the player is arriving. Wiped when the loop restarts (unlike LoopState, which is
## the knowledge kept across loops).
##
## Static, so it lives across scene changes without an autoload.

## Steps spent today. Each area's TurnManager picks the clock up from here.
static var step := 0
## Id of the doorway the player is arriving through (AreaExit.id, or a WorldMap
## place id). Empty = the player woke up here (start of the day, or a scene run on
## its own from the editor).
static var arrival: StringName = &""
## The player's hit points today. -1 = full (not hurt yet).
static var player_hp := -1
## Hit points of hurt NPCs today, by key (see npc_key). Missing = full.
static var npc_hp := {}
## NPCs killed today, by key. They stay dead if the player leaves and comes back.
static var dead := {}


## Key for remembering an NPC today: its scene and id, so two areas can reuse an id.
static func npc_key(scene_path: String, npc_id: StringName) -> String:
	return "%s::%s" % [scene_path, npc_id]


## Start a new day (loop restart, new game, tests).
static func reset() -> void:
	step = 0
	arrival = &""
	player_hp = -1
	npc_hp.clear()
	dead.clear()
