class_name QuestFollowers
extends Node3D
## Things Pip has found that come along behind him, bouncing (LPR-05): Bulratha's tadpoles. In lines/story_3d.txt an
## `== npc` block says so with `follows: <checks>` (it trails Pip from the moment its `sets` flag is set for as long as the
## checks pass) and `home: <npc id>` (who it hops to when they stop passing). Its `here:` takes the found one out of its
## hiding place (NpcTurns). They keep to Pip's own footsteps, so they never cut through a house. While one still hides it
## bobs on the spot to its own humming. Added by WorldMapHud.

const FIRST := 1.3        ## metres behind Pip
const GAP := 0.95         ## and between one and the next
const CRUMB := 0.15       ## how often Pip's way is noted, in metres
const HOP := 0.42         ## how high they bounce
const HOPS := 2.3         ## bounces a second on the move
const JUMPED := 5.0       ## Pip moved this far in a frame: he was put somewhere, so start again behind him
const HOME_S := 1.1       ## seconds each takes to hop home
const HIDDEN_BOB := 0.05

var _host: Node3D
var _pip: Node3D
var _data: WorldMapData
var _defs: Array[Dictionary] = []
var _out: Array[Dictionary] = []   # {"id", "def", "body", "at", "hop"}, in the order they were found
var _way := PackedVector2Array()   # Pip's last footsteps, newest first
var _hiding: Array[Dictionary] = []   # those still to be found who are standing now
var _tick := 0.0
var _t := 0.0


func setup(host: Node3D, pip: Node3D, data: WorldMapData) -> void:
	_host = host
	_pip = pip
	_data = data
	for block: Dictionary in Story3D.read_blocks():
		if block["kind"] == "npc" and block.has("follows") and data.story_place.has(block["id"]):
			_defs.append(block)


## How many are behind Pip now.
func count() -> int:
	return _out.size()


## Where a found one is, or Vector3.INF if `id` isn't behind Pip.
func position_of(id: String) -> Vector3:
	for o: Dictionary in _out:
		if o["id"] == id:
			return (o["body"] as Node3D).position
	return Vector3.INF


static func _passes(checks: String) -> bool:
	for chk in checks.split("+", false):
		if not QuestLog.passes(chk.strip_edges()):
			return false
	return true


func _process(delta: float) -> void:
	if _pip == null or _defs.is_empty():
		return
	_t += delta
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.2
		_muster()
	_bob_hidden()
	var pip := _flat(_pip.position)
	if _way.is_empty() or pip.distance_to(_way[0]) > JUMPED:
		_restart(pip)
	elif pip.distance_to(_way[0]) >= CRUMB:
		_way.insert(0, pip)
		var keep := int((FIRST + GAP * _defs.size()) / CRUMB) + 4
		if _way.size() > keep:
			_way.resize(keep)
	for i in _out.size():
		_follow(_out[i], i, pip, delta)


## Who should be out, and who has just gone home.
func _muster() -> void:
	_hiding.assign((_host.get("_active_npcs") as Array).filter(func(n: Dictionary) -> bool:
		return n.has("node") and _defs.any(func(d: Dictionary) -> bool: return d["id"] == n.get("story", ""))))
	for def in _defs:
		var id: String = def["id"]
		var i := _out.find_custom(func(o: Dictionary) -> bool: return o["id"] == id)
		var want: bool = GameState.get_flag(String(def["sets"])) and _passes(def["follows"])
		if want and i < 0:
			var it: Dictionary = _data.story_place[id]
			var h := float(it.get("h", 0.5))
			# from its hiding place when that is near, else from behind Pip
			var from: Vector2 = _data.story_pos[id]
			if from.distance_to(_flat(_pip.position)) > 6.0:
				from = _spot(_out.size())
			var body: Node3D = _host.call("_creature", _host.call("_place_path", it), Vector3(from.x, 0.0, from.y), 0.0, h, null, _host.call("_place_tint", it))
			body.reparent(self)
			(body.get_meta("blob") as Node3D).reparent(self)
			body.set_meta("lift", body.position.y)
			_out.append({"id": id, "def": def, "body": body, "at": from, "hop": _out.size() * 0.37})
		elif not want and i >= 0:
			var o: Dictionary = _out.pop_at(i)
			_go_home(o)


func _restart(pip: Vector2) -> void:
	var back := -Vector2(sin(_pip.rotation.y), cos(_pip.rotation.y))
	_way = PackedVector2Array()
	for k in int((FIRST + GAP * _defs.size()) / CRUMB) + 4:
		_way.append(pip + back * CRUMB * k)
	for i in _out.size():
		_out[i]["at"] = _spot(i)


## Where number `i` belongs: that far back along Pip's own steps.
func _spot(i: int) -> Vector2:
	if _way.is_empty():
		return _flat(_pip.position)
	return _way[mini(int((FIRST + GAP * i) / CRUMB), _way.size() - 1)]


func _follow(o: Dictionary, i: int, pip: Vector2, delta: float) -> void:
	var body: Node3D = o["body"]
	var at: Vector2 = o["at"]
	var to := _spot(i)
	var next := at.lerp(to, 1.0 - exp(-delta * 7.0))
	var moving := next.distance_to(at) > 0.25 * delta
	# always finish the bounce, then sit and sway a little
	var hop := float(o["hop"])
	var was := floorf(hop)
	if moving or hop > was:
		hop += delta * HOPS
		if not moving and floorf(hop) > was:
			hop = floorf(hop)
	o["hop"] = hop
	o["at"] = next
	var up := absf(sin(fposmod(hop, 1.0) * PI))
	_stand(body, next, up * HOP + (0.0 if moving else HIDDEN_BOB * absf(sin(_t * 3.0 + i))), 1.0 + 0.16 * (up - 0.5) * float(moving))
	var dir := (next - at) if moving else pip - next
	if dir.length() > 0.001:
		body.rotation.y = lerp_angle(body.rotation.y, atan2(dir.x, dir.y), minf(delta * 9.0, 1.0))


## Puts a body on the ground at p, `up` metres off it and stretched by `tall` (it gets thinner as it gets taller).
func _stand(body: Node3D, p: Vector2, up: float, tall: float) -> void:
	if not body.has_meta("size"):
		body.set_meta("size", body.scale.x)
	var size: float = body.get_meta("size")
	var ground := float(_host.call("_ground_y", p.x, p.y))
	body.position = Vector3(p.x, ground + float(body.get_meta("lift")) * tall + up, p.y)
	body.scale = Vector3(size / sqrt(tall), size * tall, size / sqrt(tall))
	var blob: Node3D = (body.get_meta("blob") if body.has_meta("blob") else null)
	if is_instance_valid(blob):
		blob.position = Vector3(p.x, ground + 0.12, p.y)


## Three big hops to whoever was missing them, and gone.
func _go_home(o: Dictionary) -> void:
	var body: Node3D = o["body"]
	var from: Vector2 = o["at"]
	var to: Vector2 = _data.story_pos.get(String(o["def"].get("home", "")), from)
	if from.distance_to(to) > 20.0:
		_drop(body)
		return
	var tw := body.create_tween()
	tw.tween_interval(0.25 * _defs.find(o["def"]))
	tw.tween_method(func(k: float) -> void:
		_stand(body, from.lerp(to, k), absf(sin(k * 3.0 * PI)) * 0.7, 1.0), 0.0, 1.0, HOME_S)
	tw.tween_callback(_drop.bind(body))


func _drop(body: Node3D) -> void:
	var blob: Variant = (body.get_meta("blob") if body.has_meta("blob") else null)
	if is_instance_valid(blob):
		(blob as Node).queue_free()
	body.queue_free()


## The ones still hiding: a small sway, so there is something alive to spot between the leaves.
func _bob_hidden() -> void:
	for n in _hiding:
		if not n.has("node") or n.has("away") or not is_instance_valid(n["node"]):
			continue
		var body: Node3D = n["node"]
		if not body.has_meta("rest_y"):
			body.set_meta("rest_y", body.position.y)
		body.position.y = float(body.get_meta("rest_y")) + HIDDEN_BOB * (1.0 + sin(_t * 4.0 + body.position.x))


static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)
