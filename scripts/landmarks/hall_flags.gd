class_name HallFlags
extends Landmark
## The Committee Hall's landmark: a pair of tall flagpoles at the mouth of every road into Hall Square, each with a long navy
## banner and the Hall's acorn on it.

const TALL := 8.8
const BANNER_SIZE := Vector2(1.7, 4.6)
const NAVY := Color("34457a")

var poles: Array[Vector3] = []   ## x, z, and which way the banner faces (radians)


func _init(at: Array[Vector3] = []) -> void:
	poles = at


func solids() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p in poles:
		out.append(Vector3(p.x, p.y, 0.5))
	return out


func _key() -> String:
	return super() + str(poles)


func _make() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for p in poles:
		var foot := Vector3(p.x, 0, p.y)
		var turn := Basis(Vector3.UP, p.z)
		_tube(Color("8a8f9c"), 0.5, 0.42, 0.55, foot, 8)
		_tube(Color("e9e4d4"), 0.12, 0.09, TALL, foot, 8)
		_ball(Color("e0ac3c"), 0.24, foot + Vector3.UP * (TALL + 0.15))
		_box(Color("5a4634"), Vector3(BANNER_SIZE.x + 0.3, 0.1, 0.1), Transform3D(turn, foot + turn.z * 0.2 + Vector3.UP * (TALL - 0.5)))
		_card(What.BANNER, foot + turn.z * 0.22 + Vector3.UP * (TALL - 0.55), turn.x, BANNER_SIZE, NAVY, 0.3, 1.0, rng)
