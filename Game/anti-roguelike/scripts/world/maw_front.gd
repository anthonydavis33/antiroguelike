class_name MawFront
extends Resource
## Where the Maw is on the world map and how fast its demons spread across the world
## after the catastrophe (wiki: the-maw, the-catastrophe). The journey is faked from
## this data: nobody walks the world map. The front leaves the Maw at the catastrophe
## and covers [member steps_per_tile] steps per world-map tile, so the further an
## area is from the Maw, the later its demons come. They also come from the Maw's side.
##
## All numbers are placeholders until the world is laid out and the timing is tuned.

const PATH := "res://data/world/maw_front.tres"

## The Maw's world-map tile. It may lie off the drawn map (beyond the mountains).
@export var maw_cell := Vector2i(9, -3)
## Steps the front needs to cross one world-map tile.
@export var steps_per_tile := 2
## Steps from the front reaching an area's tile to the demons reaching the player
## there (if they stand still).
@export var walk_in_steps := 6
## Steps from the demons reaching the player to the overrun (death).
@export var fight_steps := 10
## The world-map tile of each area at player level (TurnManager.location_id -> tile).
## Must match the world map's places (a test checks).
@export var area_tiles := {
	"starting-town": Vector2i(4, 4),
	"first-cave": Vector2i(5, 1),
}

static var _cached: MawFront


## The game's Maw data, or null if the file is missing.
static func get_default() -> MawFront:
	if _cached == null and ResourceLoader.exists(PATH):
		_cached = load(PATH)
	return _cached


## World-map tiles between [param tile] and the Maw (walking, no diagonals).
func tiles_from_maw(tile: Vector2i) -> int:
	var d := (maw_cell - tile).abs()
	return d.x + d.y


## Steps after the catastrophe until the demons reach the player on [param tile].
func arrive_steps(tile: Vector2i) -> int:
	return tiles_from_maw(tile) * steps_per_tile + walk_in_steps


## Steps after the catastrophe until the overrun on [param tile].
func overrun_steps(tile: Vector2i) -> int:
	return arrive_steps(tile) + fight_steps


## The way to the Maw from [param tile], in area directions (up = north).
func direction(tile: Vector2i) -> Vector2:
	return Vector2(maw_cell - tile).normalized()


## "north-east" and so on, for [param dir].
static func compass(dir: Vector2) -> String:
	if dir == Vector2.ZERO:
		return "every side"
	var names := ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"]
	return names[posmod(roundi(dir.angle() / (PI / 4.0)), 8)]
