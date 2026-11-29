@tool
class_name SunBeam
extends PointLight2D
## Sunlight falling through a window: a soft, slanted beam drawn as the light's texture
## (narrow at the window, wider where it lands on the floor). Place the node at the
## window; the beam reaches [member length] pixels down, leaning [member lean] pixels
## sideways.

@export var window_width := 44.0:
	set(v):
		window_width = v
		_rebuild()
@export var floor_width := 96.0:
	set(v):
		floor_width = v
		_rebuild()
@export var length := 150.0:
	set(v):
		length = v
		_rebuild()
@export var lean := 40.0:
	set(v):
		lean = v
		_rebuild()
## How soft the edges are, in pixels.
@export var softness := 14.0:
	set(v):
		softness = v
		_rebuild()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree() and not Engine.is_editor_hint():
		return
	var pad := int(softness) + 2
	var w := int(maxf(window_width, floor_width) + absf(lean)) + pad * 2
	var h := int(length) + pad * 2
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var x0 := float(pad) + (absf(lean) if lean < 0 else 0.0)
	for y in h:
		var t := clampf((y - pad) / length, 0.0, 1.0)
		var centre := x0 + maxf(window_width, floor_width) / 2.0 + lean * t
		var half := lerpf(window_width, floor_width, t) / 2.0
		# Brightest near the window, fading toward the floor's far end.
		var along := 1.0 - 0.55 * t
		var end_fade := clampf((length + pad - y) / softness, 0.0, 1.0) * clampf((y - pad + softness) / softness, 0.0, 1.0)
		for x in w:
			var edge := clampf((half - absf(x - centre)) / softness + 0.5, 0.0, 1.0)
			var v := edge * along * end_fade
			img.set_pixel(x, y, Color(v, v, v, v))
	texture = ImageTexture.create_from_image(img)
	# The window is the top of the beam.
	offset = Vector2(w / 2.0 - (x0 + maxf(window_width, floor_width) / 2.0), h / 2.0 - pad)
