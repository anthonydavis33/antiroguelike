class_name PathPreview
extends Node2D
## Loop knowledge: shows where known NPCs will walk next (wiki: knowledge-progression).
##
## For every NPC whose path was learned in an earlier loop, highlight the cells it
## will stand on over the next `steps_ahead` steps, fading out so the step after
## the last is invisible, plus an arrow by the NPC pointing where it goes next.
## Place it below the characters.
##
## For known hostile NPCs it also tints the cells they can see right now (their
## vision cone, wiki: combat), so an experienced player can sneak past.

@export var turn_manager: TurnManager
@export var steps_ahead := 10
## Strongest highlight opacity (the very next cell).
@export var max_alpha := 0.55


func _ready() -> void:
	if turn_manager:
		turn_manager.steps_changed.connect(func(_s: int, _l: int) -> void: queue_redraw())
	queue_redraw()


## The highlighted cells for [param npc] seen from [param step], as
## [{cell, alpha}], nearest first. A cell the NPC waits on appears once, at the
## alpha of its first visit. Empty if the path isn't known.
func preview_for(npc: RouteNPC, step: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not LoopState.knows_path(npc.npc_id) or npc.route() == null or npc.route().is_empty():
		return out
	if npc.state != RouteNPC.State.FOLLOW:
		return out  # off its route (chasing): the route doesn't say where it goes
	var seen := {npc.cell: true}
	for i in range(1, steps_ahead + 1):
		var c := npc.planned_cell(step + i)
		if seen.has(c):
			continue
		seen[c] = true
		# i = 1 is strongest; i = steps_ahead + 1 would be 0.
		out.append({"cell": c, "alpha": max_alpha * (1.0 - float(i) / float(steps_ahead + 1))})
	return out


## The first direction [param npc] will move in, or ZERO if it stays put for the whole preview.
func next_direction(npc: RouteNPC, step: int) -> Vector2i:
	for i in range(1, steps_ahead + 1):
		var d := npc.planned_cell(step + i) - npc.cell
		if d != Vector2i.ZERO:
			return Vector2i(signi(d.x), 0) if absi(d.x) >= absi(d.y) else Vector2i(0, signi(d.y))
	return Vector2i.ZERO


func _draw() -> void:
	if turn_manager == null:
		return
	var step := turn_manager.step
	for npc in turn_manager.npcs():
		if npc.hostile and LoopState.knows_path(npc.npc_id):
			var vsize := npc.follower.grid_cell_size()
			for c in turn_manager.vision_cells(npc):
				var centre := to_local(npc.follower.cell_to_global(c))
				draw_rect(Rect2(centre - vsize / 2.0, vsize), Color(0.95, 0.25, 0.2, 0.16))
	for npc in turn_manager.npcs():
		var size := npc.follower.grid_cell_size()
		for p: Dictionary in preview_for(npc, step):
			var centre := to_local(npc.follower.cell_to_global(p.cell))
			var r := Rect2(centre - size / 2.0 + Vector2(4, 4), size - Vector2(8, 8))
			var col: Color = npc.color
			draw_rect(r, Color(col.lightened(0.55), p.alpha * 0.75))
			draw_rect(r, Color(col.lightened(0.2), p.alpha), false, 3.0)
		var on_route := npc.state == RouteNPC.State.FOLLOW
		var dir := next_direction(npc, step) if on_route and LoopState.knows_path(npc.npc_id) else Vector2i.ZERO
		if dir != Vector2i.ZERO:
			_draw_arrow(to_local(npc.follower.cell_to_global(npc.cell)), Vector2(dir), size, npc.color)


func _draw_arrow(centre: Vector2, dir: Vector2, size: Vector2, col: Color) -> void:
	var tip := centre + dir * (size.x * 0.5 - 2.0)
	var back := tip - dir * 12.0
	var side := Vector2(-dir.y, dir.x) * 8.0
	draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), col.lightened(0.4))
	draw_polyline(PackedVector2Array([tip, back + side, back - side, tip]), Color(0.1, 0.08, 0.1), 1.5)
