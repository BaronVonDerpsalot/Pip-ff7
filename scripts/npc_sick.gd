class_name NpcSick
extends Node3D
## Someone has caught one of Pip's farts: they go green, and it comes back up (the user, 22 Dec: "if Pip farts near them, they turn
## green and they puke everywhere"). This is only the look: the green, the stream from the mouth and the puddle, in time
## with SickClip. NpcReact plays it in the 3D districts and Villager on the marsh screens. Frees itself.

const GREEN := preload("res://scripts/npc_sick.gdshader")
const LASTS := 6.5            ## seconds until the green has gone
const PUDDLE_S := 9.0         ## and the puddle
const POUR_S := 0.5
const SICK := Color(0.62, 0.78, 0.2)

var body: Node3D
var tall := 1.2               ## their height in the world, in metres
var puddle := true
var lying := false            ## flat on their back: it goes straight up (FartFolk)
var _mat: ShaderMaterial
var _meshes: Array[MeshInstance3D] = []
var _skel: Skeleton3D
var _head := -1
var _stream: CPUParticles3D
var _t := 0.0
var _poured := 0
var _splats: Array[MeshInstance3D] = []


## Starts it on `body`, which faces its own +z. Null when they already have it, though somebody `flat` on their back gets a second go.
static func start(on: Node3D, height: float, with_puddle := true, flat := false) -> NpcSick:
	if on == null or on.get_parent() == null:
		return null
	if on.has_meta(&"sick"):
		if flat and is_instance_valid(on.get_meta(&"sick")):
			(on.get_meta(&"sick") as NpcSick)._again()
		return null
	var s := NpcSick.new()
	s.body = on
	s.tall = height
	s.puddle = with_puddle and not flat
	s.lying = flat
	on.set_meta(&"sick", s)
	on.get_parent().add_child(s)
	return s


func _ready() -> void:
	top_level = true
	_mat = ShaderMaterial.new()
	_mat.shader = GREEN
	_mat.set_shader_parameter("tall", tall)
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if mi.material_overlay == null:
			mi.material_overlay = _mat
			_meshes.append(mi)
	var skels := body.find_children("*", "Skeleton3D", true, false)
	if not skels.is_empty():
		_skel = skels[0]
		_head = _skel.find_bone("Head")
		if _head < 0:
			_head = _skel.find_bone("mixamorig_Head")
	_stream = _make_stream()
	add_child(_stream)


## Another dose on top of the last, now that they're down. Already green, so it goes straight to the heaving.
func _again() -> void:
	for s in _splats:
		s.set_meta("born", float(s.get_meta("born")) - _t + 0.55)
	_t = 0.55
	_poured = 0
	lying = true
	puddle = false


func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(body) or not body.is_inside_tree():
		queue_free()
		return
	var fade := 1.0 - smoothstep(LASTS - 2.4, LASTS, _t)
	_mat.set_shader_parameter("amount", smoothstep(0.0, 0.55, _t) * fade)
	_mat.set_shader_parameter("feet_y", body.global_position.y - (tall * 0.6 if lying else 0.0))   # it is deepest up at the head
	var pouring := false
	for i in SickClip.HEAVES.size():
		var h: float = SickClip.HEAVES[i]
		if _t >= h and _t < h + POUR_S:
			pouring = true
			if _poured <= i:
				_poured = i + 1
				PipVoice.play(self, ["retch"], randf_range(0.85, 1.2), -3.0)
				if puddle:
					_splat(i)
	_stream.emitting = pouring
	if pouring:
		var fwd := _forward()
		_stream.global_position = _mouth()
		_stream.direction = (Vector3.UP + fwd * 0.12) if lying else (fwd + Vector3.DOWN * 0.35).normalized()
		_stream.initial_velocity_min = (2.6 if lying else 1.1) * tall
		_stream.initial_velocity_max = (3.6 if lying else 1.9) * tall
	for s in _splats:
		var age: float = _t - float(s.get_meta("born"))
		s.scale = Vector3.ONE * smoothstep(0.1, 0.6, age)
		s.transparency = smoothstep(PUDDLE_S - 3.0, PUDDLE_S, age)
	if _t > LASTS and not _meshes.is_empty():
		_clean()
	if _t > PUDDLE_S + SickClip.HEAVES[-1]:
		queue_free()


func _exit_tree() -> void:
	_clean()


## Their own colour again. They can catch another.
func _clean() -> void:
	for mi in _meshes:
		if is_instance_valid(mi):
			mi.material_overlay = null
	_meshes.clear()
	if is_instance_valid(body):
		body.remove_meta(&"sick")


func _forward() -> Vector3:
	var f := body.global_basis.z
	f.y = 0.0
	return f.normalized()


func _mouth() -> Vector3:
	if lying:
		var head := (_skel.global_transform * _skel.get_bone_global_pose(_head)).origin if _skel != null and _head >= 0 \
				else body.global_position + body.global_basis.y.normalized() * tall * 0.8
		return head + Vector3.UP * tall * 0.14
	if _skel != null and _head >= 0:
		return (_skel.global_transform * _skel.get_bone_global_pose(_head)).origin + _forward() * tall * 0.2 + Vector3(0, tall * 0.04, 0)
	return body.global_position + Vector3(0, tall * 0.6, 0) + _forward() * tall * 0.3


func _make_stream() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = 80
	p.lifetime = 0.6
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.035 * tall
	p.spread = 11.0
	p.initial_velocity_min = 1.1 * tall
	p.initial_velocity_max = 1.9 * tall
	p.gravity = Vector3(0, -7.0 * tall, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	var ball := SphereMesh.new()
	ball.radius = 0.05 * tall
	ball.height = 0.1 * tall
	ball.radial_segments = 8
	ball.rings = 4
	ball.material = _flat(SICK)
	p.mesh = ball
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## A blobby puddle in front of them, one lump for each heave.
func _splat(i: int) -> void:
	var at := body.global_position + _forward() * tall * (0.62 + 0.12 * i) + Vector3((i * 2 - 1) * 0.09 * tall, 0.0, 0.0)
	# a district's streets lie a little over the ground its people are placed on, and their shadow blob is just clear of them
	var blob: Variant = body.get_meta(&"blob") if body.has_meta(&"blob") else null
	var floor_y: float = (blob as Node3D).global_position.y if is_instance_valid(blob) else body.global_position.y + 0.02
	at.y = floor_y + 0.015 + 0.004 * i
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 22
	var seed_ := randf() * TAU
	for k in n:
		var ring: Array[Vector3] = []
		for j in [k, k + 1]:
			var a := TAU * float(j % n) / n
			var r := tall * 0.27 * (1.0 + 0.2 * sin(a * 3.0 + seed_) + 0.13 * sin(a * 7.0 + seed_ * 2.0))
			ring.append(Vector3(cos(a) * r, 0.0, sin(a) * r))
		for v: Vector3 in [Vector3.ZERO, ring[0], ring[1]]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = _flat(SICK.darkened(0.12 - 0.12 * i))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.set_meta("born", _t)
	m.scale = Vector3.ONE * 0.01
	add_child(m)
	m.global_position = at
	_splats.append(m)


static func _flat(c: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = c
	return mat
