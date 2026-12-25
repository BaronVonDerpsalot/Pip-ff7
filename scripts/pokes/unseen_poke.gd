extends Poke
## A bench with a hat, a newspaper and a cup of tea on it, at the Waiting Benches. The gentleman they belong to has been there all along.

const TALKS := 7

var _hat: Node3D
var _paper: Node3D
var _cup: Node3D
var _t := 0.0
var _blown := 0.0
var _tipped := 0.0


func prompt() -> String:
	return "Empty bench (sit down)"


func _build() -> void:
	voice = "barnaby"
	mouth = Vector3(0.0, 2.35, 0.1)
	stand(NewModels.DIR + "bench.glb", 0.95, Vector3.ZERO)
	_hat = pivot(Vector3(0.0, 1.62, 0.0))
	can(0.56, 0.05, "2e2a3a", Vector3.ZERO, _hat)
	can(0.33, 0.34, "2e2a3a", Vector3(0.0, 0.04, 0.0), _hat, 0.37)
	can(0.35, 0.08, "b8402e", Vector3(0.0, 0.06, 0.0), _hat)
	_paper = pivot(Vector3(0.0, 1.0, 0.45))
	for side: float in [-1.0, 1.0]:
		var leaf := pivot(Vector3.ZERO, _paper)
		leaf.rotation.y = side * -0.35
		box(Vector3(0.4, 0.5, 0.015), "efe8d6", Vector3(side * 0.2, 0.0, 0.0), leaf)
		words_on("NEWS" if side < 0.0 else "MORE", Vector3(side * 0.2, 0.42, 0.012), 0.1, leaf)
		for i in 4:
			box(Vector3(0.3, 0.018, 0.005), "8d8578", Vector3(side * 0.2, 0.08 + i * 0.07, 0.01), leaf)
	_cup = pivot(Vector3(0.62, 0.62, 0.15))
	can(0.13, 0.13, "f6f2ea", Vector3.ZERO, _cup, 0.18)
	can(0.15, 0.01, "8a5a34", Vector3(0.0, 0.122, 0.0), _cup, -1.0, 0.0)


func _tick(delta: float) -> void:
	_t += delta
	_blown = maxf(0.0, _blown - delta * 0.7)
	_tipped = maxf(0.0, _tipped - delta)
	var up := sin(_blown * PI)
	_hat.position = Vector3(0.0, 1.62 + sin(_t * 1.6) * 0.015 + up * 1.3 + 0.4 * sin(minf(_tipped, 1.0) * PI / 2.0), 0.0)
	_hat.rotation = Vector3(up * 5.0, sin(_t * 0.5) * 0.35, up * 1.2)
	_paper.position = Vector3(0.0, 1.0 + sin(_t * 1.6 + 0.5) * 0.012, 0.45 + up * 0.35)
	_paper.rotation = Vector3(-0.25 + up * sin(_t * 30.0) * 0.5, 0.0, up * sin(_t * 23.0) * 0.4)
	# a sip every so often
	var sip := smoothstep(0.0, 0.25, fmod(_t, 9.0) / 4.0) * (1.0 - smoothstep(0.7, 1.0, fmod(_t, 9.0) / 4.0))
	_cup.position = Vector3(0.62, 0.62, 0.15).lerp(Vector3(0.14, 1.42, 0.3), sip)
	_cup.rotation.z = sip * 0.7


func _poked(n: int) -> void:
	var step := turn(n, TALKS)
	noise("rustle")
	if step == TALKS:
		_tipped = 4.5
	elif step == 6:
		noise("boing", 1.5, -6.0)
	say("unseen_%d" % step)


func _farted(_size: float) -> void:
	_blown = 1.0
	noise("rustle", 0.8, 3.0)
	say("unseen_fart_%d" % turn(_count("poke_unseen_fart"), 2))
