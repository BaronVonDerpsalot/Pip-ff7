class_name GrandPiano
extends Node3D
## A small cream grand piano, built here from simple shapes, with keys that go down. Metres. The player sits at -z facing
## +z, so the low notes are at +x (his left) and the lid opens toward -x.

const CREAM := Color("efe3cf")
const GOLD := Color("d9a441")
const DARK := Color("2a2130")
const WOOD := Color("8a5a3c")
const SEAT_Y := 0.35
## How far behind the keys' front edge he sits.
const SEAT_BACK := 0.2
const KEY_Y := 0.6
const WHITES := 28
const KEYS_WIDE := 0.98
const TOP := 0.72
## On the modelled piano: how high its keys are (a share of its height), and how far its front edge is in front of ours.
const MODEL_KEYS := 0.385
const MODEL_FRONT := 0.03

## The rim from above, going round from the front corner on the low side.
const RIM: Array[Vector2] = [Vector2(0.55, 0.16), Vector2(0.55, 1.05), Vector2(0.52, 1.16), Vector2(0.43, 1.25), Vector2(0.3, 1.29),
	Vector2(0.16, 1.26), Vector2(0.04, 1.17), Vector2(-0.05, 1.04), Vector2(-0.13, 0.9), Vector2(-0.24, 0.79), Vector2(-0.38, 0.72),
	Vector2(-0.49, 0.64), Vector2(-0.55, 0.52), Vector2(-0.55, 0.16)]

var _keys: Array[Node3D] = []
var _down: PackedFloat32Array
var flame: Node3D


func _ready() -> void:
	var cream := _paint(CREAM, 0.35)
	cream.emission_enabled = true   # or the blue night takes the cream out of it
	cream.emission = Color("6b5236")
	cream.emission_energy_multiplier = 0.55
	var gold := _paint(GOLD, 0.3, 0.6)
	var dark := _paint(DARK, 0.4)
	var file := NewModels.path("piano")
	if file != "":
		_modelled(file, dark)
		return
	_slab(RIM, 0.5, TOP, cream)
	var inside: Array[Vector2] = []
	for p in RIM:
		inside.append((p - Vector2(0.0, 0.68)) * Vector2(0.92, 0.9) + Vector2(0.0, 0.7))
	_slab(inside, TOP - 0.02, TOP + 0.004, gold)
	for i in 15:   # strings
		var x := lerpf(0.44, -0.42, i / 14.0)
		var far := lerpf(1.14, 0.62, smoothstep(0.35, 1.0, i / 14.0))
		_box(Vector3(0.004, 0.004, far - 0.34), Vector3(x, TOP + 0.012, (far + 0.34) * 0.5), _paint(Color("fff0c4"), 0.3, 0.5))
	# The keyboard: a shelf, cheeks at each end, and the board behind the keys.
	_box(Vector3(1.1, 0.07, 0.2), Vector3(0, 0.545, 0.08), cream)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.055, 0.13, 0.19), Vector3(side * 0.5225, 0.635, 0.075), cream)
	_box(Vector3(0.99, 0.1, 0.02), Vector3(0, 0.665, 0.155), dark)
	_box(Vector3(0.99, 0.012, 0.025), Vector3(0, 0.585, 0.152), _paint(Color("a02c3a"), 0.8))
	_keyboard(dark)
	# The lid, propped open on his right, and the music stand.
	var hinge := Node3D.new()
	hinge.position = Vector3(0.55, TOP + 0.005, 0)
	hinge.rotation.z = -deg_to_rad(36.0)
	add_child(hinge)
	var lid: Array[Vector2] = []
	for p in RIM:
		lid.append(Vector2(p.x - 0.55, p.y if p.y > 0.2 else 0.34))
	_slab(lid, 0.0, 0.025, cream, hinge)
	var prop := _box(Vector3(0.014, 0.5, 0.014), Vector3(-0.36, TOP + 0.24, 0.62), gold)
	prop.rotation.z = -0.2
	var stand := _box(Vector3(0.5, 0.2, 0.014), Vector3(0, TOP + 0.1, 0.27), cream)
	stand.rotation.x = 0.28
	for k in 2:
		var page := _box(Vector3(0.14, 0.17, 0.004), Vector3(0.076 - 0.152 * k, TOP + 0.105, 0.255), _paint(Color("fff9e8"), 0.9))
		page.rotation.x = 0.28
	for at: Vector2 in [Vector2(0.44, 0.24), Vector2(-0.44, 0.24), Vector2(0.24, 1.12)]:
		_leg(self, Vector3(at.x, 0, at.y), 0.5, 0.05, 0.03, cream)
		_ball(self, Vector3(at.x, 0.03, at.y), 0.032, gold)
	_box(Vector3(0.03, 0.44, 0.03), Vector3(0, 0.28, 0.3), cream)
	for k in 3:
		_box(Vector3(0.022, 0.012, 0.09), Vector3(-0.045 + 0.045 * k, 0.045, 0.27), gold)
	_candle_and_stool(gold)


## The keys, low to high from his left, and the black ones between them.
func _keyboard(dark: Material) -> void:
	var ivory := _paint(Color("fffaf0"), 0.4)
	var wide := KEYS_WIDE / WHITES
	for i in WHITES:   # low to high, from his left
		var key := Node3D.new()
		key.position = Vector3(KEYS_WIDE * 0.5 - (i + 0.5) * wide, KEY_Y, 0.145)
		add_child(key)
		_box(Vector3(wide * 0.92, 0.022, 0.15), Vector3(0, 0, -0.075), ivory, key)
		_keys.append(key)
		if i % 7 in [0, 1, 3, 4, 5] and i < WHITES - 1:
			_box(Vector3(wide * 0.55, 0.03, 0.09), Vector3(key.position.x - wide * 0.5, KEY_Y + 0.014, 0.1), dark)
	_down.resize(WHITES)


func _candle_and_stool(gold: Material) -> void:
	# A candle by the music.
	_ball(self, Vector3(0.43, TOP + 0.01, 0.24), 0.04, gold)
	_leg(self, Vector3(0.43, TOP, 0.24), 0.12, 0.016, 0.016, _paint(Color("fff6df"), 0.7))
	flame = _ball(self, Vector3(0.43, TOP + 0.145, 0.24), 0.014, _lit(Color("ffd27a")))
	flame.scale = Vector3(1, 2.1, 1)
	# The stool.
	var stool := Node3D.new()
	stool.position = Vector3(0, 0, -SEAT_BACK)
	add_child(stool)
	var cushion := CylinderMesh.new()
	cushion.top_radius = 0.17
	cushion.bottom_radius = 0.19
	cushion.height = 0.07
	_part(cushion, Vector3(0, SEAT_Y - 0.035, 0), _paint(Color("a8324a"), 0.8), stool)
	for k in 4:
		var a := PI * 0.25 + k * PI * 0.5
		_leg(stool, Vector3(cos(a) * 0.12, 0, sin(a) * 0.12), SEAT_Y - 0.06, 0.022, 0.016, _paint(WOOD, 0.6))


## The modelled piano (NewModels), stretched so that its keyboard is where his hands go, with the keys that move laid over
## the ones painted on it.
func _modelled(file: String, dark: Material) -> void:
	var body := (load(file) as PackedScene).instantiate() as Node3D
	add_child(body)
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var box := mesh.get_aabb()
		var size := Vector3(1.16 / box.size.x, KEY_Y / (box.size.y * MODEL_KEYS), 1.36 / box.size.z)
		body.scale = size
		body.rotation.y = PI   # it was made facing the player
		var middle := box.get_center()
		body.position = Vector3(middle.x * size.x, -box.position.y * size.y, (box.end.z * size.z) - MODEL_FRONT)
		var from := mesh.get_active_material(0) as BaseMaterial3D
		var mat := from.duplicate() as BaseMaterial3D
		mat.metallic = 0.0
		mat.metallic_texture = null
		mat.roughness = 0.45
		mat.emission_enabled = true   # as on the cream paint: the blue night takes the warmth out of it
		mat.emission_texture = mat.albedo_texture
		mat.emission = Color(0.3, 0.24, 0.17)
		mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		mesh.material_override = mat
	_keyboard(dark)
	_candle_and_stool(_paint(GOLD, 0.3, 0.6))


## Lets the keys come back up.
func _process(delta: float) -> void:
	for i in _keys.size():
		if _down[i] > 0.0:
			_down[i] = maxf(0.0, _down[i] - delta * 5.0)
			_keys[i].rotation.x = -0.11 * smoothstep(0.0, 0.5, _down[i])


## Where a key is, `along` 0 the lowest to 1 the highest, in the piano's own space.
static func key_at(along: float) -> Vector3:
	return Vector3(lerpf(0.5, -0.5, along) * KEYS_WIDE, KEY_Y, 0.03)


## Presses the key there, and a third above it when it is struck hard.
func strike(along: float, hard := false) -> void:
	var i := clampi(int(along * WHITES), 0, WHITES - 1)
	_down[i] = 1.0
	if hard and i + 2 < WHITES:
		_down[i + 2] = 1.0


## The middle of the strings, where the music comes from.
func heart() -> Vector3:
	return to_global(Vector3(-0.05, TOP + 0.12, 0.62))


func _paint(colour: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.metallic = metal
	return m


func _lit(colour: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = colour
	return m


func _part(mesh: Mesh, at: Vector3, mat: Material, on: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.material_override = mat
	on.add_child(mi)
	return mi


func _box(size: Vector3, at: Vector3, mat: Material, on: Node3D = self) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _part(mesh, at, mat, on)


func _ball(on: Node3D, at: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	return _part(mesh, at, mat, on)


func _leg(on: Node3D, foot: Vector3, height: float, top: float, bottom: float, mat: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 12
	_part(mesh, foot + Vector3(0, height * 0.5, 0), mat, on)


## A flat shape with an edge: `rim` seen from above (x, z), from `low` to `high`.
func _slab(rim: Array[Vector2], low: float, high: float, mat: Material, on: Node3D = self) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var flat := PackedVector2Array(rim)
	var middle := Vector2.ZERO
	for p in rim:
		middle += p / rim.size()
	var tris := Geometry2D.triangulate_polygon(flat)
	for face: float in [1.0, -1.0]:
		st.set_normal(Vector3.UP * face)
		for i in range(0, tris.size(), 3):
			var pts := [flat[tris[i]], flat[tris[i + 1]], flat[tris[i + 2]]]
			if ((pts[1] - pts[0]).cross(pts[2] - pts[0]) > 0.0) != (face > 0.0):
				pts.reverse()
			for p: Vector2 in pts:
				st.add_vertex(Vector3(p.x, high if face > 0.0 else low, p.y))
	for i in rim.size():
		var a := rim[i]
		var b := rim[(i + 1) % rim.size()]
		var out := Vector2(b.y - a.y, a.x - b.x).normalized()
		if out.dot((a + b) * 0.5 - middle) < 0.0:
			out = -out
		st.set_normal(Vector3(out.x, 0, out.y))
		var quad := [Vector3(a.x, high, a.y), Vector3(b.x, high, b.y), Vector3(b.x, low, b.y), Vector3(a.x, low, a.y)]
		var facing: Vector3 = (quad[1] - quad[0]).cross(quad[2] - quad[0])
		if facing.dot(Vector3(out.x, 0, out.y)) > 0.0:   # front faces go clockwise
			quad.reverse()
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(quad[k])
	_part(st.commit(), Vector3.ZERO, mat, on)
