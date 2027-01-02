class_name NebulaPlay
extends Node3D
## Children splashing in a town's nebula pool, and Pip joining in (THE-462, docs/recipes/nebula-pools.md). He jumps when Talk is pressed, and they copy
## him one after another. The children are people of the town's own (TownFolk.person), so they turn to look, hold their noses and go in on race day.
## Who they are, and which pool, is all here; what they say is lines/divide.txt.

const TALK := "dv_splashers"
const POOL := "nebula1"              ## on the town's map
const CAST: Array[Dictionary] = [   ## in the order they copy him, the smallest last
	{"creature": "frog", "height": 0.8, "skin": "spawnbury", "bright": 1.1}, {"creature": "mouse_child", "height": 0.82},
	{"creature": "frog", "height": 0.68, "hue": 0.03, "rich": 1.5, "bright": 1.2}, {"creature": "frog_slim", "height": 0.9, "hue": 0.1, "rich": 1.5, "bright": 1.2},
	{"creature": "tadpole", "height": 0.62}]
const AIR := 0.5                     ## seconds a jump takes
const HIGH := 0.55                   ## metres, for him; theirs is less
const THEIRS := 0.4
const AFTER := 0.28                  ## seconds between one child's jump and the next
const SEEN := 45.0                   ## metres: nobody jumps for nobody
const BORED := 4.0                   ## seconds he stands there before they start again without him

var joined := false
var jumps := 0                       ## of his, this time
var _folk: TownFolk
var _town: Node3D
var _ground: TownGround
var _pools: NebulaPools
var _mid := Vector2.ZERO
var _kids: Array[Dictionary] = []    ## {n, spot, hop: seconds since they left the ground, next: seconds till they do}
var _hop := 9.0
var _out := Vector2.DOWN             ## from the middle to where the camera is
var _still := 0.0
var _rng := RandomNumberGenerator.new()


func _init(folk: TownFolk) -> void:
	name = "NebulaPlay"
	_folk = folk
	_town = folk.town
	_ground = folk.ground
	_rng.seed = 462


func come_out() -> void:
	_pools = _town.get("nebulas")
	for q in _ground.nebulas:
		if q["id"] == POOL:
			_mid = q["mid"]
	if _pools == null or _mid == Vector2.ZERO:
		return
	for i in CAST.size():
		await _town.call("_breath")
		var spot := _mid + Vector2.from_angle(i * TAU / CAST.size() - 0.2) * (1.9 + 0.3 * (i % 2))
		var n := _folk.person("splashers" if i == 0 else "splasher_%d" % i, CAST[i],
				[{"at": Vector3(spot.x, _ground.height(spot), spot.y), "turn": atan2(_mid.x - spot.x, _mid.y - spot.y), "clip": "cheer" if i % 2 else "dance_arms"}])
		n["splasher"] = true
		n["small"] = true
		n["reach"] = 0.4
		_kids.append({"n": n, "spot": spot, "hop": 9.0, "next": 0.5 + i * 0.6})


func _process(delta: float) -> void:
	if _kids.is_empty() or _folk.away or _folk.quick:
		return
	var pip := _town.get("pip") as TownWalker
	if Vector2(pip.position.x, pip.position.z).distance_to(_mid) > SEEN:
		return
	for k in _kids:
		var n: Dictionary = k["n"]
		if n.has("reacting"):   # a fart has them, and their place with it
			k["hop"] = 9.0
			continue
		k["next"] = float(k["next"]) - delta
		if float(k["next"]) <= 0.0 and float(k["hop"]) > AIR:
			k["hop"] = 0.0
			k["next"] = INF if joined else _rng.randf_range(1.6, 3.4)
		var was: float = k["hop"]
		k["hop"] = was + delta
		var spot: Vector2 = k["spot"]
		if n.has("faces") and not joined:   # they stop for whoever they are talking to
			k["next"] = maxf(float(k["next"]), 0.6)
		(n["body"] as Node3D).position.y = _ground.height(spot) + up(k["hop"], THEIRS)
		if was < AIR and float(k["hop"]) >= AIR:
			_pools.splash(spot, 0.8)


## How high a jump has got, `t` seconds in.
static func up(t: float, high: float) -> float:
	return high * 4.0 * (t / AIR) * (1.0 - t / AIR) if t < AIR else 0.0


## They all do it after him, one by one.
func _copy(wait := 0.0) -> void:
	for i in _kids.size():
		_kids[i]["next"] = wait + AFTER * (i + 1)


## He goes into the middle and jumps whenever Talk is pressed, until he walks off. Called while the town is `talking`, so nothing else has him.
func join_in() -> void:
	if _folk.quick:
		return
	var pip := _town.get("pip") as TownWalker
	joined = true
	jumps = 0
	_still = 0.0
	for k in _kids:
		k["next"] = INF
		(k["n"] as Dictionary)["faces"] = pip.look
	look()
	_folk.firefly_at = _over(_mid, 2.3)   # over him, and not in front of anybody
	await _walk_to(_mid)
	_jump()
	while is_inside_tree() and joined:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		var delta := get_physics_process_delta_time()
		var before := _hop
		_hop += delta
		_still += delta
		pip.look.position.y = up(_hop, HIGH)
		(_town.get("_hint") as Label).text = "Talk: jump    ·    Walk off: climb out"
		if before < AIR and _hop >= AIR:
			_pools.splash(Vector2(pip.position.x, pip.position.z), 1.6)
		if _hop < AIR + 0.1:
			continue
		if Input.is_action_just_pressed("talk"):
			_jump()
		elif _still > BORED:
			_still = 0.0
			_copy()
		elif Input.get_vector("move_left", "move_right", "move_up", "move_down").length() > 0.5:
			joined = false
	pip.look.position.y = 0.0
	_folk.firefly_at = Vector3.INF
	for k in _kids:
		(k["n"] as Dictionary).erase("faces")
		k["next"] = _rng.randf_range(0.8, 3.0)
	if not _folk.heard.has(TALK + "_out"):   # out on the bank, where his feet can be seen
		await _walk_to(_mid + _out * (_reach(_out) + 0.8))
		if not is_inside_tree():
			return
		pip.look.rotation.y = atan2(_out.x, _out.y)
		var feet := Vector2(pip.position.x, pip.position.z)
		_folk.view = [_over(feet + _out * 3.3 + _out.orthogonal() * 0.9, 1.5), _over(feet, 0.55)]
		await _folk.play(TALK + "_out")
	_folk.view = []


## Metres from the middle to the pool's edge, that way.
func _reach(way: Vector2) -> float:
	var d := 0.5
	while _ground.nebula_at(_mid + way * d) > 0.0 and d < 12.0:
		d += 0.25
	return d


func _jump() -> void:
	_hop = 0.0
	_still = 0.0
	jumps += 1
	_copy()


func _walk_to(to: Vector2) -> void:
	var pip := _town.get("pip") as TownWalker
	var t := 0.0
	_folk.walking_him = true
	while t < 4.0:
		var gap := to - Vector2(pip.position.x, pip.position.z)
		if gap.length() < 0.25:
			break
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		t += get_physics_process_delta_time()
		_town.call("step", gap.normalized(), get_physics_process_delta_time())
	_town.call("step", Vector2.ZERO, get_physics_process_delta_time())
	_folk.walking_him = false


## From over the nearest side with no walkway's rail in the way, and the whole pool in the picture: for the talk as well, whose own camera ends up under the
## walkway beside it. `him`: how far it leans over to where Pip stands.
func look(him := 0.0) -> void:
	var cam: Camera3D = _town.get("cam")
	var near := (Vector2(cam.position.x, cam.position.z) - _mid).normalized()
	var at := _over(_mid, 0.5)
	_out = near
	for turn: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.3, -1.3, 1.8, -1.8, 2.4, -2.4, PI]:
		var way := near.rotated(turn)
		var eye := _over(_mid, 3.4) + Vector3(way.x, 0.0, way.y) * 7.2
		var open := [3.5, 5.0, 6.0, 7.2].all(func(d: float) -> bool:   # no boards there, which have rails
			return [-1.6, 0.0, 1.6].all(func(aside: float) -> bool:
				var p := _mid + way * d + way.orthogonal() * aside
				return _ground.stand(p) - _ground.height(p) < 0.03))
		if open and _clear(eye, eye + Vector3.UP * 5.0) and _clear(at, eye) and _kids.all(func(k: Dictionary) -> bool: return _clear(_over(k["spot"], 0.4), eye)):
			_out = way
			break
	_folk.view = [_over(_mid, 3.4) + Vector3(_out.x, 0.0, _out.y) * (7.2 + him * 2.0), at.lerp((_town.get("pip") as Node3D).position, him)]


func _over(at: Vector2, up_: float) -> Vector3:
	return Vector3(at.x, _ground.height(_mid) + up_, at.y)


func _clear(from: Vector3, to: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(_town.to_global(from), _town.to_global(to), 1)
	ray.exclude = [(_town.get("pip") as TownWalker).get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
