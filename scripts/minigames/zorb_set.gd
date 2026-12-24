class_name ZorbSet
extends RefCounted
## Builds the zorbing hill from ZorbCourse: the mown run, its streams, hay bales, sheep, bumper mushrooms, beans,
## flags, trees and the two arches. The ground is plain meshes and vertex colours; the things on it are the Meshy
## models of NewModels' "zorb_*", each with its plain shape to fall back on when switched off in the debug menu.
## What the ball bumps into is ZorbCourse's numbers either way.

const GRASS_A := Color(0.50, 0.72, 0.28)
const GRASS_B := Color(0.58, 0.79, 0.33)
const EDGE := Color(0.95, 0.93, 0.80)
const SIDE := Color(0.42, 0.63, 0.30)
const DEEP := Color(0.30, 0.49, 0.29)
const SQUARE := 4.0
## Turns that bring a model round to where its plain shape faced (degrees).
const YAW := {"zorb_bean": 90.0}

static var _looks := {}   # id -> [mesh, material, the mesh's own box]


## A valley's worth of haze: the country fades into the sky, instead of stopping at a line.
static func air(env: Environment) -> void:
	var haze := Color(0.78, 0.88, 0.92)
	var sky := env.sky.sky_material as ProceduralSkyMaterial
	sky.sky_horizon_color = haze
	sky.ground_horizon_color = haze
	sky.ground_bottom_color = haze
	env.fog_enabled = true
	env.fog_light_color = haze
	env.fog_density = 0.0021
	env.fog_sky_affect = 0.0


static func build(parent: Node3D) -> Array[Node3D]:
	_ground(parent)
	_water(parent)
	_bales(parent)
	_flags(parent)
	_trees(parent)
	for i in ZorbCourse.SHEEP.size():
		var p: Array = ZorbCourse.SHEEP[i]
		var at := ZorbCourse.world(p[0], p[1], ZorbCourse.ground(p[0]))
		var sheep := model(parent, "zorb_sheep" if i % 2 == 0 else "zorb_sheep_loaf", at, {"tall": 1.75})
		if sheep == null:
			_sheep(parent, at)
		else:
			sheep.rotation.y = (fmod(at.z, 3.0) - 1.5) * 0.5
	for p: Array in ZorbCourse.MUSHROOMS:
		var at := ZorbCourse.world(p[0], p[1], ZorbCourse.ground(p[0]))
		if model(parent, "zorb_mushroom", at, {"wide": 2.4}) == null:
			_mushroom(parent, at)
	var start := Node3D.new()
	start.name = "Start"  # put away for the title card, which it would crown
	parent.add_child(start)
	_arch(start, 9.0, "START", Color(0.3, 0.55, 0.9))
	var finish := Node3D.new()
	finish.name = "Finish"  # likewise for the result card
	parent.add_child(finish)
	_arch(finish, ZorbCourse.LENGTH, "FINISH", Color(0.9, 0.35, 0.3))
	_valley(parent)
	var beans: Array[Node3D] = []
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.28
	mesh.height = 0.85
	var mat := material(Color(1.0, 0.82, 0.2))
	mat.emission_enabled = true
	mat.emission = Color(0.55, 0.4, 0.05)
	for b in ZorbCourse.beans():
		var at := ZorbCourse.world(b.x, b.y, ZorbCourse.ground(b.x) + 1.0)
		var bean := model(parent, "zorb_bean", at, {"tall": 0.9}, true)
		if bean == null:
			bean = mesh_node(parent, mesh, mat, at)
		else:   # a touch of its own light, so they read from far up the hill
			var own := (bean.get_child(0) as MeshInstance3D).material_override as StandardMaterial3D
			own.emission_enabled = true
			own.emission = Color(0.3, 0.22, 0.02)
		bean.rotation.z = 0.5
		beans.append(bean)
	return beans


## A model from NewModels, `size` metres ("tall", or "wide" across the longer side), its foot on `at` (its middle with
## `centred`). Null when it is switched off, and the plain shape is drawn instead.
static func model(parent: Node3D, id: String, at: Vector3, size: Dictionary, centred := false) -> Node3D:
	var look := _look(id)
	if look.is_empty():
		return null
	var box: AABB = look[2]
	var turn := Basis(Vector3.UP, deg_to_rad(float(YAW.get(id, 0.0))))
	var turned := Transform3D(turn) * box
	var k: float = size["tall"] / turned.size.y if size.has("tall") else size["wide"] / maxf(turned.size.x, turned.size.z)
	var holder := Node3D.new()
	holder.position = at
	parent.add_child(holder)
	var foot := turned.get_center()
	if not centred:
		foot.y = turned.position.y
	var mi := MeshInstance3D.new()
	mi.mesh = look[0]
	mi.material_override = look[1]
	mi.transform = Transform3D(turn.scaled(Vector3.ONE * k), -foot * k)
	holder.add_child(mi)
	return holder


## The mesh and a flat, matt copy of its painting, shared by every one of a kind.
static func _look(id: String) -> Array:
	var file := NewModels.path(id)
	if file == "":
		return []
	if not _looks.has(id):
		var scene := (load(file) as PackedScene).instantiate()
		var mi := scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var mat := material(Color.WHITE)
		mat.albedo_texture = (mi.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture
		var from := mi.transform
		var up := mi.get_parent()
		while up != scene and up is Node3D:
			from = (up as Node3D).transform * from
			up = up.get_parent()
		var mesh: Mesh = mi.mesh
		if not from.is_equal_approx(Transform3D.IDENTITY):
			var st := SurfaceTool.new()
			st.append_from(mi.mesh, 0, from)
			mesh = st.commit()
		_looks[id] = [mesh, mat, mesh.get_aabb()]
		scene.free()
	return _looks[id]


static func material(colour: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = 1.0
	return m


static func mesh_node(parent: Node3D, mesh: Mesh, mat: Material, at: Vector3, scale := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	mi.scale = scale
	parent.add_child(mi)
	return mi


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color, colour_far := Color(0, 0, 0, 0)) -> void:
	# a b along the near edge (left, right), c d along the far one. `colour_far` shades the b-d edge.
	var other := colour if colour_far.a == 0.0 else colour_far
	var n := (c - a).cross(b - a).normalized()
	if n.y < 0.0:
		n = -n
	# Steep banks lean their light toward the sky, or the ones turned from the sun go black.
	n = n.lerp(Vector3.UP, 0.65).normalized()
	for v: Array in [[a, colour], [c, colour], [b, other], [b, other], [c, colour], [d, other]]:
		st.set_color(v[1])
		st.set_normal(n)
		st.add_vertex(v[0])


static func _ground(parent: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cuts: Array[float] = []
	var s := -20.0
	while s <= ZorbCourse.END:
		cuts.append(s)
		s += 1.0
	for i in cuts.size() - 1:
		var s0 := cuts[i]
		var s1 := cuts[i + 1]
		var mid := (s0 + s1) * 0.5
		if ZorbCourse.in_gap(mid):
			continue
		var y0 := ZorbCourse.ground(s0 + 0.001)
		var y1 := ZorbCourse.ground(s1)
		var w0 := ZorbCourse.half_width(s0)
		var w1 := ZorbCourse.half_width(s1)
		# Checked squares, so the speed and the lean can be read off the ground.
		for k in range(-3, 3):
			var a0 := w0 * k / 3.0
			var b0 := w0 * (k + 1) / 3.0
			var a1 := w1 * k / 3.0
			var b1 := w1 * (k + 1) / 3.0
			var light := posmod(int(floor(mid / SQUARE)) + k, 2) == 0
			var colour := GRASS_B if light else GRASS_A
			_quad(st, ZorbCourse.world(s0, a0, y0), ZorbCourse.world(s0, b0, y0), ZorbCourse.world(s1, a1, y1),
					ZorbCourse.world(s1, b1, y1), colour)
		for side: float in [-1.0, 1.0]:
			var lip0 := ZorbCourse.world(s0, side * w0, y0)
			var lip1 := ZorbCourse.world(s1, side * w1, y1)
			_quad(st, lip0, ZorbCourse.world(s0, side * (w0 + 0.35), y0), lip1, ZorbCourse.world(s1, side * (w1 + 0.35), y1), EDGE)
			# The side of the hill falls away, then runs out to a far field.
			var base0 := ZorbCourse.base_height(s0)
			var base1 := ZorbCourse.base_height(s1)
			var mid0 := ZorbCourse.world(s0, side * (w0 + 9.0), base0 - 9.0)
			var mid1 := ZorbCourse.world(s1, side * (w1 + 9.0), base1 - 9.0)
			_quad(st, ZorbCourse.world(s0, side * (w0 + 0.35), y0), mid0, ZorbCourse.world(s1, side * (w1 + 0.35), y1), mid1, SIDE, DEEP)
			_quad(st, mid0, ZorbCourse.world(s0, side * 90.0, base0 - 16.0), mid1, ZorbCourse.world(s1, side * 90.0, base1 - 16.0), DEEP, SIDE)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh_node(parent, st.commit(), mat, Vector3.ZERO)


static func _water(parent: Node3D) -> void:
	var mat := material(Color(0.22, 0.55, 0.82))
	mat.roughness = 0.2
	var earth := material(Color(0.47, 0.33, 0.21))
	for g: Array in ZorbCourse.GAPS:
		var from: float = g[0]
		var to: float = g[1]
		var mid := (from + to) * 0.5
		var w := ZorbCourse.half_width(mid)
		var level := ZorbCourse.base_height(mid) - 3.4
		var river := BoxMesh.new()
		river.size = Vector3(w * 2.0 + 10.0, 0.4, to - from)
		mesh_node(parent, river, mat, ZorbCourse.world(mid, 0.0, level))
		# The cut earth of both banks.
		for end: float in [from, to]:
			var top := ZorbCourse.ground(end)
			var bank := BoxMesh.new()
			bank.size = Vector3(ZorbCourse.half_width(end) * 2.0 + 0.7, top - level, 0.3)
			mesh_node(parent, bank, earth, ZorbCourse.world(end + (-0.16 if end == from else 0.16), 0.0, (top + level) * 0.5 - 0.02))


## The country the hill stands in: a green floor far below and round hills off to both sides.
static func _valley(parent: Node3D) -> void:
	var bottom := ZorbCourse.base_height(ZorbCourse.END) - 18.0
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(1400.0, 1600.0)
	mesh_node(parent, floor_mesh, material(Color(0.36, 0.55, 0.30)), Vector3(0.0, bottom, -ZorbCourse.LENGTH * 0.5))
	var dome := SphereMesh.new()
	dome.radius = 1.0
	dome.height = 2.0
	dome.radial_segments = 20
	dome.rings = 10
	var greens := [material(Color(0.40, 0.62, 0.30)), material(Color(0.52, 0.68, 0.32)), material(Color(0.30, 0.50, 0.34))]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 46:
		var side := -1.0 if i % 2 == 0 else 1.0
		var at := Vector3(side * rng.randf_range(130.0, 320.0), bottom, rng.randf_range(-ZorbCourse.END - 250.0, 0.0))
		var wide := rng.randf_range(45.0, 95.0)
		mesh_node(parent, dome, greens[i % 3], at, Vector3(wide, wide * rng.randf_range(0.35, 0.75), wide))


static func _bales(parent: Node3D) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.55
	mesh.bottom_radius = 0.55
	mesh.height = 1.5
	var mat := material(Color(0.93, 0.76, 0.33))
	for r: Array in ZorbCourse.RAILS:
		var s := maxf(float(r[0]), 1.0)
		while s <= minf(float(r[1]), ZorbCourse.END - 2.0):
			for side: float in [-1.0, 1.0]:
				var u := side * (ZorbCourse.half_width(s) + 0.45)
				if model(parent, "zorb_bale", ZorbCourse.world(s, u, ZorbCourse.ground(s) - 0.05), {"wide": 1.35}) == null:
					mesh_node(parent, mesh, mat, ZorbCourse.world(s, u, ZorbCourse.ground(s) + 0.5)).rotation.x = PI * 0.5
			s += 1.9


## Little pennants down the open edges, as a warning nobody will read.
static func _flags(parent: Node3D) -> void:
	var pole := BoxMesh.new()
	pole.size = Vector3(0.08, 1.3, 0.08)
	var cloth := PrismMesh.new()
	cloth.size = Vector3(0.45, 0.6, 0.04)
	var wood := material(Color(0.45, 0.32, 0.22))
	var red := material(Color(0.93, 0.28, 0.25))
	var s := 80.0
	while s < 495.0:
		if not ZorbCourse.railed(s) and not ZorbCourse.in_gap(s):
			for side: float in [-1.0, 1.0]:
				var at := ZorbCourse.world(s, side * (ZorbCourse.half_width(s) + 0.2), ZorbCourse.ground(s))
				var pennant := model(parent, "zorb_flag", at, {"tall": 1.7})
				if pennant == null:
					mesh_node(parent, pole, wood, at + Vector3(0, 0.65, 0))
					var flag := mesh_node(parent, cloth, red, at + Vector3(0.3, 1.05, 0))
					flag.rotation.z = -PI * 0.5
				else:   # its pole, not its middle, on the spot
					var inner := pennant.get_child(0) as MeshInstance3D
					inner.position.x += (inner.transform.basis * inner.mesh.get_aabb().size).x * 0.4
		s += 9.0


static func _trees(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 288
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.25
	trunk.bottom_radius = 0.35
	trunk.height = 2.0
	var crown := SphereMesh.new()
	crown.radius = 1.8
	crown.height = 3.6
	crown.radial_segments = 10
	crown.rings = 6
	var bark := material(Color(0.42, 0.30, 0.22))
	var leaves := [material(Color(0.24, 0.50, 0.24)), material(Color(0.33, 0.60, 0.26)), material(Color(0.52, 0.63, 0.22))]
	for i in 260:
		var s := rng.randf_range(-15.0, ZorbCourse.END)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var out := rng.randf_range(8.0, 34.0)
		var w := ZorbCourse.half_width(s)
		var drop := out if out < 9.0 else 9.0 + (out - 9.0) * 7.0 / (90.0 - w - 9.0)
		var at := ZorbCourse.world(s, side * (w + out), ZorbCourse.base_height(s) - drop)
		var k := rng.randf_range(0.6, 1.35)
		var tree := model(parent, "zorb_tree_tall" if i % 3 == 2 else "zorb_tree", at - Vector3(0, 0.2, 0),
				{"tall": (5.8 if i % 3 == 2 else 5.0) * k})
		if tree == null:
			mesh_node(parent, trunk, bark, at + Vector3(0, 0.8 * k, 0), Vector3.ONE * k)
			mesh_node(parent, crown, leaves[i % 3], at + Vector3(0, 2.8 * k, 0), Vector3.ONE * k)
		else:
			tree.rotation.y = fmod(float(i) * 2.4, 0.9) - 0.45   # mostly face on, as they were painted


static func _sheep(parent: Node3D, at: Vector3) -> void:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = fmod(at.z, 3.0) - 1.5
	parent.add_child(root)
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 12
	ball.rings = 7
	var wool := material(Color(0.97, 0.95, 0.90))
	var face := material(Color(0.18, 0.15, 0.16))
	var white := material(Color.WHITE)
	mesh_node(root, ball, wool, Vector3(0, 0.85, 0), Vector3(1.7, 1.3, 1.4))
	for p: Vector3 in [Vector3(-0.5, 1.25, 0.2), Vector3(0.45, 1.3, -0.1), Vector3(0.0, 1.45, 0.15)]:
		mesh_node(root, ball, wool, p, Vector3.ONE * 0.75)
	mesh_node(root, ball, face, Vector3(0, 1.2, 0.8), Vector3(0.7, 0.8, 0.65))
	for x: float in [-1.0, 1.0]:
		mesh_node(root, ball, face, Vector3(x * 0.42, 1.4, 0.72), Vector3(0.4, 0.16, 0.2))
		mesh_node(root, ball, white, Vector3(x * 0.14, 1.3, 1.1), Vector3.ONE * 0.16)
		mesh_node(root, ball, face, Vector3(x * 0.14, 1.3, 1.18), Vector3.ONE * 0.07)
		mesh_node(root, ball, face, Vector3(x * 0.4, 0.2, 0.25), Vector3(0.22, 0.55, 0.22))


static func _mushroom(parent: Node3D, at: Vector3) -> void:
	var stem := CylinderMesh.new()
	stem.top_radius = 0.45
	stem.bottom_radius = 0.6
	stem.height = 1.3
	var cap := SphereMesh.new()
	cap.radius = 1.2
	cap.height = 1.2
	cap.is_hemisphere = true
	var spot := SphereMesh.new()
	spot.radius = 0.2
	spot.height = 0.4
	mesh_node(parent, stem, material(Color(0.95, 0.90, 0.78)), at + Vector3(0, 0.65, 0))
	mesh_node(parent, cap, material(Color(0.88, 0.22, 0.24)), at + Vector3(0, 1.2, 0))
	var white := material(Color.WHITE)
	for i in 6:
		var a := TAU * i / 6.0
		mesh_node(parent, spot, white, at + Vector3(cos(a) * 0.75, 2.08, sin(a) * 0.75), Vector3(1.0, 0.6, 1.0))


static func _arch(parent: Node3D, s: float, text: String, colour: Color) -> void:
	var w := ZorbCourse.half_width(s) + 1.0
	var at := ZorbCourse.world(s, 0.0, ZorbCourse.ground(s))
	var label := Label3D.new()
	label.text = text
	label.font_size = 200
	label.pixel_size = 0.006
	label.outline_size = 40
	var look := _look("zorb_arch")
	if not look.is_empty():
		var box: AABB = look[2]
		var k := Vector3((w * 2.0 + 2.0) / box.size.x, 9.0 / box.size.y, 9.0 / box.size.y)
		var mi := mesh_node(parent, look[0], look[1], at, k)
		mi.position -= Vector3(box.get_center().x, box.position.y, box.get_center().z) * k
		label.modulate = colour.darkened(0.15)
		label.outline_modulate = Color.WHITE
		label.position = at + Vector3(0, 9.0 * 0.7, box.size.z * k.z * 0.5 + 0.1)
		parent.add_child(label)
		return
	var post := BoxMesh.new()
	post.size = Vector3(0.5, 6.0, 0.5)
	var bar := BoxMesh.new()
	bar.size = Vector3(w * 2.0 + 0.5, 1.6, 0.3)
	var mat := material(colour)
	for x: float in [-w, w]:
		mesh_node(parent, post, mat, at + Vector3(x, 3.0, 0))
	mesh_node(parent, bar, mat, at + Vector3(0, 6.2, 0))
	label.position = at + Vector3(0, 6.2, 0.2)
	parent.add_child(label)
