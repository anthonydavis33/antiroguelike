class_name DialogueBox
extends CanvasLayer
## Runs conversations (data/dialogue/dialogue.json) and shows them at the bottom of
## the screen. Created at runtime by the TurnManager.
##
## Rules (wiki: dialogue tags; GDD "engaging with dialogue that hasn't been seen
## previously" costs a step):
## - Each line heard for the first time ever costs 1 step ("steps:" on a line or choice
##   changes that). Lines heard in an earlier loop are free to read again.
## - The steps are spent when the conversation ends, so nobody walks off mid-sentence
##   (placeholder rule).
## - From loop 2, choices never picked before show "?" (GDD).
## - Locked choices are hidden, or greyed out with "shown when locked".
## Keys: 1-9 pick a choice; W/S or Up/Down move between choices; Enter/E/Space pick;
## Esc leaves (unless the NPC forces it).

signal started(conversation_id: String)
signal finished(conversation_id: String)

var turn_manager: TurnManager
var convo: Dictionary = {}
## Who or what the player is talking to: a RouteNPC, or an Interactable (a thing).
var npc: Node2D
var forced := false
var ctx: Dictionary = {}
var _steps := 0
var _line_id := ""
var _page := 0
var _log: Array[String] = []
## Lines visited in this conversation, for "-> back".
var _history: Array[String] = []

var _panel: PanelContainer
var _name: Label
var _text: RichTextLabel
var _choices: VBoxContainer
var _hint: Label


func _ready() -> void:
	layer = 4
	_build()
	_panel.hide()


func is_open() -> bool:
	return _panel.visible


# --- Starting ---------------------------------------------------------------------

## The player talks to [param who] (a RouteNPC or an Interactable). Returns true if a
## conversation started.
func talk_to(who: Node2D) -> bool:
	var c := pick_conversation(who, false)
	if c.is_empty():
		if who is Interactable:
			if turn_manager:
				turn_manager.combat_message.emit((who as Interactable).nothing_text())
			return false
		var name: String = who.display_name if who.display_name else String(who.npc_id)
		if turn_manager:
			var mood := str(DayState.moods.get(String(who.npc_id), ""))
			if mood in ["upset", "angry", "sad", "crying"]:
				turn_manager.combat_message.emit("%s won't talk to you (%s)." % [name, mood])
			else:
				turn_manager.combat_message.emit("%s has nothing to say right now." % name)
		return false
	return start(c, who, false)


## The best conversation the player can start with [param who] now, or {}.
## [param any_start]: also ones only the NPC starts (tests).
func pick_conversation(who: Node2D, any_start: bool) -> Dictionary:
	var best := {}
	var best_score := -1.0
	var options: Array[Dictionary] = []
	if who is Interactable:
		for id in (who as Interactable).conversations:
			var found := DialogueDB.conversation(id)
			if not found.is_empty():
				options.append(found)
	else:
		options = DialogueDB.for_npc(who.npc_id)
	for c: Dictionary in options:
		if not any_start and not _player_can_start(c):
			continue
		var x := _context(c, who)
		var entry := entry_line(c, x)
		if entry.is_empty() or not can_start(c, x):
			continue
		var score: float = entry.priority + (0.5 if not c.get("requires", []).is_empty() else 0.0)
		if score > best_score:
			best_score = score
			best = c
	return best


func _player_can_start(c: Dictionary) -> bool:
	var starts: Array = c.get("starts", [])
	if starts.is_empty():
		return true
	for t: Dictionary in starts:
		if t.get("tag") in ["start_player", "start_calls"]:
			return true
	return false


## Requirements of the whole conversation, and "once".
func can_start(c: Dictionary, x: Dictionary) -> bool:
	if c.get("once", "") != "" and (DayState.once.has(c.id) or (c.once == "ever" and LoopState.flags.has("once:" + c.id))):
		return false
	return DialogueRules.check_all(c.get("requires", []), x)


## Where the conversation begins: a line with its own requirement that's met (the
## highest "priority"), else "start". {"id", "priority"} or {}.
func entry_line(c: Dictionary, x: Dictionary) -> Dictionary:
	var lines: Dictionary = c.get("lines", {})
	var targets := {}
	for l: Dictionary in lines.values():
		for ch: Dictionary in l.get("choices", []):
			targets[ch.get("target", "")] = true
			if ch.has("check"):
				targets[ch.check.get("fail", "")] = true
	var best := {}
	for id: String in c.get("order", lines.keys()):
		var l: Dictionary = lines[id]
		if id == "start" or targets.has(id) or l.get("requires", []).is_empty():
			continue
		if not DialogueRules.check_all(l.requires, x):
			continue
		var p := int(str(l.get("priority", "1")))
		if best.is_empty() or p > int(best.priority):
			best = {"id": id, "priority": p}
	if not best.is_empty():
		return best
	if lines.has("start") and DialogueRules.check_all(lines.start.get("requires", []), x):
		return {"id": "start", "priority": 0}
	return {}


func _context(c: Dictionary, who: Node2D) -> Dictionary:
	return {"tm": turn_manager, "npc": who, "convo": c.get("id", ""), "extra_steps": 0}


func start(c: Dictionary, who: Node2D, is_forced: bool) -> bool:
	ctx = _context(c, who)
	var entry := entry_line(c, ctx)
	if entry.is_empty():
		return false
	convo = c
	npc = who
	forced = is_forced
	_steps = 0
	_log.clear()
	_history.clear()
	_line_id = ""
	if c.get("once", "") != "":
		DayState.once[c.id] = true
		if c.once == "ever":
			LoopState.flags["once:" + c.id] = true
	var id := String(who.get("npc_id"))
	LoopState.met[id] = true
	DayState.met[id] = true
	DayState.talked[id] = int(DayState.talked.get(id, 0)) + 1
	if turn_manager and turn_manager.player:
		turn_manager.player.input_enabled = false
		if who is RouteNPC:
			(who as RouteNPC).face_toward(turn_manager.player.cell)
	_panel.show()
	started.emit(c.id)
	_show_line(entry.id)
	return true


# --- Lines and choices -------------------------------------------------------------

func _line() -> Dictionary:
	return convo.get("lines", {}).get(_line_id, {})


## Go to line [param id]. "end" ends the conversation; "back" returns to the line
## before this one and shows its choices again (still talking, no new step).
func _show_line(id: String) -> void:
	var lines: Dictionary = convo.get("lines", {})
	if id == "back":
		if _ends_now() or _line_id == "":
			finish()
			return
		# No line before this one (e.g. a choice on the first line): stay on it.
		if not _history.is_empty():
			_line_id = _history.pop_back()
		_page = maxi(0, _line().get("speakers", []).size() - 1)
		_show_page()
		return
	if id == "end" or not lines.has(id):
		finish()
		return
	var line: Dictionary = lines[id]
	if not DialogueRules.check_all(line.get("requires", []), ctx) or _ends_now():
		finish()
		return
	if _line_id != "" and _line_id != id:
		_history.append(_line_id)
	_line_id = id
	_page = 0
	var key := "%s#%s" % [convo.id, id]
	var new_ever := not LoopState.heard.has(key)
	line["_heard_today"] = DayState.heard.has(key)
	line["_heard_before"] = not new_ever
	LoopState.heard[key] = true
	DayState.heard[key] = true
	_steps += _cost(line, 1 if new_ever else 0)
	for t: Dictionary in line.get("effects", []):
		_note(DialogueRules.apply(t, ctx))
	_show_page()


func _ends_now() -> bool:
	for e: Dictionary in convo.get("ends_if", []):
		if DialogueRules.check_expr(e, ctx):
			return true
	return false


## Steps for a line or choice: its "steps:" option, else [param default].
func _cost(item: Dictionary, default: int) -> int:
	if not item.has("steps"):
		return default
	var s := str(item.steps).strip_edges()
	return 0 if s == "free" else int(s)


func _show_page() -> void:
	var line := _line()
	var speakers: Array = line.get("speakers", [])
	var sp: Dictionary = speakers[_page] if _page < speakers.size() else {"name": "", "text": ""}
	_name.text = str(sp.get("name", ""))
	if line.has("mood") and str(line.mood) != "":
		_name.text += "  (%s)" % line.mood
	var text := DialogueRules.text_for(line, sp, bool(line.get("_heard_today", false)), ctx)
	var shown := _format(text)
	if line.has("does") and str(line.does) != "":
		shown += "\n[i][color=#b9aecb]%s[/color][/i]" % str(line.does)
	_text.text = shown
	for c in _choices.get_children():
		c.queue_free()
	if _page < speakers.size() - 1:
		_add_button("Continue", _next_page, true)
		return
	var shown_any := false
	var n := 0
	for ch: Dictionary in line.get("choices", []):
		var ok := DialogueRules.check_all(ch.get("requires", []), ctx)
		var once_key := "%s#%s#%s" % [convo.id, _line_id, ch.get("text", "")]
		if ch.get("once", "") != "" and DayState.once.has(once_key):
			continue
		if not ok and str(ch.get("shown when locked", "")) != "yes":
			continue
		n += 1
		var label := _choice_label(ch, ok)
		_add_button("%d. %s" % [n, label], _pick.bind(ch), ok)
		shown_any = true
	if not shown_any:
		_add_button("Leave", finish, true)
	_hint.text = ("W/S move • E pick • 1-%d • Esc leave" % maxi(1, n) if not forced else "W/S move • E pick • 1-%d" % maxi(1, n)) + "    " + _cost_text(line)
	_focus_first()


## What this conversation costs so far, so the player sees that lines heard before
## are free: "Heard before: free" / "This talk: 2 steps".
func _cost_text(line: Dictionary) -> String:
	var steps := _steps + int(ctx.get("extra_steps", 0))
	var parts: Array[String] = []
	if bool(line.get("_heard_before", false)):
		parts.append("Heard before: free")
	parts.append("This talk: %s" % ("free" if steps == 0 else "%d step%s" % [steps, "" if steps == 1 else "s"]))
	return " • ".join(parts)


## Steps picking [param ch] will cost, or -1 if it leads somewhere never heard.
func choice_cost(ch: Dictionary) -> int:
	var steps := _cost(ch, 0)
	var target := str(ch.get("target", "end"))
	var lines: Dictionary = convo.get("lines", {})
	if lines.has(target):
		var heard := LoopState.heard.has("%s#%s" % [convo.id, target])
		if not heard:
			return -1
		steps += _cost(lines[target], 0)
	return steps


func _choice_label(ch: Dictionary, ok: bool) -> String:
	var text := str(ch.get("text", ""))
	var kind := str(ch.get("kind", "say"))
	# Buttons can't show bold: drop the **. All in bold reads as something Seth does.
	if text.begins_with("**") and text.ends_with("**") and text.length() > 4:
		kind = "action"
	text = text.replace("**", "")
	match kind:
		"say":
			text = "\"%s\"" % text
		"action":
			text = "*%s*" % text
	if not ok:
		return str(ch.get("locked text", "")) if str(ch.get("locked text", "")) != "" else text + "  [locked]"
	var key := "%s#%s#%s" % [convo.id, _line_id, ch.get("text", "")]
	if LoopState.loop_number >= 2 and not LoopState.chosen.has(key):
		text = "? " + text
	elif LoopState.chosen.has(key):
		# Picked in some loop: say what it costs now (usually nothing).
		var cost := choice_cost(ch)
		if cost == 0:
			text += "   (free)"
		elif cost > 0:
			text += "   (%d step%s)" % [cost, "" if cost == 1 else "s"]
	return text


func _next_page() -> void:
	_page += 1
	_show_page()


func _pick(ch: Dictionary) -> void:
	var key := "%s#%s#%s" % [convo.id, _line_id, ch.get("text", "")]
	LoopState.chosen[key] = true
	DayState.chosen[key] = true
	if ch.get("once", "") != "":
		DayState.once[key] = true
	_steps += _cost(ch, 0)
	for t: Dictionary in ch.get("effects", []):
		_note(DialogueRules.apply(t, ctx))
	var target := str(ch.get("target", "end"))
	if ch.has("check"):
		var chk: Dictionary = ch.check
		var st := turn_manager.player.stats if turn_manager and turn_manager.player else null
		var passed := st != null and int(st.get(str(chk.get("stat", "strength")))) >= int(chk.get("n", 0))
		if not passed:
			target = str(chk.get("fail", "end"))
	_show_line(target)


## Pick the shown choice whose words contain [param words] (tests and screenshots).
func _choose_by_text(words: String) -> bool:
	for b in _choices.get_children():
		if b is Button and not b.is_queued_for_deletion() and b.text.contains(words) and not b.disabled:
			b.pressed.emit()
			return true
	return false


func _note(text: String) -> void:
	if text != "":
		_log.append(text)


func finish() -> void:
	if not is_open():
		return
	_panel.hide()
	var id := str(convo.get("id", ""))
	var steps := _steps + int(ctx.get("extra_steps", 0))
	convo = {}
	if turn_manager:
		for line in _log:
			turn_manager.combat_message.emit(line)
		if turn_manager.player and not turn_manager.is_over:
			turn_manager.player.input_enabled = true
		if steps > 0:
			turn_manager.advance(steps)
		turn_manager.quests_changed.emit()
	finished.emit(id)


# --- Input ----------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not is_open() or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k := event as InputEventKey
	var buttons := _choices.get_children().filter(func(b: Node) -> bool: return b is Button and not b.is_queued_for_deletion())
	if k.keycode >= KEY_1 and k.keycode <= KEY_9:
		var i := k.keycode - KEY_1
		var enabled := buttons.filter(func(b: Button) -> bool: return b.text.begins_with("%d." % (i + 1)))
		if not enabled.is_empty() and not enabled[0].disabled:
			enabled[0].pressed.emit()
		get_viewport().set_input_as_handled()
	elif k.keycode == KEY_ESCAPE and not forced:
		finish()
		get_viewport().set_input_as_handled()
	elif k.keycode in [KEY_W, KEY_UP, KEY_S, KEY_DOWN]:
		_move_focus(buttons, -1 if k.keycode in [KEY_W, KEY_UP] else 1)
		get_viewport().set_input_as_handled()
	elif k.keycode in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		var f := get_viewport().gui_get_focus_owner()
		if f is Button and buttons.has(f) and not f.disabled:
			f.pressed.emit()
		elif buttons.size() == 1 and not buttons[0].disabled:
			buttons[0].pressed.emit()
		get_viewport().set_input_as_handled()


# --- Building the panel (placeholder look) -------------------------------------

func _build() -> void:
	_panel = PanelContainer.new()
	_panel.anchor_left = 0.08
	_panel.anchor_right = 0.92
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_top = -250
	_panel.offset_bottom = -16
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.1, 0.15, 0.94)
	style.border_color = Color(0.94, 0.66, 0.35)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(14)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_panel.add_child(box)
	_name = Label.new()
	_name.add_theme_color_override("font_color", Color(0.94, 0.66, 0.35))
	_name.add_theme_font_size_override("font_size", 18)
	box.add_child(_name)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.add_theme_font_size_override("normal_font_size", 17)
	_text.add_theme_font_size_override("italics_font_size", 17)
	box.add_child(_text)
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 2)
	box.add_child(_choices)
	_hint = Label.new()
	_hint.add_theme_color_override("font_color", Color(0.65, 0.6, 0.72))
	_hint.add_theme_font_size_override("font_size", 12)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(_hint)


func _add_button(text: String, action: Callable, enabled: bool) -> void:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.flat = true
	b.disabled = not enabled
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_disabled_color", Color(0.5, 0.47, 0.55))
	b.add_theme_color_override("font_focus_color", Color(0.94, 0.66, 0.35))
	b.add_theme_color_override("font_hover_color", Color(0.94, 0.66, 0.35))
	b.pressed.connect(action)
	_choices.add_child(b)
	_hint.text = ""


## W / Up and S / Down: the previous or next choice that can be picked (wraps around).
func _move_focus(buttons: Array, dir: int) -> void:
	var usable := buttons.filter(func(b: Button) -> bool: return not b.disabled)
	if usable.is_empty():
		return
	var i := usable.find(get_viewport().gui_get_focus_owner())
	i = (0 if dir > 0 else usable.size() - 1) if i < 0 else posmod(i + dir, usable.size())
	(usable[i] as Button).grab_focus()


func _focus_first() -> void:
	for b in _choices.get_children():
		if b is Button and not b.disabled:
			var ref: WeakRef = weakref(b)
			(func() -> void:
				var button := ref.get_ref() as Button
				if button and button.is_inside_tree():
					button.grab_focus()).call_deferred()
			return


## *action* -> italics.
func _format(text: String) -> String:
	var re := RegEx.create_from_string("\\*([^*]+)\\*")
	return re.sub(text, "[i]$1[/i]", true)
