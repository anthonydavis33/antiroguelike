extends SceneTree
## Headless checks of swappable parts (wiki: modular-characters): a CharacterLook on a
## skeleton reads its kind's parts list, defaults to each slot's first option, shows
## dropdowns in the inspector, draws a chosen layer over the body on every frame
## (behind it where the parts file says so) and tints the body.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path Game/anti-roguelike -s res://tests/test_parts.gd

const CAVE := "res://scenes/areas/first_cave.tscn"
const FIXTURE := "res://tests/fixtures/parts/parts.json"

var _fails := 0


func _initialize() -> void:
	OpeningScene.skip = true
	LoopState.reset()
	DayState.reset()
	var scene: Node2D = load(CAVE).instantiate()
	var skel: RouteNPC = scene.get_node("Actors/Skeleton1")
	# Skeleton 1 swaps its own look for one reading the test fixture.
	var old := skel.get_node("Look")
	skel.remove_child(old)
	old.free()
	var look := CharacterLook.new()
	look.name = "Look"
	look.parts_file = FIXTURE
	skel.add_child(look)
	# Skeletons 2 and 3 wear the real warrior parts, picked in the cave scene.
	var skel2: RouteNPC = scene.get_node("Actors/Skeleton2")
	var skel3: RouteNPC = scene.get_node("Actors/Skeleton3")
	var real: CharacterLook = skel2.get_node("Look")
	var tm: TurnManager = scene.get_node("TurnManager")
	tm.auto_restart = false
	root.add_child(scene)
	for i in 3:
		await process_frame

	_check(skel.look == look, "the skeleton finds its look")
	_check(real.slots() == ["legs", "shoulders", "head", "bone colour"], "the skeleton's own parts file (%s)" % str(real.slots()))
	_check(real.wearing() == ["a single pauldron", "a dented helmet"], "inspect names what it wears (%s)" % str(real.wearing()))
	_check(skel2.loot.get("dented-helmet") == 1 and skel2.loot.get("pauldron") == 1 and skel2.loot.get("gold") == 5,
			"worn parts join its loot (%s)" % str(skel2.loot))
	_check(skel2._body.material == null, "off-white bones: no recolour")
	_check(skel3._body.material is ShaderMaterial and skel3._body.self_modulate == Color.WHITE, "grey bones recolour the body, not tint it")
	_check(real.layer("head") != null and real.layer("head").texture != null, "the helmet layer is drawn")
	var insp := tm.get_node_or_null("../InspectMode")
	if insp == null:
		for n in scene.find_children("*", "InspectMode", true, false):
			insp = n
	if insp:
		var info: Dictionary = insp.describe(skel2.cell)
		var said := "
".join((info.get("lines", []) as Array).map(func(l: Array) -> String: return str(l[0])))
		_check(said.contains("It wears a single pauldron and a dented helmet."), "inspect says what it wears")
	_check(look.slots() == ["shoulders", "bone colour"], "slots in the file's order (%s)" % str(look.slots()))
	_check(look.chosen("shoulders") == "none" and look.chosen("bone colour") == "off-white", "first option by default")
	_check(look.layer("shoulders") == null and skel._body.self_modulate == Color.WHITE, "defaults: no layer, no tint")
	var props := look.get_property_list().map(func(p: Dictionary) -> String: return p.name)
	_check(props.has("part_shoulders") and props.has("part_bone_colour"), "a dropdown per slot in the inspector")
	var hint: String = look.get_property_list().filter(func(p: Dictionary) -> bool: return p.name == "part_shoulders")[0].hint_string
	_check(hint == "none,pauldrons", "listing its options (%s)" % hint)

	# Picked in the inspector (as the scene would store it).
	look.set("part_shoulders", "pauldrons")
	look.set("part_bone_colour", "yellowed")
	_check(look.choices == {"shoulders": "pauldrons", "bone colour": "yellowed"}, "choices are stored (%s)" % str(look.choices))
	look.setup(skel._body, skel.get_node("PartsBehind"), skel.get_node("PartsFront"))
	skel._show("idle", 0, Vector2i.DOWN)
	var p := look.layer("shoulders")
	_check(p != null and p.visible and p.texture != null and p.get_parent().name == "PartsFront", "pauldrons drawn over the body")
	_check(skel._body.self_modulate == Color("#e9d9a6"), "the body is tinted yellowed")
	var south := p.texture
	skel._show("walk", 2, Vector2i.RIGHT)
	_check(p.texture != south and p.visible, "a frame the part lacks falls back to its idle for that facing")
	_check(skel.get_children().find(skel.get_node("PartsBehind")) < skel.get_children().find(skel._body) \
			and skel.get_children().find(skel._body) < skel.get_children().find(skel.get_node("PartsFront")), "behind / body / front order")
	_check(look.describe() == "shoulders: pauldrons, bone colour: yellowed", "describe (%s)" % look.describe())

	# Saved with the scene and loaded again.
	var packed := PackedScene.new()
	var copy := CharacterLook.new()
	copy.parts_file = FIXTURE
	copy.choices = {"shoulders": "pauldrons"}
	packed.pack(copy)
	var again: CharacterLook = packed.instantiate()
	_check(again.choices == {"shoulders": "pauldrons"}, "choices survive saving the scene")
	_check(look._get_configuration_warnings().is_empty(), "no warnings with a parts file")
	var bare := CharacterLook.new()
	bare.parts_file = "res://nowhere/parts.json"
	_check(not bare._get_configuration_warnings().is_empty(), "a missing parts file warns in the editor")
	for o: Object in [copy, again, bare]:
		o.free()
	print("FAILS: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)
