class_name CharacterGear
extends Node
## Prototype of gear without per-part animation. Add as a child of a GridPlayer.
##
## 1. Gloves are a colour swap: a per-direction mask marks the hand pixels, and the
##    gear_recolor shader repaints them. No new sprite frames needed.
## 2. Held items hang off an attachment point (a Marker2D) that is moved to the
##    hand's position for the current facing. Only position changes, so pixels stay crisp.
##    Later, animations will move the same marker per frame.
##
## Prototype keys: G cycles gloves, H toggles the held item.

const GLOVES := [
	{"name": "bare hands"},
	{"name": "leather gloves", "dark": Color("4a2c18"), "mid": Color("7a4a28"), "light": Color("a8703e")},
	{"name": "iron gauntlets", "dark": Color("3c4048"), "mid": Color("6e7680"), "light": Color("aab4bc")},
]
const DEFAULT_KEYS := {&"cycle_gloves": KEY_G, &"toggle_held_item": KEY_H}

signal gear_changed(description: String)

@export_group("Hand masks")
@export var mask_down: Texture2D
@export var mask_up: Texture2D
@export var mask_left: Texture2D
@export var mask_right: Texture2D

@export_group("Hand attachment point")
## The marker the held item hangs from.
@export var hand_point: Marker2D
## The held item sprite (child of hand_point).
@export var held_item: Sprite2D
## Draws the holding hand again on top of the item's handle, so it looks gripped.
## Same texture as the body, shader set to show only the hand_r mask.
@export var hand_overlay: Sprite2D
@export var hand_r_mask_down: Texture2D
@export var hand_r_mask_right: Texture2D
## Hand position per facing, in pixels from the sprite's centre.
## Whole pixels keep the item on the pixel grid.
@export var hand_down := Vector2(-18, 10)
@export var hand_up := Vector2(15, 10)
@export var hand_left := Vector2(1, 12)
@export var hand_right := Vector2(-3, 13)

var glove_index := 0
var item_visible := true

@onready var player: GridPlayer = get_parent()


func _ready() -> void:
	_ensure_input_actions()
	player.facing_changed.connect(_on_facing_changed)
	_on_facing_changed(player.facing)
	_apply_gloves()
	if held_item:
		held_item.visible = item_visible


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"cycle_gloves"):
		cycle_gloves()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"toggle_held_item"):
		toggle_held_item()
		get_viewport().set_input_as_handled()


func cycle_gloves() -> void:
	glove_index = (glove_index + 1) % GLOVES.size()
	_apply_gloves()


func toggle_held_item() -> void:
	item_visible = not item_visible
	if held_item:
		held_item.visible = item_visible
	_update_overlay(player.facing)
	gear_changed.emit(describe())


func describe() -> String:
	return "%s, %s" % [GLOVES[glove_index].name, "holding a torch" if item_visible else "empty-handed"]


func _apply_gloves() -> void:
	var mat := player.material as ShaderMaterial
	if mat == null:
		push_warning("CharacterGear: the player sprite needs a ShaderMaterial using gear_recolor.gdshader")
		return
	var glove: Dictionary = GLOVES[glove_index]
	for m in _materials():
		m.set_shader_parameter("recolor_on", glove.has("mid"))
		if glove.has("mid"):
			m.set_shader_parameter("tone_dark", glove.dark)
			m.set_shader_parameter("tone_mid", glove.mid)
			m.set_shader_parameter("tone_light", glove.light)
	gear_changed.emit(describe())


func _materials() -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for node: CanvasItem in [player, hand_overlay]:
		if node and node.material is ShaderMaterial:
			out.append(node.material)
	return out


func _on_facing_changed(direction: Vector2i) -> void:
	var mat := player.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("region_mask", _pick(direction, mask_down, mask_up, mask_left, mask_right))
	if hand_point:
		hand_point.position = _pick(direction, hand_down, hand_up, hand_left, hand_right)
		# Facing up or left, the right hand is on the far side of the body: draw the item behind him.
		# (show_behind_parent goes on the marker, whose parent is the body sprite.)
		hand_point.show_behind_parent = direction == Vector2i.UP or direction == Vector2i.LEFT
	_update_overlay(direction)


func _update_overlay(direction: Vector2i) -> void:
	if hand_overlay == null:
		return
	# Only needed when the item is in front of the body (facing down or right).
	var in_front := direction == Vector2i.DOWN or direction == Vector2i.RIGHT
	hand_overlay.visible = item_visible and in_front
	hand_overlay.texture = player.texture
	var m := hand_overlay.material as ShaderMaterial
	if m:
		m.set_shader_parameter("region_mask", hand_r_mask_right if direction == Vector2i.RIGHT else hand_r_mask_down)


func _pick(direction: Vector2i, down: Variant, up: Variant, left: Variant, right: Variant) -> Variant:
	match direction:
		Vector2i.UP:
			return up
		Vector2i.LEFT:
			return left
		Vector2i.RIGHT:
			return right
		_:
			return down


static func _ensure_input_actions() -> void:
	for action: StringName in DEFAULT_KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		var ev := InputEventKey.new()
		ev.physical_keycode = DEFAULT_KEYS[action]
		InputMap.action_add_event(action, ev)
