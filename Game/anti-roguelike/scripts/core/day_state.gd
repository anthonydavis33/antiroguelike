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


## Start a new day (loop restart, new game, tests).
static func reset() -> void:
	step = 0
	arrival = &""
