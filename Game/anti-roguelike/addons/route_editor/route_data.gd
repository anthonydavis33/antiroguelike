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
	keys.sort()
	for k in keys:
		var step := int(k)
		lines.append("- step %d at cell %s: %s" % [step, cell_at_step(step), notes[k]])
	return "\n".join(lines)
