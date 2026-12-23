class_name OrganPipes
extends Landmark
## The Organ Courtyard's landmark: a rank of tall brass pipes in a wooden case, tallest in the middle. Several stand round the pond.

const BRASS := Color("c98f2e")
const BRIGHT := Color("e8b84a")
const WOOD := Color("7a4a2c")
const STONE := Color("cdbf9f")
const APART := 0.86
const CASE_H := 1.05

var pipes := 7                 ## an odd number


func _init(n := 7) -> void:
	pipes = n


func half() -> float:
	return pipes * APART / 2.0 + 0.25


func solids() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in pipes:
		out.append(Vector3((i - (pipes - 1) / 2.0) * APART, 0, 0.72))
	return out


func _key() -> String:
	return super() + str(pipes)


func _make() -> void:
	var wide := half() * 2.0
	_box(STONE, Vector3(wide + 0.3, 0.3, 1.35), Transform3D(Basis(), Vector3(0, 0.15, 0)))
	_box(WOOD, Vector3(wide, CASE_H - 0.3, 1.05), Transform3D(Basis(), Vector3(0, (CASE_H + 0.3) / 2.0, 0)))
	_box(BRIGHT, Vector3(wide + 0.12, 0.12, 1.17), Transform3D(Basis(), Vector3(0, CASE_H, 0)))
	var middle := (pipes - 1) / 2
	for i in pipes:
		var from_mid := absi(i - middle)
		var tall := 8.4 - from_mid * 0.95 - (0.25 if i > middle else 0.0)
		var fat := 0.4 - from_mid * 0.025
		var at := Vector3((i - middle) * APART, CASE_H, 0)
		_tube(BRASS, 0.13, fat, 0.9, at, 14, Basis(), 0.7)
		_tube(BRASS, fat, fat, tall - CASE_H - 0.9, at + Vector3.UP * 0.9, 14, Basis(), 0.7)
		# its mouth, with a lip over and under
		_box(Color("2c1c14"), Vector3(fat * 1.05, 0.34, 0.12), Transform3D(Basis(), at + Vector3(0, 1.22, fat * 0.9)))
		for y: float in [1.0, 1.44]:
			_box(BRIGHT, Vector3(fat * 1.35, 0.09, 0.2), Transform3D(Basis(), at + Vector3(0, y, fat * 0.9)))
		_tube(BRIGHT, fat + 0.05, fat + 0.05, 0.16, Vector3(at.x, tall - 0.2, 0), 14, Basis(), 0.5)
		_tube(Color("2c1c14"), fat * 0.86, fat * 0.86, 0.02, Vector3(at.x, tall - 0.03, 0), 14)
	for y: float in [3.1]:   # the rail that holds them
		_box(WOOD, Vector3(wide - 0.5, 0.2, 0.2), Transform3D(Basis(), Vector3(0, y, -0.42)))
	for side: float in [-1.0, 1.0]:
		_box(WOOD, Vector3(0.24, 3.4, 0.5), Transform3D(Basis(), Vector3(side * (wide / 2.0 - 0.12), 1.7, 0)))
		_ball(BRIGHT, 0.2, Vector3(side * (wide / 2.0 - 0.12), 3.55, 0))
