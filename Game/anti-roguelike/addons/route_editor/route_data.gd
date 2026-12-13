@tool
class_name RouteData
extends Resource
## A hand-made movement route: the grid cell a character occupies at every step.
##
## `cells[i]` is where the character stands after world step `i` (step 0 is the
## start of the day). Waiting is the same cell repeated. Because the world is
## identical every loop, this is the whole truth about where someone is when.

enum LoopMode {
	HOLD_AT_END, ## Stay on the last cell once the route runs out.
	REPEAT, ## Start again from the first cell (patrols). Last cell should touch the first.
	PING_PONG, ## Walk back along the route, then forward again.
}

## One cell per step, starting at step 0.
@export var cells: Array[Vector2i] = []:
	set(value):
		cells = value
		emit_changed()

## What happens after the last cell.
@export var loop_mode: LoopMode = LoopMode.HOLD_AT_END:
	set(value):
		loop_mode = value
		emit_changed()

## Allow diagonal moves when checking the route for jumps.
@export var allow_diagonal: bool = true:
	set(value):
		allow_diagonal = value
		emit_changed()

## Optional labels for particular steps, e.g. {12: "opens the shop"}.
## Keys are step numbers (int), values are short descriptions.
@export var notes: Dictionary = {}:
	set(value):
		notes = value
		emit_changed()

## Optional turns: the way the character faces at particular steps, e.g. {7: Vector2i.LEFT}.
## Keys are route steps (indices into `cells`), values are one of the four directions.
## Without one, a character faces the way it last walked.
@export var facings: Dictionary = {}:
	set(value):
		facings = value
		emit_changed()


@export_group("When they're here")
## The first world step this character is in this area: they arrive then, on the route's
## first cell (route step 0 is this step). Lets one person be in different towns at
## different times of day, with a route file for each.
@export var here_from_step := 0:
	set(value):
		here_from_step = maxi(value, 0)
		emit_changed()

## The last world step they're here; -1 = until the end of the day.
@export var here_until_step := -1:
	set(value):
		here_until_step = value
		emit_changed()

## Only here while this is true, written like a dialogue requirement
## ("flag bandits-gone", "quest lost-dog-quest done", "loop >= 2"). Empty = always.
## The Design Editor's export turns it into data the game reads (data/dialogue/dialogue.json).
@export var here_requires := "":
	set(value):
		here_requires = value
		emit_changed()


## True if, by its step window, this character is in the area at world [param step]
## ([member here_requires] is checked by the TurnManager).
func here_at_step(step: int) -> bool:
	return step >= here_from_step and (here_until_step < 0 or step <= here_until_step)


## The route step for a world step: counted from when they arrive.
func route_step(step: int) -> int:
	return step - here_from_step


func length() -> int:
	return cells.size()


func is_empty() -> bool:
	return cells.is_empty()


## Index into `cells` for a given world step, following `loop_mode`.
func index_at_step(step: int) -> int:
	var n := cells.size()
	if n == 0:
		return -1
	if step <= 0 or n == 1:
		return 0
	match loop_mode:
		LoopMode.REPEAT:
			return step % n
		LoopMode.PING_PONG:
			var period := 2 * (n - 1)
			var m := step % period
			return m if m < n else period - m
		_:
			return mini(step, n - 1)


## The cell occupied at a given world step. Returns Vector2i.ZERO for an empty route.
func cell_at_step(step: int) -> Vector2i:
	var i := index_at_step(step)
	return cells[i] if i >= 0 else Vector2i.ZERO


## Note for a step, or "" if none.
func note_at_step(step: int) -> String:
	return str(notes.get(step, ""))


## The turn set for a world step (following `loop_mode`), or Vector2i.ZERO if none.
func facing_at_step(step: int) -> Vector2i:
	var i := index_at_step(step)
	return facings.get(i, Vector2i.ZERO) if i >= 0 else Vector2i.ZERO


## The way the character faces at a world step: the direction of its last move,
## overridden by any turn set on the way. `start` is used before it first moves.
func facing_after(step: int, start: Vector2i = Vector2i.DOWN) -> Vector2i:
	var f := start
	if cells.is_empty():
		return f
	var prev := cell_at_step(0)
	for s in range(0, maxi(step, 0) + 1):
		var c := cell_at_step(s)
		if c != prev:
			f = direction_of(c - prev)
		var turn := facing_at_step(s)
		if turn != Vector2i.ZERO:
			f = turn
		prev = c
	return f


## One of the four directions closest to a move (larger axis wins).
static func direction_of(delta: Vector2i) -> Vector2i:
	if delta == Vector2i.ZERO:
		return Vector2i.ZERO
	if absi(delta.x) >= absi(delta.y):
		return Vector2i(signi(delta.x), 0)
	return Vector2i(0, signi(delta.y))


## A direction as a word ("up", "down", "left", "right").
static func direction_name(d: Vector2i) -> String:
	match d:
		Vector2i.UP: return "up"
		Vector2i.DOWN: return "down"
		Vector2i.LEFT: return "left"
		Vector2i.RIGHT: return "right"
	return str(d)


## Step indices where the character would jump more than one cell
## (or move diagonally when diagonals are off). Empty means the route is valid.
func find_jumps() -> Array[int]:
	var bad: Array[int] = []
	for i in range(1, cells.size()):
		if not is_single_move(cells[i - 1], cells[i], allow_diagonal):
			bad.append(i)
	if loop_mode == LoopMode.REPEAT and cells.size() > 1:
		if not is_single_move(cells[-1], cells[0], allow_diagonal):
			bad.append(cells.size())  # the wrap from last back to first
	return bad


## True if moving a -> b takes at most one step (staying put counts).
static func is_single_move(a: Vector2i, b: Vector2i, diagonal: bool) -> bool:
	var d := (b - a).abs()
	if diagonal:
		return d.x <= 1 and d.y <= 1
	return d.x + d.y <= 1


## Cells walked from `from` to `to`, one per step, excluding `from` and including `to`.
## With diagonals it moves diagonally first, then straight; without, along x first, then y.
static func walk(from: Vector2i, to: Vector2i, diagonal: bool) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var cur := from
	var guard := 0
	while cur != to and guard < 10000:
		var dx := signi(to.x - cur.x)
		var dy := signi(to.y - cur.y)
		if diagonal:
			cur += Vector2i(dx, dy)
		elif dx != 0:
			cur += Vector2i(dx, 0)
		else:
			cur += Vector2i(0, dy)
		out.append(cur)
		guard += 1
	return out


## Plain-text summary, handy for pasting into a wiki page.
func summary(route_path: String = "") -> String:
	var lines: PackedStringArray = []
	if route_path != "":
		lines.append("route_resource: \"%s\"" % route_path)
	lines.append("Route: %d steps, loop mode %s." % [cells.size(), LoopMode.keys()[loop_mode]])
	if not cells.is_empty():
		lines.append("Starts at cell %s, ends at cell %s." % [cells[0], cells[-1]])
	var keys := notes.keys()
	for k in facings.keys():
		if not keys.has(k):
			keys.append(k)
	keys.sort()
	for k in keys:
		var step := int(k)
		var parts: PackedStringArray = []
		if facings.has(k):
			parts.append("faces %s" % direction_name(facings[k]))
		if notes.has(k):
			parts.append(str(notes[k]))
		lines.append("- step %d at cell %s: %s" % [step, cell_at_step(step), "; ".join(parts)])
	return "\n".join(lines)
