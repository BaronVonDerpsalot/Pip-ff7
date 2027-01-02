class_name QuayClimb
extends Node3D
## Pip goes up walls (docs/recipes/quay.md): walk into one of `faces` and he takes hold, the stick moves him about on it, its top puts him on the
## ledge. Talk lets go, a fart is a boost and sweeps off whatever is under him, and a stilt-licker he bumps into knocks him back to the ledge he
## came from. Everything he can fall on is under him already, so nothing is ever lost but the last few metres. The bell tower's faces are `tower`'s.
## The town calls `tick` before it walks him, and `camera` for where to look from.

signal topped(face: int)          ## he has come over the top of one
signal knocked                    ## one of them had him off

const REACH := 0.62          ## metres from the wall at which walking into it takes hold
const OUT := 0.40            ## his middle stays this far off it
const PACE := 1.75           ## metres a second
const GLOVED := 1.5          ## times that, in Mrs Keel's gloves
const BOOST := 1.9           ## metres a fart lifts him
const BOOST_GAP := 1.1       ## seconds between two
const TOUCH := 0.62          ## metres from the middle of a licker
const BLAST := 2.3           ## and from the middle of a fart that one lets go at
## The bell tower's storeys, [x0, x1, z0, z1] in metres from its middle, 5 m each (tools/plank_kit/quay.py, STOREYS, whose y is minus this z: change both).
const STOREYS: Array[Vector4] = [Vector4(-4.5, 4.5, -4.5, 4.5), Vector4(-4.5, 2.9, -4.5, 2.9), Vector4(-4.5, 1.3, -2.9, 2.9), Vector4(-2.9, 1.3, -1.3, 2.9)]
const STOREY := 5.0
const WAYS: Array[Vector3] = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT]   ## which way each storey's climb looks: south, east, north, west

var town: Node3D
var faces: Array[Dictionary] = []      ## {mid: the middle of its foot, out, side, half, tall, name}
var on := -1                           ## the face he is on
var busy := false                      ## going over the top, or down a rope: the stick does nothing
var gloves := false
var lickers: Array[Dictionary] = []    ## {node, face, u, v, turn, pace, t, gone}
var falls := 0                         ## for the check
var _u := 0.0
var _v := 0.0
var _rise := 0.0                       ## metres of boost still to come
var _gap := 0.0
var _grace := 0.0                      ## seconds after a fall in which he takes hold of nothing
var _pose: PipClimbPose
var _look := 0.0                       ## how far the camera has gone over to the wall
var _from := Transform3D.IDENTITY


func _init(for_town: Node3D) -> void:
	town = for_town
	name = "Climb"


func _ready() -> void:
	_pose = PipClimbPose.new()
	(_pip().look.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D).add_child(_pose)


func _pip() -> TownWalker:
	return town.get("pip")


## The four pitches up the bell tower, whose middle is at `at`.
func tower(at: Vector3) -> void:
	for n in STOREYS.size():
		var s := STOREYS[n]
		var out := WAYS[n]
		var mid := Vector3((s.x + s.y) * 0.5, STOREY * n, (s.z + s.w) * 0.5)
		var deep := (s.y - s.x if out.x != 0.0 else s.w - s.z) * 0.5
		var half := (s.w - s.z if out.x != 0.0 else s.y - s.x) * 0.5
		faces.append({"mid": at + mid + out * deep, "out": out, "side": Vector3.UP.cross(out), "half": half * 0.84, "tall": STOREY, "name": ["the net", "the shutters", "the ropes", "the ivy"][n]})


func spot(face: int, u: float, v: float, off := OUT) -> Vector3:
	var f := faces[face]
	return (f["mid"] as Vector3) + (f["side"] as Vector3) * u + Vector3.UP * v + (f["out"] as Vector3) * off


## A licker that goes up and down `face`, `u` along from its middle.
func add_licker(model: Node3D, face: int, u: float, v: float, pace := 0.9) -> void:
	add_child(model)
	lickers.append({"node": model, "face": face, "u": u, "v": v, "pace": pace, "t": randf() * 6.0, "gone": false})


## Every one of them back, for another go.
func lickers_back() -> void:
	for l in lickers:
		l["gone"] = false
		(l["node"] as Node3D).visible = true


## One step. True if the climb has him, and the town isn't to walk him anywhere. `dir` is the stick on the map.
func tick(dir: Vector2, delta: float) -> bool:
	_grace = maxf(0.0, _grace - delta)
	_gap = maxf(0.0, _gap - delta)
	_crawl(delta)
	_pose.hold = move_toward(_pose.hold, 1.0 if on >= 0 else 0.0, delta * 7.0)
	if busy:
		return true
	if on < 0:
		if _grace > 0.0 or dir.length() < 0.3 or not _take_hold(dir):
			return false
	var f := faces[on]
	var out: Vector3 = f["out"]
	var side: Vector3 = f["side"]
	var push := Vector3(dir.x, 0, dir.y)
	var pace := PACE * (GLOVED if gloves else 1.0)
	var go := Vector2(push.dot(side), -push.dot(out)).limit_length(1.0) * pace * delta
	if _rise > 0.0:
		var lift := minf(_rise, 7.5 * delta)
		_rise -= lift
		go.y += lift
	_u = clampf(_u + go.x, -float(f["half"]), float(f["half"]))
	_v += go.y
	_pose.step += go.length() * 2.6
	var pip := _pip()
	pip.position = spot(on, _u, maxf(_v, 0.0))
	pip.under = null
	pip.look.rotation.y = lerp_angle(pip.look.rotation.y, atan2(-out.x, -out.z), minf(1.0, delta * 14.0))
	pip.look.position = Vector3(0, 0.03 * absf(sin(_pose.step)), 0)
	if _v < -0.05:
		let_go(0.35)
		return true
	if _v > float(f["tall"]) - 0.35:
		_over_the_top()
		return true
	for l in lickers:
		if l["face"] == on and not l["gone"] and Vector2(float(l["u"]) - _u, float(l["v"]) - _v - 0.5).length() < TOUCH:
			if _rise > 0.0:
				_off_with(l)
			else:
				_knock(l)
			return true
	return true


func _take_hold(dir: Vector2) -> bool:
	var pip := _pip()
	if pip.under == null:
		return false
	for i in faces.size():
		var f := faces[i]
		var out: Vector3 = f["out"]
		var to := pip.position - (f["mid"] as Vector3)
		var off := to.dot(out)
		if off < 0.0 or off > REACH or absf(to.dot(f["side"])) > float(f["half"]) + 0.3 or to.y < -0.6 or to.y > 1.0:
			continue
		if dir.normalized().dot(-Vector2(out.x, out.z)) < 0.55:
			continue
		on = i
		_u = clampf(to.dot(f["side"]), -float(f["half"]), float(f["half"]))
		_v = maxf(0.05, to.y)
		_rise = 0.0
		var anim: AnimationPlayer = town.get("_anim")
		town.set("_gait", "climbing")
		anim.speed_scale = 0.6
		anim.play("pip_idle")
		return true
	return false


## Talk, or the foot of the wall: he steps back off it, and drops to whatever is below.
func let_go(wait := 0.5) -> void:
	if on < 0:
		return
	var out: Vector3 = faces[on]["out"]
	var pip := _pip()
	pip.look.position = Vector3.ZERO
	pip.put(pip.position + out * 0.42 + Vector3.UP * 0.05)
	town.set("_gait", "")
	on = -1
	_grace = wait


func _knock(l: Dictionary) -> void:
	falls += 1
	l["t"] = 0.0
	let_go(0.9)
	var look := _pip().look
	var spin := create_tween()   # head over heels, and the right way up by the time he lands
	spin.tween_property(look, "rotation:x", -TAU, 0.55)
	spin.tween_callback(func() -> void: look.rotation.x = 0.0)
	Feel.rumble(&"fart", 0.4)
	knocked.emit()


## A fart, on the wall: up he goes, and whatever was under him goes the other way. False if it is too soon.
func boost() -> bool:
	if on < 0 or _gap > 0.0 or busy:
		return false
	_gap = BOOST_GAP
	_rise = BOOST
	sweep(_pip().position)
	return true


func sweep(at: Vector3) -> int:
	var n := 0
	for l in lickers:
		if not l["gone"] and (l["node"] as Node3D).position.distance_to(at) < BLAST:
			_off_with(l)
			n += 1
	return n


func _off_with(l: Dictionary) -> void:
	l["gone"] = true
	var node: Node3D = l["node"]
	var out: Vector3 = faces[l["face"]]["out"]
	var from := node.position
	var fall := create_tween().set_parallel()
	fall.tween_method(func(t: float) -> void: node.position = from + out * 3.2 * t + Vector3.UP * (2.2 * t - 9.0 * t * t), 0.0, 1.0, 0.9)
	fall.tween_property(node, "rotation", node.rotation + Vector3(5.0, 2.0, 7.0), 0.9)
	fall.chain().tween_callback(func() -> void:
		node.visible = false
		node.rotation = Vector3.ZERO)
	var sounds := town.get("sounds") as PlaceSounds
	if sounds != null:
		sounds.call_out("res://assets/audio/pokes/pop.ogg", from, -6.0, 0.8)


func _crawl(delta: float) -> void:
	for l in lickers:
		if l["gone"]:
			continue
		var f := faces[l["face"]]
		l["t"] = float(l["t"]) + delta
		var t: float = l["t"]
		var v: float = l["v"] + float(l["pace"]) * delta
		if v > float(f["tall"]) - 0.9 or v < 0.9:
			l["pace"] = -float(l["pace"])
			v = clampf(v, 0.9, float(f["tall"]) - 0.9)
		l["v"] = v
		var node: Node3D = l["node"]
		node.position = spot(l["face"], float(l["u"]), v, 0.32)
		var out: Vector3 = f["out"]   # flat to the wall, its head the way it goes, squeezing along like a caterpillar
		node.basis = Basis(Vector3.UP.cross(out), out.rotated(f["side"], 0.1 * sin(t * 9.0)), Vector3.UP).orthonormalized() * Basis(Vector3.UP, 0.0 if float(l["pace"]) > 0.0 else PI)
		node.scale = Vector3(1.0 - 0.1 * sin(t * 9.0), 1.0, 1.0 + 0.16 * sin(t * 9.0)) * float(node.get_meta("big", 1.0))


func _over_the_top() -> void:
	busy = true
	var face := on
	var f := faces[face]
	var out: Vector3 = f["out"]
	var pip := _pip()
	var edge := spot(face, _u, float(f["tall"]) + 0.1, 0.25)
	var ledge := spot(face, _u, float(f["tall"]) + 0.06, -0.8)
	var go := create_tween()
	go.tween_property(pip, "position", edge, 0.22).set_trans(Tween.TRANS_SINE)
	go.tween_property(pip, "position", ledge, 0.26).set_trans(Tween.TRANS_SINE)
	await go.finished
	if not is_inside_tree():
		return
	pip.look.position = Vector3.ZERO
	pip.put(ledge)
	town.set("_gait", "")
	on = -1
	busy = false
	_grace = 0.25
	pip.look.rotation.y = atan2(-out.x, -out.z)
	topped.emit(face)


## Where to look from while he climbs: out from the wall and a little to one side, so that what is over him is in the picture. `was` is where the
## camera would have been.
func camera(was: Transform3D, delta: float) -> Transform3D:
	_look = move_toward(_look, 1.0 if on >= 0 else 0.0, delta * 1.7)
	if on >= 0:
		var out: Vector3 = faces[on]["out"]
		var side: Vector3 = faces[on]["side"]
		var pip := _pip().position
		var want := Transform3D(Basis.IDENTITY, pip + out * 7.6 + side * 2.7 + Vector3.UP * 0.4).looking_at(pip + Vector3.UP * 1.9, Vector3.UP)
		_from = want if _look < 0.03 else _from.interpolate_with(want, minf(1.0, delta * 4.5))
		town.set("_yaw", lerp_angle(float(town.get("_yaw")), atan2(out.x, out.z), minf(1.0, delta * 3.0)))
	return was if _look <= 0.0 else was.interpolate_with(_from, smoothstep(0.0, 1.0, _look))
