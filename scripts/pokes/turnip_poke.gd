extends Poke
## Five turnips in a bed at the Toad's cottage. Pulling one up only annoys it. After a fart they all go under, and one comes up to check.

const AT: Array[Vector3] = [Vector3(-0.85, 0, 0.15), Vector3(-0.42, 0, -0.3), Vector3(0.02, 0, 0.2), Vector3(0.45, 0, -0.28), Vector3(0.88, 0, 0.12)]
const ORDER: Array[int] = [2, 0, 4, 3]
const SOIL := 0.2
const DEEP := -0.13      ## how a turnip sits, from the top of the soil
const OUT := 0.42
const LONG := 2.3
const TALKS := 5

var _all: Array[Node3D] = []
var _roots: Array[Node3D] = []
var _t := 0.0
var _speaker := 2


func prompt() -> String:
	return "Turnips (pull one)"


func _build() -> void:
	voice = "wendle"
	mouth = Vector3(0.0, 1.5, 0.0)
	box(Vector3(2.5, SOIL, 1.2), "6a4630", Vector3.ZERO)
	for z: float in [-0.64, 0.64]:
		box(Vector3(2.7, SOIL + 0.08, 0.1), "a57a4c", Vector3(0.0, 0.0, z))
	for x: float in [-1.3, 1.3]:
		box(Vector3(0.1, SOIL + 0.08, 1.3), "a57a4c", Vector3(x, 0.0, 0.0))
	for i in AT.size():
		var t := pivot(AT[i] + Vector3(0.0, SOIL + DEEP, 0.0))
		ball(0.2, "f4ece0", Vector3.ZERO, t, 0.95)
		ball(0.185, "b56a9e", Vector3(0.0, 0.055, 0.0), t, 0.75, 0.0)
		eyes(Vector3(0.0, 0.01, 0.185), 0.13, 0.036, t)
		ball(0.025, "6a2f45", Vector3(0.0, -0.075, 0.185), t, 0.6, 0.0)
		for k in 5:
			var leaf := pivot(Vector3(0.0, 0.17, 0.0), t)
			leaf.rotation = Vector3(0.45, TAU * k / 5.0, 0.0)
			ball(0.055, "5f9e45", Vector3(0.0, 0.2, 0.0), leaf, 3.6, 0.01)
		var root := can(0.05, 1.0, "e6dac6", Vector3(0.0, -1.12, 0.0), t, 0.16, 0.01)
		var hang := pivot(Vector3(0.0, -0.14, 0.0), t)
		root.reparent(hang)
		hang.scale.y = 0.2
		_roots.append(hang)
		_all.append(t)


func _tick(delta: float) -> void:
	_t += delta
	for i in _all.size():
		_all[i].rotation.z = sin(_t * 1.4 + i * 1.9) * 0.05


func _mouth(_speaker_name: String) -> Vector3:
	return Vector3(AT[_speaker].x, _all[_speaker].position.y + 0.75, AT[_speaker].z)


func _move(i: int, up: float, seconds: float, how := Tween.TRANS_BACK) -> void:
	_all[i].create_tween().tween_property(_all[i], "position:y", SOIL + DEEP + up, seconds).set_trans(how).set_ease(Tween.EASE_OUT)


func _poked(n: int) -> void:
	_busy = true
	var step := turn(n, TALKS)
	if step == TALKS:
		noise("pop", 0.9)
		_speaker = 2
		for i in _all.size():
			_move(i, 0.2, 0.3)
		_busy = false
		await say("turnip_5")
		if not speaking():
			for i in _all.size():
				_move(i, 0.0, 0.2, Tween.TRANS_QUAD)
		return
	_speaker = ORDER[step - 1]
	var long := step == 4
	noise("rustle", 0.8)
	_roots[_speaker].scale.y = LONG if long else 0.3
	_move(_speaker, LONG if long else OUT, 1.6 if long else 0.25, Tween.TRANS_QUAD if long else Tween.TRANS_BACK)
	if long:
		noise("slide_up", 0.4, 0.0)
	noise("pop", 0.7)
	await secs(0.3)
	_busy = false
	var who := _speaker
	await say("turnip_%d" % step)
	_busy = true
	_move(who, 0.0, 0.35 if long else 0.15, Tween.TRANS_QUAD)
	await secs(0.2)
	noise("slam", 1.6, -6.0)
	_roots[who].scale.y = 0.2
	_busy = false


func _farted(_size: float) -> void:
	if _busy:
		return
	hush()
	_busy = true
	for i in _all.size():
		_move(i, -0.62, 0.12, Tween.TRANS_QUAD)
		noise("pop", 1.2 + 0.1 * i, -4.0)
		await secs(0.06)
	await secs(2.6)
	_speaker = 1
	_move(1, 0.05, 0.6, Tween.TRANS_QUAD)
	await secs(0.7)
	var gone := _count("poke_turnip_fart") % 2 == 1
	await say("turnip_fart_1" if gone else "turnip_fart_2")
	if not gone:
		_move(1, -0.62, 0.12, Tween.TRANS_QUAD)
		await secs(2.0)
	for i in _all.size():
		_move(i, 0.0, 0.4)
		await secs(0.15)
	_busy = false
