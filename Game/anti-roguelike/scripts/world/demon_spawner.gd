class_name DemonSpawner
extends Node
## After the catastrophe, demons pour out of the Maw and hunt the player (wiki:
## the-catastrophe, the-maw). The TurnManager makes one in every area at player level
## (not on the world map) and times it from the Maw data (MawFront).
##
## The journey across the world is faked: each demon is due to reach its prey
## [member arrive_steps] steps after the catastrophe (later the further the area is
## from the Maw). It appears out of sight, on the Maw's side, about as many steps'
## walk away as it still has to go, so it arrives on time. If the area isn't that
## big, the demon is still on its way and appears later, at the edge. More come every
## [member wave_every] steps. Demons are RouteNPCs in hunting mode: they always know
## where their prey is and take the shortest way.
##
## The demons attack everyone, not just the player: every other character on screen or
## near enough (within [member bystander_range] cells), enemies included, gets a demon
## of its own. Once its prey is dead, that demon comes for the player.
##
## Nothing is random: where they appear depends only on the area and where the player
## stands, so the same choices give the same demons every loop.

## The kinds of demon, taken in turn. Their art and stats are placeholders/drafts.
const KINDS := [
	{"id": "cinder_demon", "name": "Cinder demon", "color": Color(0.95, 0.45, 0.15)},
	{"id": "hollow_stalker", "name": "Hollow stalker", "color": Color(0.55, 0.6, 0.65)},
	{"id": "magma_brute", "name": "Magma brute", "color": Color(0.85, 0.3, 0.1)},
	{"id": "arcane_wraith", "name": "Arcane wraith", "color": Color(0.6, 0.15, 0.2)},
]

## Steps after the catastrophe until the first demons reach the player (if they stand
## still). Set by the TurnManager from the Maw data.
@export var arrive_steps := 30
## The way to the Maw in this area (up = north), set from the Maw data. Demons come
## from that side. ZERO = from every side.
@export var maw_direction := Vector2.ZERO
## Demons in the first wave.
@export var first_wave := 2
## Each later demon is due this many steps after the one before.
@export var wave_every := 3
## At most this many demons hunting the player in the area (demons sent after other
## characters don't count).
@export var max_demons := 6
## Characters at most this many cells from the player (either axis) get a demon of
## their own. The screen shows about 9 x 5 cells either side.
@export var bystander_range := 10
## Don't spawn a demon in view: at least this many cells away on either axis
## beyond the player's sight (TurnManager.sight_half_extents).
@export var out_of_sight_margin := 1

## A demon appears this many steps' walk nearer or further than it still has to go,
## so there are several cells to choose from.
const SPREAD_SLACK := 2
## Cells within this angle of the way to the Maw count as the Maw's side (cosine).
const MAW_SIDE := 0.5
const NONE := Vector2i(-9999, -9999)

var turn_manager: TurnManager
## Demons spawned so far in this area today.
var spawned: Array[RouteNPC] = []
## The characters that already have a demon after them (npc_id -> demon).
var hunted := {}
## Demons sent after the player so far.
var _sent := 0
var _started := false
var _told := false


func _ready() -> void:
	if turn_manager == null:
		return
	turn_manager.catastrophe_started.connect(_on_catastrophe)
	turn_manager.steps_changed.connect(_on_steps_changed)


func _on_catastrophe() -> void:
	if _started or turn_manager.player == null:
		return
	_started = true
	turn_manager.combat_message.emit("The Maw has opened. Demons are coming from the %s." % MawFront.compass(maw_direction))
	_send()


func _on_steps_changed(_step: int, _left: int) -> void:
	if not _started or turn_manager.is_over:
		return
	_send()


## Send the demons that are close enough by now to appear.
func _send() -> void:
	var tm := turn_manager
	var before := spawned.size()
	# The player's demons, each due a little after the one before.
	while _living() < max_demons:
		var due := arrive_steps + maxi(0, _sent - first_wave + 1) * wave_every
		if not _spawn_toward(null, due):
			break
		_sent += 1
	# One for every character near the player that has none after it yet (someone may
	# walk into range, or the player may come to them).
	var near: Array[RouteNPC] = []
	for npc in tm.npcs():
		if npc.hunter or npc.dead or hunted.has(npc.npc_id):
			continue
		var off := (npc.cell - tm.player.cell).abs()
		if off.x <= bystander_range and off.y <= bystander_range:
			near.append(npc)
	# The same order every loop.
	near.sort_custom(func(a: RouteNPC, b: RouteNPC) -> bool: return String(a.npc_id) < String(b.npc_id))
	for npc in near:
		_spawn_toward(npc, arrive_steps)
	if spawned.size() > before and not _told:
		_told = true
		tm.combat_message.emit("Demons pour in from the %s!" % MawFront.compass(maw_direction))


## Spawn a demon after [param prey] (null = the player), due to reach it [param due]
## steps after the catastrophe. False if it's still on its way.
func _spawn_toward(prey: RouteNPC, due: int) -> bool:
	var tm := turn_manager
	var to_go := tm.step_budget + due - tm.step
	var at := _spawn_cell(to_go, spawned.size(), prey.cell if prey else tm.player.cell)
	if at == NONE:
		return false
	var d := _spawn(at, prey)
	if prey:
		hunted[prey.npc_id] = d
	return true


## Demons hunting the player (sent after them, or whose prey is dead).
func _living() -> int:
	var n := 0
	for d in spawned:
		if is_instance_valid(d) and not d.dead and d.hunt_target == null:
			n += 1
	return n


## The nearest a demon can appear: just out of the player's sight.
func _min_distance() -> int:
	return turn_manager.sight_half_extents.y + out_of_sight_margin + 1


## A free cell about [param to_go] steps' walk from [param from] (the player, or the
## character a demon is sent after), out of the player's sight and on the Maw's side
## if there is any. NONE if the area isn't that big on that side: the demon is still
## on its way. When it's due now (or overdue), the furthest cell will do.
func _spawn_cell(to_go: int, index: int, from: Vector2i) -> Vector2i:
	var tm := turn_manager
	var seen_from := tm.player.cell
	var urgent := to_go <= _min_distance()
	var reach := maxi(to_go, _min_distance()) + SPREAD_SLACK
	var dist := {from: 0}
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty() and dist.size() < TurnManager.HUNT_SEARCH_LIMIT:
		var c: Vector2i = queue.pop_front()
		if dist[c] >= reach:
			continue
		for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var n: Vector2i = c + d
			if dist.has(n) or not tm.terrain_allows(c, n):
				continue
			dist[n] = dist[c] + 1
			queue.append(n)
	var sight := tm.sight_half_extents + Vector2i.ONE * out_of_sight_margin
	var ok: Array[Vector2i] = []
	var maw_side: Array[Vector2i] = []
	for c: Vector2i in dist:
		var off := (c - seen_from).abs()
		if off.x <= sight.x and off.y <= sight.y:
			continue
		if tm.is_cell_occupied(c) or _taken(c):
			continue
		ok.append(c)
		if maw_direction != Vector2.ZERO and Vector2(c - from).normalized().dot(maw_direction) >= MAW_SIDE:
			maw_side.append(c)
	# From the Maw's side if the area goes that way at all; otherwise they find a way round.
	var pool := maw_side if not maw_side.is_empty() else ok
	var far := -1
	for c in pool:
		far = maxi(far, dist[c])
	if far < 0:
		return NONE
	# The cells about [param to_go] away; if it's due now, as far as that side goes.
	var lo := far - 2 * SPREAD_SLACK if urgent else to_go - SPREAD_SLACK
	var best: Array[Vector2i] = []
	for c in pool:
		if dist[c] >= lo:
			best.append(c)
	if best.is_empty():
		return NONE
	# Spread the demons out: order the candidates by angle and step through them by
	# the golden ratio, so each new demon comes from another spot.
	var angle := func(c: Vector2i) -> float: return Vector2(c - from).angle()
	best.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var aa: float = angle.call(a)
		var ab: float = angle.call(b)
		return aa < ab or (aa == ab and (a.y < b.y or (a.y == b.y and a.x < b.x))))
	return best[int(fposmod(0.1 + index * 0.618034, 1.0) * best.size())]


func _taken(c: Vector2i) -> bool:
	for d in spawned:
		if is_instance_valid(d) and not d.dead and d.cell == c:
			return true
	return false


## A demon at [param at], hunting [param prey] (null = the player).
func _spawn(at: Vector2i, prey: RouteNPC) -> RouteNPC:
	var kind: Dictionary = KINDS[spawned.size() % KINDS.size()]
	var id: String = kind.id
	var n := RouteNPC.new()
	n.name = "Demon%d" % (spawned.size() + 1)
	n.npc_id = StringName("demon_%d" % (spawned.size() + 1))
	n.display_name = kind.name
	n.color = kind.color
	var sprites_path := "res://art/characters/%s/sprites.json" % id.replace("_", "-")
	if FileAccess.file_exists(sprites_path):
		n.sprite_data_path = sprites_path
	var stats_path := "res://data/combat/%s.tres" % id
	if ResourceLoader.exists(stats_path):
		n.stats = load(stats_path)
	n.hostile = true
	n.hunter = true
	n.start_facing = Vector2i.DOWN
	var f := RouteFollower.new()
	f.name = "RouteFollower"
	f.snap_on_ready = false
	n.add_child(f)
	n.cell = at
	turn_manager.player.get_parent().add_child(n)
	n.cell = at
	n.global_position = f.cell_to_global(at)
	n.hunt_target = prey
	n.face_toward(prey.cell if prey else turn_manager.player.cell)
	n.world = turn_manager
	n.state = RouteNPC.State.CHASE
	# Appear out of a flash of red.
	n.modulate = Color(2.0, 0.4, 0.3, 0.0)
	n.create_tween().tween_property(n, "modulate", Color.WHITE, 0.6)
	spawned.append(n)
	return n
