class_name Maypole
extends Landmark
## Bandstand Green's landmark: a striped maypole with a crown of flowers and a tent of ribbons pegged out round it.

const TALL := 9.4
const CROWN := 8.3             ## where the ribbons start
const CROWN_R := 0.62
const FOOT_R := 2.5
const RIBBONS := 16
const COLOURS: Array[Color] = [Color("ee7aa0"), Color("f6d860"), Color("fbf3df"), Color("7ac0e0")]
const PINK := Color("ee7aa0")
const CREAM := Color("fbf3df")


func solids() -> Array[Vector3]:
	return [Vector3(0, 0, FOOT_R + 0.15)]


func _make() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	_tube(Color("a39c8c"), 0.8, 0.62, 0.4, Vector3.ZERO, 12)
	for i in 14:
		var h := TALL / 14.0
		_tube(PINK if i % 2 == 0 else CREAM, 0.19, 0.19, h, Vector3.UP * (h * i), 10)
	_ball(Color("e8b84a"), 0.34, Vector3.UP * (TALL + 0.24))
	for i in 12:   # the crown: a wreath of flowers on a green ring
		var a := TAU * i / 12.0
		var way := Vector3(cos(a), 0, sin(a))
		_ball(Color("5f9e4a"), 0.2, way * CROWN_R + Vector3.UP * CROWN)
		_ball(COLOURS[i % 4], 0.17, way * (CROWN_R + 0.14) + Vector3.UP * (CROWN + 0.12))
	for i in RIBBONS:
		var a := TAU * i / RIBBONS
		var way := Vector3(cos(a), 0, sin(a))
		var foot := way * FOOT_R + Vector3.UP * 0.35
		_strip(What.RIBBON, way * CROWN_R + Vector3.UP * CROWN, foot, 0.36, COLOURS[i % 4], 1.0, rng)
		_tube(Color("8a6240"), 0.06, 0.05, 0.5, foot - Vector3.UP * 0.35, 6)
		if i % 2 == 0:   # a clump of flowers between pegs
			var b := a + PI / RIBBONS
			var at := Vector3(cos(b), 0, sin(b)) * (FOOT_R - 0.1)
			_ball(Color("5f9e4a"), 0.24, at + Vector3.UP * 0.1)
			_ball(COLOURS[(i / 2) % 4], 0.13, at + Vector3(0.1, 0.33, 0))
			_ball(COLOURS[(i / 2 + 1) % 4], 0.12, at + Vector3(-0.1, 0.3, 0.08))
