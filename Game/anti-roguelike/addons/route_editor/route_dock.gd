@tool
extends VBoxContainer
## Dock panel for the Route Editor. All editing goes through `plugin` so it is undoable.

const PLAY_STEPS_PER_SECOND := 6.0

var plugin: EditorPlugin

var _status: Label
var _new_btn: Button
var _draw_btn: Button
var _diag: CheckBox
var _loop: OptionButton
var _wait_spin: SpinBox
var _wait_btn: Button
var _remove_btn: Button
var _clear_btn: Button
var _slider: HSlider
var _step_spin: SpinBox
var _play_btn: Button
var _info: Label
var _note_edit: LineEdit
var _note_btn: Button
var _copy_btn: Button
var _face_btns: Array[Button] = []
var _timer: Timer
var _updating := false


func _init() -> void:
	custom_minimum_size = Vector2(240, 0)
	add_theme_constant_override("separation", 6)

	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_status)

	var row1 := HBoxContainer.new()
	add_child(row1)
	_new_btn = _button(row1, "New route", func(): plugin.call("create_route"))
	_draw_btn = _button(row1, "Draw", func(): plugin.call("set_drawing", _draw_btn.button_pressed))
	_draw_btn.toggle_mode = true
	_draw_btn.tooltip_text = "Left-click a cell: walk there one step at a time.\nClick the last cell again: wait one step.\nRight-click: remove the last step.\nArrow keys: turn to face that way at the last step.\nEsc: stop drawing. Ctrl+Z undoes."

	_diag = CheckBox.new()
	_diag.text = "Allow diagonal moves"
	_diag.toggled.connect(func(on: bool):
		if not _updating:
			plugin.call("set_diagonal", on))
	add_child(_diag)

	var loop_row := HBoxContainer.new()
	add_child(loop_row)
	var loop_label := Label.new()
	loop_label.text = "After the end:"
	loop_row.add_child(loop_label)
	_loop = OptionButton.new()
	_loop.add_item("Stay put", RouteData.LoopMode.HOLD_AT_END)
	_loop.add_item("Repeat (patrol)", RouteData.LoopMode.REPEAT)
	_loop.add_item("Walk back and forth", RouteData.LoopMode.PING_PONG)
	_loop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_loop.item_selected.connect(func(idx: int):
		if not _updating:
			plugin.call("set_loop_mode", _loop.get_item_id(idx)))
	loop_row.add_child(_loop)

	var row2 := HBoxContainer.new()
	add_child(row2)
	_wait_spin = SpinBox.new()
	_wait_spin.min_value = 1
	_wait_spin.max_value = 9999
	_wait_spin.value = 1
	_wait_spin.suffix = "steps"
	row2.add_child(_wait_spin)
	_wait_btn = _button(row2, "Add wait", func(): plugin.call("add_wait", int(_wait_spin.value)))

	var row3 := HBoxContainer.new()
	add_child(row3)
	_remove_btn = _button(row3, "Remove last", func(): plugin.call("remove_last"))
	_clear_btn = _button(row3, "Clear", func(): plugin.call("clear_route"))

	add_child(HSeparator.new())
	var preview_label := Label.new()
	preview_label.text = "Preview"
	add_child(preview_label)

	_slider = HSlider.new()
	_slider.min_value = 0
	_slider.step = 1
	_slider.value_changed.connect(func(v: float):
		if not _updating:
			plugin.call("set_preview_step", int(v)))
	add_child(_slider)

	var row4 := HBoxContainer.new()
	add_child(row4)
	_step_spin = SpinBox.new()
	_step_spin.min_value = 0
	_step_spin.max_value = 100000
	_step_spin.prefix = "Step"
	_step_spin.value_changed.connect(func(v: float):
		if not _updating:
			plugin.call("set_preview_step", int(v)))
	row4.add_child(_step_spin)
	_play_btn = _button(row4, "Play", func(): _toggle_play())
	_play_btn.toggle_mode = true

	_info = Label.new()
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_info)

	var row5 := HBoxContainer.new()
	add_child(row5)
	_note_edit = LineEdit.new()
	_note_edit.placeholder_text = "Note for this step (e.g. opens shop)"
	_note_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_note_edit.text_submitted.connect(func(t: String): plugin.call("set_note", t))
	row5.add_child(_note_edit)
	_note_btn = _button(row5, "Set", func(): plugin.call("set_note", _note_edit.text))

	var face_row := HBoxContainer.new()
	add_child(face_row)
	var face_label := Label.new()
	face_label.text = "Turn:"
	face_label.tooltip_text = "Make the character face this way at the previewed step.
While drawing, the arrow keys do the same for the last step."
	face_row.add_child(face_label)
	for pair in [["↑", Vector2i.UP], ["↓", Vector2i.DOWN], ["←", Vector2i.LEFT], ["→", Vector2i.RIGHT], ["None", Vector2i.ZERO]]:
		var dir: Vector2i = pair[1]
		var b := _button(face_row, pair[0], func(): plugin.call("set_facing", dir))
		b.tooltip_text = "Remove the turn at this step" if dir == Vector2i.ZERO else "Face %s at this step" % RouteData.direction_name(dir)
		_face_btns.append(b)

	add_child(HSeparator.new())
	_copy_btn = _button(self, "Copy summary for wiki", func():
		var text: String = plugin.call("copy_summary")
		if text != "":
			_status.text = "Summary copied. Paste it into the character's wiki page or a raw note.")

	_timer = Timer.new()
	_timer.wait_time = 1.0 / PLAY_STEPS_PER_SECOND
	_timer.timeout.connect(_on_play_tick)
	add_child(_timer)


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _follower() -> RouteFollower:
	return plugin.get("follower") as RouteFollower if plugin else null


func _route() -> RouteData:
	var f := _follower()
	return f.route if f else null


func refresh() -> void:
	if plugin == null:
		return
	_updating = true
	var f := _follower()
	var route := _route()
	var has_f := f != null
	var has_r := route != null

	if not has_f:
		_status.text = "Select a character (a Node2D) that has a RouteFollower child, or the RouteFollower itself."
		_stop_play()
	elif not has_r:
		_status.text = "%s has no route yet. Press New route, or Draw and click a cell." % f.get_parent().name
	else:
		_status.text = "Editing %s\n%s" % [f.get_parent().name, route.resource_path]

	_new_btn.disabled = not has_f
	_draw_btn.disabled = not has_f
	_draw_btn.set_pressed_no_signal(bool(plugin.get("drawing")))
	for c: Control in [_diag, _loop, _wait_btn, _remove_btn, _clear_btn, _slider, _step_spin, _play_btn, _note_edit, _note_btn, _copy_btn]:
		if c is BaseButton:
			(c as BaseButton).disabled = not has_r
		elif c is Range:
			(c as Range).editable = has_r
		elif c is LineEdit:
			(c as LineEdit).editable = has_r
	for b in _face_btns:
		b.disabled = not has_r
	_wait_btn.disabled = not has_f

	if has_r:
		_diag.set_pressed_no_signal(route.allow_diagonal)
		_loop.select(_loop.get_item_index(route.loop_mode))
		var n := route.length()
		var span := maxi(n - 1, 0)
		if route.loop_mode != RouteData.LoopMode.HOLD_AT_END:
			span = maxi(span * 2, span + 1)  # let the preview show the loop behaviour
		_slider.max_value = maxf(span, 1)
	_updating = false
	refresh_info()


func refresh_info() -> void:
	if plugin == null:
		return
	_updating = true
	var route := _route()
	var step: int = plugin.get("preview_step")
	_slider.value = step
	_step_spin.value = step
	if route == null:
		_info.text = ""
		_note_edit.text = ""
	else:
		var lines: PackedStringArray = []
		lines.append("Route length: %d steps" % route.length())
		if not route.is_empty():
			lines.append("Step %d: cell %s" % [step, route.cell_at_step(step)])
			var turn := route.facing_at_step(step)
			if turn != Vector2i.ZERO:
				lines.append("Turns to face %s" % RouteData.direction_name(turn))
		var note := route.note_at_step(step)
		if note != "":
			lines.append("Note: %s" % note)
		var jumps := route.find_jumps()
		if not jumps.is_empty():
			var parts: PackedStringArray = []
			for j in jumps:
				parts.append(str(j))
			lines.append("Warning: jumps more than one cell at step(s) %s" % ", ".join(parts))
		_info.text = "\n".join(lines)
		if not _note_edit.has_focus():
			_note_edit.text = note
	_updating = false


func _toggle_play() -> void:
	if _play_btn.button_pressed:
		var route := _route()
		if route and int(plugin.get("preview_step")) >= _slider.max_value:
			plugin.call("set_preview_step", 0)
		_timer.start()
	else:
		_stop_play()


func _stop_play() -> void:
	if _timer:
		_timer.stop()
	if _play_btn:
		_play_btn.set_pressed_no_signal(false)


func _on_play_tick() -> void:
	var step: int = plugin.get("preview_step")
	if step >= _slider.max_value:
		_stop_play()
		return
	plugin.call("set_preview_step", step + 1)
