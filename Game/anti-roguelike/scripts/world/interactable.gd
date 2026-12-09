@tool
class_name Interactable
extends Node2D
## Something in the world the player can use: a sword stuck in a tree, a well, a
## chest, a sign (wiki: interactables). Press E facing its cell (or standing on it)
## to start one of its [member conversations], written in the Design Editor like any
## other: stat checks ("check: strength 3, fail -> too-heavy"), "gives <item>",
## "sets flag <name>", "player learns <fact>" all work.
##
## Put it in the area at the cell of the thing (usually next to a prop scene). The
## conversations' first speaker doesn't have to be a wiki character: the dialogue
## pitch can be narration ("**The sword:** ...").
##
## [member gone_flag]: when that flag is set (today, or forever), the nodes in
## [member hide_when_gone] are hidden, e.g. the sword after Seth pulls it out. The
## next loop the flag is clear again, so the sword is back.
##
## Shown in the editor as a small cyan diamond; invisible in game.

const GROUP := &"interactables"

## Its id in the day's records (like an NPC's npc_id): "met", "talked to".
@export var npc_id: StringName = &""
## Its name in inspect (L) and in messages.
@export var display_name := ""
## Conversation ids (the dialogue file names), best first when several can start.
@export var conversations: PackedStringArray = []
## What looking at it says (inspect, L).
@export_multiline var description := ""
## The message when none of its conversations can start now. Empty: "Nothing happens."
@export var nothing_message := ""
## A dialogue flag that means it's gone (e.g. "took-tree-sword").
@export var gone_flag := ""
## Nodes hidden once [member gone_flag] is set (e.g. the sword's sprite).
@export var hide_when_gone: Array[NodePath] = []
@export var cell_size := Vector2i(64, 64):
	set(v):
		cell_size = v
		queue_redraw()


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	if not Engine.is_editor_hint():
		refresh()


## The movement cell it stands on.
func cell() -> Vector2i:
	return Vector2i((global_position / Vector2(cell_size)).floor())


## True once [member gone_flag] is set.
func is_gone() -> bool:
	return gone_flag != "" and (DayState.flags.has(gone_flag) or LoopState.flags.has(gone_flag))


## Show or hide [member hide_when_gone] (after a conversation, and on entering the area).
func refresh() -> void:
	var gone := is_gone()
	for path in hide_when_gone:
		var n := get_node_or_null(path) as CanvasItem
		if n:
			n.visible = not gone


func nothing_text() -> String:
	return nothing_message if nothing_message != "" else "Nothing happens."


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var c := Vector2(0, -cell_size.y * 0.25)
	var r := 9.0
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]),
			Color(0.3, 0.95, 1.0, 0.85))
