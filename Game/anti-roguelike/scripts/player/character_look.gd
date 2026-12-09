@tool
class_name CharacterLook
extends Node2D
## Which of its kind's swappable parts one character wears (wiki: modular-characters).
## Add it as a child of a RouteNPC. Each kind lists its parts in a parts.json next to
## its sprites.json, e.g. art/characters/skeleton/parts.json:
##
##   {"slots": {
##     "legs": {"options": {
##       "bare bones": {},
##       "ragged pants": {"layer": "parts/legs-ragged-pants/sprites.json"}}},
##     "bone colour": {"options": {
##       "off-white": {},
##       "yellowed": {"tint": "#efe2b8"}}}}}
##
## The first option of a slot is the default. An option can have:
##   "layer":  a sprites.json (relative to parts.json) whose frames have the same names
##             as the body's (idle_south, walk_east_2, attack_north_0 ...). It is drawn
##             over the body and follows every frame; a missing frame falls back to the
##             idle frame of that facing.
##   "behind": facings where the layer is drawn behind the body, e.g. ["north"] for a
##             shield on the back.
##   "tint":   a colour the body is multiplied by (everything on it, sword included).
##   "recolour": a colour the body's pale, low-saturation pixels (bones) are turned
##             toward, keeping their shading; saturated ones (rust, a sword) stay. Use
##             it for bone colour: "grey" really goes grey. (recolour.gdshader)
##   "wears":  how inspect names it, e.g. "a dented helmet" ("It wears a dented helmet.").
##   "drops":  an item id (data/items) it drops when it dies, added to its loot.
##
## In the inspector, every slot is a dropdown under "Parts", and the editor shows a
## preview of the body (idle, facing its start facing) with the chosen parts. Picked
## by hand per character, so it looks the same every loop (deterministic-world).

## parts.json to use. Empty: the one next to the parent's sprite_data_path.
@export_file("*.json") var parts_file := "":
	set(v):
		parts_file = v
		_data = {}
		notify_property_list_changed()
		queue_redraw()

## {slot: option name}. Missing slots use their first option.
var choices: Dictionary = {}:
	set(v):
		choices = v
		queue_redraw()

const RECOLOUR := preload("res://scripts/player/recolour.gdshader")

var _data := {}
## Runtime layers: {slot: {sprite: Sprite2D, sprites: CharacterSprites, behind: Array}}.
var _layers := {}
var _body: Sprite2D
var _front: Node2D
var _back: Node2D


func _ready() -> void:
	queue_redraw()


# --- Data --------------------------------------------------------------------------

func path() -> String:
	if parts_file != "":
		return parts_file
	var sp := str(get_parent().get("sprite_data_path")) if get_parent() else ""
	return sp.get_base_dir().path_join("parts.json") if sp not in ["", "<null>"] else ""


func data() -> Dictionary:
	if _data.is_empty():
		var p := path()
		if p != "" and FileAccess.file_exists(p):
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
			if d is Dictionary:
				_data = d
	return _data


func slots() -> Array:
	return data().get("slots", {}).keys()


func options(slot: String) -> Array:
	return data().get("slots", {}).get(slot, {}).get("options", {}).keys()


## The option chosen for [param slot] (its first option if none was picked).
func chosen(slot: String) -> String:
	var opts := options(slot)
	var c := str(choices.get(slot, ""))
	return c if opts.has(c) else (str(opts[0]) if not opts.is_empty() else "")


func option(slot: String) -> Dictionary:
	return data().get("slots", {}).get(slot, {}).get("options", {}).get(chosen(slot), {})


## Pick [param name] for [param slot] (e.g. from a test or a cutscene).
func choose(slot: String, name: String) -> void:
	var c := choices.duplicate()
	c[slot] = name
	choices = c
	if _body:
		setup(_body, _back, _front)


## What inspect says it wears: ["ragged pants", "a dented helmet"], from each chosen
## option's "wears".
func wearing() -> Array[String]:
	var out: Array[String] = []
	for s: String in slots():
		var w := str(option(s).get("wears", ""))
		if w != "":
			out.append(w)
	return out


## Items its chosen parts drop when it dies: {item id: 1}.
func drops() -> Dictionary:
	var out := {}
	for s: String in slots():
		var id := str(option(s).get("drops", ""))
		if id != "":
			out[id] = int(out.get(id, 0)) + 1
	return out


## "legs: ragged pants, bone colour: yellowed" (for debugging).
func describe() -> String:
	var parts: Array[String] = []
	for s: String in slots():
		parts.append("%s: %s" % [s, chosen(s)])
	return ", ".join(parts)


# --- Inspector: one dropdown per slot ------------------------------------------------

func _get_property_list() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append({"name": "choices", "type": TYPE_DICTIONARY, "usage": PROPERTY_USAGE_STORAGE})
	if slots().is_empty():
		return out
	out.append({"name": "Parts", "type": TYPE_NIL, "usage": PROPERTY_USAGE_GROUP, "hint_string": "part_"})
	for s: String in slots():
		out.append({"name": "part_" + s.replace(" ", "_"), "type": TYPE_STRING, "hint": PROPERTY_HINT_ENUM,
				"hint_string": ",".join(options(s)), "usage": PROPERTY_USAGE_EDITOR})
	return out


func _get(property: StringName) -> Variant:
	var p := str(property)
	if p.begins_with("part_"):
		return chosen(_slot(p))
	return null


func _set(property: StringName, value: Variant) -> bool:
	var p := str(property)
	if p.begins_with("part_"):
		var c := choices.duplicate()
		c[_slot(p)] = str(value)
		choices = c
		return true
	return false


## The slot of inspector property [param p] ("part_bone_colour" -> "bone colour").
func _slot(p: String) -> String:
	for s: String in slots():
		if "part_" + s.replace(" ", "_") == p:
			return s
	return p.substr(5)


func _get_configuration_warnings() -> PackedStringArray:
	if path() == "":
		return ["Set the parent's sprite_data_path, or parts_file."]
	if data().is_empty():
		return ["No parts file at %s yet. List the kind's parts there (see this script's notes)." % path()]
	return []


# --- Runtime -----------------------------------------------------------------------

## Build the layers. [param back] is drawn before [param body], [param front] after it.
func setup(body: Sprite2D, back: Node2D, front: Node2D) -> void:
	_body = body
	_back = back
	_front = front
	for l: Dictionary in _layers.values():
		l.sprite.queue_free()
	_layers.clear()
	var base := path().get_base_dir()
	var tint := Color.WHITE
	var recolour := ""
	for s: String in slots():
		var o := option(s)
		if o.has("tint"):
			tint *= Color(str(o.tint))
		if o.has("recolour"):
			recolour = str(o.recolour)
		if str(o.get("layer", "")) == "":
			continue
		var spr := Sprite2D.new()
		spr.name = "Part_" + s.to_pascal_case()
		front.add_child(spr)
		_layers[s] = {"sprite": spr, "sprites": CharacterSprites.load_from(base.path_join(str(o.layer))), "behind": o.get("behind", [])}
	body.self_modulate = tint
	if recolour != "":
		var m := ShaderMaterial.new()
		m.shader = RECOLOUR
		m.set_shader_parameter("target", Color(recolour))
		body.material = m
	else:
		body.material = null


## Show the parts for body frame [param index] of [param anim] facing [param dir].
func show_frame(anim: String, index: int, dir: Vector2i) -> void:
	var facing: String = CharacterSprites.DIR_NAMES.get(dir, "south")
	for l: Dictionary in _layers.values():
		var cs: CharacterSprites = l.sprites
		var frames: Array = cs.strip(anim, dir).get("frames", [])
		if frames.is_empty():
			frames = cs.strip("idle", dir).get("frames", [])
		var spr: Sprite2D = l.sprite
		spr.visible = not frames.is_empty()
		if spr.visible:
			spr.texture = frames[clampi(index, 0, frames.size() - 1)]
		var parent := _back if (l.behind as Array).has(facing) else _front
		if spr.get_parent() != parent:
			spr.reparent(parent, false)


## The layer sprite of [param slot] (tests), or null.
func layer(slot: String) -> Sprite2D:
	return _layers.get(slot, {}).get("sprite")


# --- Editor preview ----------------------------------------------------------------

func _draw() -> void:
	if not Engine.is_editor_hint() or get_parent() == null:
		return
	var face: Vector2i = get_parent().get("start_facing") if get_parent().get("start_facing") != null else Vector2i.DOWN
	var facing: String = {Vector2i.UP: "north", Vector2i.LEFT: "west", Vector2i.RIGHT: "east"}.get(face, "south")
	var body := _idle(str(get_parent().get("sprite_data_path")), facing)
	var tint := Color.WHITE
	var behind: Array[Texture2D] = []
	var front: Array[Texture2D] = []
	var base := path().get_base_dir()
	for s: String in slots():
		var o := option(s)
		if o.has("tint"):
			tint *= Color(str(o.tint))
		if o.has("recolour"):  # close enough for a preview: the real one spares the sword
			var r := Color(str(o.recolour))
			tint *= Color(r.r / 0.93, r.g / 0.87, r.b / 0.75)
		if str(o.get("layer", "")) != "":
			var t := _idle(base.path_join(str(o.layer)), facing)
			if t:
				(behind if (o.get("behind", []) as Array).has(facing) else front).append(t)
	for t in behind:
		draw_texture(t, -t.get_size() / 2.0)
	if body:
		draw_texture(body, -body.get_size() / 2.0, tint)
	for t in front:
		draw_texture(t, -t.get_size() / 2.0)


## The idle frame for [param facing] from a sprites.json (editor preview).
static func _idle(json_path: String, facing: String) -> Texture2D:
	if json_path in ["", "<null>"] or not FileAccess.file_exists(json_path):
		return null
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	if not (d is Dictionary):
		return null
	var strip: Dictionary = d.get("strips", {}).get("idle_" + facing, d.get("strips", {}).get("idle_south", {}))
	var frames: Array = strip.get("frames", [])
	if frames.is_empty():
		return null
	return load(json_path.get_base_dir().path_join(str(frames[0])))
