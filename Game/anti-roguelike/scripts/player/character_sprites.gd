class_name CharacterSprites
extends RefCounted
## Loads a character's sprite data from a JSON file written by
## tools/build_sprite_data.py: for each animation and facing ("idle_south",
## "walk_east", ...) the frame textures plus, per frame, the hand masks and the
## right-hand attachment point used by CharacterGear.

const DIR_NAMES := {
	Vector2i.DOWN: "south", Vector2i.UP: "north",
	Vector2i.LEFT: "west", Vector2i.RIGHT: "east",
}

var _strips := {}


static func load_from(json_path: String) -> CharacterSprites:
	var out := CharacterSprites.new()
	var text := FileAccess.get_file_as_string(json_path)
	var data: Variant = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("CharacterSprites: can't read %s" % json_path)
		return out
	var base := json_path.get_base_dir()
	for key: String in data.strips:
		var s: Dictionary = data.strips[key]
		_strip_load(out, key, s, base)
	return out


static func _strip_load(out: CharacterSprites, key: String, s: Dictionary, base: String) -> void:
	var strip := {
		"frames": _textures(s.get("frames", []), base),
		"hand_masks": _textures(s.get("hand_masks", []), base),
		"hand_r_masks": _textures(s.get("hand_r_masks", []), base),
		"hand_points": [],
	}
	for p: Array in s.get("hand_points", []):
		strip.hand_points.append(Vector2(p[0], p[1]))
	out._strips[key] = strip


static func _textures(paths: Array, base: String) -> Array:
	var out := []
	for p: Variant in paths:
		out.append(LitTexture.load_lit(base.path_join(p)) if p else null)
	return out



func has(anim: String, direction: Vector2i) -> bool:
	return _strips.has(key(anim, direction))


## {frames, hand_masks, hand_r_masks, hand_points}; empty if missing.
func strip(anim: String, direction: Vector2i) -> Dictionary:
	return _strips.get(key(anim, direction), {})


func frame_count(anim: String, direction: Vector2i) -> int:
	return strip(anim, direction).get("frames", []).size()


static func key(anim: String, direction: Vector2i) -> String:
	return "%s_%s" % [anim, DIR_NAMES.get(direction, "south")]
