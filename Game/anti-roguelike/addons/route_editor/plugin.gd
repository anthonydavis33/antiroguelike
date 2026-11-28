@tool
extends EditorPlugin
## Route Editor: select a character that has a RouteFollower child, turn on Draw,
## and click cells in the 2D view to lay down its route one step at a time.

const RouteDockScript := preload("res://addons/route_editor/route_dock.gd")
const ROUTES_DIR := "res://data/routes"

const COLOR_PATH := Color(0.25, 0.8, 1.0, 0.9)
const COLOR_WRAP := Color(0.25, 0.8, 1.0, 0.4)
const COLOR_DOT := Color(1, 1, 1, 0.9)
const COLOR_WAIT := Color(1.0, 0.75, 0.2, 0.95)
const COLOR_JUMP := Color(1.0, 0.25, 0.25, 1.0)
const COLOR_NOTE := Color(1.0, 0.9, 0.3, 1.0)
const COLOR_GHOST := Color(0.3, 1.0, 0.4, 0.35)
const COLOR_HOVER := Color(1, 1, 1, 0.6)
const COLOR_FACING := Color(1.0, 0.45, 0.85, 1.0)
const LABEL_EVERY := 5

var dock: Control
var follower: RouteFollower
var drawing := false
var preview_step := 0
var hover_cell := Vector2i.ZERO
var hover_valid := false
var _watched_route: RouteData


func _enter_tree() -> void:
	dock = RouteDockScript.new()
	dock.name = "Route Editor"
	dock.set("plugin", self)
	add_control_to_dock(DOCK_SLOT_RIGHT_UL, dock)
	dock.call("refresh")


func _exit_tree() -> void:
	_watch_route(null)
	if dock:
		remove_control_from_docks(dock)
		dock.queue_free()
		dock = null


# --- Selection ---------------------------------------------------------------

func _handles(object: Object) -> bool:
	return object is Node and _find_follower(object as Node) != null


func _edit(object: Object) -> void:
	follower = _find_follower(object as Node) if object is Node else null
	preview_step = 0
	_watch_route(follower.route if follower else null)
	_refresh()


func _make_visible(visible: bool) -> void:
	if not visible:
		follower = null
		drawing = false
		_watch_route(null)
		_refresh()


func _find_follower(node: Node) -> RouteFollower:
	if node == null:
		return null
	if node is RouteFollower:
		return node as RouteFollower
	for child in node.get_children():
		if child is RouteFollower:
			return child as RouteFollower
	return null


func _watch_route(route: RouteData) -> void:
	if _watched_route and _watched_route.changed.is_connected(_on_route_changed):
		_watched_route.changed.disconnect(_on_route_changed)
	_watched_route = route
	if route and not route.changed.is_connected(_on_route_changed):
		route.changed.connect(_on_route_changed)


func _on_route_changed() -> void:
	_refresh()


func _refresh() -> void:
	update_overlays()
	if dock:
		dock.call("refresh")


# --- Viewport input ----------------------------------------------------------

func _canvas_xf() -> Transform2D:
	var vp := EditorInterface.get_editor_viewport_2d()
	return vp.global_canvas_transform if vp else Transform2D.IDENTITY


func _forward_canvas_gui_input(event: InputEvent) -> bool:
	if follower == null:
		return false
	if event is InputEventMouseMotion:
		var global_pos: Vector2 = _canvas_xf().affine_inverse() * (event as InputEventMouseMotion).position
		var cell := follower.global_to_cell(global_pos)
		if not hover_valid or cell != hover_cell:
			hover_cell = cell
			hover_valid = true
			if drawing:
				update_overlays()
		return false
	if not drawing:
		return false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if not mb.pressed:
			return mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT
		var cell := follower.global_to_cell(_canvas_xf().affine_inverse() * mb.position)
		if mb.button_index == MOUSE_BUTTON_LEFT:
			extend_to(cell)
			return true
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			remove_last()
			return true
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
			set_drawing(false)
			return true
		# Arrow keys while drawing: turn to face that way at the last step.
		var arrows := {KEY_UP: Vector2i.UP, KEY_DOWN: Vector2i.DOWN, KEY_LEFT: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT}
		if k.pressed and not k.echo and arrows.has(k.keycode) and follower.route and not follower.route.is_empty():
			preview_step = follower.route.length() - 1
			set_facing(arrows[k.keycode])
			return true
	return false


# --- Editing actions (called by the dock and by viewport clicks) -------------

func create_route() -> RouteData:
	if follower == null:
		return null
	DirAccess.make_dir_recursive_absolute(ROUTES_DIR)
	var root := EditorInterface.get_edited_scene_root()
	var scene_name: String = str(root.name) if root else "scene"
	var base: String = scene_name.to_snake_case() + "__" + str(follower.get_parent().name).to_snake_case()
	var path := "%s/%s.tres" % [ROUTES_DIR, base]
	var n := 2
	while ResourceLoader.exists(path):
		path = "%s/%s_%d.tres" % [ROUTES_DIR, base, n]
		n += 1
	var route := RouteData.new()
	var err := ResourceSaver.save(route, path)
	if err != OK:
		push_error("Route Editor: could not save %s (error %d)" % [path, err])
		return null
	route = load(path) as RouteData
	var ur := get_undo_redo()
	ur.create_action("Create route")
	ur.add_do_property(follower, "route", route)
	ur.add_undo_property(follower, "route", follower.route)
	ur.add_do_method(self, "_on_follower_route_set")
	ur.add_undo_method(self, "_on_follower_route_set")
	ur.commit_action()
	EditorInterface.get_resource_filesystem().scan()
	return route


func _on_follower_route_set() -> void:
	_watch_route(follower.route if follower else null)
	_refresh()


func _route() -> RouteData:
	if follower == null:
		return null
	if follower.route == null:
		return create_route()
	return follower.route


func set_drawing(on: bool) -> void:
	drawing = on and follower != null
	if drawing and follower and follower.route == null:
		create_route()
	_refresh()


func extend_to(cell: Vector2i) -> void:
	var route := _route()
	if route == null:
		return
	var cells: Array[Vector2i] = route.cells.duplicate()
	if cells.is_empty():
		cells.append(follower.current_cell())
	var walked := RouteData.walk(cells[-1], cell, route.allow_diagonal)
	if walked.is_empty():
		cells.append(cell)  # clicked the end cell again: wait one step
	else:
		cells.append_array(walked)
	_commit_cells(route, cells, "Extend route")
	preview_step = cells.size() - 1


func add_wait(steps: int) -> void:
	var route := _route()
	if route == null:
		return
	var cells: Array[Vector2i] = route.cells.duplicate()
	if cells.is_empty():
		cells.append(follower.current_cell())
	for i in steps:
		cells.append(cells[-1])
	_commit_cells(route, cells, "Add wait")
	preview_step = cells.size() - 1


func remove_last() -> void:
	var route := _route()
	if route == null or route.is_empty():
		return
	var cells: Array[Vector2i] = route.cells.duplicate()
	cells.remove_at(cells.size() - 1)
	var facings: Dictionary = route.facings.duplicate()
	facings.erase(cells.size())  # a turn on the removed step goes with it
	_commit_properties(route, {"cells": cells, "facings": facings}, "Remove last route step")
	preview_step = mini(preview_step, maxi(cells.size() - 1, 0))


func clear_route() -> void:
	var route := _route()
	if route == null:
		return
	var empty: Array[Vector2i] = []
	_commit_properties(route, {"cells": empty, "facings": {}}, "Clear route")
	preview_step = 0


## Turn to face `direction` at the previewed step. Vector2i.ZERO removes the turn.
func set_facing(direction: Vector2i) -> void:
	var route := _route()
	if route == null or route.is_empty():
		return
	var index := route.index_at_step(preview_step)
	var facings: Dictionary = route.facings.duplicate()
	if direction == Vector2i.ZERO:
		facings.erase(index)
	else:
		facings[index] = direction
	_commit_property(route, "facings", facings, "Set route facing")


func set_loop_mode(mode: int) -> void:
	_commit_property(_route(), "loop_mode", mode, "Set route loop mode")


func set_diagonal(on: bool) -> void:
	_commit_property(_route(), "allow_diagonal", on, "Toggle route diagonals")


func set_note(text: String) -> void:
	var route := _route()
	if route == null:
		return
	var notes: Dictionary = route.notes.duplicate()
	if text.strip_edges() == "":
		notes.erase(preview_step)
	else:
		notes[preview_step] = text.strip_edges()
	_commit_property(route, "notes", notes, "Set route note")


func set_preview_step(step: int) -> void:
	preview_step = maxi(step, 0)
	update_overlays()
	if dock:
		dock.call("refresh_info")


func copy_summary() -> String:
	var route := follower.route if follower else null
	if route == null:
		return ""
	var text := route.summary(route.resource_path)
	DisplayServer.clipboard_set(text)
	return text


func _commit_cells(route: RouteData, cells: Array[Vector2i], action: String) -> void:
	_commit_property(route, "cells", cells, action)


func _commit_property(route: RouteData, prop: String, value: Variant, action: String) -> void:
	_commit_properties(route, {prop: value}, action)


func _commit_properties(route: RouteData, values: Dictionary, action: String) -> void:
	if route == null:
		return
	var ur := get_undo_redo()
	ur.create_action(action, UndoRedo.MERGE_DISABLE, route)
	for prop: String in values:
		ur.add_do_property(route, prop, values[prop])
		ur.add_undo_property(route, prop, route.get(prop))
	ur.add_do_method(self, "_save_route", route)
	ur.add_undo_method(self, "_save_route", route)
	ur.commit_action()


## Routes are external .tres files; save after every change so nothing is lost.
func _save_route(route: RouteData) -> void:
	if route and route.resource_path.begins_with("res://") and not route.resource_path.contains("::"):
		ResourceSaver.save(route, route.resource_path)
	if follower:
		follower.update_configuration_warnings()
	_refresh()


# --- Overlay -------------------------------------------------------------------

func _cell_rect(xf: Transform2D, cell: Vector2i, shrink: float = 0.0) -> Rect2:
	var center := xf * follower.cell_to_global(cell)
	var size := follower.grid_cell_size() * xf.get_scale() * (1.0 - shrink)
	return Rect2(center - size / 2.0, size)


func _forward_canvas_draw_over_viewport(overlay: Control) -> void:
	if follower == null:
		return
	var xf := _canvas_xf()
	var font := ThemeDB.fallback_font
	var route := follower.route

	if drawing and hover_valid:
		overlay.draw_rect(_cell_rect(xf, hover_cell), COLOR_HOVER, false, 2.0)

	if route == null or route.is_empty():
		if drawing:
			overlay.draw_string(font, Vector2(16, 32), "Route Editor: click a cell to start the route here", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, COLOR_HOVER)
		return

	var cells := route.cells
	var pts := PackedVector2Array()
	for c in cells:
		pts.append(xf * follower.cell_to_global(c))

	if pts.size() > 1:
		overlay.draw_polyline(pts, COLOR_PATH, 2.0, true)
	if route.loop_mode == RouteData.LoopMode.REPEAT and pts.size() > 1:
		overlay.draw_dashed_line(pts[-1], pts[0], COLOR_WRAP, 2.0, 6.0)

	var jumps := route.find_jumps()
	for jump in jumps:
		if jump < pts.size():
			overlay.draw_line(pts[jump - 1], pts[jump], COLOR_JUMP, 3.0)

	# Dots and step labels, one per run of identical cells.
	var i := 0
	while i < cells.size():
		var j := i
		while j + 1 < cells.size() and cells[j + 1] == cells[i]:
			j += 1
		var p := pts[i]
		var is_wait := j > i
		overlay.draw_circle(p, 5.0 if is_wait else 3.0, COLOR_WAIT if is_wait else COLOR_DOT)
		var show_label := is_wait or i == 0 or j == cells.size() - 1 or i % LABEL_EVERY == 0
		if show_label:
			var label := str(i) if not is_wait else "%d-%d" % [i, j]
			overlay.draw_string(font, p + Vector2(6, -6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, COLOR_WAIT if is_wait else COLOR_DOT)
		i = j + 1

	for k in route.notes.keys():
		var step := int(k)
		var p2 := xf * follower.cell_to_global(route.cell_at_step(step))
		overlay.draw_rect(Rect2(p2 + Vector2(-4, 8), Vector2(8, 8)), COLOR_NOTE)
		overlay.draw_string(font, p2 + Vector2(8, 18), str(route.notes[k]), HORIZONTAL_ALIGNMENT_LEFT, 220, 11, COLOR_NOTE)

	# Turns: a pink arrow on the cell, pointing the way the character turns.
	var unit := follower.grid_cell_size() * xf.get_scale()
	for k in route.facings.keys():
		var idx := int(k)
		if idx < cells.size():
			_draw_arrow(overlay, xf * follower.cell_to_global(cells[idx]), route.facings[k], unit.x * 0.3, COLOR_FACING)

	var ghost := route.cell_at_step(preview_step)
	overlay.draw_rect(_cell_rect(xf, ghost, 0.15), COLOR_GHOST, true)
	overlay.draw_rect(_cell_rect(xf, ghost, 0.15), COLOR_GHOST.lightened(0.4), false, 2.0)
	# Which way the character faces at the previewed step.
	var start := Vector2i.DOWN
	var body := follower.get_parent()
	if body and "start_facing" in body:
		start = body.get("start_facing")
	_draw_arrow(overlay, xf * follower.cell_to_global(ghost), route.facing_after(preview_step, start), unit.x * 0.42, COLOR_GHOST.lightened(0.6))


func _draw_arrow(overlay: Control, center: Vector2, direction: Vector2i, length: float, color: Color) -> void:
	if direction == Vector2i.ZERO:
		return
	var d := Vector2(direction).normalized()
	var tip := center + d * length
	var side := Vector2(-d.y, d.x) * length * 0.35
	overlay.draw_line(center, tip, color, 3.0)
	overlay.draw_colored_polygon(PackedVector2Array([tip + d * 4.0, tip - d * length * 0.35 + side, tip - d * length * 0.35 - side]), color)
