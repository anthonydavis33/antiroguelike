class_name AimMode
extends Node2D
## Aiming a bow or a spell (wiki: combat; GDD: Ranged and Magic: "you should be able
## to see the path and if it will hit or not").
##
## F aims the equipped bow, C the spell learned today (C again picks the next one), and
## reading a scroll aims its spell. The cursor starts on the nearest creature in reach.
## Arrows / WASD move it, Tab jumps to the next creature, F / E / Enter shoots (1 step),
## Esc or Q cancels. The path is drawn cell by cell: green up to what it will hit,
## red where it's blocked or out of reach.

signal fired(shot: Dictionary)

const OK_COLOR := Color(0.45, 1.0, 0.5)
const BAD_COLOR := Color(1.0, 0.35, 0.3)

var turn_manager: TurnManager
## What's being aimed: TurnManager.player_shoot's shot ({name, damage, type, stat,
## range, mana, look, color}, plus "scroll": item id when it's read from a scroll).
var shot := {}
var target := Vector2i.ZERO
var _label: Label
var _layer: CanvasLayer
var _was_enabled := true


func _ready() -> void:
	z_index = 40
	z_as_relative = false
	_ensure_input_actions()
	_layer = CanvasLayer.new()
	_layer.layer = 4
	add_child(_layer)
	_label = Label.new()
	_label.anchor_left = 0.5
	_label.anchor_right = 0.5
	_label.offset_left = -360
	_label.offset_right = 360
	_label.offset_top = 46
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.1))
	_label.add_theme_constant_override("outline_size", 6)
	_label.add_theme_font_size_override("font_size", 18)
	_layer.add_child(_label)
	visible = false
	_layer.visible = false


func is_aiming() -> bool:
	return visible


## Start aiming [param what]. False if the player can't act right now.
func start(what: Dictionary) -> bool:
	var tm := turn_manager
	var p := tm.player
	if tm.is_over or p.moving or (tm.dialogue and tm.dialogue.is_open()):
		return false
	if int(what.get("mana", 0)) > p.mana:
		tm.combat_message.emit("Not enough mana for %s (%d / %d)." % [what.name, p.mana, what.mana])
		return false
	shot = what
	_was_enabled = p.input_enabled
	p.input_enabled = false
	var targets := _targets()
	target = targets[0] if not targets.is_empty() else p.cell + p.facing
	visible = true
	_layer.visible = true
	_refresh()
	return true


func cancel() -> void:
	if not visible:
		return
	visible = false
	_layer.visible = false
	turn_manager.player.input_enabled = _was_enabled


## Shoot at the target. False if there's nothing to shoot at (the shot is out of reach
## of every cell, e.g. aimed at the player's own cell).
func fire() -> bool:
	if not visible or target == turn_manager.player.cell:
		return false
	var what := shot
	var at := target
	cancel()
	if turn_manager.player_shoot(at, what):
		fired.emit(what)
		return true
	return false


## Creatures in reach and in a clear line, nearest first (then the rest in reach).
func _targets() -> Array[Vector2i]:
	var tm := turn_manager
	var p := tm.player.cell
	var clear: Array[Vector2i] = []
	var other: Array[Vector2i] = []
	for npc in tm.npcs():
		if npc.following or not tm._in_view(npc.cell):
			continue
		var d := npc.cell - p
		if maxi(absi(d.x), absi(d.y)) > int(shot.range):
			continue
		if tm.shot_preview(npc.cell, shot).get("hit") == npc:
			clear.append(npc.cell)
		else:
			other.append(npc.cell)
	var by_dist := func(a: Vector2i, b: Vector2i) -> bool:
		var da := (a - p).length_squared()
		var db := (b - p).length_squared()
		return da < db or (da == db and (a.y < b.y or (a.y == b.y and a.x < b.x)))
	clear.sort_custom(by_dist)
	other.sort_custom(by_dist)
	return clear + other


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		# F / C start aiming (not while the inventory or a conversation is open).
		var p := turn_manager.player if turn_manager else null
		if p == null or not p.input_enabled or p.moving:
			return
		if event.is_action_pressed(&"fire"):
			turn_manager.aim_bow()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed(&"cast"):
			turn_manager.aim_spell()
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
	if event.is_action_pressed(&"inventory") or (event as InputEventKey).physical_keycode == KEY_TAB:
		_next_target()
	elif event.is_action_pressed(&"cast") and shot.has("spell") and not shot.has("scroll"):
		var next := turn_manager.next_spell(str(shot.spell))
		if next:
			shot = next
			_refresh()
	elif (event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact")) and not event.echo:
		fire()
	elif event.is_action_pressed(&"ui_cancel") or (event as InputEventKey).physical_keycode == KEY_Q:
		cancel()
	get_viewport().set_input_as_handled()


func _next_target() -> void:
	var t := _targets()
	if t.is_empty():
		return
	var i := t.find(target)
	target = t[(i + 1) % t.size()]
	_refresh()


func _refresh() -> void:
	var pv := turn_manager.shot_preview(target, shot)
	_label.text = "%s%s  —  %s\n%s" % [shot.name, (" (%d mana)" % shot.mana) if int(shot.get("mana", 0)) > 0 else "", pv.text, "Arrows: aim   Tab: next target   F / E: shoot   Esc: cancel"]
	_label.modulate = OK_COLOR if pv.hit != null else (BAD_COLOR if pv.blocked or not pv.in_reach else Color.WHITE)
	queue_redraw()


func _draw() -> void:
	var tm := turn_manager
	if tm == null or not visible:
		return
	var p := tm.player
	var pv := tm.shot_preview(target, shot)
	var size := Vector2(p.cell_size)
	var good: Array = pv.cells
	for c: Vector2i in tm._line(p.cell, target).slice(1):
		var col := OK_COLOR if good.has(c) else BAD_COLOR
		var r := Rect2(Vector2(c * p.cell_size), size).grow(-size.x * 0.32)
		draw_rect(r, Color(col, 0.55))
	# The cursor.
	var tr := Rect2(Vector2(target * p.cell_size), size).grow(-3.0)
	var tc := OK_COLOR if pv.hit != null else BAD_COLOR
	draw_rect(tr, tc, false, 3.0)
	# The line itself, from Seth to where the shot stops.
	draw_line(p.cell_to_position(p.cell), p.cell_to_position(pv.end), Color(tc, 0.8), 2.0)


static func _ensure_input_actions() -> void:
	for pair in [[&"fire", KEY_F], [&"cast", KEY_C]]:
		if InputMap.has_action(pair[0]):
			continue
		InputMap.add_action(pair[0])
		var ev := InputEventKey.new()
		ev.physical_keycode = pair[1]
		InputMap.action_add_event(pair[0], ev)
