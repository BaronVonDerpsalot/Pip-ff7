class_name PipMade
extends RefCounted
## Things Pip wears that are built here by script, in his model's space, instead of in assets/houses/posy/ (THE-494): what the people he has helped in
## Tidesend's districts give him. PipWear.model_of asks `has` by the item's `model`, then `make`.

const PALE := Color("f6ead0")
const BLUE := Color("3f7f9c")
const NAVY := Color("2b3a5c")
const GOLD := Color("e0b64a")
const RED := Color("c8553d")
const SILVER := Color("dfe5ea")
const BRASS := Color("c9973f")
const SHELL := Color("f2b8a0")
const ORANGE := Color("ff9a2e")


static func has(model: String) -> bool:
	return model in ["knotted_hanky", "towel_cape", "pugh_hat", "pips_bell", "silver_lid", "gold_bow", "paper_butterfly", "joist_hat", "grice_hat", "ear_muffs", "shell_string",
			"number_nine_key", "diving_helmet", "picnic_blanket"]


static func make(model: String) -> MeshInstance3D:
	var root := MeshInstance3D.new()
	root.mesh = ArrayMesh.new()   # nothing to draw itself, but the hat code counts every mesh
	match model:
		"knotted_hanky": _hanky(root)
		"towel_cape": _cape(root)
		"pugh_hat": _bicorne(root)
		"pips_bell": _bell(root)
		"silver_lid": _lid(root)
		"gold_bow": _bow(root)
		"paper_butterfly": _paper_butterfly(root)
		"joist_hat": _paper_hat(root)
		"grice_hat": _hard_hat(root)
		"ear_muffs": _muffs(root)
		"picnic_blanket": _cape(root, Color("e4574f"), Color("fbf3e0"))
		"shell_string": _shell_string(root)
		"number_nine_key": _key(root)
		"diving_helmet": _diver(root)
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
static func _cape(root: Node3D, dark := BLUE, pale := PALE) -> void:
	const BANDS := 7
	for b in BANDS:
		var hang := func(u: float, v: float) -> Vector3:
			var t := (b + v) / BANDS
			var a := lerpf(-1.2, 1.2, u) * lerpf(1.0, 0.82, t)
			var r := lerpf(0.74, 1.5, pow(t, 0.8)) + 0.07 * t * sin(u * 19.0)
			return Vector3(sin(a) * r, lerpf(2.82, 0.5, t), 0.05 - cos(a) * r * 0.95)
		_add(root, _sheet(hang, 16, 2), _paint(dark if b % 2 == 0 else pale, true))
	for s: float in [-1.0, 1.0]:   # its two corners, round to the front
		PipWear._rod(root, Vector3(s * 0.7, 2.78, -0.18), Vector3(s * 0.6, 2.62, 0.5), 0.1, _paint(dark))
		PipWear._rod(root, Vector3(s * 0.6, 2.62, 0.5), Vector3(0, 2.4, 0.86), 0.1, _paint(dark))
		PipWear._rod(root, Vector3(0, 2.4, 0.9), Vector3(s * 0.24, 2.0, 0.98), 0.1, _paint(pale))
	_add(root, _ball(0.17), _paint(dark), Vector3(0, 2.4, 0.92))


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


## A cord round his neck, lower in front.
static func _cord(root: Node3D, thick: float, colour: Color) -> void:
	var loop := func(i: int) -> Vector3:
		var a := TAU * i / 18.0
		return Vector3(sin(a) * 0.76, 2.8 - 0.42 * maxf(0.0, cos(a)), 0.1 + cos(a) * 0.7)
	for i in 18:
		PipWear._rod(root, loop.call(i), loop.call(i + 1), thick, _paint(colour))


static func _ring(root: Node3D, r: float, thick: float, paint: Material, at: Vector3, turn := Vector3.ZERO) -> void:
	var t := TorusMesh.new()
	t.outer_radius = r + thick
	t.inner_radius = r - thick
	t.rings = 24
	t.ring_segments = 8
	_add(root, t, paint, at, turn)


static func _can(r: float, r2: float, tall: float, sides := 20) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r2
	c.height = tall
	c.radial_segments = sides
	c.rings = 1
	return c


static func _cap(r: float, tall: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = tall
	s.is_hemisphere = true
	s.radial_segments = 20
	s.rings = 7
	return s


## Tibbs's: the lid off a silver dish, with its knob.
static func _lid(root: Node3D) -> void:
	_add(root, _cap(1.28, 1.15), _paint(SILVER), Vector3(0, 4.25, 0))
	_ring(root, 1.3, 0.09, _paint(SILVER.darkened(0.12)), Vector3(0, 4.27, 0))
	_add(root, _can(0.1, 0.1, 0.25, 10), _paint(GOLD), Vector3(0, 5.48, 0))
	_add(root, _ball(0.2, 1.7), _paint(GOLD), Vector3(0, 5.72, 0))


## Desmond's bow tie.
static func _bow(root: Node3D) -> void:
	_cord(root, 0.06, GOLD)
	for s: float in [-1.0, 1.0]:
		var wing := PrismMesh.new()
		wing.size = Vector3(0.66, 0.55, 0.2)
		_add(root, wing, _paint(GOLD), Vector3(s * 0.33, 2.38, 0.92), Vector3(0, 0, s * PI * 0.5))
	_add(root, _ball(0.17), _paint(GOLD.darkened(0.15)), Vector3(0, 2.38, 0.96))


## Mr Pellow's: folded out of a bun bag, on a band.
static func _paper_butterfly(root: Node3D) -> void:
	for i in 10:
		var a0 := lerpf(-1.35, 1.35, i / 10.0)
		var a1 := lerpf(-1.35, 1.35, (i + 1) / 10.0)
		PipWear._rod(root, Vector3(sin(a0) * 1.12, 3.82 + cos(a0) * 1.1, 0.1), Vector3(sin(a1) * 1.12, 3.82 + cos(a1) * 1.1, 0.1), 0.05, _paint(Color("8a5f48")))
	for s: float in [-1.0, 1.0]:
		for w: Array in [[Vector3(0.0, 4.95, 0.1), Vector3(0.95, 5.95, -0.15), Vector3(1.2, 5.2, -0.1), PALE], [Vector3(0.0, 4.95, 0.1), Vector3(1.0, 5.1, 0.0), Vector3(0.62, 4.55, 0.3), Color("e9d3a4")]]:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in 3:
				st.add_vertex((w[i] as Vector3) * Vector3(s, 1, 1))
			st.generate_normals()
			_add(root, st.commit(), _paint(w[3], true))
		_add(root, _ball(0.1), _paint(ORANGE), Vector3(s * 0.72, 5.42, -0.02))   # jam
		PipWear._rod(root, Vector3(0, 5.3, 0.1), Vector3(s * 0.22, 5.72, 0.35), 0.03, _paint(Color("8a5f48")))
	PipWear._rod(root, Vector3(0, 4.75, 0.14), Vector3(0, 5.4, 0.08), 0.09, _paint(Color("8a5f48")))


## Mrs Joist's: a carpenter's hat, folded out of a plan of her house. There is no door on the plan.
static func _paper_hat(root: Node3D) -> void:
	for s: float in [-1.0, 1.0]:
		var side := func(u: float, v: float) -> Vector3:
			var x := lerpf(-1.5, 1.5, u)
			var top := 4.25 + 1.25 * (1.0 - absf(x) / 1.5)
			return Vector3(x, lerpf(4.1 + 0.05 * absf(x), top, v), s * lerpf(1.1 * sqrt(maxf(0.02, 1.0 - pow(absf(x) / 1.52, 2.0))), 0.04, v))
		_add(root, _sheet(side, 18, 4), _paint(PALE, true))
		var brim := func(u: float, v: float) -> Vector3:
			var x := lerpf(-1.52, 1.52, u)
			return Vector3(x, 4.06 + 0.42 * v + 0.05 * absf(x), s * (1.16 * sqrt(maxf(0.02, 1.0 - pow(absf(x) / 1.56, 2.0))) + 0.03 * (1.0 - v)))
		_add(root, _sheet(brim, 18, 2), _paint(Color("e6dcc0"), true))
	for l: Array in [[Vector3(-0.35, 4.62, 0.86), Vector3(0.35, 4.62, 0.86)], [Vector3(-0.35, 4.62, 0.86), Vector3(0, 4.95, 0.56)], [Vector3(0.35, 4.62, 0.86), Vector3(0, 4.95, 0.56)]]:   # a pencilled roof
		PipWear._rod(root, l[0], l[1], 0.025, _paint(BLUE))


## Inspector Grice's.
static func _hard_hat(root: Node3D) -> void:
	_add(root, _cap(1.25, 1.1), _paint(Color("f0c53a")), Vector3(0, 4.22, 0))
	_add(root, _can(1.5, 1.42, 0.09), _paint(Color("e0b02c")), Vector3(0, 4.22, 0.12))
	for z: float in [-0.35, 0.0, 0.35]:
		for i in 8:
			var a0 := lerpf(-1.1, 1.1, i / 8.0)
			var a1 := lerpf(-1.1, 1.1, (i + 1) / 8.0)
			PipWear._rod(root, Vector3(z, 4.22 + cos(a0) * 1.1, sin(a0) * 1.25), Vector3(z, 4.22 + cos(a1) * 1.1, sin(a1) * 1.25), 0.06, _paint(Color("e0b02c")))
	_add(root, _can(0.24, 0.24, 0.1, 14), _paint(PALE), Vector3(0, 4.62, 1.18), Vector3(1.2, 0, 0))


## Miss Treadle's spare ones.
static func _muffs(root: Node3D) -> void:
	for i in 12:
		var a0 := lerpf(-1.5, 1.5, i / 12.0)
		var a1 := lerpf(-1.5, 1.5, (i + 1) / 12.0)
		PipWear._rod(root, Vector3(sin(a0) * 1.3, 3.75 + cos(a0) * 1.25, 0.0), Vector3(sin(a1) * 1.3, 3.75 + cos(a1) * 1.25, 0.0), 0.08, _paint(BRASS))
	for s: float in [-1.0, 1.0]:
		_add(root, _ball(0.5), _paint(Color("d9637c")), Vector3(s * 1.35, 3.62, 0.0), Vector3(0, 0, 0)).scale = Vector3(0.62, 1.0, 1.0)
		for i in 9:   # fluff
			var a := TAU * i / 9.0
			_add(root, _ball(0.17), _paint(Color("ea8aa0")), Vector3(s * 1.42, 3.62 + sin(a) * 0.38, cos(a) * 0.38))


## The shell he found, and then bought, about `big` across.
static func shell(root: Node3D, big: float, at := Vector3.ZERO) -> void:
	for i in 15:
		var t := i / 14.0
		var a := t * TAU * 2.1
		var r := 0.15 * (1.0 - t) + 0.02
		_add(root, _ball(lerpf(0.125, 0.03, t) * big, 1.9), _paint(SHELL if i % 2 == 0 else PALE), at + Vector3(cos(a) * r, sin(a) * r, 0.12 * t) * big)
	for i in 4:   # the wiggly bit
		_add(root, _ball((0.06 - 0.011 * i) * big), _paint(SHELL.darkened(0.1)), at + Vector3(-0.2 - 0.07 * i, 0.03 + 0.05 * (1.0 if i % 2 == 0 else -1.0), 0.0) * big)


static func _shell_string(root: Node3D) -> void:
	_cord(root, 0.045, Color("6fae9f"))
	shell(root, 1.9, Vector3(0, 2.02, 0.98))


## Mrs Tidewell's front door key, on a blue ribbon.
static func _key(root: Node3D) -> void:
	_cord(root, 0.055, BLUE)
	_ring(root, 0.2, 0.06, _paint(BRASS), Vector3(0, 2.14, 0.95), Vector3(PI * 0.5, 0, 0))
	PipWear._rod(root, Vector3(0, 1.94, 0.95), Vector3(0, 1.22, 0.98), 0.07, _paint(BRASS))
	for y: float in [1.28, 1.46]:
		PipWear._rod(root, Vector3(0, y, 0.98), Vector3(0.26, y, 0.98), 0.06, _paint(BRASS))


## Bartle's: brass, with the front window open.
static func _diver(root: Node3D) -> void:
	const MID := Vector3(0, 3.72, 0.05)
	const R := 1.62
	const HOLE := 0.78   # radians from straight ahead
	var bowl := func(u: float, v: float) -> Vector3:
		var off := lerpf(HOLE, PI, v)
		var a := u * TAU
		var p := Vector3(sin(off) * cos(a), sin(off) * sin(a), cos(off)) * R
		return MID + Vector3(p.x, maxf(p.y, -1.02), p.z)
	_add(root, _sheet(bowl, 28, 14), _paint(BRASS, true))
	_ring(root, sin(HOLE) * R, 0.13, _paint(BRASS.darkened(0.22)), MID + Vector3(0, 0, cos(HOLE) * R), Vector3(PI * 0.5, 0, 0))
	_ring(root, 1.22, 0.14, _paint(BRASS.darkened(0.22)), MID + Vector3(0, -1.04, 0))
	for s: float in [-1.0, 1.0]:
		_ring(root, 0.42, 0.1, _paint(BRASS.darkened(0.22)), MID + Vector3(s * 1.52, 0.2, -0.1), Vector3(0, 0, PI * 0.5))
		_add(root, _can(0.42, 0.42, 0.08, 16), _paint(Color("9fd6da")), MID + Vector3(s * 1.54, 0.2, -0.1), Vector3(0, 0, PI * 0.5))
	for i in 8:
		var a := TAU * i / 8.0
		_add(root, _ball(0.08), _paint(GOLD), MID + Vector3(cos(a) * sin(HOLE) * (R + 0.1), sin(a) * sin(HOLE) * (R + 0.1), cos(HOLE) * R + 0.12))
	_add(root, _can(0.2, 0.2, 0.3, 12), _paint(BRASS.darkened(0.22)), MID + Vector3(0, R, -0.1))
