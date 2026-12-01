class_name CombatHud
extends CanvasLayer
## The player's hit points and a short log of what just happened in combat
## (bottom left). The TurnManager adds one when the player has CombatStats.
## Placeholder visuals.

const LOG_LINES := 4

var turn_manager: TurnManager
var _hp: Label
var _log: Label
var _lines: PackedStringArray = []
var _log_tween: Tween


func _ready() -> void:
	layer = 3
	_hp = _label(Vector2(12, -40), 26)
	_log = _label(Vector2(12, -44 - 24 * LOG_LINES), 24 * LOG_LINES)
	_log.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	refresh()


func _label(offset: Vector2, height: float) -> Label:
	var l := Label.new()
	l.anchor_top = 1.0
	l.anchor_bottom = 1.0
	l.offset_left = offset.x
	l.offset_right = offset.x + 900
	l.offset_top = offset.y
	l.offset_bottom = offset.y + height
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.1))
	l.add_theme_constant_override("outline_size", 5)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func refresh() -> void:
	if _hp == null or turn_manager == null or turn_manager.player == null or turn_manager.player.stats == null:
		return
	var p := turn_manager.player
	_hp.text = "HP %d / %d" % [p.hp, p.stats.max_hp]
	if p.stats.max_mana_total() > 0:
		_hp.text += "    Mana %d / %d" % [p.mana, p.stats.max_mana_total()]
	_hp.modulate = Color(1, 0.55, 0.5) if p.hp * 3 <= p.stats.max_hp else Color.WHITE


func add_line(text: String) -> void:
	_lines.append(text)
	while _lines.size() > LOG_LINES:
		_lines.remove_at(0)
	_log.text = "\n".join(_lines)
	_log.modulate.a = 1.0
	if _log_tween:
		_log_tween.kill()
	_log_tween = create_tween()
	_log_tween.tween_interval(6.0)
	_log_tween.tween_property(_log, "modulate:a", 0.0, 1.0)
	_log_tween.tween_callback(func() -> void: _lines.clear())
	refresh()
