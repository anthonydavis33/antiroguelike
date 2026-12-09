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
## The world-map tile the player went into, when it has no area of its own and uses
## its terrain's shared base area (WorldMap.wild_areas). (-1, -1) = none.
static var wild_tile := Vector2i(-1, -1)
## The player's hit points today. -1 = full (not hurt yet).
static var player_hp := -1
## The player's mana today. -1 = full.
static var player_mana := -1
## Spells learned today (from spellbooks): {spell id: true}.
static var spells := {}
## Areas whose placed items (ItemSpot) have been laid out today: {scene path: true}.
static var seeded := {}
## Hit points of hurt NPCs today, by key (see npc_key). Missing = full.
static var npc_hp := {}
## NPCs killed today, by key. They stay dead if the player leaves and comes back.
static var dead := {}

# --- Dialogue and quests (wiki: dialogue templates; lost-dog-quest) ---
## Lines heard today ("conversation#line"), choices picked today ("conversation#line#choice").
static var heard := {}
static var chosen := {}
## NPC ids talked to today, and how many conversations with each.
static var met := {}
static var talked := {}
## Flags set by dialogue for today (sets flag x).
static var flags := {}
## Quests today: {quest id: {"state": "started"|"done"|"failed", "stage": ""}}.
static var quests := {}
## Items carried today: {item id: count} (ids are data/items file names, or a quest
## item such as "trinas-dog"). Equipped items are counted here too.
static var items := {}
## What's equipped today: {slot: item id} (ItemData.SLOTS).
static var equipped := {}
## Items lying on the ground today, by area: {scene path: [{item, count, cell}]}.
## Loot stays where it dropped if the player leaves and comes back.
static var ground := {}
## True once the player has been given today's starting kit (the torch).
static var kit_given := false
## Moods set by dialogue: {npc id: mood}.
static var moods := {}
## Conversations and lines marked "once" that were used today.
static var once := {}
## NPCs that left their area with the player or settled somewhere else today:
## [{npc_id, display_name, color, sprite_data_path, stats_path, hp, following,
##   scene, cell, origin}]. "origin" is the DayState key of the original NPC.
static var followers: Array[Dictionary] = []


## Key for remembering an NPC today: its scene and id, so two areas can reuse an id.
static func npc_key(scene_path: String, npc_id: StringName) -> String:
	return "%s::%s" % [scene_path, npc_id]


## Start a new day (loop restart, new game, tests).
static func reset() -> void:
	step = 0
	arrival = &""
	wild_tile = Vector2i(-1, -1)
	player_hp = -1
	player_mana = -1
	spells.clear()
	seeded.clear()
	npc_hp.clear()
	dead.clear()
	for d in [heard, chosen, met, talked, flags, quests, items, equipped, ground, moods, once]:
		d.clear()
	kit_given = false
	followers.clear()
