class_name TownCrowd
extends Node3D
## People for a town that has no people yet: walkers up and down the streets and along the walkways of the shared blocks, and pairs who stand
## and talk. Only bodies: no names, no lines, nobody in Pip's way. For measuring (THE-350); a finished town uses NpcRoutines.
## Cheap where it can be: far off they move in fewer steps a second and lose their ink line.

const SCALE := 1.15          ## as Wickwater's kit creatures
const WALK := 1.25           ## metres a second
const INKED := 20.0
const SEEN := 75.0           ## at most 1.6 times as far on the better graphics tiers
const PERSONAL := 0.8          ## nobody stands or walks nearer than this to one who stands
const PAIR := 1.15           ## metres between two who talk
const MANNERS := 1.3         ## a walker waits for Pip this far off
## creature, skin, height in Pips, turn of its colour. Frogs first: it is their town.
const LOOKS: Array[Array] = [["frog_gent_bright", "", 1.1, 0.0], ["frog_slim_lady_bright", "", 1.2, 0.0], ["otter", "", 1.2, 0.0], ["toad_gent_bright", "", 1.05, 0.0], ["frog_granny_bright", "", 1.0, 0.0],
		["newt_bright", "", 1.1, 0.0], ["frog_slim_gent_bright", "", 1.25, 0.0], ["rabbit_child_bright", "", 0.72, 0.0], ["frog_lady_bright", "", 1.1, 0.0], ["hedgehog", "", 1.0, 0.0],
		["squirrel_lady", "", 1.15, 0.0], ["toad_lady_bright", "", 1.0, 0.0], ["squirrel_gent", "", 1.2, 0.0], ["frog_granny_bright", "", 0.95, 0.1],
		# the second time round, the bright partners, as many of them women as men. A longer list changes who people are, never how many
		["bat_lady_bright", "", 1.3, 0.0], ["newt_lady_bright", "", 1.05, 0.0], ["badger_gent_bright", "", 1.15, 0.0], ["donkey_lady_bright", "", 1.2, 0.0], ["badger_child_bright", "", 0.72, 0.0],
		["goat_lady_bright", "", 1.2, 0.0], ["frog_grandpa_bright", "", 1.05, 0.0], ["beetle_lady_bright", "", 1.0, 0.0], ["rabbit_gent_bright", "", 1.1, 0.0], ["owl_lady_bright", "", 1.1, 0.0],
		["bat_gent_bright", "", 1.3, 0.0], ["mole_lady_bright", "", 0.95, 0.0], ["squirrel_gent", "", 1.2, 0.0], ["newt_bright", "", 1.1, 0.0]]
const CHAT: Array[String] = ["talk", "chat", "talk_big", "idle_2", "argue", "talk_hip", "idle"]

var ground: TownGround
var folk: Array[Dictionary] = []   ## {body, path, at, way, pace, since, clip, inked}
var _due: Array[Callable] = []     ## bodies still to be made, one a frame
var _rng := RandomNumberGenerator.new()
var _n := 0
var _stood := {}                   ## Vector2i -> where people stand in that square metre
var looks: Array = LOOKS
var _seen := SEEN * minf(Quality.reach(), 1.6)


func _init(town: TownGround) -> void:
	ground = town
	name = "TownCrowd"
	_rng.seed = 352


func waiting() -> bool:
	return not _due.is_empty()


## Makes whoever is still to come, now.
func hurry() -> void:
	while not _due.is_empty():
		(_due.pop_front() as Callable).call()


## `n` more people, spread over the streets and squares; or all within `within` metres of `near`.
func add(n: int, near := Vector2.INF, within := 24.0) -> void:
	var left := n
	for tries in n * 60:
		if left <= 0:
			return
		var p := _paved_spot(near, within)
		if p == Vector2.INF:
			continue
		if left >= 2 and _rng.randf() < 0.5:
			var side := Vector2.from_angle(_rng.randf() * TAU) * PAIR * 0.5
			if _free(p + side) and _free(p - side):
				_stand(p + side, p)
				_stand(p - side, p)
				left -= 2
		else:
			var path := _stretch(p)
			if path.size() > 1:
				_walk(path)
				left -= 1


## Customers round a stall: one who keeps it, beside the counter, and `n` before it in ranks and in pairs, `out` being the way it looks. Call it
## before `add`, so that the walkers go round them. Gives back how many found room.
func gather(at: Vector2, out: Vector2, n: int) -> int:
	var across := out.orthogonal()
	var came := 0
	var keeper := at + across * 2.0 + out * 0.7
	if _free(keeper):
		_stand(keeper, keeper + out)
		came += 1
	for tries in n * 14:
		if came >= n:
			break
		var way := out.rotated(_rng.randf_range(-1.35, 1.35))
		var p := at + way * (2.5 + 3.0 * _rng.randf() * _rng.randf())
		if not _free(p):
			continue
		var to := p.direction_to(at).orthogonal() * (PAIR * 0.8 if _rng.randf() < 0.5 else -PAIR * 0.8)
		if _rng.randf() < 0.45 and came + 2 <= n and _free(p + to):   # two who have met there
			_stand(p, p + to)
			_stand(p + to, p)
			came += 2
		else:
			_stand(p, at)
			came += 1
	return came


## Neighbours on the long walkways of the shared blocks, `each` to a block.
func add_upstairs(climbs: Array[Dictionary], each: int) -> void:
	for c in climbs:
		var trail: PackedVector3Array = c["trail"]
		var decks: Array[PackedVector3Array] = []
		for i in range(1, trail.size()):   # a walkway is a long level stretch well off the ground; the way back along it doesn't count
			if trail[i].distance_to(trail[i - 1]) > 4.0 and absf(trail[i].y - trail[i - 1].y) < 0.6 and trail[i].y > trail[0].y + 1.5:
				if decks.all(func(d: PackedVector3Array) -> bool: return absf(d[0].y - trail[i - 1].y) > 1.0):
					decks.append(PackedVector3Array([trail[i - 1], trail[i]]))
		for i in mini(each, decks.size()):
			var deck := decks[(i * 2 + _n) % decks.size()]
			# the whole way up to it from the ground: they live on the deck, and now and then go down the stairs
			var path := PackedVector3Array()
			for k in trail.size():
				path.append(trail[k])
				if k > 0 and trail[k - 1] == deck[0] and trail[k] == deck[1]:
					break
			_walk(path)
			var made := _due.pop_back() as Callable
			var out: Vector3 = c["out"]
			var down := i == 0
			_due.append(func() -> void:
				made.call()
				var f := folk[-1]
				f["lo"] = float(path.size() - 2)
				f["at"] = f["lo"] + _rng.randf()
				f["out"] = atan2(out.x, out.z)
				f["down"] = down)


func _paved_spot(near: Vector2, within: float) -> Vector2:
	var p := near + Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * within
	if near == Vector2.INF:   # most draw a square, the rest anywhere; only what lands on paving counts
		var over := Rect2(Vector2.ZERO, ground.size) if _rng.randf() > 0.8 or ground.spaces.is_empty() else (ground.spaces[_rng.randi() % ground.spaces.size()]["box"] as Rect2)
		p = over.position + Vector2(_rng.randf(), _rng.randf()) * over.size
	return p if _free(p) else Vector2.INF


## Paved, dry and clear of every house, and of everybody who stands.
func _free(p: Vector2) -> bool:
	var here := Vector2i(p.floor())
	for x in range(-1, 2):
		for y in range(-1, 2):
			for q: Vector2 in _stood.get(here + Vector2i(x, y), []):
				if q.distance_squared_to(p) < PERSONAL * PERSONAL:
					return false
	if not Rect2(Vector2.ZERO, ground.size).has_point(p) or ground.house_at(p, 0.5) >= 0:
		return false
	return ground.space_at(p) >= 0 or not _street_at(p).is_empty()


func _street_at(p: Vector2) -> Dictionary:
	for w in ground.ways:
		if w["kind"] == "street" and ground.deck(w, p, 0.5) > -INF:
			return w
	return {}


## 20 to 40 metres of the street p is on, on one side of its middle; in a square, straight across.
func _stretch(p: Vector2) -> PackedVector3Array:
	var spots := PackedVector2Array()
	var w := _street_at(p)
	if w.is_empty():
		var way := Vector2.from_angle(_rng.randf() * TAU)
		for i in 14:
			spots.append(p + way * i)
	else:
		var line: PackedVector2Array = w["line"]
		var from := 0
		for i in line.size():
			if line[i].distance_to(p) < line[from].distance_to(p):
				from = i
		var side := _rng.randf_range(-0.32, 0.32) * float(w["w"])
		var far := _rng.randf_range(20.0, 40.0)
		for i in range(from, line.size()):
			var dir := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
			spots.append(line[i] + dir.orthogonal() * side)
			if line[i].distance_to(line[from]) > far:
				break
	var path := PackedVector3Array()
	for i in spots.size():   # a metre at a time, so they follow the ground
		var steps := 1 if i == 0 else maxi(1, roundi(spots[i].distance_to(spots[i - 1])))
		for k in range(1, steps + 1):
			var q := spots[i] if i == 0 else spots[i - 1].lerp(spots[i], float(k) / steps)
			if not _free(q):
				return path if path.size() > 6 else PackedVector3Array()
			path.append(Vector3(q.x, ground.stand(q, -INF), q.y))
	return path if path.size() > 6 else PackedVector3Array()


func _stand(p: Vector2, towards: Vector2) -> void:
	var look := towards - p
	var here := Vector2i(p.floor())
	_stood[here] = (_stood.get(here, []) as Array) + [p]
	var clip := CHAT[_rng.randi() % CHAT.size()]
	_make(PackedVector3Array([Vector3(p.x, ground.stand(p, -INF), p.y)]), atan2(look.x, look.y), clip, 0.0)


func _walk(path: PackedVector3Array) -> void:
	_make(path, 0.0, "walk", WALK * _rng.randf_range(0.8, 1.2))


func _make(path: PackedVector3Array, turn: float, clip: String, pace: float) -> void:
	var look: Array = looks[_n % looks.size()]
	_n += 1
	var start := _rng.randf()
	_due.append(func() -> void:
		var body := KitCreature.new()
		body.creature = look[0]
		body.skin = look[1]
		body.height = look[2]
		body.hue_turn = look[3]
		body.action = clip
		body.walking = true
		body.clip_speed = pace / WALK if pace > 0.0 else 1.0
		body.scale = Vector3.ONE * SCALE
		body.position = path[0]
		body.rotation.y = turn
		add_child(body)
		var special := _dress_stranger(body, path[0])
		TownEffects.edge(body)
		body.set_process(false)   # stepped from here, as often as it can be seen
		body._process(start * 4.0)
		folk.append({"body": body, "path": path, "at": start * (path.size() - 1), "way": 1.0, "pace": pace, "since": 0.0, "clip": clip, "on": clip, "turn": turn, "inked": true, "pos": path[0]})
		folk[-1].merge(special, true))


## Anything a town wants on a stranger who has just been made at `_at`, and what to remember about them.
func _dress_stranger(_body: KitCreature, _at: Vector3) -> Dictionary:
	return {}


## Moves everybody. `pip`: where he stands.
func tick(delta: float, cam: Camera3D, pip: Vector3) -> void:
	if not _due.is_empty():
		(_due.pop_front() as Callable).call()
	var frame := Engine.get_process_frames()
	for i in folk.size():
		var f := folk[i]
		var body: KitCreature = f["body"]
		var off := body.position.distance_to(cam.position)
		if float(f["pace"]) > 0.0:
			var waits := _waits(f, pip)
			if not waits and not _stops(f, delta):
				_step(f, delta)
			_show_clip(f, "idle" if waits else String(f.get("doing", f["clip"])))
		f["pos"] = body.position
		body.visible = off < _seen and not f.has("gone")
		f["since"] = float(f["since"]) + delta
		var every := 1 if off < 14.0 else (2 if off < 28.0 else 4 if off < 60.0 else 8)
		if not body.visible or (frame + i) % every != 0 or not cam.is_position_in_frustum(body.position + Vector3.UP * 0.6):
			continue
		body._process(minf(f["since"], 0.2))
		f["since"] = 0.0
		if (off < INKED) != bool(f["inked"]):
			f["inked"] = not f["inked"]
			for m in body._body_mats:
				if not m.has_meta(&"ink"):
					m.set_meta(&"ink", m.next_pass)
				m.next_pass = m.get_meta(&"ink") if f["inked"] else null


func _waits(f: Dictionary, pip: Vector3) -> bool:
	return (f["body"] as Node3D).position.distance_to(pip) < MANNERS


func _show_clip(f: Dictionary, clip: String) -> void:
	if f["on"] != clip:
		f["on"] = clip
		(f["body"] as KitCreature).play_clip(clip, float(f["pace"]) / WALK if clip == "walk" else 1.0)


## Nobody paces for ever: every so often one stops, turns to look out (over the rail, upstairs) and stays a while.
## True while they are stopped. Those with `stops` of their own have their own day.
func _stops(f: Dictionary, delta: float) -> bool:
	if f.has("stops") or f.has("then"):
		return false
	if not f.has("next"):
		f["next"] = _rng.randf_range(4.0, 14.0)
	f["next"] = float(f["next"]) - delta
	if float(f["next"]) > 0.0:
		if f.has("doing"):
			var body: Node3D = f["body"]
			body.rotation.y = lerp_angle(body.rotation.y, f["facing"], minf(1.0, delta * 4.0))
		return f.has("doing")
	if f.has("doing"):
		f.erase("doing")
		f["next"] = _rng.randf_range(8.0, 22.0)
		return false
	f["doing"] = ["idle", "look_about"][_rng.randi() % 2]
	f["next"] = _rng.randf_range(5.0, 12.0)
	f["facing"] = f["out"] if f.has("out") else (f["body"] as Node3D).rotation.y + (PI * 0.5 if _rng.randf() < 0.5 else -PI * 0.5)
	return true


## Along the path and back, for ever. `lo`: as far back as they go; one who goes `down` sometimes takes it to the foot of the stairs.
func _step(f: Dictionary, delta: float) -> void:
	var path: PackedVector3Array = f["path"]
	var at: float = f["at"]
	var i := clampi(int(at), 0, path.size() - 2)
	var a := path[i]
	var b := path[i + 1]
	at += float(f["way"]) * float(f["pace"]) * delta / maxf(a.distance_to(b), 0.1)
	var lo: float = f.get("lo", 0.0)
	if f.get("down", false) and f["way"] < 0.0 and at <= lo and lo > 0.0 and _rng.randf() < 0.6:
		f["lo"] = 0.0
		f["home"] = lo
		lo = 0.0
	if (at <= lo and f["way"] < 0.0) or at >= path.size() - 1:
		at = clampf(at, lo, path.size() - 1.0)
		f["way"] = -float(f["way"])
	if f.has("home") and f["way"] > 0.0 and at >= float(f["home"]):   # back upstairs
		f["lo"] = f["home"]
		f.erase("home")
	f["at"] = at
	var body: KitCreature = f["body"]
	body.position = a.lerp(b, clampf(at - i, 0.0, 1.0))
	var dir := (b - a) * float(f["way"])
	body.rotation.y = lerp_angle(body.rotation.y, atan2(dir.x, dir.z), minf(1.0, delta * 6.0))
