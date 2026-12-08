class_name CodexScreen
extends CanvasLayer
## The codex screen (wiki: knowledge-progression). J opens and closes it; it costs no
## steps and the world waits. Left / right pick a tab (Creatures, Places, Items,
## Notes), up / down a page. Pages not found yet show as "???"; pages with something
## new since they were last read have a dot until they're read.
## Also shows a small "Codex: something new (J)" hint on screen while anything is
## unread, so the player knows when knowledge has been unlocked.
## Placeholder look, drawn in code.

const PANEL := Vector2(760, 440)
const ROW := 26.0
const BG := Color(0.1, 0.08, 0.12, 0.95)
const EDGE := Color(0.85, 0.72, 0.45)
const TEXT := Color(0.95, 0.92, 0.85)
const DIM := Color(0.62, 0.6, 0.58)
const NEW := Color(1.0, 0.85, 0.3)

var turn_manager: TurnManager
var tab := 0
var selected := 0
var _view: Control
var _hint: Label
var _was_enabled := true


func _ready() -> void:
	layer = 12
	_ensure_input_action()
	_view = Control.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_view)
	add_child(_view)
	_view.visible = false
	_hint = Label.new()
	_hint.anchor_left = 1.0
	_hint.anchor_right = 1.0
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_left = -330
	_hint.offset_right = -14
	_hint.offset_top = -34
	_hint.offset_bottom = -10
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_color_override("font_color", NEW)
	_hint.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.1))
	_hint.add_theme_constant_override("outline_size", 5)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.text = "Codex: something new  (J)"
	add_child(_hint)
	refresh_hint()


## Show or hide the "something new" hint. Called when knowledge changes.
func refresh_hint() -> void:
	if _hint:
		_hint.visible = not is_open() and Codex.any_new()


func is_open() -> bool:
	return _view.visible


func open() -> bool:
	var p := turn_manager.player if turn_manager else null
	if is_open() or p == null or not p.input_enabled or p.moving or turn_manager.is_over:
		return false
	if turn_manager.dialogue and turn_manager.dialogue.is_open():
		return false
	_was_enabled = p.input_enabled
	p.input_enabled = false
	# Start on a tab with something new, if any.
	for i in Codex.TABS.size():
		if Codex.any_new(Codex.TABS[i]):
			tab = i
			selected = _first_new()
			break
	_view.visible = true
	_read_selected()
	refresh_hint()
	_view.queue_redraw()
	return true


func close() -> void:
	if not is_open():
		return
	_view.visible = false
	turn_manager.player.input_enabled = _was_enabled
	refresh_hint()


func _first_new() -> int:
	var list := Codex.pages(Codex.TABS[tab])
	for i in list.size():
		if Codex.is_new(list[i].id):
			return i
	return 0


func _read_selected() -> void:
	var list := Codex.pages(Codex.TABS[tab])
	if selected < list.size():
		Codex.mark_read(list[selected].id)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"codex") and not event.is_echo():
		if is_open():
			close()
			get_viewport().set_input_as_handled()
		elif open():
			get_viewport().set_input_as_handled()
		return
	if not is_open() or not (event is InputEventKey) or not event.pressed:
		return
	var n := Codex.pages(Codex.TABS[tab]).size()
	if event.is_action_pressed(&"move_left"):
		tab = (tab - 1 + Codex.TABS.size()) % Codex.TABS.size()
		selected = _first_new()
	elif event.is_action_pressed(&"move_right"):
		tab = (tab + 1) % Codex.TABS.size()
		selected = _first_new()
	elif event.is_action_pressed(&"move_up") and n > 0:
		selected = (selected - 1 + n) % n
	elif event.is_action_pressed(&"move_down") and n > 0:
		selected = (selected + 1) % n
	elif event.is_action_pressed(&"ui_cancel"):
		close()
	_read_selected()
	_view.queue_redraw()
	get_viewport().set_input_as_handled()


func _draw_view() -> void:
	var c := _view
	var font := ThemeDB.fallback_font
	var at := (c.size - PANEL) / 2.0
	var box := Rect2(at, PANEL)
	c.draw_rect(box, BG)
	c.draw_rect(box, EDGE, false, 2.0)
	c.draw_string(font, at + Vector2(18, 30), "Codex", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, EDGE)
	c.draw_string(font, Vector2(at.x + 262, at.y + PANEL.y - 16), "Left / right: tab    Up / down: page    J / Esc: close", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)

	# Tabs.
	var tx := at.x + 110
	for i in Codex.TABS.size():
		var name := Codex.TABS[i]
		var w := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 22
		var r := Rect2(tx, at.y + 12, w, 26)
		if i == tab:
			c.draw_rect(r, Color(EDGE, 0.25))
			c.draw_rect(r, EDGE, false, 1.0)
		c.draw_string(font, r.position + Vector2(11, 19), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, TEXT if i == tab else DIM)
		if Codex.any_new(name):
			c.draw_circle(r.position + Vector2(w - 5, 6), 3.5, NEW)
		tx += w + 6

	# Pages.
	var list := Codex.pages(Codex.TABS[tab])
	selected = clampi(selected, 0, maxi(0, list.size() - 1))
	var found := list.filter(func(p: Dictionary) -> bool: return p.open).size()
	c.draw_string(font, Vector2(at.x + 18, at.y + 62), "%d / %d found" % [found, list.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)
	var y := at.y + 72
	for i in list.size():
		var p: Dictionary = list[i]
		var row := Rect2(at.x + 14, y, 220, ROW - 2)
		if i == selected:
			c.draw_rect(row, Color(EDGE, 0.22))
			c.draw_rect(row, EDGE, false, 1.0)
		c.draw_string(font, row.position + Vector2(10, 17), p.name if p.open else "???", HORIZONTAL_ALIGNMENT_LEFT, 190, 14, TEXT if p.open else DIM)
		if Codex.is_new(p.id) and i != selected:
			c.draw_circle(row.position + Vector2(row.size.x - 10, row.size.y / 2.0), 3.5, NEW)
		y += ROW
	c.draw_line(Vector2(at.x + 246, at.y + 52), Vector2(at.x + 246, at.y + PANEL.y - 14), Color(EDGE, 0.4), 1.0)

	# The selected page.
	if list.is_empty():
		return
	var page: Dictionary = list[selected]
	var px := at.x + 262
	var py := at.y + 76
	var width := PANEL.x - 262 - 18
	c.draw_string(font, Vector2(px, py), page.name if page.open else "???", HORIZONTAL_ALIGNMENT_LEFT, width, 20, EDGE)
	py += 14
	if not page.open:
		c.draw_multiline_string(font, Vector2(px, py + 18), "Not found yet.", HORIZONTAL_ALIGNMENT_LEFT, width, 14, -1, DIM)
		return
	if page.id.begins_with("item:"):
		ItemData.draw_icon(c, page.id.substr(5), Rect2(Vector2(at.x + PANEL.x - 58, at.y + 52), Vector2(40, 40)))
	for line: Array in Codex.lines(page.id):
		var text := str(line[0])
		if text == "":
			py += 8
			continue
		var size := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, 14)
		c.draw_multiline_string(font, Vector2(px, py + 16), text, HORIZONTAL_ALIGNMENT_LEFT, width, 14, -1, line[1])
		py += size.y + 4


static func _ensure_input_action() -> void:
	if InputMap.has_action(&"codex"):
		return
	InputMap.add_action(&"codex")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_J
	InputMap.action_add_event(&"codex", ev)
