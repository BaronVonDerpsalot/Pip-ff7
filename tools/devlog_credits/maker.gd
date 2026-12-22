extends Node3D
## The creator, as a stand-in made of balls and sausages (THE-179): he faces +x, and the wall. devlog_credits.gd tells
## him where in his swing he is; `damage` (0 to 1 before the drop) decides which parts of him have left.
## A real model replaces this at the polish stage: keep swing(), hit(), lose_head() and damage.

signal lost(what: String)

const TOON := preload("toon.gdshader")
const INK := preload("ink.gdshader")
const HEAD_R := 0.22
const HEAD_UP := 0.86  # hips to the middle of his head
const NECK_UP := 0.66  # hips to the top of the stump
const HIPS := 0.92
const SKIN := Color(0.93, 0.6, 0.45)
const DEAD := Color(0.66, 0.74, 0.62)
## What goes, and how far through the build-up it goes.
const LEAVES := [[0.1, "forehead"], [0.2, "hat"], [0.35, "glasses"], [0.45, "ears"], [0.6, "teeth"], [0.72, "hair"], [0.84, "face"]]

var damage := 0.0
var headless := false
var gone := {}
var spine := Node3D.new()
var head := Node3D.new()
var dent := 0.0  # how far in the wall has gone, so he can still reach it
var bits: Array[Dictionary] = []
var arms: Array[Node3D] = []
var _eyes: Array[Node3D] = []
var _parts := {}
var _skull: MeshInstance3D
var _skin: Array[MeshInstance3D] = []
var _squash := 0.0
var _lean := 0.0
var _arm_swing := 0.0
var _arm_speed := 0.0


func _ready() -> void:
	var jeans := Color(0.25, 0.33, 0.6)
	for side: float in [-1.0, 1.0]:
		add_child(_capsule(0.085, 0.92, jeans, Vector3(0.0, 0.5, side * 0.1)))
		var shoe := _ball(0.1, Color(0.95, 0.95, 0.98), Vector3(0.06, 0.06, side * 0.1))
		shoe.scale = Vector3(1.5, 0.7, 0.9)
		add_child(shoe)
	spine.position.y = HIPS
	add_child(spine)
	var shirt := Color(0.16, 0.62, 0.62)
	var torso := _capsule(0.19, 0.68, shirt, Vector3(0.0, 0.27, 0.0))
	torso.scale.z = 1.2
	spine.add_child(torso)
	spine.add_child(_capsule(0.07, 0.24, SKIN, Vector3(0.0, 0.6, 0.0), true))
	for side: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(0.0, 0.5, side * 0.25)
		arm.add_child(_capsule(0.062, 0.3, shirt, Vector3(0.0, -0.1, 0.0)))
		arm.add_child(_capsule(0.048, 0.5, SKIN, Vector3(0.0, -0.32, 0.0), true))
		arm.add_child(_ball(0.065, SKIN, Vector3(0.0, -0.58, 0.0), true))
		spine.add_child(arm)
		arms.append(arm)
	_build_head()


func _build_head() -> void:
	head.position.y = HEAD_UP
	spine.add_child(head)
	_skull = _ball(HEAD_R, SKIN, Vector3.ZERO, true)
	head.add_child(_skull)
	var hair_colour := Color(0.33, 0.2, 0.14)
	var hair := Node3D.new()
	for at: Array in [[-0.05, 0.09, 0.0, 0.19], [0.06, 0.17, 0.07, 0.09], [0.07, 0.17, -0.06, 0.09], [-0.14, 0.02, 0.0, 0.14],
			[0.0, 0.21, 0.0, 0.08], [-0.02, 0.13, 0.13, 0.09], [-0.02, 0.13, -0.13, 0.09]]:
		hair.add_child(_ball(at[3], hair_colour, Vector3(at[0], at[1], at[2])))
	_part("hair", hair)
	var hat: Node3D = load("res://tools/devlog_credits/party.gd").hat(1.15)
	hat.position = Vector3(-0.05, 0.2, 0.0)
	hat.rotation.z = 0.25
	_part("hat", hat)
	var ears := Node3D.new()
	for side: float in [-1.0, 1.0]:
		var ear := _ball(0.06, SKIN, Vector3(-0.01, 0.0, side * 0.225))
		ear.scale = Vector3(0.8, 1.2, 0.5)
		ears.add_child(ear)
	_part("ears", ears)
	var glasses := Node3D.new()
	for side: float in [-1.0, 1.0]:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.05
		ring.outer_radius = 0.066
		var rim := _mesh(ring, Color(0.12, 0.1, 0.16), Vector3(0.225, 0.02, side * 0.085))
		rim.rotation.z = PI / 2
		glasses.add_child(rim)
	_part("glasses", glasses)
	for side: float in [-1.0, 1.0]:
		var eye := Node3D.new()
		eye.position = Vector3(0.185, 0.02, side * 0.08)
		eye.add_child(_ball(0.05, Color.WHITE, Vector3.ZERO))
		eye.add_child(_ball(0.022, Color(0.1, 0.08, 0.12), Vector3(0.037, 0.0, 0.0)))
		var brow := _capsule(0.013, 0.1, hair_colour, Vector3(0.03, 0.075, 0.0))
		brow.rotation.x = PI / 2 + side * 0.35
		eye.add_child(brow)
		head.add_child(eye)
		_eyes.append(eye)
	_part("nose", _ball(0.042, SKIN.darkened(0.08), Vector3(0.225, -0.035, 0.0)))
	var mouth := _ball(0.07, Color(0.35, 0.07, 0.12), Vector3(0.165, -0.115, 0.0))
	mouth.scale = Vector3(0.5, 0.55, 1.0)
	_part("mouth", mouth)
	var teeth := Node3D.new()
	for i in 4:
		var box := BoxMesh.new()
		box.size = Vector3(0.02, 0.03, 0.026)
		teeth.add_child(_mesh(box, Color(1.0, 1.0, 0.94), Vector3(0.198, -0.095, (i - 1.5) * 0.029)))
	_part("teeth", teeth)


func _part(called: String, node: Node3D) -> void:
	head.add_child(node)
	_parts[called] = node


## Puts him somewhere in his swing: 1 is forehead on the wall, 0 upright, below 0 winding up.
func swing(k: float, tremble := 0.0) -> void:
	var front := HEAD_R * (1.0 - 0.8 * _squash)
	var reach := HEAD_UP
	var stand := -0.74 + dent + 0.13 * _squash
	if headless:
		front = 0.05
		reach = NECK_UP
		stand = -0.52 + dent
	position.x = lerpf(position.x, stand, 0.08)
	var touch := asin(clampf((-position.x + dent - front) / reach, 0.1, 0.98))
	var before := _lean
	_lean = touch * k if k > 0.0 else 0.95 * k
	spine.rotation.z = -_lean + randf_range(-tremble, tremble)
	head.rotation.z = -0.32 * maxf(k, 0.0) - 0.35 * minf(k, 0.0) * -1.0
	# The arms are along for the ride: a pendulum pushed about by the swing.
	_arm_speed += (-_arm_swing * 60.0 - _arm_speed * 4.0 + (_lean - before) * 900.0) * 0.033
	_arm_swing = clampf(_arm_swing + _arm_speed * 0.033, -1.0, 1.2)
	for i in 2:
		arms[i].rotation.z = _lean + _arm_swing * (0.9 if i else 1.1)


## Forehead meets plaster. Anything due to leave, leaves.
func hit(force: float) -> void:
	if headless:
		return
	_squash = 0.72 * smoothstep(0.35, 1.0, damage)
	for m: MeshInstance3D in [_skull]:
		for mat: ShaderMaterial in [m.material_override, m.material_override.next_pass]:
			mat.set_shader_parameter("squash", _squash)
			mat.set_shader_parameter("lumps", damage * 0.9)
		m.material_override.set_shader_parameter("stain", 0.25 + damage)
	for i in 2:  # his eyes stop agreeing with each other
		_eyes[i].position.x = 0.185 * (1.0 - 0.78 * _squash)
		_eyes[i].position.y = 0.02 + damage * (0.07 if i else -0.05)
		_eyes[i].rotation = Vector3(0.0, randf_range(-1, 1) * damage * 0.7, randf_range(-1, 1) * damage * 0.8)
		_eyes[i].scale = Vector3.ONE * (1.0 + damage * (0.5 if i else -0.15))
	for p: String in ["nose", "mouth", "teeth", "glasses"]:
		if not gone.has(p):
			(_parts[p] as Node3D).position.x = -0.16 * _squash
	(_parts["glasses"] as Node3D).rotation.x = damage * 0.9
	for leaving: Array in LEAVES:
		if damage >= leaving[0] and not gone.has(leaving[1]):
			_leave(leaving[1], force)


func _leave(what: String, force: float) -> void:
	gone[what] = true
	if what == "face":
		(_parts["nose"] as Node3D).visible = false
		(_parts["mouth"] as Node3D).scale = Vector3(0.3, 0.2, 0.6)
	elif _parts.has(what):
		var old: Node3D = _parts[what]
		var pieces: Array[Node] = [old]
		if what in ["ears", "teeth"]:
			pieces = old.get_children()
		for piece: Node3D in pieces:
			throw(piece, Vector3(randf_range(-2.4, -0.8), randf_range(2.0, 3.4), signf(piece.position.z + 0.01) * randf_range(0.3, 0.9)) * (0.6 + 0.4 * force))
	lost.emit(what)


## Sends a piece off on its own: it keeps where it was, then falls, bounces and settles.
func throw(piece: Node3D, speed: Vector3, spin := 9.0, floor_y := 0.05) -> void:
	piece.reparent(get_parent())
	bits.append({"node": piece, "speed": speed, "spin": Vector3(randf_range(-1, 1), randf_range(-1, 1), 1.0) * spin, "floor": floor_y})


func lose_head() -> void:
	headless = true
	gone["head"] = true
	throw(head, Vector3(-0.75, 6.2, 0.85), 8.0, HEAD_R * 0.9)
	var ring := _capsule(0.075, 0.151, Color(0.86, 0.16, 0.26), Vector3(0.0, 0.655, 0.0))
	ring.scale.y = 0.5
	spine.add_child(ring)
	spine.add_child(_capsule(0.028, 0.14, Color(1.0, 0.98, 0.9), Vector3(0.0, 0.72, 0.0)))
	for m in _skin:
		if is_instance_valid(m) and m != _skull:
			(m.material_override as ShaderMaterial).set_shader_parameter("colour", DEAD)
	lost.emit("head")


func fall(delta: float) -> void:
	for bit in bits:
		var n: Node3D = bit["node"]
		var speed: Vector3 = bit["speed"]
		speed.y -= 9.8 * delta
		n.global_position += speed * delta
		n.rotation += (bit["spin"] as Vector3) * delta
		var floor_y: float = bit["floor"]
		if n.global_position.y < floor_y and speed.y < 0.0:
			n.global_position.y = floor_y
			speed = Vector3(speed.x * 0.5, -speed.y * 0.42, speed.z * 0.5)
			bit["spin"] = (bit["spin"] as Vector3) * 0.4
			if absf(speed.y) < 0.4:
				speed = Vector3.ZERO
				bit["spin"] = Vector3.ZERO
		bit["speed"] = speed


func _ball(r: float, colour: Color, at: Vector3, is_skin := false) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 48 if r > 0.15 else 24
	m.rings = 24 if r > 0.15 else 12
	return _mesh(m, colour, at, is_skin)


func _capsule(r: float, h: float, colour: Color, at: Vector3, is_skin := false) -> MeshInstance3D:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = maxf(h, r * 2.0)
	return _mesh(m, colour, at, is_skin)


func _mesh(mesh: Mesh, colour: Color, at: Vector3, is_skin := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	m.material_override = paint(colour)
	if is_skin:
		_skin.append(m)
	return m


static func paint(colour: Color, ink := 0.009) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = TOON
	mat.set_shader_parameter("colour", colour)
	mat.next_pass = ShaderMaterial.new()
	(mat.next_pass as ShaderMaterial).shader = INK
	(mat.next_pass as ShaderMaterial).set_shader_parameter("width", ink)
	return mat
