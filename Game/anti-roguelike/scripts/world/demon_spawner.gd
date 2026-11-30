class_name DemonSpawner
extends Node
## After the catastrophe, demons pour into the area and hunt the player (wiki:
## the-catastrophe, time-loop). The TurnManager makes one in every area at player
## level (not on the world map).
##
## Waves appear out of sight, about [member arrive_steps] steps' walk from the player,
## so the first demons reach them roughly that long after the catastrophe. More come
## every [member wave_every] steps, each a little closer. Demons are RouteNPCs in
## hunting mode: they always know where the player is and take the shortest way.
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

## Steps a demon of the first wave needs to reach the player (if they stand still).
@export var arrive_steps := 30
## Demons in the first wave.
@export var first_wave := 2
## Steps between later waves (one demon each).
@export var wave_every := 6
## At most this many demons hunting the player in the area (demons sent after other
## characters don't count).
@export var max_demons := 6
## Characters at most this many cells from the player (either axis) get a demon of
## their own. The screen shows about 9 x 5 cells either side.
@export var bystander_range := 10
## Don't spawn a demon in view: at least this many cells away on either axis
## beyond the player's sight (TurnManager.sight_half_extents).
@export var out_of_sight_margin := 1

## Spawn cells may be this many steps nearer than the furthest choice.
const SPREAD_SLACK := 5

var turn_manager: TurnManager
## Demons spawned so far in this area today.
var spawned: Array[RouteNPC] = []
## The characters that already have a demon after them (npc_id -> demon).
var hunted := {}
var _started_at := -1
var _next_wave := 0


func _ready() -> void:
	if turn_manager == null:
		return
	turn_manager.catastrophe_started.connect(_on_catastrophe)
	turn_manager.steps_changed.connect(_on_steps_changed)


func _on_catastrophe() -> void:
	if _started_at >= 0 or turn_manager.player == null:
		return
	_started_at = turn_manager.step
	# Arriving after the catastrophe: the demons are already on their way, closer.
	var elapsed := maxi(0, turn_manager.step - turn_manager.step_budget)
	_spawn_wave(first_wave, maxi(4, arrive_steps - elapsed))
	_spawn_for_bystanders(maxi(4, arrive_steps - elapsed))
	_next_wave = turn_manager.step + wave_every
	turn_manager.combat_message.emit("Demons pour in from every side!")


func _on_steps_changed(step: int, _left: int) -> void:
	if _started_at < 0 or turn_manager.is_over:
		return
	while step >= _next_wave:
		var since := _next_wave - _started_at
		_spawn_wave(1, maxi(4, arrive_steps - since))
		_next_wave += wave_every
	# Someone new came near (walked into range, or the player did): a demon for them too.
	_spawn_for_bystanders(maxi(4, arrive_steps - (step - _started_at)))


## One demon for every living character near the player that has none after it yet.
func _spawn_for_bystanders(distance: int) -> void:
	var tm := turn_manager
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
		var at := _spawn_cell(distance, spawned.size(), npc.cell)
		if at == Vector2i(-9999, -9999):
			continue
		var d := _spawn(at, npc)
		hunted[npc.npc_id] = d


func _spawn_wave(count: int, distance: int) -> void:
	for i in count:
		if _living() >= max_demons:
			return
		var at := _spawn_cell(distance, spawned.size(), turn_manager.player.cell)
		if at == Vector2i(-9999, -9999):
			return
		_spawn(at, null)


## Demons hunting the player (sent after them, or whose prey is dead).
func _living() -> int:
	var n := 0
	for d in spawned:
		if is_instance_valid(d) and not d.dead and d.hunt_target == null:
			n += 1
	return n


## A free cell about [param distance] steps' walk from [param from] (the player, or
## the character a demon is sent after) and out of the player's sight. Falls back to
## the furthest reachable cell. (-9999, -9999) if none.
func _spawn_cell(distance: int, index: int, from: Vector2i) -> Vector2i:
	var tm := turn_manager
	var seen_from := tm.player.cell
	var dist := {from: 0}
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty() and dist.size() < TurnManager.HUNT_SEARCH_LIMIT:
		var c: Vector2i = queue.pop_front()
		if dist[c] >= distance:
			continue
		for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var n: Vector2i = c + d
			if dist.has(n) or not tm.terrain_allows(c, n):
				continue
			dist[n] = dist[c] + 1
			queue.append(n)
	var sight := tm.sight_half_extents + Vector2i.ONE * out_of_sight_margin
	var ok: Array[Vector2i] = []
	var far := -1
	for c: Vector2i in dist:
		var off := (c - seen_from).abs()
		if off.x <= sight.x and off.y <= sight.y:
			continue
		if tm.is_cell_occupied(c) or _taken(c):
			continue
		ok.append(c)
		far = maxi(far, dist[c])
	# The cells about [param distance] away (or as far as this area goes), with some
	# slack so there are cells on several sides to choose from.
	var best: Array[Vector2i] = []
	for c in ok:
		if dist[c] >= far - SPREAD_SLACK:
			best.append(c)
	if best.is_empty():
		return Vector2i(-9999, -9999)
	# Spread the demons around the player: order the candidates by angle and step
	# through them by the golden ratio, so each new demon comes from another side.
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
