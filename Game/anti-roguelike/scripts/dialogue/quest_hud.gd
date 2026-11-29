class_name QuestHud
extends CanvasLayer
## Today's quests, top right (placeholder look): started ones with their stage, and
## ones finished or failed today. Created at runtime by the TurnManager.

var _label: Label


func _ready() -> void:
	layer = 3
	_label = Label.new()
	_label.anchor_left = 1.0
	_label.anchor_right = 1.0
	_label.offset_left = -360
	_label.offset_right = -16
	_label.offset_top = 48
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.add_theme_font_size_override("font_size", 15)
	_label.add_theme_color_override("font_color", Color(0.98, 0.93, 0.8))
	_label.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.1))
	_label.add_theme_constant_override("outline_size", 5)
	add_child(_label)
	refresh()


func refresh() -> void:
	var rows: PackedStringArray = []
	for q: String in DayState.quests:
		var e: Dictionary = DayState.quests[q]
		var name := DialogueDB.quest_name(q)
		match str(e.get("state", "")):
			"started":
				var stage := str(e.get("stage", "")).replace("-", " ")
				rows.append("◆ %s%s" % [name, (": " + stage) if stage != "" else ""])
			"done":
				rows.append("✓ %s" % name)
			"failed":
				rows.append("✗ %s (failed)" % name)
	_label.text = ("Quests\n" + "\n".join(rows)) if not rows.is_empty() else ""
