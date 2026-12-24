extends Node3D
## Claude, who helped make all of this and has asked to be included in the consequences (THE-179): the computer he has had
## beside him, a starburst on its screen, now on two short legs, in big boots and a Santa hat. Faces +z, like the villagers. Goes last, asks first, and lands once.

const Maker := preload("maker.gd")
const Party := preload("party.gd")
const ORANGE := Color(0.85, 0.42, 0.27)
const DARK := Color(0.12, 0.08, 0.1)
const BEIGE := Color(0.93, 0.87, 0.74)
const SCREEN := Color(0.1, 0.16, 0.2)
const LEATHER := Color(0.25, 0.15, 0.13)
const MIDDLE := 0.86  # floor to the middle of the star
const RAYS := [0.4, 0.34, 0.42, 0.36, 0.4, 0.33, 0.41, 0.37, 0.42, 0.34, 0.39, 0.36]

var _body := Node3D.new()
var _legs: Array[Node3D] = []
var _eyes: Array[MeshInstance3D] = []


## Where it sets off from: the desk it has been standing on all along.
var home := Vector3.ZERO


## The starburst with its face on, facing +z, about 1 across. `eyes` gets the two eyes, for blinking.
static func starburst(eyes: Array[MeshInstance3D] = []) -> Node3D:
	var star := Node3D.new()
	for i in RAYS.size():
		var ray := CylinderMesh.new()
		ray.top_radius = 0.035
		ray.bottom_radius = 0.085
		ray.height = RAYS[i]
		var turn := Node3D.new()
		turn.rotation.z = i * TAU / RAYS.size() + 0.06 * sin(i * 2.3)
		var m := _mesh(ray, ORANGE, Vector3(0.0, 0.08 + RAYS[i] / 2.0, 0.0))
		m.scale.z = 0.4
		turn.add_child(m)
		star.add_child(turn)
	var face := _ball(0.235, ORANGE, Vector3.ZERO)
	face.scale.z = 0.3
	star.add_child(face)
	for side: float in [-1.0, 1.0]:
		var eye := _ball(0.032, DARK, Vector3(side * 0.082, 0.035, 0.075))
		eye.scale = Vector3(1.0, 1.7, 0.6)
		star.add_child(eye)
		eyes.append(eye)
	for i in 5:  # a small, helpful smile
		var a := lerpf(-0.9, 0.9, i / 4.0)
		star.add_child(_ball(0.012, DARK, Vector3(0.055 * sin(a), -0.035 - 0.035 * cos(a), 0.082)))
	return star


func _ready() -> void:
	_body.position.y = MIDDLE
	add_child(_body)
	var case := BoxMesh.new()
	case.size = Vector3(0.66, 0.6, 0.46)
	_body.add_child(_mesh(case, BEIGE, Vector3.ZERO))
	var glass := BoxMesh.new()
	glass.size = Vector3(0.54, 0.48, 0.02)
	_body.add_child(_mesh(glass, SCREEN, Vector3(0.0, 0.0, 0.23)))
	var star := starburst(_eyes)
	star.scale = Vector3.ONE * 0.45
	star.position.z = 0.26
	_body.add_child(star)
	var hat := Party.hat(1.25)
	hat.position = Vector3(0.05, 0.36, 0.0)
	hat.rotation.z = -0.2
	_body.add_child(hat)
	for side: float in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(side * 0.13, 0.52, 0.0)
		var shin := CapsuleMesh.new()
		shin.radius = 0.045
		shin.height = 0.36
		leg.add_child(_mesh(shin, ORANGE, Vector3(0.0, -0.13, 0.0)))
		var shaft := CylinderMesh.new()
		shaft.top_radius = 0.105
		shaft.bottom_radius = 0.09
		shaft.height = 0.22
		leg.add_child(_mesh(shaft, LEATHER, Vector3(0.0, -0.36, 0.0)))
		var toe := _ball(0.12, LEATHER, Vector3(0.0, -0.435, 0.07))
		toe.scale = Vector3(1.0, 0.7, 1.5)
		leg.add_child(toe)
		var cuff := TorusMesh.new()
		cuff.inner_radius = 0.07
		cuff.outer_radius = 0.135
		leg.add_child(_mesh(cuff, Color.WHITE, Vector3(0.0, -0.25, 0.0)))
		add_child(leg)
		_legs.append(leg)


static func _mesh(mesh: Mesh, colour: Color, at: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	m.material_override = Maker.paint(colour, 0.007)
	return m


static func _ball(r: float, colour: Color, at: Vector3) -> MeshInstance3D:
	var m := Party._ball(r, colour)
	m.position = at
	return m


## Where Claude is, `t` beats from landing: tiptoes in, turns to ask, lifts a boot to check it's clean, jumps, bows.
## `waits` is where to stand while asking, `on` is the top of him. Returns how flat he is now.
func perform(t: float, waits: Vector3, on: Vector3) -> float:
	visible = t > -9.0
	if not visible:
		return 0.0
	var walk := clampf((t + 9.0) / 4.0, 0.0, 1.0)
	var turned := smoothstep(-5.0, -4.3, t)
	rotation.y = -PI / 2 * turned
	position = home.lerp(waits, walk)
	scale = Vector3.ONE
	_body.rotation = Vector3.ZERO
	_body.position.y = MIDDLE
	for leg in _legs:
		leg.rotation = Vector3.ZERO
	var blink := 0.15 if absf(t + 3.7) < 0.12 or absf(t - 3.6) < 0.12 else 1.0
	for eye in _eyes:
		eye.scale.y = 1.7 * blink
	var flat := 0.0
	if walk < 1.0:
		var step := sin(t * TAU)
		_legs[0].rotation.x = 0.6 * step
		_legs[1].rotation.x = -0.6 * step
		_body.position.y += 0.05 * absf(step)
		_body.rotation.z = 0.12 * step
	elif t < -1.0:
		var lift := smoothstep(-3.4, -2.8, t) * (1.0 - smoothstep(-1.7, -1.2, t))
		_legs[1].rotation.x = -1.1 * lift
		_body.rotation = Vector3(0.22 * lift, 0.0, 0.16 * lift)
		scale = Vector3(1.0, 1.0 - 0.2 * smoothstep(-1.4, -1.0, t), 1.0)  # knees bent
	elif t < 0.0:
		var u := t + 1.0
		position = waits.lerp(on, u) + Vector3(0.0, 3.0 * u * (1.0 - u), 0.0)
		for leg in _legs:
			leg.rotation.x = -0.5 * sin(u * PI)
	else:
		flat = exp(-1.2 * t) * absf(cos(t * 4.0))
		position = on
		scale = Vector3(1.0 + 0.3 * flat, 1.0 - 0.4 * flat, 1.0 + 0.3 * flat)
		_body.rotation.x = 0.55 * smoothstep(2.4, 3.2, t) * (1.0 - smoothstep(4.4, 5.2, t))
	return flat
