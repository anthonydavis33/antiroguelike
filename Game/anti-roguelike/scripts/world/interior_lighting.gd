class_name InteriorLighting
extends Node
## Indoor light (wiki: dusk-lighting). When the player is inside a building, the area's
## CanvasModulate dims to [member inside_color] and the [member lights] fade in (sun
## through a window, a stove's glow), so normal-mapped sprites get shaded by them.
## Outside it goes back to daylight, reddened after the catastrophe.

@export var buildings: BuildingBuilder
@export var tint: CanvasModulate
@export var turn_manager: TurnManager
## Lights that only shine indoors. Their energy is kept and faded in.
@export var lights: Array[Light2D] = []
@export var inside_color := Color(0.46, 0.42, 0.52)
@export var outside_color := Color.WHITE
## Outside colour once the catastrophe has happened (matches LoopHud's reddening).
@export var catastrophe_tint := Color(1.0, 0.55, 0.5)
@export var fade_time := 0.35

var inside := false
var _energy := {}
var _tween: Tween


func _ready() -> void:
	for l in lights:
		_energy[l] = l.energy
		l.energy = 0.0
		l.enabled = false
	_apply(false, true)


func _process(_delta: float) -> void:
	if buildings == null:
		return
	var now := buildings.inside_building() >= 0
	if now != inside:
		_apply(now, false)


func _apply(now: bool, instant: bool) -> void:
	inside = now
	if _tween:
		_tween.kill()
	var outside := outside_color
	if turn_manager and turn_manager.catastrophe_happened:
		outside = outside * catastrophe_tint
	var target := inside_color if inside else outside
	var t := 0.0 if instant else fade_time
	if t <= 0.0:
		if tint:
			tint.color = target
		for l in lights:
			l.enabled = inside
			l.energy = _energy[l] if inside else 0.0
		return
	_tween = create_tween().set_parallel()
	if tint:
		_tween.tween_property(tint, "color", target, t)
	for l in lights:
		if inside:
			l.enabled = true
		_tween.tween_property(l, "energy", _energy[l] if inside else 0.0, t)
	if not inside:
		_tween.chain().tween_callback(func() -> void:
			for l in lights:
				l.enabled = false)
