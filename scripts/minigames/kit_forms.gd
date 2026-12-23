class_name KitForms
## Small solid things made in code, in the game's look: matt toon paint and an ink line round them. For the minigames that
## want a lot of one simple thing (reeds, ice creams, the nine symbols on the sudoku rock) without a model file each, and
## for standing one of the game's own models in the same paint. Everything is built round the origin unless it says so.

const INK := Color(0.16, 0.1, 0.09)
const NATURE := "res://assets/fancy_world/models/"

static var _paints := {}
static var _ices := {}


## Matt toon paint, with an ink line `line` thick (0 for none). `glow` is how much of its own light it gives off.
static func paint(colour: Color, line := 0.03, glow := 0.0) -> StandardMaterial3D:
	var key := "%s %.3f %.2f" % [colour.to_html(), line, glow]
	if _paints.has(key):
		return _paints[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = colour
		mat.emission_energy_multiplier = glow
	if line > 0.0:
		mat.next_pass = ink(line)
	_paints[key] = mat
	return mat


## The line round a thing: its back faces, swollen by `thick`, in flat ink.
static func ink(thick: float) -> StandardMaterial3D:
	var hull := StandardMaterial3D.new()
	hull.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hull.albedo_color = INK
	hull.cull_mode = BaseMaterial3D.CULL_FRONT
	hull.grow = true
	hull.grow_amount = thick
	hull.disable_fog = true
	return hull


static func add(on: Node3D, mesh: Mesh, mat: Material, at := Vector3.ZERO, turn := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	node.rotation = turn
	node.scale = size
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(node)
	return node


static func ball(on: Node3D, radius: float, mat: Material, at := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 20
	mesh.rings = 10
	return add(on, mesh, mat, at, Vector3.ZERO, size)


## A tube standing on `at`, `low` wide at its foot and `high` at its top (radii).
static func tube(on: Node3D, low: float, high: float, tall: float, mat: Material, at := Vector3.ZERO, turn := Vector3.ZERO, sides := 14) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = low
	mesh.top_radius = high
	mesh.height = tall
	mesh.radial_segments = sides
	mesh.rings = 1
	return add(on, mesh, mat, at + Basis.from_euler(turn) * Vector3(0.0, tall / 2.0, 0.0), turn)


static func ring(on: Node3D, inner: float, outer: float, mat: Material, at := Vector3.ZERO, turn := Vector3.ZERO) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 24
	mesh.ring_segments = 10
	return add(on, mesh, mat, at, turn)


static func pill(on: Node3D, radius: float, tall: float, mat: Material, at := Vector3.ZERO, turn := Vector3.ZERO) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = tall
	mesh.radial_segments = 16
	mesh.rings = 5
	return add(on, mesh, mat, at, turn)


## One of the game's models, `tall` high with its foot at the origin, in toon paint. `line` above 0 inks it.
static func model(path: String, tall: float, line := 0.0, tint := Color.WHITE) -> Node3D:
	var holder := Node3D.new()
	var body := (load(path) as PackedScene).instantiate() as Node3D
	holder.add_child(body)
	var box := AABB()
	var first := true
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var at := Transform3D.IDENTITY
		var node: Node = mesh
		while node != holder:
			at = (node as Node3D).transform * at
			node = node.get_parent()
		var bounds := at * mesh.get_aabb()
		box = bounds if first else box.merge(bounds)
		first = false
	var k := tall / maxf(box.size.y, 0.001)
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mesh.mesh.get_surface_count():
			var from := mesh.get_active_material(i) as BaseMaterial3D
			if from == null:
				continue
			var mat := from.duplicate() as BaseMaterial3D
			mat.metallic = 0.0
			mat.metallic_texture = null
			mat.roughness = 1.0
			mat.metallic_specular = 0.0
			mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			if mat.albedo_texture == null:
				# Kenney's mint leaves, turned toward the greens of the rest of the game (as in PlatformerBackdrop)
				var c := mat.albedo_color
				if c.h > 0.38 and c.h < 0.55:
					c = Color.from_hsv(0.3 + (c.h - 0.45) * 0.4, c.s * 0.85, c.v)
				mat.albedo_color = c.darkened(0.25)
			mat.albedo_color *= tint
			if line > 0.0:
				mat.next_pass = ink(line / k)
			mesh.set_surface_override_material(i, mat)
	body.scale *= k
	var middle := box.get_center()
	body.position = Vector3(-middle.x, -box.position.y, -middle.z) * k
	return holder


## The parts of `root` made one, a surface for each paint, so a thing of thirty bits costs a handful of draws. Keep the mesh to
## stand many of the same.
static func baked(root: Node3D) -> ArrayMesh:
	var tools := {}
	for part: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var at := Transform3D.IDENTITY
		var node: Node = part
		while node != root:
			at = (node as Node3D).transform * at
			node = node.get_parent()
		var mat := part.material_override
		if not tools.has(mat):
			tools[mat] = SurfaceTool.new()
		for i in part.mesh.get_surface_count():
			(tools[mat] as SurfaceTool).append_from(part.mesh, i, at)
	var out := ArrayMesh.new()
	for mat: Material in tools:
		(tools[mat] as SurfaceTool).commit(out)
		out.surface_set_material(out.get_surface_count() - 1, mat)
	root.free()
	return out


## A model from `model` as one mesh that carries its own paint, like `baked` for the things made here.
static func whole(root: Node3D) -> ArrayMesh:
	var out := ArrayMesh.new()
	for part: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var at := Transform3D.IDENTITY
		var node: Node = part
		while node != root:
			at = (node as Node3D).transform * at
			node = node.get_parent()
		for i in part.mesh.get_surface_count():
			var tool := SurfaceTool.new()
			tool.append_from(part.mesh, i, at)
			tool.commit(out)
			var mat := part.get_active_material(i)
			out.surface_set_material(out.get_surface_count() - 1, mat)
	root.free()
	return out


# --- Things -------------------------------------------------------------------------------------------------------

## A bulrush `tall` high, with its head or without: a stem that leans a little, two blades and a brown head.
static func bulrush(tall: float, headed: bool, line := 0.035) -> Node3D:
	var root := Node3D.new()
	var green := paint(Color(0.38, 0.6, 0.25), line)
	tube(root, 0.055, 0.035, tall, green)
	if headed:
		pill(root, 0.105, 0.56, paint(Color(0.5, 0.3, 0.16), line), Vector3(0.0, tall - 0.42, 0.0))
	else:
		tube(root, 0.075, 0.0, 0.75, paint(Color(0.5, 0.7, 0.3), line), Vector3(0.0, tall - 0.75, 0.0))
	return root


## A heap of round puffs with a flat foot, about 2 wide and 1 high. No two seeds pile up alike.
static func cloud(seed_: int, colour := Color(1.0, 0.985, 0.96)) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var tool := SurfaceTool.new()
	var puff := SphereMesh.new()
	puff.radius = 1.0
	puff.height = 2.0
	puff.radial_segments = 16
	puff.rings = 8
	var n := rng.randi_range(6, 9)
	for i in n:
		var along := (i + 0.5) / n * 2.0 - 1.0
		var r := lerpf(0.46, 0.2, absf(along)) * rng.randf_range(0.8, 1.2)
		var at := Vector3(along * 0.85, r * 0.72, rng.randf_range(-0.22, 0.22))
		tool.append_from(puff, 0, Transform3D(Basis.IDENTITY.scaled(Vector3(r, r * 0.92, r)), at))
	return _still(tool.commit(), paint(colour, 0.0, 0.12))


static func _still(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## An ice cream as one mesh (see `ice_cream`), made once for each kind and flavour.
static func ice_cream_mesh(kind: int, flavour: int) -> ArrayMesh:
	var key := "%d %d" % [posmod(kind, 5), posmod(flavour, FLAVOURS.size())]
	var file := NewModels.path({0: "ice_cream_cone", 2: "sundae"}.get(posmod(kind, 5), ""))
	if file != "":
		if not _ices.has(file):
			_ices[file] = whole(model(file, 1.0, 0.022))
		return _ices[file]
	if not _ices.has(key):
		_ices[key] = baked(ice_cream(kind, posmod(flavour, FLAVOURS.size())))
	return _ices[key]


const FLAVOURS: Array[Color] = [Color(1.0, 0.55, 0.72), Color(1.0, 0.94, 0.74), Color(0.62, 0.88, 0.68), Color(0.56, 0.36, 0.26), Color(0.6, 0.74, 1.0)]

## An ice cream about 1 high, its point at the origin. Kinds: 0 two scoops, 1 a whipped swirl with a flake, 2 a sundae in a
## glass, 3 a lolly with a bite out of it, 4 three scoops.
static func ice_cream(kind := 0, flavour := 0, line := 0.022) -> Node3D:
	var root := Node3D.new()
	var wafer := paint(Color(0.88, 0.64, 0.34), line)
	var groove := paint(Color(0.66, 0.43, 0.2), 0.0)
	var one := paint(FLAVOURS[flavour % FLAVOURS.size()], line)
	var two := paint(FLAVOURS[(flavour + 1) % FLAVOURS.size()], line)
	var cherry := paint(Color(0.86, 0.12, 0.16), line)
	kind = posmod(kind, 5)
	if kind != 2 and kind != 3:
		tube(root, 0.02, 0.2, 0.46, wafer)
		tube(root, 0.215, 0.23, 0.07, wafer, Vector3(0.0, 0.43, 0.0))
		for i in 6:   # the waffle's crossing grooves
			var a := TAU * i / 6.0
			for lean: float in [-0.55, 0.55]:
				var way := Vector3(sin(a), 0.0, cos(a))
				var groove_at := way * 0.125 + Vector3(0.0, 0.25, 0.0)
				var b := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.4) * Basis(Vector3.BACK, lean)
				var g := tube(root, 0.009, 0.009, 0.3, groove, Vector3.ZERO, Vector3.ZERO, 5)
				g.basis = b
				g.position = groove_at
	match kind:
		0, 4:
			var scoops := 2 if kind == 0 else 3
			var paints: Array[Material] = [one, two, paint(FLAVOURS[(flavour + 2) % FLAVOURS.size()], line)]
			for i in scoops:
				var y := 0.6 + i * 0.24
				var r := 0.23 - i * 0.025
				ball(root, r, paints[i], Vector3(0.0, y, 0.0))
				for k in 7:   # the ragged skirt a scoop leaves
					var a := TAU * k / 7.0 + i
					ball(root, 0.07, paints[i], Vector3(cos(a) * r * 0.92, y - r * 0.55, sin(a) * r * 0.92), Vector3(1.0, 0.75, 1.0))
			var top := 0.6 + (scoops - 1) * 0.24 + 0.22
			ball(root, 0.065, cherry, Vector3(0.0, top, 0.0))
			tube(root, 0.01, 0.01, 0.12, paint(Color(0.3, 0.5, 0.2), 0.0), Vector3(0.0, top + 0.05, 0.0), Vector3(0.0, 0.0, -0.4), 5)
			for k in 12:   # sprinkles
				var a := k * 2.4
				var up := 0.25 + 0.55 * fmod(k * 0.37, 1.0)
				var n := Vector3(cos(a) * sqrt(1.0 - up * up), up, sin(a) * sqrt(1.0 - up * up))
				var r2 := 0.23 - (scoops - 1) * 0.025
				pill(root, 0.012, 0.06, paint(FLAVOURS[(k + 2) % FLAVOURS.size()].lightened(0.1), 0.0),
						Vector3(0.0, 0.6 + (scoops - 1) * 0.24, 0.0) + n * r2, Vector3(a, a * 2.0, a))
		1:
			for i in 5:   # each turn of the whip is a ring a little smaller
				ring(root, 0.02, 0.24 - i * 0.042, one, Vector3(0.015 * sin(i * 2.0), 0.53 + i * 0.095, 0.0), Vector3(0.12, 0.0, 0.1))
				ball(root, 0.17 - i * 0.03, one, Vector3(0.0, 0.53 + i * 0.095, 0.0), Vector3(1.0, 0.6, 1.0))
			tube(root, 0.06, 0.0, 0.17, one, Vector3(0.0, 0.92, 0.0), Vector3(0.0, 0.0, -0.3))
			tube(root, 0.04, 0.04, 0.42, paint(Color(0.45, 0.28, 0.2), line), Vector3(0.09, 0.62, 0.05), Vector3(0.0, 0.0, -0.45), 8)
		2:
			var glass := paint(Color(0.75, 0.9, 0.96), line)
			tube(root, 0.18, 0.18, 0.04, glass)
			tube(root, 0.04, 0.05, 0.14, glass, Vector3(0.0, 0.04, 0.0))
			tube(root, 0.12, 0.27, 0.36, glass, Vector3(0.0, 0.17, 0.0))
			ball(root, 0.17, one, Vector3(-0.11, 0.6, 0.06))
			ball(root, 0.17, two, Vector3(0.12, 0.6, 0.06))
			ball(root, 0.17, paint(FLAVOURS[(flavour + 2) % FLAVOURS.size()], line), Vector3(0.0, 0.62, -0.12))
			ball(root, 0.13, paint(Color(1.0, 0.98, 0.93), line), Vector3(0.0, 0.76, 0.0))
			ball(root, 0.065, cherry, Vector3(0.0, 0.9, 0.0))
			add(root, _wafer(), wafer, Vector3(0.17, 0.82, -0.05), Vector3(0.0, 0.3, -0.35))
		3:
			tube(root, 0.04, 0.04, 0.34, paint(Color(0.93, 0.8, 0.58), line), Vector3.ZERO, Vector3.ZERO, 8)
			pill(root, 0.21, 0.72, one, Vector3(0.0, 0.62, 0.0)).scale.z = 0.5
			pill(root, 0.215, 0.44, two, Vector3(0.0, 0.76, 0.0)).scale.z = 0.52
			for k in 3:   # the bite
				ball(root, 0.075, paint(FLAVOURS[(flavour + 1) % FLAVOURS.size()].lightened(0.45), 0.0), Vector3(0.12 + k * 0.045, 0.95 - k * 0.075, 0.0), Vector3(1.0, 1.0, 1.55))
	return root


static func _wafer() -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.13, 0.34, 0.03)
	return mesh


## A heron flying to the left (toward -X), about 1.7 long. Its wings are the children "WingL" and "WingR": turn them about X.
static func heron() -> Node3D:
	var root := Node3D.new()
	var grey := paint(Color(0.74, 0.78, 0.86), 0.035)
	var pale := paint(Color(0.94, 0.95, 0.97), 0.035)
	var dark := paint(Color(0.24, 0.27, 0.36), 0.03)
	var beak := paint(Color(0.96, 0.68, 0.18), 0.03)
	ball(root, 0.3, grey, Vector3(0.05, 0.0, 0.0), Vector3(1.6, 0.8, 0.85))
	tube(root, 0.12, 0.08, 0.34, pale, Vector3(-0.36, 0.03, 0.0), Vector3(0.0, 0.0, 0.9))
	ball(root, 0.15, pale, Vector3(-0.66, 0.24, 0.0), Vector3(1.15, 1.0, 1.0))
	tube(root, 0.06, 0.0, 0.42, beak, Vector3(-0.78, 0.23, 0.0), Vector3(0.0, 0.0, PI / 2.0 + 0.08))
	tube(root, 0.035, 0.0, 0.4, dark, Vector3(-0.6, 0.34, 0.0), Vector3(0.0, 0.0, -1.35))
	for side: float in [-1.0, 1.0]:
		ball(root, 0.035, paint(INK, 0.0), Vector3(-0.74, 0.29, side * 0.12))
		tube(root, 0.025, 0.02, 0.62, beak, Vector3(0.42, -0.06, side * 0.08), Vector3(0.0, 0.0, -PI / 2.0 - 0.12), 6)
		var wing := Node3D.new()
		wing.name = "WingL" if side < 0.0 else "WingR"
		wing.position = Vector3(0.05, 0.12, side * 0.16)
		root.add_child(wing)
		ball(wing, 0.5, grey, Vector3(0.03, 0.0, side * 0.42), Vector3(0.62, 0.1, 1.0))
		ball(wing, 0.36, dark, Vector3(0.16, 0.0, side * 0.92), Vector3(0.62, 0.1, 1.1))
	return root


## The symbols that have a model of their own (NewModels), and how each turns to show its best side.
const SYMBOL_MODELS := {1: ["sym_mushroom", Vector3.ZERO], 2: ["ice_cream_cone", Vector3.ZERO], 3: ["sym_frog", Vector3.ZERO],
	4: ["sym_firefly", Vector3.ZERO], 5: ["sym_pompom", Vector3.ZERO], 6: ["sym_lily", Vector3(0.75, 0.0, 0.0)],
	7: ["sym_cattail", Vector3.ZERO], 8: ["sym_acorn", Vector3.ZERO], 9: ["sym_snail", Vector3(0.0, -1.2, 0.0)]}

## The nine marsh symbols of the sudoku rock, each about 2 across, facing +Z, in its picker's order; then a tadpole (10)
## and a toad (11), who with the frog stand for its levels.
static func symbol(which: int) -> Node3D:
	const L := 0.07
	var root := Node3D.new()
	var file := NewModels.path(SYMBOL_MODELS.get(which, ["", 0.0])[0])
	if file != "":
		var mesh := whole(model(file, 1.0))
		var box := mesh.get_aabb()
		var turn := Basis.from_euler(SYMBOL_MODELS[which][1])
		var seen := Transform3D(turn) * box
		var k := 1.9 / maxf(seen.size.x, seen.size.y)
		var mat := (mesh.surface_get_material(0) as BaseMaterial3D).duplicate() as BaseMaterial3D
		mat.next_pass = ink(L * 0.6 / k)
		mesh.surface_set_material(0, mat)
		var stood := MeshInstance3D.new()
		stood.mesh = mesh
		stood.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stood.basis = turn.scaled(Vector3.ONE * k)
		stood.position = -(seen.get_center() * k)
		root.add_child(stood)
		return root
	var cream := paint(Color(1.0, 0.95, 0.84), L)
	var green := paint(Color(0.45, 0.74, 0.3), L)
	match which:
		1:  # mushroom
			tube(root, 0.34, 0.26, 0.95, cream, Vector3(0.0, -0.95, 0.0))
			var cap := SphereMesh.new()
			cap.radius = 0.95
			cap.height = 0.95
			cap.is_hemisphere = true
			add(root, cap, paint(Color(0.9, 0.18, 0.15), L), Vector3(0.0, -0.12, 0.0))
			for s: Array in [[Vector3(-0.4, 0.3, 0.62), 0.17], [Vector3(0.25, 0.52, 0.55), 0.2], [Vector3(0.62, 0.12, 0.55), 0.13], [Vector3(-0.05, 0.08, 0.88), 0.12]]:
				ball(root, s[1], paint(Color.WHITE, 0.0), s[0], Vector3(1.0, 1.0, 0.45))
		2:  # ice cream
			var ice := ice_cream(0, 0, 0.034)
			ice.scale = Vector3.ONE * 1.85
			ice.position.y = -0.98
			root.add_child(ice)
		3:  # frog
			ball(root, 0.82, green, Vector3(0.0, -0.18, 0.0), Vector3(1.08, 0.86, 0.8))
			ball(root, 0.5, paint(Color(0.86, 0.92, 0.6), 0.0), Vector3(0.0, -0.45, 0.32), Vector3(1.2, 0.72, 0.75))
			for side: float in [-1.0, 1.0]:
				ball(root, 0.32, green, Vector3(side * 0.45, 0.5, 0.1))
				ball(root, 0.23, paint(Color.WHITE, 0.0), Vector3(side * 0.45, 0.55, 0.27))
				ball(root, 0.12, paint(INK, 0.0), Vector3(side * 0.43, 0.55, 0.46))
			ring(root, 0.4, 0.47, paint(INK, 0.0), Vector3(0.0, -0.1, 0.6), Vector3(PI / 2.0, 0.0, 0.0)).scale = Vector3(1.0, 0.2, 0.32)
		4:  # firefly
			ball(root, 0.5, paint(Color(1.0, 0.86, 0.22), L, 0.9), Vector3(0.0, -0.42, 0.0), Vector3(0.85, 1.05, 0.85))
			ball(root, 0.36, paint(Color(0.36, 0.22, 0.2), L), Vector3(0.0, 0.32, 0.0))
			for side: float in [-1.0, 1.0]:
				ball(root, 0.5, paint(Color(0.8, 0.94, 1.0), L), Vector3(side * 0.56, 0.12, -0.12), Vector3(0.95, 0.55, 0.18)).rotation.z = side * 0.5
				tube(root, 0.04, 0.04, 0.42, paint(INK, 0.0), Vector3(side * 0.12, 0.58, 0.0), Vector3(0.0, 0.0, -side * 0.5), 6)
				ball(root, 0.09, paint(Color(1.0, 0.86, 0.22), 0.0, 0.9), Vector3(side * 0.33, 0.96, 0.0))
				ball(root, 0.09, paint(Color.WHITE, 0.0), Vector3(side * 0.14, 0.36, 0.33))
		5:  # pom-pom
			var fluff := paint(Color(1.0, 0.95, 0.85), L)
			for k in 26:   # tufts all round, evenly (a golden-angle spiral)
				var y := 1.0 - 2.0 * (k + 0.5) / 26.0
				var r := sqrt(1.0 - y * y)
				ball(root, 0.3, fluff, Vector3(cos(k * 2.4) * r, y, sin(k * 2.4) * r) * 0.6)
			ball(root, 0.68, paint(Color(1.0, 0.95, 0.85), 0.0))
		6:  # lily pad
			var pad := Node3D.new()
			pad.rotation.x = 0.95
			root.add_child(pad)
			add(pad, _lily_mesh(0.98), paint(Color(0.3, 0.6, 0.3), L), Vector3.ZERO)
			for k in 8:
				var a := TAU * k / 8.0
				ball(pad, 0.25, paint(Color(1.0, 0.62, 0.78), L * 0.7), Vector3(cos(a) * 0.27, 0.22, sin(a) * 0.27), Vector3(0.7, 0.9, 0.7))
			ball(pad, 0.17, paint(Color(1.0, 0.86, 0.3), 0.0), Vector3(0.0, 0.42, 0.0))
		7:  # cattail
			for s: Array in [[0.0, 1.95, 0.0], [-0.5, 1.4, 0.24]]:
				var stem := Node3D.new()
				stem.position = Vector3(s[0] * 0.3, -1.0, 0.0)
				stem.rotation.z = s[2]
				root.add_child(stem)
				tube(stem, 0.07, 0.05, s[1], green)
				pill(stem, 0.21, 0.8, paint(Color(0.52, 0.31, 0.17), L), Vector3(0.0, s[1] - 0.55, 0.0))
			tube(root, 0.14, 0.0, 1.35, green, Vector3(0.08, -1.0, 0.1), Vector3(0.0, 0.0, -0.55)).scale.z = 0.35
		8:  # acorn
			ball(root, 0.58, paint(Color(0.84, 0.58, 0.28), L), Vector3(0.0, -0.22, 0.0), Vector3(1.0, 1.2, 1.0))
			tube(root, 0.1, 0.0, 0.18, paint(Color(0.55, 0.35, 0.18), L), Vector3(0.0, -0.88, 0.0), Vector3(PI, 0.0, 0.0))
			ball(root, 0.68, paint(Color(0.48, 0.32, 0.2), L), Vector3(0.0, 0.26, 0.0), Vector3(1.05, 0.62, 1.05))
			for k in 14:   # the cup's knobbles
				var a := TAU * k / 7.0
				ball(root, 0.1, paint(Color(0.6, 0.42, 0.27), 0.0), Vector3(cos(a + k / 7 * 0.45) * 0.63, 0.2 + (k / 7) * 0.22, sin(a + k / 7 * 0.45) * 0.63) * Vector3(1.0 - (k / 7) * 0.2, 1.0, 1.0 - (k / 7) * 0.2))
			tube(root, 0.08, 0.07, 0.32, paint(Color(0.4, 0.27, 0.17), L), Vector3(0.0, 0.62, 0.0), Vector3(0.0, 0.0, -0.3), 8)
		9:  # snail
			var skin := paint(Color(0.96, 0.8, 0.56), L)
			pill(root, 0.2, 1.75, skin, Vector3(-0.02, -0.72, 0.05), Vector3(0.0, 0.0, PI / 2.0))
			pill(root, 0.2, 0.85, skin, Vector3(-0.72, -0.4, 0.05), Vector3(0.0, 0.0, 0.18))
			ball(root, 0.66, paint(Color(0.86, 0.45, 0.32), L), Vector3(0.22, 0.04, 0.0), Vector3(1.0, 1.0, 0.62))
			for s: Array in [[0.34, 0.45, 0.0, 0.34], [0.12, 0.22, 0.03, 0.41]]:
				ring(root, s[0], s[1], paint(Color(0.52, 0.22, 0.18), 0.0), Vector3(0.22 + s[2], 0.04, s[3]), Vector3(PI / 2.0, 0.0, 0.0)).scale = Vector3(1.0, 0.6, 1.0)
			for side: float in [-1.0, 1.0]:
				tube(root, 0.045, 0.045, 0.42, skin, Vector3(-0.78, -0.02, 0.05 + side * 0.08), Vector3(side * 0.12, 0.0, 0.28 - side * 0.22), 6)
				ball(root, 0.09, paint(INK, 0.0), Vector3(-0.9 + side * 0.1, 0.42, 0.05 + side * 0.13))
		10:  # tadpole
			var slick := paint(Color(0.36, 0.44, 0.34), L)
			ball(root, 0.58, slick, Vector3(-0.38, 0.0, 0.0), Vector3(1.1, 0.95, 0.9))
			for k in 5:
				ball(root, 0.3 - k * 0.05, slick, Vector3(0.2 + k * 0.2, sin(k * 1.1) * 0.12, 0.0))
			for side: float in [-1.0, 1.0]:
				ball(root, 0.16, paint(Color.WHITE, 0.0), Vector3(-0.48 + side * 0.2, 0.18, 0.47))
				ball(root, 0.08, paint(INK, 0.0), Vector3(-0.48 + side * 0.2, 0.18, 0.6))
		11:  # toad
			var hide := paint(Color(0.6, 0.45, 0.27), L)
			ball(root, 0.88, hide, Vector3(0.0, -0.2, 0.0), Vector3(1.1, 0.82, 0.8))
			ball(root, 0.52, paint(Color(0.82, 0.72, 0.5), 0.0), Vector3(0.0, -0.5, 0.32), Vector3(1.25, 0.7, 0.75))
			for w: Vector3 in [Vector3(-0.62, 0.05, 0.42), Vector3(0.6, -0.1, 0.46), Vector3(0.3, 0.25, 0.55), Vector3(-0.25, 0.3, 0.55), Vector3(0.75, 0.2, 0.2)]:
				ball(root, 0.1, paint(Color(0.45, 0.32, 0.18), 0.0), w)
			for side: float in [-1.0, 1.0]:
				ball(root, 0.3, hide, Vector3(side * 0.45, 0.45, 0.12))
				ball(root, 0.2, paint(Color(1.0, 0.85, 0.3), 0.0), Vector3(side * 0.45, 0.42, 0.3))
				ball(root, 0.09, paint(INK, 0.0), Vector3(side * 0.44, 0.38, 0.46), Vector3(1.5, 0.8, 1.0))
				ball(root, 0.24, hide, Vector3(side * 0.45, 0.58, 0.27), Vector3(1.0, 0.5, 0.9))   # heavy lids
			pill(root, 0.035, 0.85, paint(INK, 0.0), Vector3(0.0, -0.16, 0.7), Vector3(0.0, 0.0, PI / 2.0))
	return root


## Every symbol in one live picture: a see-through viewport with a cell each, the things in them rocking gently.
## Add it to the scene, then draw `Sheet.part(which)` of its texture.
class Sheet extends SubViewport:
	const ACROSS := 4
	const DOWN := 3
	const CELL := 144
	const ROOM := 2.36   # metres across a cell: a symbol is 2 and has its line
	var _things: Array[Node3D] = []
	var _time := 0.0

	func _init() -> void:
		size = Vector2i(ACROSS, DOWN) * CELL
		transparent_bg = true
		own_world_3d = true
		msaa_3d = Viewport.MSAA_4X
		render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var camera := Camera3D.new()
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = ROOM * DOWN
		camera.position.z = 10.0
		camera.far = 20.0
		add_child(camera)
		var env := Environment.new()
		env.background_mode = Environment.BG_CLEAR_COLOR
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.8, 0.8, 0.88)
		env.ambient_light_energy = 0.7
		camera.environment = env
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-42.0, -32.0, 0.0)
		add_child(sun)
		for i in 11:
			var thing := KitForms.symbol(i + 1)
			thing.position = Vector3((i % ACROSS - (ACROSS - 1) / 2.0) * ROOM, ((DOWN - 1) / 2.0 - i / ACROSS) * ROOM, 0.0)
			add_child(thing)
			_things.append(thing)

	func _process(delta: float) -> void:
		_time += delta
		for i in _things.size():
			_things[i].rotation = Vector3(0.1 * sin(_time * 0.9 + i), 0.34 * sin(_time * 1.3 + i * 0.7), 0.0)

	static func part(which: int) -> Rect2:
		return Rect2(Vector2((which - 1) % ACROSS, (which - 1) / ACROSS) * CELL, Vector2.ONE * CELL)


## A round pad with a slice out of it, flat on the ground, `r` across the middle.
static func _lily_mesh(r: float) -> ArrayMesh:
	const N := 28
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge: Array[Vector3] = []
	for k in N + 1:
		var a := lerpf(0.35, TAU - 0.35, float(k) / N) + PI / 2.0
		edge.append(Vector3(cos(a) * r, 0.05, sin(a) * r))
	var top := Vector3(0.0, 0.0, 0.0)
	var under := Vector3(0.0, -0.12, 0.0)
	edge.append(top)   # closes the slice
	for k in edge.size():
		var a := edge[k]
		var b := edge[(k + 1) % edge.size()]
		for tri: Array in [[top, a, b], [under, b + under, a + under], [a, a + under, b + under], [a, b + under, b]]:
			if (tri[1] - tri[0]).cross(tri[2] - tri[0]).length() < 0.00001:
				continue
			for v: Vector3 in tri:
				tool.add_vertex(v)
	tool.generate_normals()
	return tool.commit()
