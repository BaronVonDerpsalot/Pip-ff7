extends Poke
## Three steamer baskets in the Dumpling Quarter with a dumpling in each, who think it's a day out.

const HIGH := 0.34
const WIDE := 0.92
const FOOT := 0.42

var _lids: Array[Node3D] = []     # each basket and everything on it, the top one's lid last
var _who: Array[Node3D] = []      # dumplings, top first
var _up: Array[float] = [0.0, 0.0, 0.0]
var _want: Array[float] = [0.0, 0.0, 0.0]
var _t := 0.0


func prompt() -> String:
	return "Steamer (lift the lid)"


func _build() -> void:
	voice = "pim"
	mouth = Vector3(0.0, 2.35, 0.0)
	can(0.8, FOOT, "7a4a30", Vector3.ZERO, null, 0.95)
	for i in 3:   # bottom to top
		var y := FOOT + HIGH * i
		var b := pivot(Vector3(0.0, y, 0.0))
		can(WIDE, HIGH - 0.02, "dcb676", Vector3.ZERO, b)
		can(WIDE + 0.05, 0.05, "a8783f", Vector3(0.0, 0.03, 0.0), b)
		can(WIDE + 0.05, 0.05, "a8783f", Vector3(0.0, HIGH - 0.09, 0.0), b)
		_lids.append(b)
		var d := _dumpling()
		d.position = Vector3(0.0, y + HIGH - 0.34, 0.0)
		_who.push_front(d)
	var lid := pivot(Vector3(0.0, FOOT + HIGH * 3.0, 0.0))
	can(WIDE + 0.06, 0.12, "c99c58", Vector3.ZERO, lid, WIDE * 0.7)
	ball(0.07, "a8783f", Vector3(0.0, 0.15, 0.0), lid)
	_lids.append(lid)


func _dumpling() -> Node3D:
	var d := pivot(Vector3.ZERO)
	ball(0.34, "fbf3e2", Vector3(0.0, 0.2, 0.0), d, 0.78)
	for i in 6:   # the pinch at the top
		var a := TAU * i / 6.0
		ball(0.055, "f2e6cc", Vector3(cos(a) * 0.07, 0.46, sin(a) * 0.07), d, 1.5, 0.0)
	eyes(Vector3(0.0, 0.29, 0.29), 0.2, 0.05, d)
	ball(0.035, "8a3f38", Vector3(0.0, 0.19, 0.335), d, 0.8, 0.0)
	for side: float in [-1.0, 1.0]:
		ball(0.05, "f2b4a4", Vector3(side * 0.19, 0.2, 0.275), d, 0.6, 0.0)
	return d


## Which are up: the lid for the top dumpling, and the basket above for each of the others.
func _open(top: bool, middle: bool, bottom: bool) -> void:
	_want = [1.0 if top else 0.0, 1.0 if middle else 0.0, 1.0 if bottom else 0.0]


func _tick(delta: float) -> void:
	_t += delta
	for i in 3:
		var was := _up[i]
		_up[i] = move_toward(was, _want[i], delta * (4.0 if _want[i] > was else 7.0))
	const LIFT := 0.36
	_lids[1].position.y = FOOT + HIGH + _up[2] * LIFT
	_lids[2].position.y = _lids[1].position.y + HIGH + _up[1] * LIFT
	_lids[3].position.y = _lids[2].position.y + HIGH + _up[0] * LIFT
	for i in 3:
		var base: float = _lids[2 - i].position.y
		_who[i].visible = _up[i] > 0.03
		_who[i].position.y = base + HIGH - 0.4 + 0.28 * _up[i] + sin(_t * 5.0 + i) * 0.012
		_who[i].rotation.y = sin(_t * 1.3 + i * 2.0) * 0.25
		_lids[3 - i].rotation.z = _up[i] * (0.05 + sin(_t * 4.0 + i) * 0.02)


func _mouth(speaker: String) -> Vector3:
	var i := 0 if speaker.begins_with("Top") else (1 if speaker.begins_with("Middle") else 2)
	return Vector3(0.0 if i == 0 else 0.95, _who[i].position.y + (0.95 if i == 0 else 0.3), 0.3)


func _poked(n: int) -> void:
	var step := turn(n, 5)
	match step:
		1: _open(true, false, false)
		2: _open(false, true, false)
		3: _open(false, false, true)
		_: _open(true, true, true)
	noise("pop", 0.9 + 0.1 * step)
	_steam()
	await say("steamer_%d" % step)
	_shut()


func _shut() -> void:
	if speaking():
		return
	_open(false, false, false)
	await secs(0.12)
	noise("slam", 1.7, -8.0)


func _steam() -> void:
	var puff := CPUParticles3D.new()
	puff.position.y = FOOT + HIGH * 3.0
	puff.amount = 14
	puff.lifetime = 1.4
	puff.one_shot = true
	puff.explosiveness = 0.7
	puff.direction = Vector3.UP
	puff.spread = 40.0
	puff.gravity = Vector3(0.0, 0.5, 0.0)
	puff.initial_velocity_min = 0.5
	puff.initial_velocity_max = 1.2
	var fade := Curve.new()
	fade.add_point(Vector2(0.0, 0.4))
	fade.add_point(Vector2(0.4, 1.0))
	fade.add_point(Vector2(1.0, 0.0))
	puff.scale_amount_curve = fade
	var m := SphereMesh.new()
	m.radius = 0.13
	m.height = 0.26
	m.radial_segments = 10
	m.rings = 5
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(1.0, 1.0, 1.0, 0.45)
	white.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = white
	puff.mesh = m
	add_child(puff)
	puff.emitting = true
	puff.finished.connect(puff.queue_free)


func _farted(_size: float) -> void:
	_open(true, true, true)
	noise("pop", 0.7)
	_steam()
	await say("steamer_fart_%d" % turn(_count("poke_steamer_fart"), 2))
	_shut()
