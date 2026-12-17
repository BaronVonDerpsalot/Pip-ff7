class_name OverworldRegions
extends RefCounted
## The small models the overworld stands for each region (THE-145: "regions stand as small models Pip walks up to"),
## and the landmarks the layout file lists. Plain boxes and prisms in each region's colours, with a few Kenney CC0
## town pieces for lanterns and hedges: a silhouette to read from a high camera, not a finished town. Local y 0 is
## the plaza's ground. Landmarks are placed exactly where the file says (kind to model by the table here).

const TOWN := "res://assets/fancy_world/town/%s.glb"
const NATURE := "res://assets/fancy_world/models/%s.glb"

static var _mats: Dictionary = {}


static func _mat(c: Color, emit := 0.0) -> StandardMaterial3D:
	var key := "%s_%s" % [c.to_html(), emit]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	_mats[key] = m
	return m


static func _box(parent: Node3D, size: Vector3, at: Vector3, c: Color, yaw := 0.0, emit := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(c, emit)
	mi.position = at + Vector3(0, size.y * 0.5, 0)
	mi.rotation.y = yaw
	parent.add_child(mi)
	return mi


static func _post(parent: Node3D, at: Vector3, h: float, r: float, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 8
	mi.mesh = cm
	mi.material_override = _mat(c)
	mi.position = at + Vector3(0, h * 0.5, 0)
	parent.add_child(mi)


## A gable roof: a triangular prism, ridge along z, base `w` by `d`, `h` tall.
static func _gable(parent: Node3D, w: float, d: float, h: float, at: Vector3, c: Color, yaw := 0.0) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := w * 0.5
	var hd := d * 0.5
	var a := Vector3(-hw, 0, -hd)
	var b := Vector3(hw, 0, -hd)
	var c2 := Vector3(hw, 0, hd)
	var e := Vector3(-hw, 0, hd)
	var r0 := Vector3(0, h, -hd)
	var r1 := Vector3(0, h, hd)
	for tri: Array in [[a, r0, r1], [a, r1, e], [b, c2, r1], [b, r1, r0], [a, b, r0], [e, r1, c2]]:
		for v: Vector3 in tri:
			st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := _mat(c).duplicate() as StandardMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.position = at
	mi.rotation.y = yaw
	parent.add_child(mi)


static func _kit(parent: Node3D, pattern: String, model: String, at: Vector3, yaw: float, scale_by: float) -> void:
	var packed := load(pattern % model) as PackedScene
	if packed == null:
		return
	var n := packed.instantiate() as Node3D
	n.position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * scale_by
	parent.add_child(n)


static func _house(parent: Node3D, at: Vector3, size: Vector3, yaw: float, wall: Color, roof: Color, trim: Color, pitch: float, lift := 0.0) -> void:
	var h := Node3D.new()
	h.position = at
	h.rotation.y = yaw
	parent.add_child(h)
	_box(h, size, Vector3(0, lift, 0), wall)
	_box(h, Vector3(size.x + 0.5, 0.4, size.z + 0.5), Vector3(0, lift + size.y - 0.1, 0), trim)
	_gable(h, size.x + 1.4, size.z + 1.2, pitch, Vector3(0, lift + size.y + 0.3, 0), roof)
	_box(h, Vector3(1.0, 1.9, 0.2), Vector3(0, lift, size.z * 0.5 + 0.02), wall.darkened(0.45))
	_box(h, Vector3(1.0, 1.0, 0.2), Vector3(size.x * 0.28, lift + 1.6, size.z * 0.5 + 0.02), Color(1.0, 0.85, 0.5), 0.0, 1.0)


## The model for a region (by its look name), in a Node3D whose origin is the region's centre.
static func build(look: String, radius: float, seed_value: int) -> Node3D:
	var root := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	match look:
		"wickwater":
			_wickwater(root, rng, radius)
		"tidesend":
			_tidesend(root, rng, radius)
		"tendwell":
			_tendwell(root, rng, radius)
		_:
			_lowmere(root, rng, radius)
	return root


static func _ring_spots(count: int, r_min: float, r_max: float, rng: RandomNumberGenerator) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var phase := rng.randf() * TAU
	for i in count:
		var a := phase + TAU * float(i) / float(count)
		var r := rng.randf_range(r_min, r_max)
		out.append(Vector3(cos(a) * r, 0.0, sin(a) * r))
	return out


## Festival lantern town: cream walls, jade roofs with red trim, a fountain, lanterns and banners.
static func _wickwater(root: Node3D, rng: RandomNumberGenerator, radius: float) -> void:
	_kit(root, TOWN, "fountain-round", Vector3.ZERO, 0.0, 4.0)
	for p in _ring_spots(7, radius * 0.5, radius * 0.72, rng):
		var yaw := atan2(-p.x, -p.z)
		_house(root, p, Vector3(rng.randf_range(5.5, 7.5), rng.randf_range(3.6, 5.0), rng.randf_range(4.5, 6.0)), yaw,
				Color(0.93, 0.86, 0.72), Color(0.25, 0.62, 0.52), Color(0.78, 0.18, 0.16), rng.randf_range(2.6, 3.6))
	for p in _ring_spots(8, radius * 0.3, radius * 0.4, rng):
		_kit(root, TOWN, "lantern", p, 0.0, 2.6)
		_box(root, Vector3(0.7, 0.7, 0.7), p + Vector3(0, 4.4, 0), Color(1.0, 0.72, 0.3), 0.0, 1.6)


## Bayou stilt village: crooked brown shacks on posts, boardwalks, green lamps.
static func _tidesend(root: Node3D, rng: RandomNumberGenerator, radius: float) -> void:
	var plank := Color(0.46, 0.34, 0.22)
	for p in _ring_spots(6, radius * 0.4, radius * 0.7, rng):
		var yaw := atan2(-p.x, -p.z) + rng.randf_range(-0.3, 0.3)
		var size := Vector3(rng.randf_range(4.5, 6.0), rng.randf_range(3.0, 3.8), rng.randf_range(4.0, 5.2))
		var holder := Node3D.new()
		holder.position = p
		holder.rotation.y = yaw
		root.add_child(holder)
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				_post(holder, Vector3(sx * size.x * 0.42, 0, sz * size.z * 0.42), 1.9, 0.18, Color(0.28, 0.2, 0.14))
		_box(holder, Vector3(size.x + 0.8, 0.25, size.z + 0.8), Vector3(0, 1.8, 0), plank.darkened(0.2))
		_box(holder, size, Vector3(0, 2.0, 0), plank)
		_gable(holder, size.x + 1.0, size.z + 1.0, 1.5, Vector3(0, 2.0 + size.y, 0), Color(0.52, 0.36, 0.26))
		_box(holder, Vector3(0.9, 1.7, 0.2), Vector3(0, 2.0, size.z * 0.5 + 0.02), plank.darkened(0.5))
		_box(holder, Vector3(0.6, 0.6, 0.2), Vector3(size.x * 0.25, 3.3, size.z * 0.5 + 0.02), Color(0.7, 1.0, 0.7), 0.0, 1.2)
		_box(root, Vector3(1.4, 0.2, p.length() - 3.0), Vector3(p.x * 0.5, 1.7, p.z * 0.5), plank.lightened(0.1), -atan2(p.x, p.z) + PI)
	for p in _ring_spots(5, radius * 0.25, radius * 0.9, rng):
		_post(root, p, 3.2, 0.14, Color(0.28, 0.2, 0.14))
		_box(root, Vector3(0.5, 0.5, 0.5), p + Vector3(0, 3.2, 0), Color(0.6, 1.0, 0.7), 0.0, 1.4)


## Garden village: cream cottages, steep green roofs, brick chimneys, hedges and fences.
static func _tendwell(root: Node3D, rng: RandomNumberGenerator, radius: float) -> void:
	for p in _ring_spots(7, radius * 0.45, radius * 0.7, rng):
		var yaw := atan2(-p.x, -p.z)
		var size := Vector3(rng.randf_range(5.0, 6.5), rng.randf_range(3.4, 4.2), rng.randf_range(4.5, 5.5))
		_house(root, p, size, yaw, Color(0.96, 0.91, 0.80), Color(0.34, 0.55, 0.30), Color(0.66, 0.50, 0.34), rng.randf_range(4.0, 5.2))
		var c := Node3D.new()
		c.position = p
		c.rotation.y = yaw
		root.add_child(c)
		_box(c, Vector3(0.8, 2.4, 0.8), Vector3(size.x * 0.25, size.y + 1.4, 0), Color(0.62, 0.30, 0.22))
	# A low hedge round the village, with gaps for the two gates.
	for i in 18:
		var a := TAU * float(i) / 18.0
		if int(i) % 3 == 0:
			continue
		_box(root, Vector3(radius * 0.32, 1.1, 1.3), Vector3(cos(a), 0, sin(a)) * radius * 0.93, Color(0.22, 0.46, 0.18), -a + PI * 0.5)
	for p in _ring_spots(4, radius * 0.1, radius * 0.25, rng):
		_box(root, Vector3(1.3, 0.9, 1.3), p, Color(0.88, 0.68, 0.2))


## Drowned ruins: broken slate walls, a stub tower, an arch, an obelisk, a faint violet glow.
static func _lowmere(root: Node3D, rng: RandomNumberGenerator, radius: float) -> void:
	var slate := Color(0.42, 0.44, 0.50)
	for p in _ring_spots(9, radius * 0.35, radius * 0.8, rng):
		var yaw := atan2(-p.x, -p.z) + rng.randf_range(-0.5, 0.5)
		_box(root, Vector3(rng.randf_range(4.0, 7.0), rng.randf_range(1.2, 4.5), 0.9), p, slate.lerp(Color(0.3, 0.33, 0.36), rng.randf()), yaw)
	_box(root, Vector3(4.0, 7.0, 4.0), Vector3(0, 0, 0), slate.darkened(0.15))
	_box(root, Vector3(4.6, 0.5, 4.6), Vector3(0, 7.0, 0), slate)
	for sx in [-1.0, 1.0]:
		_box(root, Vector3(1.0, 5.0, 1.0), Vector3(sx * 4.0, 0, 7.0), slate)
	_box(root, Vector3(9.0, 1.0, 1.0), Vector3(0, 5.0, 7.0), slate, 0.0)
	_kit(root, NATURE, "statue_obelisk", Vector3(-8, 0, -5), 0.0, 3.0)
	_box(root, Vector3(0.6, 0.6, 0.6), Vector3(-8, 8.2, -5), Color(0.62, 0.42, 0.85), 0.0, 1.8)


## The model for a landmark kind, in its own node, origin on the ground.
static func landmark(kind: String, scale_by: float) -> Node3D:
	var n := Node3D.new()
	match kind:
		"windmill":
			_kit(n, TOWN, "windmill", Vector3.ZERO, 0.0, 7.0 * scale_by)
		"rock_arch":
			_kit(n, NATURE, "rock_tallA", Vector3(-3.2 * scale_by, 0, 0), 0.4, 4.0 * scale_by)
			_kit(n, NATURE, "rock_tallC", Vector3(3.2 * scale_by, 0, 0), 2.0, 4.0 * scale_by)
			_kit(n, NATURE, "rock_largeB", Vector3(0, 5.0 * scale_by, 0), 0.8, 3.6 * scale_by)
		"ruin":
			var s := 2.6 * scale_by
			_kit(n, TOWN, "wall-corner", Vector3(-3 * s * 0.5, 0, -2 * s * 0.5), 0.0, s)
			_kit(n, TOWN, "wall", Vector3(0.3 * s, 0, -2 * s * 0.5), 0.0, s)
			_kit(n, TOWN, "wall-doorway-square", Vector3(-3 * s * 0.5, 0, 1.2 * s), PI * 0.5, s)
			_kit(n, TOWN, "pillar-wood", Vector3(2.2 * s, 0, 1.0 * s), 0.0, s)
			_kit(n, NATURE, "rock_smallA", Vector3(0.5 * s, 0, 0.8 * s), 1.0, s)
		"lone_tree":
			_kit(n, NATURE, "tree_oak", Vector3.ZERO, 0.0, 3.4 * scale_by)
		"shrine":
			_kit(n, NATURE, "path_stoneCircle", Vector3.ZERO, 0.0, 3.0 * scale_by)
			_kit(n, NATURE, "statue_obelisk", Vector3.ZERO, 0.0, 2.4 * scale_by)
			_kit(n, TOWN, "lantern", Vector3(2.4, 0, 1.0), 0.0, 2.2)
		"signpost":
			_kit(n, NATURE, "sign", Vector3.ZERO, 0.0, 2.6)
		_:
			_kit(n, NATURE, "stone_largeA", Vector3.ZERO, 0.0, 3.0)
	return n
