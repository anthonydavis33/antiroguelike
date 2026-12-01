class_name NpcOverlay
extends Node2D
## Drawn above an NPC: a health bar once it's hurt or fighting, a "!" when it
## spots the player ("?" when it loses them), and, once the player has seen it die
## in an earlier loop, small icons of what it drops (LoopState.known_loot).
## Placeholder visuals.

const BAR_SIZE := Vector2(40, 5)
const HEAD_Y := -62.0
const LOOT_ICON := 16.0

var _mark := ""
var _mark_tween: Tween


func _ready() -> void:
	z_index = 30
	z_as_relative = false


func alert() -> void:
	_flash("!")


func lost() -> void:
	_flash("?")


func _flash(text: String) -> void:
	_mark = text
	modulate.a = 1.0
	queue_redraw()
	if _mark_tween:
		_mark_tween.kill()
	_mark_tween = create_tween()
	_mark_tween.tween_interval(1.2)
	_mark_tween.tween_callback(func() -> void:
		_mark = ""
		queue_redraw())


func _draw() -> void:
	var npc := get_parent() as RouteNPC
	if npc == null or npc.dead or npc.stats == null:
		return
	var font := ThemeDB.fallback_font
	if _mark != "":
		var col := Color(1, 0.85, 0.2) if _mark == "!" else Color(0.85, 0.85, 0.95)
		draw_string_outline(font, Vector2(-5, HEAD_Y - 12), _mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 6, Color(0.1, 0.08, 0.1))
		draw_string(font, Vector2(-5, HEAD_Y - 12), _mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, col)
	var fighting := npc.state != RouteNPC.State.FOLLOW
	var bar := npc.hp < npc.stats.max_hp or fighting
	_draw_known_loot(npc, bar)
	if not bar:
		return
	var r := Rect2(Vector2(-BAR_SIZE.x / 2.0, HEAD_Y), BAR_SIZE)
	draw_rect(r.grow(1.0), Color(0.1, 0.08, 0.1))
	if LoopState.knows_stat(npc.stats.kind, "hp"):
		var f := float(npc.hp) / float(npc.stats.max_hp)
		draw_rect(Rect2(r.position, Vector2(r.size.x * f, r.size.y)), Color(0.85, 0.2, 0.2))
	else:
		# Hit points not learned yet: an unknown bar.
		draw_rect(r, Color(0.35, 0.35, 0.4))
		draw_string(font, r.position + Vector2(r.size.x / 2.0 - 3, -2), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)


## What it drops, if the player has seen it drop in an earlier loop.
func _draw_known_loot(npc: RouteNPC, above_bar: bool) -> void:
	if npc.world == null or npc.loot.is_empty():
		return
	var known: Dictionary = LoopState.known_loot.get(npc.world._npc_key(npc), {})
	if known.is_empty():
		return
	# Centred over the head: where the health bar goes, or just above it when it shows.
	var x := -(known.size() * (LOOT_ICON + 2) - 2) / 2.0
	var y := HEAD_Y - LOOT_ICON - 3.0 if above_bar else HEAD_Y - LOOT_ICON / 2.0
	draw_rect(Rect2(Vector2(x - 2, y - 2), Vector2(known.size() * (LOOT_ICON + 2) + 2, LOOT_ICON + 4)), Color(0.1, 0.08, 0.1, 0.7))
	for id in known:
		ItemData.draw_icon(self, str(id), Rect2(Vector2(x, y), Vector2(LOOT_ICON, LOOT_ICON)))
		x += LOOT_ICON + 2
