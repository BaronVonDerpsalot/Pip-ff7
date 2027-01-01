class_name WindowRooms
extends MultiMeshInstance3D
## Rooms behind the plank houses' windows (docs/recipes/window-rooms.md): one flat pane laid over each window's glass, all of a town's in one draw call,
## and window_rooms.gdshader shows a room with depth in it, by day, at dusk or by lamplight. Nothing stands behind them.
## Now and then somebody is stood in one. They come and go only while nobody is looking, and turn to look at Pip when he stops outside.

const SHADER := preload("res://scripts/towns/window_rooms.gdshader")
const DIR := "res://assets/houses/windows/"
const ROOMS := 8                  ## as many rows as tools/plank_kit/rooms.py painted
const PEOPLE := 8                 ## and tools/window_people/people.gd
const OUT := 0.010                ## metres in front of the kit's own glass, behind its bars
const HOMES := 14                 ## one person for so many windows
const STAY := Vector2(25.0, 70.0) ## seconds before they'd rather be in another window, once nobody is looking
const NOTICE := 6.5               ## metres at which they notice Pip
const WAIT := 0.9                 ## seconds he has been there before they turn
const TURN := 0.8                 ## seconds the turn takes
const HOUR := {"day": Vector3(1, 0, 0), "dusk": Vector3(0, 1, 0), "night": Vector3(0, 0, 1)}

static var _paint: ShaderMaterial ## every town's, so that the hour reaches them all

var panes: Array[Dictionary] = [] ## {node: the house, at: the pane on it}
var folk: Array[Dictionary] = []  ## {pane, who, till, near, turn}
var _custom: PackedColorArray = []
var _rng := RandomNumberGenerator.new()
var _since := 0.0
var _tier := -1


static func paint() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = SHADER
		for which: String in ["rooms", "things", "people"]:
			_paint.set_shader_parameter(which, load(DIR + which + ".webp"))
		_paint.set_shader_parameter("depth", load(DIR + "depth.png"))
		TownEffects.add("rooms", _paint, "shown", 1.0)
	return _paint


## How much it is day, dusk and night (TownDusk).
static func light(hour: Vector3) -> void:
	if _paint != null or hour != HOUR["day"]:
		paint().set_shader_parameter("hour", hour)


func _init(seed_: int) -> void:
	name = "WindowRooms"
	_rng.seed = seed_
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Lays the panes. `list`: {node, at}, `at` on its house with its sides as long as the pane's. Everything goes over in one piece: a town is
## put up while the game runs, and asking the graphics card for each would hold it up.
func hang(list: Array[Dictionary]) -> void:
	material_override = paint()
	panes = list
	folk.clear()
	_custom.clear()
	var all := PackedFloat32Array()
	all.resize(panes.size() * 16)
	var box := AABB()
	var last := -1
	for i in panes.size():
		var t := _place(i)
		var room := _rng.randi() % ROOMS
		if room == last:            # not the same one next door
			room = (room + 1 + _rng.randi() % (ROOMS - 1)) % ROOMS
		last = room
		var own := Color(room + 8 * (_rng.randi() % 2), (_rng.randi() % 256) / 256.0, panes[i].get("round", 0.0), 0.0)
		_custom.append(own)
		var b := t.basis
		var row: Array[float] = [b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z, own.r, own.g, own.b, own.a]
		for k in 16:
			all[i * 16 + k] = row[k]
		box = AABB(t.origin, Vector3.ZERO) if i == 0 else box.expand(t.origin)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = panes.size()
	mm.buffer = all
	mm.custom_aabb = box.grow(6.0)   # the tide lifts some
	multimesh = mm
	for i in ceili(panes.size() / float(HOMES)):
		var one := {"who": i % PEOPLE, "pane": -1, "till": 0.0, "near": 0.0, "turn": 0.0}
		folk.append(one)
		_settle(one, _rng.randi() % panes.size())


func _place(i: int) -> Transform3D:
	var t := (panes[i]["node"] as Node3D).transform * (panes[i]["at"] as Transform3D)
	t.origin += t.basis.z.normalized() * OUT
	return t


## Its house has moved, as boats do.
func moved(node: Node3D) -> void:
	if multimesh == null:
		return
	for i: int in node.get_meta("panes", []):
		multimesh.set_instance_transform(i, _place(i))


func _settle(one: Dictionary, pane: int) -> void:
	if folk.any(func(o: Dictionary) -> bool: return o["pane"] == pane):
		return
	if one["pane"] >= 0:
		_custom[one["pane"]].a = 0.0
		multimesh.set_instance_custom_data(one["pane"], _custom[one["pane"]])
	one["pane"] = pane
	one["till"] = _rng.randf_range(STAY.x, STAY.y)
	one["near"] = 0.0
	one["turn"] = 0.0
	_show(one)


func _show(one: Dictionary) -> void:
	var i: int = one["pane"]
	_custom[i].a = 1.0 + float(one["who"]) + float(one["turn"]) * 0.99
	multimesh.set_instance_custom_data(i, _custom[i])


func _process(delta: float) -> void:
	_since += delta
	if folk.is_empty() or _since < 0.1:
		return
	if _tier != Quality.current():
		_tier = Quality.current()
		paint().set_shader_parameter("steps", 0 if _tier == Quality.Tier.LOW else 18)
	var cam := get_viewport().get_camera_3d()
	if cam == null or not is_visible_in_tree():
		return
	tick(_since, cam.global_position, func(at: Vector3) -> bool: return cam.is_position_in_frustum(at))
	_since = 0.0


## `eye`: the camera. `seen`: whether a place is in its picture.
func tick(delta: float, eye: Vector3, seen: Callable) -> void:
	for one in folk:
		var t := global_transform * _place(one["pane"])
		var to := eye - t.origin
		var could := to.length() < 60.0 and to.dot(t.basis.z) > 0.0 and bool(seen.call(t.origin))
		one["till"] -= delta
		if could and to.length() < NOTICE + 3.0:          # the camera is some way behind him
			one["near"] += delta
			if one["near"] > WAIT and one["turn"] < 1.0:
				one["turn"] = minf(one["turn"] + delta / TURN, 1.0)
				_show(one)
		elif not could:
			one["near"] = 0.0
			if one["turn"] > 0.0:
				one["turn"] = 0.0
				_show(one)
			if one["till"] <= 0.0:
				var next := _rng.randi() % panes.size()
				var n := global_transform * _place(next)
				if not ((eye - n.origin).length() < 60.0 and bool(seen.call(n.origin))):
					_settle(one, next)
