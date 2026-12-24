extends Node3D
## The very end (THE-263): Pip in his biplane, who turns to the player, says "See you soon, sky pilot." and winks.
## The plane is Meshy's (tools/devlog_credits/split_prop.py cuts its propeller off). The goggles, the scarf and the jacket
## are still boxes and balls: stand-ins. Today's Pip, nothing new on his rig.

const Maker := preload("maker.gd")
const BIPLANE := preload("res://assets/new_models/biplane.glb")
const SIZE := 5.0
const SEAT := Vector3(-0.4, -0.3, 0.0)
const LEATHER := Color(0.45, 0.26, 0.15)
const CREAM := Color(0.98, 0.93, 0.8)

var camera := Camera3D.new()
var pip: Node3D
## Christine, behind him: null unless her private model is there (PrivateFilm.figure), so the repo never carries her.
var her: Node3D
const HER_SEAT := Vector3(-1.3, 0.0, 0.0)
const HER_HEIGHT := 1.2
var _plane := Node3D.new()
var _prop: Node3D
var _seat := Node3D.new()
var _scarf: Array[Node3D] = []
var _clouds: Array[Node3D] = []
var _skeleton: Skeleton3D
var _open := {}
var _shut := {}


func setup(dressed_pip: Node3D) -> void:
	add_child(_plane)
	var model: Node3D = BIPLANE.instantiate()
	model.scale = Vector3.ONE * SIZE
	model.rotation.y = PI  # it was made facing -x
	_plane.add_child(model)
	_prop = model.find_child("prop", true, false)
	_seat.position = SEAT
	_plane.add_child(_seat)
	pip = dressed_pip
	pip.position = Vector3.ZERO
	_seat.add_child(pip)
	_seat.rotation.y = PI / 2
	_board_her()
	# The jacket, its fleece, the goggles and the scarf.
	var coat := _add(_seat, _ball(0.36), LEATHER, Vector3(0.0, 0.42, 0.0))
	coat.scale = Vector3(0.82, 0.85, 0.82)
	var collar := _add(_seat, _torus(0.2, 0.33), CREAM, Vector3(0.0, 0.66, 0.0))
	var goggles: Array[Node3D] = []
	for x: float in [-0.13, 0.13]:
		goggles.append(_add(_seat, _torus(0.075, 0.115), Color(0.75, 0.55, 0.25), Vector3(x, 1.2, 0.2), Vector3(1.15, 0.0, 0.0)))
	for i in 7:
		_scarf.append(_add(_plane, _box(Vector3(0.2, 0.13, 0.05)), CREAM, SEAT + Vector3(-0.35 - i * 0.17, 0.68, 0.0)))
	for i in 12:
		var cloud := Node3D.new()
		for j in 5:
			var puff := _add(cloud, _ball(0.9 - 0.12 * absf(j - 2)), Color(1.0, 0.96, 0.98), Vector3((j - 2) * 0.8, 0.12 * (j % 2), 0.0))
			(puff.material_override as ShaderMaterial).next_pass = null
		cloud.position = Vector3(-14.0 + i * 3.1, -2.6 + 1.7 * sin(i * 2.3), -7.0 - 3.0 * (i % 3))
		add_child(cloud)
		_clouds.append(cloud)
	add_child(camera)
	camera.position = Vector3(-1.3, 1.45, 4.9)
	camera.look_at(global_position + Vector3(-0.1, 0.62, 0.0))
	camera.fov = 38.0
	_skeleton = pip.find_child("Skeleton3D", true, false)
	_find_lids(pip.find_child("AnimationPlayer", true, false))
	# What he wears goes where he goes: the goggles with his head, the rest with his body.
	var head := BoneAttachment3D.new()
	_skeleton.add_child(head)
	head.bone_name = "head"
	for g in goggles:
		g.reparent(head)
	coat.reparent(pip)
	collar.reparent(pip)


## She sits in the back, facing us by the time he does.
func _board_her() -> void:
	var body := PrivateFilm.figure()
	if body == null:
		return
	her = Node3D.new()
	her.position = HER_SEAT
	her.rotation.y = 0.45
	_plane.add_child(her)
	her.add_child(body)
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var box := mesh.get_aabb()
		var mat := Maker.paint(Color.WHITE, 0.012)
		mat.set_shader_parameter("use_tex", true)
		mat.set_shader_parameter("tex", (mesh.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture)
		mesh.material_override = mat
		var k := HER_HEIGHT / box.size.y
		body.scale = Vector3.ONE * k
		body.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z) * k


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
		_scarf[i].position.y = SEAT.y + 0.7 + 0.05 * i * sin(k * 2.4 - i * 0.8)
		if her != null:  # it flies past behind her, not through her
			_scarf[i].position.z = -0.2 * mini(i, 2)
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
	camera.look_at(global_position + Vector3(lerpf(-0.1, -0.5, turn), lerpf(0.5, 0.88, turn), 0.0))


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


func _torus(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	return t
