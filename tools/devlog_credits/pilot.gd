extends Node3D
## The very end (THE-263): Pip in his biplane, who turns to the player, says "See you soon, sky pilot." and winks.
## A stand-in: the plane, the goggles, the scarf and the jacket are boxes and balls. Today's Pip, nothing new on his rig.

const Maker := preload("maker.gd")
const LEATHER := Color(0.45, 0.26, 0.15)
const PAINT := Color(0.8, 0.16, 0.18)
const CREAM := Color(0.98, 0.93, 0.8)

var camera := Camera3D.new()
var pip: Node3D
var _plane := Node3D.new()
var _prop := Node3D.new()
var _seat := Node3D.new()
var _scarf: Array[Node3D] = []
var _clouds: Array[Node3D] = []
var _skeleton: Skeleton3D
var _open := {}
var _shut := {}


func setup(dressed_pip: Node3D) -> void:
	add_child(_plane)
	_add(_plane, _capsule(0.42, 3.6), PAINT, Vector3(-0.3, 0.0, 0.0), Vector3(0, 0, PI / 2))
	for y: float in [-0.32, 1.25]:
		_add(_plane, _box(Vector3(0.75, 0.07, 5.2)), CREAM if y > 0 else PAINT, Vector3(0.85, y, 0.0))
	for z: float in [-2.1, -0.75, 2.3]:  # the near inner pair is left off, so nothing crosses his face
		for x: float in [0.6, 1.1]:
			_add(_plane, _capsule(0.025, 1.6), LEATHER, Vector3(x, 0.47, z))
	_add(_plane, _box(Vector3(0.5, 0.06, 1.7)), PAINT, Vector3(-1.9, 0.12, 0.0))
	_add(_plane, _box(Vector3(0.5, 0.75, 0.06)), CREAM, Vector3(-1.95, 0.45, 0.0))
	_add(_plane, _ball(0.16), CREAM, Vector3(1.55, 0.0, 0.0))
	_prop.position = Vector3(1.62, 0.0, 0.0)
	_plane.add_child(_prop)
	_add(_prop, _box(Vector3(0.04, 1.7, 0.13)), LEATHER, Vector3.ZERO)
	for z: float in [-0.5, 0.5]:
		var wheel := _add(_plane, _ball(0.2), Color(0.16, 0.14, 0.2), Vector3(0.7, -0.85, z))
		wheel.scale.z = 0.4
		_add(_plane, _capsule(0.03, 0.55), LEATHER, Vector3(0.7, -0.6, z * 0.9))
	_seat.position = Vector3(-0.85, -0.08, 0.0)
	_plane.add_child(_seat)
	pip = dressed_pip
	pip.position = Vector3.ZERO
	_seat.add_child(pip)
	_seat.rotation.y = PI / 2
	# The jacket, its fleece, the goggles and the scarf.
	var coat := _add(_seat, _ball(0.36), LEATHER, Vector3(0.0, 0.42, 0.0))
	coat.scale = Vector3(1.0, 0.85, 0.95)
	_add(_seat, _torus(0.2, 0.33), CREAM, Vector3(0.0, 0.66, 0.0))
	for x: float in [-0.13, 0.13]:
		_add(_seat, _torus(0.075, 0.115), Color(0.75, 0.55, 0.25), Vector3(x, 1.2, 0.2), Vector3(1.15, 0.0, 0.0))
	for i in 7:
		_scarf.append(_add(_plane, _box(Vector3(0.2, 0.13, 0.05)), CREAM, Vector3(-1.2 - i * 0.17, 0.6, 0.0)))
	for i in 12:
		var cloud := Node3D.new()
		for j in 5:
			var puff := _add(cloud, _ball(0.9 - 0.12 * absf(j - 2)), Color(1.0, 0.96, 0.98), Vector3((j - 2) * 0.8, 0.12 * (j % 2), 0.0))
			(puff.material_override as ShaderMaterial).next_pass = null
		cloud.position = Vector3(-14.0 + i * 3.1, -2.6 + 1.7 * sin(i * 2.3), -7.0 - 3.0 * (i % 3))
		add_child(cloud)
		_clouds.append(cloud)
	add_child(camera)
	camera.position = Vector3(0.75, 1.5, 4.9)
	camera.look_at(global_position + Vector3(-0.25, 0.62, 0.0))
	camera.fov = 38.0
	_skeleton = pip.find_child("Skeleton3D", true, false)
	_find_lids(pip.find_child("AnimationPlayer", true, false))


## Shut lids, borrowed from the blink in his idle loop: where each lid strays furthest from where it starts.
func _find_lids(anim: AnimationPlayer) -> void:
	var clip := anim.get_animation("pip_idle")
	for t in clip.get_track_count():
		var bone := String(clip.track_get_path(t).get_concatenated_subnames())
		if not bone.begins_with("lid_") or clip.track_get_type(t) != Animation.TYPE_ROTATION_3D:
			continue
		var first: Quaternion = clip.track_get_key_value(t, 0)
		var far := first
		for k in clip.track_get_key_count(t):
			var q: Quaternion = clip.track_get_key_value(t, k)
			if first.angle_to(q) > first.angle_to(far):
				far = q
		_open[bone] = first
		_shut[bone] = far


## `k` is beats since the fade up, `beats` how long there is.
func fly(k: float, beats: float, delta: float) -> void:
	_plane.position.y = 0.09 * sin(k * 0.45)
	_plane.rotation = Vector3(0.05 * sin(k * 0.3), 0.0, 0.05 + 0.03 * sin(k * 0.37))
	_prop.rotation.x += delta * 31.0
	for i in _scarf.size():
		_scarf[i].position.y = 0.62 + 0.05 * i * sin(k * 2.4 - i * 0.8)
	for c in _clouds:
		c.position.x -= delta * 2.6
		if c.position.x < -16.0:
			c.position.x += 37.0
	var turn := smoothstep(beats * 0.2, beats * 0.34, k)
	_seat.rotation.y = lerpf(PI / 2, 0.32, turn)
	var wink := smoothstep(beats * 0.62, beats * 0.65, k) - smoothstep(beats * 0.76, beats * 0.79, k)
	pip.rotation.z = -0.12 * wink
	for bone: String in _open:
		var shut := wink * 1.12 if bone.ends_with(".L") else 0.0
		_skeleton.set_bone_pose_rotation(_skeleton.find_bone(bone), (_open[bone] as Quaternion).slerpni(_shut[bone], shut))
	camera.fov = lerpf(40.0, 27.0, smoothstep(0.0, beats * 0.6, k))
	camera.look_at(global_position + Vector3(lerpf(-0.2, -0.75, turn), lerpf(0.5, 0.88, turn), 0.0))


func _add(to: Node3D, mesh: Mesh, colour: Color, at: Vector3, turned := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	m.rotation = turned
	m.material_override = Maker.paint(colour, 0.014)
	to.add_child(m)
	return m


func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _ball(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return s


func _capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	return c


func _torus(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	return t
