class_name KartModel
extends Node3D
## The test drive's plain kart (THE-336), built from boxes and drums, with Pip sat in it. A stand-in until the real
## karts are designed: what matters here is its size, and that its leaning and wheels show what the driving is doing.
## The node's origin is the ground under the middle of the kart; +z is forwards.

const RED := Color(0.80, 0.20, 0.16)
const CREAM := Color(0.95, 0.88, 0.72)
const DARK := Color(0.16, 0.15, 0.17)
const WHEEL := 0.2

## Set before it is in the tree: the kart's colour, and who drives it. {} is Pip; otherwise {creature, skin, height, hue}.
var colour := RED
var driver := {}
var hat := ""                 ## the rider's: "tall", "lampshade" or none
var pip: KartPip
var rider: KitCreature
var _whirl := 0.0
var _hat: Node3D
var _hat_now := ""
var _hat_in := 0.0            # seconds until it puts its own back on
var _settled := 0             # frames sat down, so the head is where it will be
var _body := Node3D.new()     # leans; the wheels and shadow don't
var _front: Array[Node3D] = []
var _drums: Array[MeshInstance3D] = []
var _wheel: Node3D
var _shadow: MeshInstance3D
var _spin := 0.0
var _lean := 0.0
var _squash := 0.0
var _t := 0.0


func _ready() -> void:
	add_child(_body)
	_box(_body, Vector3(0.62, 0.12, 1.35), Vector3(0, 0.2, 0.05), colour)
	_box(_body, Vector3(0.5, 0.16, 0.42), Vector3(0, 0.32, 0.6), colour)
	_box(_body, Vector3(0.56, 0.05, 0.5), Vector3(0, 0.42, 0.62), CREAM)
	_box(_body, Vector3(0.96, 0.1, 0.12), Vector3(0, 0.2, 0.86), CREAM)
	_box(_body, Vector3(0.96, 0.1, 0.12), Vector3(0, 0.22, -0.72), CREAM if driver.is_empty() else colour)
	for side: float in [-1.0, 1.0]:
		_box(_body, Vector3(0.1, 0.16, 0.7), Vector3(side * 0.38, 0.24, 0.0), CREAM)
	_box(_body, Vector3(0.5, 0.5, 0.1), Vector3(0, 0.5, -0.38), DARK)
	# the engine is a keg, which is where a fart would go
	var keg := _drum(_body, 0.17, 0.42, Vector3(0, 0.42, -0.58), CREAM if driver.is_empty() else colour)
	keg.rotation.z = PI / 2.0
	var column := _drum(_body, 0.02, 0.36, Vector3(0, 0.52, 0.42), DARK)
	column.rotation.x = -0.95
	_wheel = Node3D.new()
	_wheel.position = Vector3(0, 0.62, 0.28)
	_wheel.rotation.x = -0.95
	_body.add_child(_wheel)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.1
	torus.outer_radius = 0.14
	torus.rings = 16
	torus.ring_segments = 6
	ring.mesh = torus
	ring.material_override = paint(DARK)
	_wheel.add_child(ring)
	for at: Vector3 in [Vector3(-0.46, WHEEL, 0.55), Vector3(0.46, WHEEL, 0.55), Vector3(-0.48, WHEEL, -0.5), Vector3(0.48, WHEEL, -0.5)]:
		var hub := Node3D.new()
		hub.position = at
		add_child(hub)
		var drum := _drum(hub, WHEEL, 0.2, Vector3.ZERO, DARK)
		drum.rotation.z = PI / 2.0
		_box(drum, Vector3(0.09, 0.21, 0.09), Vector3.ZERO, CREAM)
		_melt(drum)
		_drums.append(drum)
		if at.z > 0.0:
			_front.append(hub)
	_melt(_body)
	if driver.is_empty():
		pip = KartPip.new()
		pip.position = Vector3(0, 0.3, -0.12)
		_body.add_child(pip)
	else:
		rider = KitCreature.new()
		rider.creature = driver["creature"]
		rider.skin = driver.get("skin", "")
		rider.height = driver.get("height", 1.0)
		rider.hue_turn = driver.get("hue", 0.0)
		rider.action = "sit"
		rider.walking = true
		rider.position = Vector3(0, driver.get("seat", 0.3), driver.get("back", -0.12))
		_body.add_child(rider)
		_hat_now = hat
	_shadow = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.7, 2.2)
	_shadow.mesh = plane
	_shadow.material_override = _blob()
	_shadow.position.y = 0.04
	add_child(_shadow)


## A small swallow-tailed pennant at the back corner, in the colour of the side it races for.
func fly(team: Color) -> void:
	var at := Node3D.new()
	at.position = Vector3(-0.4, 0.25, -0.7)
	_body.add_child(at)
	_box(at, Vector3(0.03, 0.95, 0.03), Vector3(0, 0.47, 0), DARK)
	for i in 3:
		_box(at, Vector3(0.02, 0.24 - i * 0.05, 0.13), Vector3(0, 0.82, -0.075 - i * 0.13), team if i != 1 else team.lightened(0.2))
	_melt(at)


## Into this hat, and after `secs` back into its own, with a hop.
func change_hat(into: String, secs: float) -> void:
	_wear(into)
	_hat_in = secs


func _wear(which: String) -> void:
	_hat_now = which
	if _hat != null:
		_hat.queue_free()
		_hat = null


## On top of the head as it is held now, upright, and moving with it from then on.
func _put_on() -> void:
	var skel := rider._skeleton
	if skel == null:
		return
	var bone := skel.find_bone("Head")
	var top := skel.find_bone("head_end")
	if bone < 0:
		_hat_now = ""
		return
	var on := BoneAttachment3D.new()
	on.bone_name = "Head"
	skel.add_child(on)
	on.transform = skel.get_bone_global_pose(bone)
	_hat = on
	var shape := Node3D.new()
	on.add_child(shape)
	_hat_shape(shape, _hat_now)
	var crown := skel.global_transform * skel.get_bone_global_pose(top if top >= 0 else bone).origin
	shape.global_transform = Transform3D(global_transform.basis.orthonormalized(), crown + Vector3.UP * float(driver.get("hat_up", 0.0)))


static func _hat_shape(parent: Node3D, which: String) -> void:
	var pieces: Array = []   # [bottom radius, top radius, height, middle, colour]
	if which == "tall":
		pieces = [[0.25, 0.25, 0.03, 0.0, Color("d9a520")], [0.15, 0.17, 0.62, 0.32, Color("d9a520")], [0.156, 0.158, 0.07, 0.06, Color("5b3a1c")]]
	else:
		pieces = [[0.31, 0.15, 0.3, 0.1, Color("24479c")], [0.32, 0.31, 0.035, -0.05, Color("e8d9a8")], [0.155, 0.15, 0.03, 0.25, Color("e8d9a8")]]
	for p: Array in pieces:
		var mesh := CylinderMesh.new()
		mesh.bottom_radius = p[0]
		mesh.top_radius = p[1]
		mesh.height = p[2]
		mesh.radial_segments = 14
		mesh.rings = 1
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.position.y = p[3]
		mi.material_override = paint(p[4])
		parent.add_child(mi)
	_melt(parent)


## Every plain piece straight under `parent`, and `parent` itself if it is one, made into one mesh that keeps their
## colours: four karts in boxes were 300 draw calls.
static func _melt(parent: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pieces: Array[MeshInstance3D] = []
	for c in parent.get_children():
		if c is MeshInstance3D:
			pieces.append(c)
	if parent is MeshInstance3D:
		pieces.append(parent)
	for mi in pieces:
		var at := mi.transform if mi != parent else Transform3D.IDENTITY
		var a := mi.mesh.surface_get_arrays(0)
		st.set_color((mi.material_override as StandardMaterial3D).albedo_color)
		for i: int in a[Mesh.ARRAY_INDEX]:
			st.set_normal((at.basis * (a[Mesh.ARRAY_NORMAL][i] as Vector3)).normalized())
			st.add_vertex(at * (a[Mesh.ARRAY_VERTEX][i] as Vector3))
		if mi != parent:
			mi.free()
	var whole := parent as MeshInstance3D
	if whole == null:
		whole = MeshInstance3D.new()
		parent.add_child(whole)
	whole.mesh = st.commit()
	var m := paint(Color.WHITE)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	whole.material_override = m


static func paint(colour: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = 0.75
	return m


static func _blob() -> StandardMaterial3D:
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.42), Color(0, 0, 0, 0.0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = ramp
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = tex
	return m


func _box(parent: Node3D, size: Vector3, at: Vector3, colour: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _hang(parent, mesh, at, colour)


func _drum(parent: Node3D, radius: float, tall: float, at: Vector3, colour: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = tall
	mesh.radial_segments = 14
	mesh.rings = 1
	return _hang(parent, mesh, at, colour)


func _hang(parent: Node3D, mesh: Mesh, at: Vector3, colour: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = paint(colour)
	mi.position = at
	parent.add_child(mi)
	return mi


func thump(hard: float) -> void:
	_squash = maxf(_squash, hard)


## Stands the kart where `body` says. `floor_y` is the ground under it, `tilt` the road's slope ahead (radians, + is up).
func follow(body: KartBody, steer: float, floor_y: float, tilt: float, delta: float) -> void:
	_t += delta
	position = Vector3(body.pos.x, body.y, body.pos.y)
	rotation = Vector3.ZERO
	_whirl = TAU * 2.0 * ease(body.spinning / KartBody.SPIN_SECONDS, 1.6) if body.spinning > 0.0 else 0.0
	rotate_object_local(Vector3.UP, body.heading + _whirl)
	rotate_object_local(Vector3.RIGHT, -tilt)
	_lean = lerpf(_lean, -steer * clampf(absf(body.speed) / KartBody.TOP, 0.0, 1.0) * (0.16 if body.drift != 0 else 0.07), 1.0 - exp(-9.0 * delta))
	_squash = maxf(_squash - delta * 4.0, 0.0)
	_body.rotation.z = _lean
	_body.rotation.x = -0.09 * clampf(body.boost * 2.0, 0.0, 1.0)
	_body.position.y = 0.012 * sin(_t * 41.0) - 0.07 * _squash * sin(_squash * PI)
	_spin = wrapf(_spin + body.speed * delta / WHEEL, 0.0, TAU)
	for d in _drums:
		d.basis = Basis(Vector3.RIGHT, _spin) * Basis(Vector3.BACK, PI / 2.0)
	for f in _front:
		f.rotation.y = lerp_angle(f.rotation.y, -steer * 0.5 if body.drift == 0 else body.drift * 0.35, 1.0 - exp(-14.0 * delta))
	_wheel.rotation.z = steer * 0.9
	_shadow.position.y = floor_y - body.y + 0.04
	if pip != null:
		pip.sit(delta, steer, body)
	elif rider != null:
		rider.rotation.z = _lean * 1.4
		_settled += 1
		if _hat_in > 0.0:
			_hat_in -= delta
			if _hat_in <= 0.0:
				_wear(hat)
				thump(0.6)
		if _hat == null and _hat_now != "" and _settled > 8:
			_put_on()
