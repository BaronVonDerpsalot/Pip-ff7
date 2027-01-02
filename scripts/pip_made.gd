class_name PipMade
extends RefCounted
## Things Pip wears that are built here by script, in his model's space, instead of in assets/houses/posy/ (THE-494): what the people he has helped on the Strand
## and the Quay give him. PipWear.model_of asks `has` by the item's `model`, then `make`.

const PALE := Color("f6ead0")
const BLUE := Color("3f7f9c")
const NAVY := Color("2b3a5c")
const GOLD := Color("e0b64a")
const RED := Color("c8553d")


static func has(model: String) -> bool:
	return model in ["knotted_hanky", "towel_cape", "pugh_hat", "pips_bell"]


static func make(model: String) -> MeshInstance3D:
	var root := MeshInstance3D.new()
	root.mesh = ArrayMesh.new()   # nothing to draw itself, but the hat code counts every mesh
	match model:
		"knotted_hanky": _hanky(root)
		"towel_cape": _cape(root)
		"pugh_hat": _bicorne(root)
		"pips_bell": _bell(root)
	return root


static func _paint(colour: Color, both := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = 1.0
	if both:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _add(on: Node3D, mesh: Mesh, paint: Material, at := Vector3.ZERO, turn := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = paint
	mi.position = at
	mi.rotation = turn
	on.add_child(mi)
	return mi


static func _ball(r: float, tall := 2.0) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * tall
	s.radial_segments = 12
	s.rings = 7
	return s


## A sheet: `at` gives the point for two numbers from 0 to 1.
static func _sheet(at: Callable, across: int, down: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in across:
		for k in down:
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				st.add_vertex(at.call(float(i + c.x) / across, float(k + c.y) / down))
	st.index()
	st.generate_normals()
	return st.commit()


## Mr Bunting's: a square of cloth over his head, with a knot in each corner.
static func _hanky(root: Node3D) -> void:
	var over := func(u: float, v: float) -> Vector3:
		var p := Vector2(u * 2.0 - 1.0, v * 2.0 - 1.0)
		var r := maxf(absf(p.x), absf(p.y)) * 0.55 + p.length() * 0.45
		return Vector3(p.x * 1.08, 5.02 - 0.78 * pow(r, 2.4), p.y * 1.08)
	_add(root, _sheet(over, 12, 12), _paint(PALE, true))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_add(root, _ball(0.2), _paint(PALE), Vector3(x * 1.06, 4.16, z * 1.06))
			for turn: float in [-0.5, 0.5]:
				var ear := CylinderMesh.new()
				ear.bottom_radius = 0.05
				ear.top_radius = 0.17
				ear.height = 0.42
				ear.radial_segments = 8
				_add(root, ear, _paint(PALE), Vector3(x * (1.22 + 0.08 * turn), 4.34, z * (1.22 - 0.08 * turn)), Vector3(z * (0.75 + turn * 0.6), 0, -x * (0.75 - turn * 0.6)))
	for i in 5:   # a blue line round it, as hankies have
		for s: float in [-1.0, 1.0]:
			var a := (i - 2.0) * 0.34
			_add(root, _ball(0.07, 1.0), _paint(BLUE), over.call(0.5 + a * 0.5, 0.5 + s * 0.4) + Vector3.UP * 0.02)
			_add(root, _ball(0.07, 1.0), _paint(BLUE), over.call(0.5 + s * 0.4, 0.5 + a * 0.5) + Vector3.UP * 0.02)


## Mr Wadley's spare: a stripy towel, tied in front.
static func _cape(root: Node3D) -> void:
	const BANDS := 7
	for b in BANDS:
		var hang := func(u: float, v: float) -> Vector3:
			var t := (b + v) / BANDS
			var a := lerpf(-1.2, 1.2, u) * lerpf(1.0, 0.82, t)
			var r := lerpf(0.74, 1.5, pow(t, 0.8)) + 0.07 * t * sin(u * 19.0)
			return Vector3(sin(a) * r, lerpf(2.82, 0.5, t), 0.05 - cos(a) * r * 0.95)
		_add(root, _sheet(hang, 16, 2), _paint(BLUE if b % 2 == 0 else PALE, true))
	for s: float in [-1.0, 1.0]:   # its two corners, round to the front
		PipWear._rod(root, Vector3(s * 0.7, 2.78, -0.18), Vector3(s * 0.6, 2.62, 0.5), 0.1, _paint(BLUE))
		PipWear._rod(root, Vector3(s * 0.6, 2.62, 0.5), Vector3(0, 2.4, 0.86), 0.1, _paint(BLUE))
		PipWear._rod(root, Vector3(0, 2.4, 0.9), Vector3(s * 0.24, 2.0, 0.98), 0.1, _paint(PALE))
	_add(root, _ball(0.17), _paint(BLUE), Vector3(0, 2.4, 0.92))


## Captain Pugh's best: pointy in front and pointy behind.
static func _bicorne(root: Node3D) -> void:
	const LONG := 1.95
	var top := func(z: float) -> float: return 4.42 + 1.25 * (1.0 - pow(absf(z) / LONG, 1.7)) + 0.16 * pow(absf(z) / LONG, 3.0)
	for s: float in [-1.0, 1.0]:
		var flap := func(u: float, v: float) -> Vector3:
			var z := lerpf(-LONG, LONG, u)
			var wide := 1.12 * sqrt(maxf(0.0, 1.0 - pow(absf(z) / LONG, 2.2)))
			var low := 4.2 + 0.2 * pow(absf(z) / LONG, 2.0)
			return Vector3(s * lerpf(wide, 0.05, pow(v, 0.7)), lerpf(low, top.call(z), v), z)
		_add(root, _sheet(flap, 18, 5), _paint(NAVY, true))
		for i in 18:
			var z0 := lerpf(-LONG, LONG, i / 18.0)
			var z1 := lerpf(-LONG, LONG, (i + 1) / 18.0)
			PipWear._rod(root, Vector3(s * 0.04, top.call(z0), z0), Vector3(s * 0.04, top.call(z1), z1), 0.08, _paint(GOLD))
		_add(root, _ball(0.27, 0.8), _paint(RED), Vector3(s * 0.62, 4.98, 0.15), Vector3(0, 0, -s * 1.0))
		_add(root, _ball(0.13, 1.2), _paint(GOLD), Vector3(s * 0.72, 5.02, 0.15))
	for z: float in [-LONG, LONG]:
		_add(root, _ball(0.15), _paint(GOLD), Vector3(0, 4.55, z))


## The small bat's: a bell on a ribbon.
static func _bell(root: Node3D) -> void:
	var loop := func(i: int) -> Vector3:
		var a := TAU * i / 18.0
		return Vector3(sin(a) * 0.76, 2.8 - 0.42 * maxf(0.0, cos(a)), 0.1 + cos(a) * 0.7)
	for i in 18:
		PipWear._rod(root, loop.call(i), loop.call(i + 1), 0.075, _paint(RED))
	for s: float in [-1.0, 1.0]:   # the bow
		_add(root, _ball(0.17, 1.2), _paint(RED), Vector3(s * 0.2, 2.42, 0.88), Vector3(0, 0, s * 0.5))
	_add(root, _ball(0.3), _paint(GOLD), Vector3(0, 2.05, 0.98))
	PipWear._rod(root, Vector3(-0.2, 1.95, 1.2), Vector3(0.2, 1.95, 1.2), 0.035, _paint(NAVY))
	_add(root, _ball(0.07), _paint(NAVY), Vector3(0, 1.86, 1.22))
