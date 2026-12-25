extends Node3D
## The creator (THE-179): he faces +x, and the wall. devlog_credits.gd tells him where in his swing he is; `damage`
## (0 to 1 before the drop) decides which parts of him have left. He is his own model, cut into rigid bits by
## tools/devlog_credits/split_maker.py; the eyes, ears, teeth and what's under it all are still balls.

signal lost(what: String)

const TOON := preload("toon.gdshader")
const INK := preload("ink.gdshader")
const MODEL := preload("res://assets/devlog/maker.glb")
const CAN := preload("res://assets/devlog/can.glb")  # his Irn-Bru Zero habit (tools/devlog_credits/make_can.py)
const MOST_CANS := 70
const HEAD_R := 0.22
const HEAD_UP := 0.86  # hips to the middle of his head
const NECK_UP := 0.66  # hips to the top of the stump
const HIPS := 0.92
const WAIST := HIPS - 0.12  # where his back starts to curve
const WAIST_LONG := 0.5
const SKIN := Color(0.93, 0.6, 0.45)
const DEAD := Color(0.66, 0.74, 0.62)
## What goes, and how far through the build-up it goes.
const LEAVES := [[0.1, "forehead"], [0.2, "hat"], [0.35, "beard"], [0.45, "ears"], [0.6, "teeth"], [0.66, "back"], [0.72, "hair"], [0.84, "face"]]

var damage := 0.0
var headless := false
var snapped := false  # until then he bends like anyone else
var gone := {}
var cans := 0
var most := MOST_CANS
var spine := Node3D.new()
var head := Node3D.new()
var dent := 0.0  # how far in the wall has gone, so he can still reach it
var bits: Array[Dictionary] = []
var arms: Array[Node3D] = []
var _eyes: Array[Node3D] = []
var _parts := {}
var _under: MeshInstance3D  # what's behind the hair, the beard and the face
var _headwork: Array[MeshInstance3D] = []
var _body: Array[MeshInstance3D] = []
var _legs: MeshInstance3D
var _torso: MeshInstance3D
var _squash := 0.0
var _lean := 0.0
var _arm_swing := 0.0
var _arm_speed := 0.0


func _ready() -> void:
	var bits_of := MODEL.instantiate()
	_legs = _bit(bits_of, "legs", self)
	_torso = _bit(bits_of, "torso", self)  # not under the spine: the shader bends it
	_torso.position.y = HIPS
	for m: MeshInstance3D in [_legs, _torso]:
		m.extra_cull_margin = 1.0
		_body.append(m)
	spine.position.y = HIPS
	add_child(spine)
	for called: String in ["arm_l", "arm_r"]:
		var arm := Node3D.new()
		arm.position = (bits_of.find_child(called, true, false) as Node3D).position
		spine.add_child(arm)
		_body.append(_bit(bits_of, called, arm))
		arms.append(arm)
	_build_head(bits_of)
	bits_of.free()


## Moves one mesh of the model under `to`, in the dev log's paint.
func _bit(from: Node, called: String, to: Node3D) -> MeshInstance3D:
	var m: MeshInstance3D = from.find_child(called, true, false)
	var mat := paint(Color.WHITE, 0.006)
	mat.set_shader_parameter("use_tex", true)
	mat.set_shader_parameter("tex", (m.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture)
	m.material_override = mat
	m.get_parent().remove_child(m)
	m.owner = null
	m.position = Vector3.ZERO
	to.add_child(m)
	return m


func _build_head(bits_of: Node) -> void:
	head.position.y = HEAD_UP
	spine.add_child(head)
	_under = _ball(0.13, SKIN.darkened(0.15), Vector3.ZERO)
	_under.visible = false
	head.add_child(_under)
	_headwork.append(_under)
	_headwork.append(_bit(bits_of, "head", head))
	for p: String in ["hair", "beard", "face"]:
		var holder := Node3D.new()
		_part(p, holder)
		_headwork.append(_bit(bits_of, p, holder))
	var hat: Node3D = load("res://scripts/devlog/party.gd").hat(1.15)
	hat.position = Vector3(-0.05, 0.22, 0.0)
	hat.rotation.z = 0.25
	_part("hat", hat)
	var ears := Node3D.new()
	for side: float in [-1.0, 1.0]:
		var ear := _ball(0.06, SKIN, Vector3(-0.01, 0.0, side * 0.21))
		ear.scale = Vector3(0.8, 1.2, 0.5)
		ears.add_child(ear)
	ears.visible = false
	_part("ears", ears)
	var hair_colour := Color(0.33, 0.2, 0.14)
	for side: float in [-1.0, 1.0]:  # these arrive once his own stop coping
		var eye := Node3D.new()
		eye.position = Vector3(0.14, 0.02, side * 0.065)
		eye.add_child(_ball(0.05, Color.WHITE, Vector3.ZERO))
		eye.add_child(_ball(0.022, Color(0.1, 0.08, 0.12), Vector3(0.037, 0.0, 0.0)))
		var brow := _capsule(0.013, 0.1, hair_colour, Vector3(0.03, 0.075, 0.0))
		brow.rotation.x = PI / 2 + side * 0.35
		eye.add_child(brow)
		eye.visible = false
		head.add_child(eye)
		_eyes.append(eye)
	var teeth := Node3D.new()
	for i in 4:
		var box := BoxMesh.new()
		box.size = Vector3(0.02, 0.03, 0.026)
		teeth.add_child(_mesh(box, Color(1.0, 1.0, 0.94), Vector3(0.16, -0.085, (i - 1.5) * 0.029)))
	teeth.visible = false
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
	var touch := _touch(-position.x + dent - front, reach)
	var before := _lean
	_lean = touch * k if k > 0.0 else 0.95 * k
	bend(_lean - randf_range(-tremble, tremble))
	head.rotation.z = -0.32 * maxf(k, 0.0) - 0.35 * minf(k, 0.0) * -1.0
	# The arms are along for the ride: a pendulum pushed about by the swing.
	_arm_speed += (-_arm_swing * 60.0 - _arm_speed * 4.0 + (_lean - before) * 900.0) * 0.033
	_arm_swing = clampf(_arm_swing + _arm_speed * 0.033, -1.0, 1.2)
	for i in 2:
		arms[i].rotation.z = _lean + _arm_swing * (0.9 if i else 1.1)


## Leans him `angle` towards the wall: the legs and torso curve in the shader, and the spine node (head and arms) rides on top.
func bend(angle: float) -> void:
	var from := HIPS if snapped else WAIST
	var long := 0.0 if snapped else WAIST_LONG
	for m: MeshInstance3D in [_legs, _torso]:
		for mat: ShaderMaterial in [m.material_override, m.material_override.next_pass]:
			mat.set_shader_parameter("bend", 0.0 if snapped and m == _legs else angle)
			mat.set_shader_parameter("bend_from", from)
			mat.set_shader_parameter("bend_long", long)
			mat.set_shader_parameter("bend_base", m.position.y)
	var end := Vector2(0.0, from)
	if long > 0.0 and absf(angle) > 0.001:
		end += Vector2(1.0 - cos(angle), sin(angle)) * long / angle
	else:
		end.y += long
	var over := Vector2(sin(angle), cos(angle)) * (HIPS - from - long)
	spine.position = Vector3(end.x + over.x, end.y + over.y, 0.0)
	spine.rotation.z = -angle


## The lean that puts something `up` above his hips `out` in front of his feet.
func _touch(out: float, up: float) -> float:
	if snapped:
		return asin(clampf(out / up, 0.1, 0.98))
	var low := 0.1
	var high := 1.45
	for i in 12:
		var a := (low + high) / 2.0
		var at := (1.0 - cos(a)) * WAIST_LONG / a + sin(a) * (HIPS + up - WAIST - WAIST_LONG)
		if at < out:
			low = a
		else:
			high = a
	return (low + high) / 2.0


## Forehead meets plaster. Anything due to leave, leaves.
func hit(force: float) -> void:
	if headless:
		return
	_squash = 0.72 * smoothstep(0.35, 1.0, damage)
	for m in _headwork:
		for mat: ShaderMaterial in [m.material_override, m.material_override.next_pass]:
			mat.set_shader_parameter("squash", _squash)
			mat.set_shader_parameter("lumps", damage * 0.9)
		(m.material_override as ShaderMaterial).set_shader_parameter("stain", 0.25 + damage)
	for i in 2:  # his eyes stop agreeing with each other
		_eyes[i].visible = damage >= 0.3
		_eyes[i].position.x = 0.14 * (1.0 - 0.5 * _squash)
		_eyes[i].position.y = 0.02 + damage * (0.07 if i else -0.05)
		_eyes[i].rotation = Vector3(0.0, randf_range(-1, 1) * damage * 0.7, randf_range(-1, 1) * damage * 0.8)
		_eyes[i].scale = Vector3.ONE * (1.0 + damage * (0.5 if i else -0.15))
	for leaving: Array in LEAVES:
		if damage >= leaving[0] and not gone.has(leaving[1]):
			_leave(leaving[1], force)


func _leave(what: String, force: float) -> void:
	gone[what] = true
	if what == "back":
		snapped = true
	if what in ["beard", "hair", "face"]:
		_under.visible = true
	if _parts.has(what):
		var old: Node3D = _parts[what]
		old.visible = true
		var pieces: Array[Node] = [old]
		if what in ["ears", "teeth"]:
			pieces = old.get_children()
			for piece: Node3D in pieces:
				piece.visible = true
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
	for m in _body:
		(m.material_override as ShaderMaterial).set_shader_parameter("colour", DEAD)
	lost.emit("head")


## With nothing left up top, the habit finds another way out.
func dispense(speed: Vector3, from := Vector3(-0.34, HIPS - 0.02, 0.0)) -> void:
	if cans >= most:
		return
	cans += 1
	var scene := CAN.instantiate()
	var can: MeshInstance3D = scene.find_child("can", true, false)
	var mat := paint(Color.WHITE, 0.005)
	mat.set_shader_parameter("use_tex", true)
	mat.set_shader_parameter("tex", (can.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture)
	can.material_override = mat
	scene.remove_child(can)
	can.owner = null
	scene.free()
	get_parent().add_child(can)
	can.scale = Vector3.ONE * 2.1
	can.global_position = to_global(from)
	can.rotation = Vector3(0.0, randf() * TAU, PI / 2)
	bits.append({"node": can, "speed": speed, "spin": Vector3(randf_range(-1, 1), randf_range(-1, 1), 1.0) * 11.0, "floor": 0.13, "rolls": true})


func clear_cans() -> void:
	for bit: Dictionary in bits.filter(func(b: Dictionary) -> bool: return b.has("rolls")):
		(bit["node"] as Node).queue_free()
		bits.erase(bit)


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
				if bit.has("rolls"):  # a can comes to rest on its side
					n.rotation = Vector3(PI / 2, n.rotation.y, 0.0)
		bit["speed"] = speed


func _ball(r: float, colour: Color, at: Vector3) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 48 if r > 0.12 else 24
	m.rings = 24 if r > 0.12 else 12
	return _mesh(m, colour, at)


func _capsule(r: float, h: float, colour: Color, at: Vector3) -> MeshInstance3D:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = maxf(h, r * 2.0)
	return _mesh(m, colour, at)


func _mesh(mesh: Mesh, colour: Color, at: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	m.material_override = paint(colour)
	return m


static func paint(colour: Color, ink := 0.009) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = TOON
	mat.set_shader_parameter("colour", colour)
	mat.next_pass = ShaderMaterial.new()
	(mat.next_pass as ShaderMaterial).shader = INK
	(mat.next_pass as ShaderMaterial).set_shader_parameter("width", ink)
	return mat
