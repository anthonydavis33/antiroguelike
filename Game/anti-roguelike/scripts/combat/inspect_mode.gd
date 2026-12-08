class_name InspectMode
extends Node2D
## Looking at things (wiki: knowledge-progression; GDD: "inspect people and monsters
## and most anything to get a description of it. The stats and information should be
## visible as you gain that knowledge, to include vulnerabilities and immunities").
##
## L (or a right click) starts looking; it costs no steps and the world waits.
## Arrows / WASD or the mouse move the cursor, Tab jumps to the next thing in view,
## L / Esc / Q / right click stops. A panel describes what's under the cursor:
##   - a character or monster: its description, and its numbers as far as the player
##     has learned them (LoopState.known_stats: "?" until then), what it drops
##     (LoopState.known_loot) and whether its path is known;
##   - Seth himself: all his numbers;
##   - items on the ground: what each one is and does;
##   - props (metadata inspect_name / inspect_text on the prop scene), ways out
##     (AreaExit) and named places with a description (PlaceMarker).
## Placeholder look.

const CURSOR_COLOR := Color(1.0, 0.92, 0.55)
const PANEL_WIDTH := 380.0
const TEXT := Color(0.95, 0.92, 0.85)
const DIM := Color(0.62, 0.6, 0.58)
const GOLD := Color(0.85, 0.72, 0.45)
const GOOD := Color(0.55, 0.95, 0.55)
const BAD := Color(1.0, 0.55, 0.45)

var turn_manager: TurnManager
var target := Vector2i.ZERO
var _layer: CanvasLayer
var _panel: PanelContainer
var _rows: VBoxContainer
var _hint: Label
var _was_enabled := true
## When looking started (ms): the mouse only takes over the cursor after a real move.
var _started_at := 0


func _ready() -> void:
	z_index = 40
	z_as_relative = false
	_ensure_input_action()
	_layer = CanvasLayer.new()
	_layer.layer = 4
	add_child(_layer)
	_hint = Label.new()
	_hint.anchor_left = 0.5
	_hint.anchor_right = 0.5
	_hint.offset_left = -360
	_hint.offset_right = 360
	_hint.offset_top = 46
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.text = "Looking  —  Arrows / mouse: move   Tab: next thing   L / Esc: stop"
	_hint.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.1))
	_hint.add_theme_constant_override("outline_size", 6)
	_hint.add_theme_font_size_override("font_size", 16)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_hint)
	_panel = PanelContainer.new()
	_panel.offset_top = 84
	_panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.1, 0.08, 0.12, 0.9)
	box.border_color = GOLD
	box.set_border_width_all(2)
	box.set_content_margin_all(12)
	_panel.add_theme_stylebox_override("panel", box)
	_layer.add_child(_panel)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 3)
	_panel.add_child(_rows)
	visible = false
	_layer.visible = false


func is_looking() -> bool:
	return visible


## Start looking, with the cursor on [param at] (default: the nearest thing in view,
## or the cell Seth faces). False if the player can't look right now.
func start(at: Variant = null) -> bool:
	var tm := turn_manager
	var p := tm.player
	if visible or tm.is_over or p.moving or not p.input_enabled or (tm.dialogue and tm.dialogue.is_open()):
		return false
	_was_enabled = p.input_enabled
	p.input_enabled = false
	if at is Vector2i:
		target = at
	else:
		var things := _things()
		target = things[0] if not things.is_empty() else p.cell + p.facing
	visible = true
	_layer.visible = true
	_started_at = Time.get_ticks_msec()
	_refresh()
	return true


func stop() -> void:
	if not visible:
		return
	visible = false
	_layer.visible = false
	turn_manager.player.input_enabled = _was_enabled


## Cells with something worth looking at in view (creatures, then items), nearest first.
func _things() -> Array[Vector2i]:
	var tm := turn_manager
	var p := tm.player.cell
	var out: Array[Vector2i] = []
	for npc in tm.npcs():
		if not npc.dead and tm._in_view(npc.cell) and not out.has(npc.cell):
			out.append(npc.cell)
	for e: Dictionary in tm._ground():
		if tm._in_view(e.cell) and not out.has(e.cell) and e.cell != p:
			out.append(e.cell)
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := (a - p).length_squared()
		var db := (b - p).length_squared()
		return da < db or (da == db and (a.y < b.y or (a.y == b.y and a.x < b.x))))
	return out


func _next_thing() -> void:
	var t := _things()
	if t.is_empty():
		return
	var i := t.find(target)
	target = t[(i + 1) % t.size()]
	_refresh()


## What the panel says about [param c]: {title, lines: [[text, colour], ...]}.
func describe(c: Vector2i) -> Dictionary:
	var tm := turn_manager
	if not tm._in_view(c):
		return {"title": "Too far", "lines": [["Too far away to make out.", DIM]]}
	var lines: Array = []
	var title := ""
	if c == tm.player.cell:
		title = "Seth"
		_describe_seth(lines)
	else:
		var npc := tm.npc_at(c)
		if npc:
			title = npc.display_name if npc.display_name else str(npc.npc_id)
			_describe_npc(npc, lines)
	var items := _items_at(c)
	if not items.is_empty():
		if title == "":
			title = ItemData.name_of(items[0][0]) if items.size() == 1 else "Items on the ground"
			_describe_items(items, lines, true)
		else:
			lines.append(["", TEXT])
			lines.append(["Lying here:", GOLD])
			_describe_items(items, lines, false)
	if title == "":
		var thing := _prop_at(c)
		if thing:
			title = str(thing.get_meta("inspect_name"))
			lines.append([str(thing.get_meta("inspect_text", "")), TEXT])
	if title == "":
		for n in get_tree().get_nodes_in_group(AreaExit.GROUP):
			var exit := n as AreaExit
			if exit and exit.cells.has_point(c):
				title = "Way out"
				lines.append([exit.describe(), TEXT])
				break
	for n in get_tree().get_nodes_in_group(PlaceMarker.GROUP):
		var place := n as PlaceMarker
		if place and place.has_cell(c) and place.description != "":
			if title == "":
				title = place.place_name.left(1).to_upper() + place.place_name.substr(1)
			lines.append([place.description, TEXT])
	if title == "":
		var open := false
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if tm.terrain_allows(c + d, c):
				open = true
				break
		title = "Ground" if open else "No way through"
		lines.append(["Nothing of note." if open else "You can't walk there.", DIM])
	return {"title": title, "lines": lines}


func _describe_seth(lines: Array) -> void:
	var p := turn_manager.player
	var s := p.stats
	if s == null:
		return
	if s.description != "":
		lines.append([s.description, TEXT])
	lines.append(["", TEXT])
	lines.append(["HP %d / %d    Mana %d / %d" % [p.hp, s.max_hp, p.mana, s.max_mana_total()], TEXT])
	lines.append(["Attack: %s, %d %s" % [s.attack_name, s.attack_damage, s.damage_type], TEXT])
	lines.append(["Defence %d    Dodge %d%%    Crit %d%%" % [s.defense, s.dodge, s.crit], TEXT])
	lines.append(["Strength %d    Agility %d    Intelligence %d    Luck %d" % [s.strength, s.agility, s.intelligence, s.luck], TEXT])
	if not DayState.spells.is_empty():
		var names := DayState.spells.keys().map(func(k: String) -> String: return SpellData.find(k).display_name if SpellData.find(k) else k)
		lines.append(["Spells: " + ", ".join(names), GOLD])


func _describe_npc(npc: RouteNPC, lines: Array) -> void:
	var s := npc.stats
	if s and s.description != "":
		lines.append([s.description, TEXT])
	if s:
		var kind := s.kind
		var k: Dictionary = LoopState.known_stats.get(kind, {})
		lines.append(["", TEXT])
		lines.append([("HP %d / %d" % [npc.hp, s.max_hp]) if k.has("hp") else "HP ?", TEXT if k.has("hp") else DIM])
		lines.append([("Defence %d" % s.defense) if k.has("defense") else "Defence ?", TEXT if k.has("defense") else DIM])
		if k.has("attack"):
			lines.append(["Attack: %s, %d %s" % [s.attack_name, s.attack_damage, s.damage_type], TEXT])
		elif k.has("hp") and not s.can_attack():
			lines.append(["Doesn't fight back.", TEXT])
		else:
			lines.append(["Attack: ?", DIM])
		var weak: Array = k.get("weak", {}).keys()
		var immune: Array = k.get("immune", {}).keys()
		lines.append(["Weak to: " + (", ".join(weak) if not weak.is_empty() else "?"), GOOD if not weak.is_empty() else DIM])
		lines.append(["Immune to: " + (", ".join(immune) if not immune.is_empty() else "?"), BAD if not immune.is_empty() else DIM])
		if k.is_empty() and npc.hostile:
			lines.append(["Fight it to learn more.", DIM])
	var known: Dictionary = LoopState.known_loot.get(turn_manager._npc_key(npc), {})
	if not known.is_empty():
		var names := known.keys().map(func(id: Variant) -> String: return ItemData.describe_count(str(id), int(known[id])))
		lines.append(["Drops: " + TurnManager._and_list(names), GOLD])
	if npc.following:
		lines.append(["Following you.", GOOD])
	elif npc.state == RouteNPC.State.CHASE:
		lines.append(["It's after you!", BAD])
	elif npc.hunter:
		lines.append(["It's hunting.", BAD])
	if LoopState.knows_path(npc.npc_id) and not npc.hunter:
		lines.append(["You know where it walks.", GOLD])


func _describe_items(items: Array, lines: Array, with_text: bool) -> void:
	for e: Array in items:
		var item := ItemData.find(e[0])
		var label := ItemData.name_of(e[0]) + (" x%d" % e[1] if int(e[1]) > 1 else "")
		var what := item.summary() if item else ""
		lines.append([label + ("  —  " + what if what != "" else ""), GOLD])
		if with_text and item and item.description != "":
			lines.append([item.description, TEXT])
	if with_text:
		lines.append(["Step onto it to pick it up.", DIM])


## [[id, count], ...] lying on [param c].
func _items_at(c: Vector2i) -> Array:
	var out := []
	for e: Dictionary in turn_manager._ground():
		if e.cell == c:
			out.append_array(e.items)
	return out


## A prop with something to say (metadata inspect_name) on [param c], or null.
func _prop_at(c: Vector2i) -> Node2D:
	var size := Vector2(turn_manager.player.cell_size)
	for n in turn_manager.player.get_parent().get_children():
		var p := n as Node2D
		if p and p.visible and p.has_meta("inspect_name") and Vector2i((p.global_position / size).floor()) == c:
			return p
	return null


func _refresh() -> void:
	var d := describe(target)
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	_add_row(d.title, GOLD, 20)
	for line: Array in d.lines:
		if str(line[0]) == "":
			_add_row("", TEXT, 6)
		else:
			_add_row(str(line[0]), line[1], 14)
	_panel.reset_size()
	_place_panel()
	queue_redraw()


## Keep the panel clear of what's being looked at: on the left, or on the right when
## the cursor is on the left half of the screen.
func _place_panel() -> void:
	var view := get_viewport().get_visible_rect().size
	var at := get_viewport().get_canvas_transform() * (Vector2(target * turn_manager.player.cell_size) + Vector2(turn_manager.player.cell_size) / 2.0)
	var x := 12.0 if at.x > view.x / 2.0 else view.x - PANEL_WIDTH - 12.0
	_panel.position = Vector2(x, 84)


func _add_row(text: String, col: Color, size: int) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(PANEL_WIDTH - 24, 0)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.add_child(l)


func _mouse_cell() -> Vector2i:
	return Vector2i((get_global_mouse_position() / Vector2(turn_manager.player.cell_size)).floor())


func _unhandled_input(event: InputEvent) -> void:
	if turn_manager == null:
		return
	var right_click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT
	if not visible:
		var p := turn_manager.player
		if p == null or not p.input_enabled or p.moving:
			return
		if event.is_action_pressed(&"inspect") and not event.is_echo():
			if start():
				get_viewport().set_input_as_handled()
		elif right_click:
			if start(_mouse_cell()):
				get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		if Time.get_ticks_msec() - _started_at < 250 or (event as InputEventMouseMotion).relative.length() < 2.0:
			return  # a stray nudge, not the player pointing
		var c := _mouse_cell()
		if c != target:
			target = c
			_refresh()
		return
	if right_click:
		stop()
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey) or not event.pressed:
		return
	var dirs := {&"move_up": Vector2i.UP, &"move_down": Vector2i.DOWN, &"move_left": Vector2i.LEFT, &"move_right": Vector2i.RIGHT}
	for a: StringName in dirs:
		if event.is_action_pressed(a):
			target += dirs[a]
			_refresh()
			get_viewport().set_input_as_handled()
			return
	var key := (event as InputEventKey).physical_keycode
	if key == KEY_TAB:
		_next_thing()
	elif (event.is_action_pressed(&"inspect") and not event.is_echo()) or event.is_action_pressed(&"ui_cancel") or key == KEY_Q:
		stop()
	get_viewport().set_input_as_handled()


func _draw() -> void:
	var tm := turn_manager
	if tm == null or not visible:
		return
	var size := Vector2(tm.player.cell_size)
	var r := Rect2(Vector2(target * tm.player.cell_size), size).grow(-3.0)
	draw_rect(r, Color(CURSOR_COLOR, 0.12))
	draw_rect(r, CURSOR_COLOR, false, 3.0)


static func _ensure_input_action() -> void:
	if InputMap.has_action(&"inspect"):
		return
	InputMap.add_action(&"inspect")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_L
	InputMap.action_add_event(&"inspect", ev)
