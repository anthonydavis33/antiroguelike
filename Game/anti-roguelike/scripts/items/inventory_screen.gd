class_name InventoryScreen
extends CanvasLayer
## The inventory screen (wiki: inventory-and-equipment). I or Tab opens and closes it.
## Up / down picks an item; E or Enter equips it, takes it off, or drinks it.
## The world waits while it's open, except that equipping or drinking spends a step.
## Placeholder look, drawn in code.

const PANEL := Vector2(620, 380)
const ROW := 34.0
const SLOT_NAMES := {
	&"main_hand": "Main hand", &"head": "Head", &"shoulders": "Shoulders", &"chest": "Chest", &"hands": "Hands",
	&"legs": "Legs", &"feet": "Feet", &"necklace": "Necklace", &"earring": "Earring",
	&"ring": "Ring", &"waist": "Waist",
}
const BG := Color(0.1, 0.08, 0.12, 0.94)
const EDGE := Color(0.85, 0.72, 0.45)
const TEXT := Color(0.95, 0.92, 0.85)
const FREE := Color(0.55, 0.9, 0.6)
const DIM := Color(0.62, 0.6, 0.58)

var inventory: Inventory
var selected := 0
var _view: Control
var _was_enabled := true


func _ready() -> void:
	layer = 5
	_ensure_input_action()
	_view = Control.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_view)
	add_child(_view)
	_view.visible = false
	if inventory:
		inventory.changed.connect(_view.queue_redraw)


func is_open() -> bool:
	return _view.visible


func open() -> bool:
	if is_open() or inventory == null or not _can_open():
		return false
	_was_enabled = inventory.player.input_enabled
	inventory.player.input_enabled = false
	selected = clampi(selected, 0, maxi(0, inventory.items().size() - 1))
	_view.visible = true
	_view.queue_redraw()
	return true


func close() -> void:
	if not is_open():
		return
	_view.visible = false
	inventory.player.input_enabled = _was_enabled


func _can_open() -> bool:
	var tm := inventory.turn_manager
	if tm and (tm.is_over or (tm.dialogue and tm.dialogue.is_open())):
		return false
	return inventory.player.input_enabled and not inventory.player.moving


## Equip, take off or drink the selected item.
func act() -> void:
	var list := inventory.items()
	if list.is_empty():
		return
	var id: String = list[selected][0]
	var item := ItemData.find(id)
	if item == null:
		return
	# Spending a step needs the player free to act; they are, as far as the world goes.
	inventory.player.input_enabled = true
	if inventory.is_equipped(id):
		inventory.unequip(item.slot)
	elif item.is_equippable():
		inventory.equip(id)
	elif item.casts_spell != &"":
		# A scroll: close the screen and aim it.
		_view.visible = false
		if not inventory.use(id):
			inventory.player.input_enabled = _was_enabled
		return
	elif item.is_usable():
		inventory.use(id)
	inventory.player.input_enabled = false
	selected = clampi(selected, 0, maxi(0, inventory.items().size() - 1))
	_view.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if inventory == null:
		return
	if event.is_action_pressed(&"inventory"):
		if is_open():
			close()
			get_viewport().set_input_as_handled()
		elif open():
			get_viewport().set_input_as_handled()
		return
	if not is_open() or not (event is InputEventKey) or not event.pressed:
		return
	var n := inventory.items().size()
	if event.is_action_pressed(&"move_up") and n > 0:
		selected = (selected - 1 + n) % n
	elif event.is_action_pressed(&"move_down") and n > 0:
		selected = (selected + 1) % n
	elif event.is_action_pressed(&"interact") and not event.echo:
		act()
	elif event.is_action_pressed(&"ui_cancel"):
		close()
	_view.queue_redraw()
	get_viewport().set_input_as_handled()


func _draw_view() -> void:
	var c := _view
	var font := ThemeDB.fallback_font
	var at := (c.size - PANEL) / 2.0
	var box := Rect2(at, PANEL)
	c.draw_rect(box, BG)
	c.draw_rect(box, EDGE, false, 2.0)
	c.draw_string(font, at + Vector2(18, 30), "Inventory", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, EDGE)
	c.draw_string(font, at + Vector2(PANEL.x - 300, 30), "E: equip / take off / use   I: close", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)

	# Carried items.
	var list := inventory.items()
	var y := at.y + 52
	if list.is_empty():
		c.draw_string(font, Vector2(at.x + 22, y + 22), "Nothing.", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, DIM)
	for i in list.size():
		var id: String = list[i][0]
		var row := Rect2(at.x + 14, y, 330, ROW - 2)
		if i == selected:
			c.draw_rect(row, Color(EDGE, 0.22))
			c.draw_rect(row, EDGE, false, 1.0)
		ItemData.draw_icon(c, id, Rect2(row.position + Vector2(4, 2), Vector2(28, 28)))
		var label := ItemData.name_of(id)
		if int(list[i][1]) > 1:
			label += " x%d" % list[i][1]
		c.draw_string(font, row.position + Vector2(42, 22), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, TEXT)
		if inventory.is_equipped(id):
			c.draw_string(font, row.position + Vector2(250, 22), "equipped", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, EDGE)
		y += ROW

	# Equipment.
	var ex := at.x + 366
	var ey := at.y + 52
	for slot: StringName in ItemData.SLOTS:
		var id := inventory.equipped_in(slot)
		c.draw_string(font, Vector2(ex, ey + 16), SLOT_NAMES[slot], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DIM)
		c.draw_string(font, Vector2(ex + 80, ey + 16), ItemData.name_of(id) if id != "" else "-", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, TEXT if id != "" else DIM)
		ey += 21

	# The selected item, and the player's numbers.
	var foot := at.y + PANEL.y - 84
	c.draw_line(Vector2(at.x + 12, foot - 8), Vector2(at.x + PANEL.x - 12, foot - 8), Color(EDGE, 0.4), 1.0)
	if not list.is_empty():
		var sel: String = list[selected][0]
		var item := ItemData.find(sel)
		var what := item.summary() if item else ""
		var slot := ("  (%s)" % SLOT_NAMES[item.slot].to_lower()) if item and item.is_equippable() else ""
		c.draw_string(font, Vector2(at.x + 18, foot + 12), ItemData.name_of(sel) + slot + ("  " + what if what != "" else ""), HORIZONTAL_ALIGNMENT_LEFT, PANEL.x - 36, 14, EDGE)
		var act := inventory.action_hint(sel)
		if act != "":
			c.draw_string(font, Vector2(at.x + PANEL.x - 18, foot - 14), act, HORIZONTAL_ALIGNMENT_RIGHT, -1, 13, FREE if act.contains("free") else DIM)
		if item:
			c.draw_multiline_string(font, Vector2(at.x + 18, foot + 32), item.description, HORIZONTAL_ALIGNMENT_LEFT, PANEL.x - 36, 13, 2, TEXT)
	var s := inventory.player.stats
	var stats := "HP %d / %d    Mana %d / %d    Attack: %s, %d %s    Defence %d    Dodge %d%%" % [inventory.player.hp, s.max_hp, inventory.player.mana, s.max_mana_total(), s.attack_name, s.attack_damage, s.damage_type, s.defense, s.dodge]
	if not DayState.spells.is_empty():
		var names := DayState.spells.keys().map(func(k: String) -> String: return SpellData.find(k).display_name if SpellData.find(k) else k)
		c.draw_string(font, Vector2(at.x + 18, at.y + PANEL.y - 32), "Spells (C): " + ", ".join(names), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, EDGE)
	c.draw_string(font, Vector2(at.x + 18, at.y + PANEL.y - 14), stats, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DIM)


static func _ensure_input_action() -> void:
	if InputMap.has_action(&"inventory"):
		return
	InputMap.add_action(&"inventory")
	for key: Key in [KEY_I, KEY_TAB]:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		InputMap.action_add_event(&"inventory", ev)
