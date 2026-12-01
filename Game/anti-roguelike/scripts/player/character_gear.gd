class_name CharacterGear
extends Node
## Prototype of gear without per-part animation. Add as a child of a GridPlayer.
##
## 1. Gloves are a colour swap: a per-frame mask marks the hand pixels, and the
##    gear_recolor shader repaints them. No new sprite frames needed.
## 2. Held items hang off an attachment point (a Marker2D) that follows the right
##    hand's position in every frame. Only position changes, so pixels stay crisp.
## Masks and hand points come from the player's sprite data (tools/build_sprite_data.py).
##
## Prototype keys: G cycles gloves, H toggles the held item.
## Equipping (gloves on, torch out) costs 1 step; unequipping is free (GDD: Steps).

const GLOVES := [
	{"name": "bare hands"},
	{"name": "leather gloves", "dark": Color("4a2c18"), "mid": Color("7a4a28"), "light": Color("a8703e")},
	{"name": "iron gauntlets", "dark": Color("3c4048"), "mid": Color("6e7680"), "light": Color("aab4bc")},
]
const DEFAULT_KEYS := {&"cycle_gloves": KEY_G, &"toggle_held_item": KEY_H}

signal gear_changed(description: String)

## The marker the held item hangs from.
@export var hand_point: Marker2D
## The held item sprite (child of hand_point).
@export var held_item: Sprite2D
## Draws the holding hand again on top of the item's handle, so it looks gripped.
## Same texture as the body, shader set to show only the right-hand mask.
@export var hand_overlay: Sprite2D

var glove_index := 0
var item_visible := true
## The G / H prototype keys. The Inventory turns them off and drives the look itself.
var prototype_keys := true
## Glove tones set by the Inventory ({dark, mid, light}), or {} for bare hands.
var _tones := {}

@onready var player: GridPlayer = get_parent()


func _ready() -> void:
	_ensure_input_actions()
	player.frame_shown.connect(_on_frame_shown)
	_apply_gloves()
	if held_item:
		held_item.visible = item_visible


func _unhandled_input(event: InputEvent) -> void:
	if not prototype_keys:
		return
	if event.is_action_pressed(&"cycle_gloves"):
		cycle_gloves()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"toggle_held_item"):
		toggle_held_item()
		get_viewport().set_input_as_handled()


func cycle_gloves() -> void:
	var next := (glove_index + 1) % GLOVES.size()
	if next != 0 and not _spend_equip_step():
		return
	glove_index = next
	_apply_gloves()


func toggle_held_item() -> void:
	if not item_visible and not _spend_equip_step():
		return
	item_visible = not item_visible
	if held_item:
		held_item.visible = item_visible
	_on_frame_shown(player.current_anim, player.facing, player.current_frame)
	gear_changed.emit(describe())


## Equipping takes a step, spent like a wait. False if the player can't act right now.
func _spend_equip_step() -> bool:
	return player.input_enabled and player.try_wait()


## Recolour the hands with [param tones] ({dark, mid, light}), or {} for bare hands.
## Used by the Inventory (no step: it spends its own).
func set_glove_tones(tones: Dictionary) -> void:
	_tones = tones
	_apply_gloves()


## Hold [param texture] in the right hand (null = nothing), hung at [param offset].
func set_held(texture: Texture2D, offset: Vector2) -> void:
	item_visible = texture != null
	if held_item:
		held_item.texture = texture
		held_item.offset = offset
		held_item.visible = item_visible
	_on_frame_shown(player.current_anim, player.facing, player.current_frame)


func describe() -> String:
	return "%s, %s" % [GLOVES[glove_index].name, "holding a torch" if item_visible else "empty-handed"]


func _apply_gloves() -> void:
	var glove: Dictionary = _tones if not _tones.is_empty() else GLOVES[glove_index]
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


func _on_frame_shown(anim: String, direction: Vector2i, index: int) -> void:
	var strip := player.sprites.strip(anim, direction)
	if strip.is_empty():
		return
	var mat := player.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("region_mask", _at(strip.hand_masks, index))
	if hand_point:
		var p: Variant = _at(strip.hand_points, index)
		if p != null:
			hand_point.position = p
		# Facing up or left, the right hand is on the far side of the body: draw the item behind him.
		# (show_behind_parent goes on the marker, whose parent is the body sprite.)
		hand_point.show_behind_parent = direction == Vector2i.UP or direction == Vector2i.LEFT
	if hand_overlay:
		# Only needed when the item is in front of the body (facing down or right).
		var in_front := direction == Vector2i.DOWN or direction == Vector2i.RIGHT
		var r_mask: Variant = _at(strip.hand_r_masks, index)
		hand_overlay.visible = item_visible and in_front and r_mask != null
		hand_overlay.texture = player.texture
		var m := hand_overlay.material as ShaderMaterial
		if m:
			m.set_shader_parameter("region_mask", r_mask)


static func _at(arr: Array, index: int) -> Variant:
	return arr[index] if index < arr.size() else null


static func _ensure_input_actions() -> void:
	for action: StringName in DEFAULT_KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		var ev := InputEventKey.new()
		ev.physical_keycode = DEFAULT_KEYS[action]
		InputMap.action_add_event(action, ev)
