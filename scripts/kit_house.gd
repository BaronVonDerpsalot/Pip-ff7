class_name KitHouse
extends RefCounted
## A filler house put together from the free Quaternius Medieval Village MegaKit (CC0, assets/props_cc0/quaternius_village,
## credits in assets/props_cc0/LICENSES.md): 2 m wall pieces, corner posts, a gable roof and a chimney, merged into one
## mesh with four surfaces so the district builder can paint them with its toon fill and give the whole house one ink line.
## Surfaces: 0 plaster walls, 1 roof tiles, 2 timber, 3 stone (the chimney and door steps), 4 the dark
## inside seen through windows and the doorway, 5 the plaster gable ends that close the roof's open triangles. THE-218 (Reed Row trial).
## The house's front (door side) is local +z and its middle stands on y 0; width is `2 * cells_x` m and depth `2 * cells_z` m.

const DIR := "res://assets/props_cc0/quaternius_village/"
const STOREY := 3.0
const ROOFS := ["Roof_RoundTiles_4x6", "Roof_RoundTiles_6x6", "Roof_RoundTiles_6x8", "Roof_RoundTiles_6x10", "Roof_RoundTiles_8x8", "Roof_RoundTiles_8x10"]
const WINDOWS := ["Wall_Plaster_Window_Wide_Flat", "Wall_Plaster_Window_Wide_Round", "Wall_Plaster_Window_Thin_Round"]

static var _meshes: Dictionary = {}
static var _cache: Dictionary = {}
static var _chimneys: Dictionary = {}   # the same keys, where the chimney has one: the middle of its top, in the house's own frame
static var _filled: Dictionary = {}


## The top of the chimney of the house `build` makes from the same numbers, or Vector3.INF if it has none (or isn't built yet).
static func chimney_top(cells_x: int, cells_z: int, storeys: int, seed_: int) -> Vector3:
	return _chimneys.get("%d|%d|%d|%d" % [cells_x, cells_z, storeys, seed_], Vector3.INF)


## The merged mesh of one house. `seed_` picks windows, roof and chimney, so the same seed always builds the same house.
static func build(cells_x: int, cells_z: int, storeys: int, seed_: int) -> ArrayMesh:
	var key := "%d|%d|%d|%d" % [cells_x, cells_z, storeys, seed_]
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 7919 + cells_x * 31 + cells_z
	var sts: Array[SurfaceTool] = []
	for i in 6:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		sts.append(st)
	var w := cells_x * 2.0
	var d := cells_z * 2.0
	var wall_h := storeys * STOREY
	# four walls: yaw turns the piece's outside (+z) to face out of that side
	var door_cell := cells_x / 2
	for side in 4:
		var n_cells := cells_x if side % 2 == 0 else cells_z
		for k in n_cells:
			var along := -n_cells + 1.0 + 2.0 * k  # centre of cell k along the side
			for fl in storeys:
				var piece := "Wall_Plaster_Straight"
				if side == 0 and fl == 0 and k == door_cell:
					piece = "Wall_Plaster_Door_Round"
				elif side == 0 and (n_cells <= 2 or k != door_cell):
					piece = WINDOWS[rng.randi() % WINDOWS.size()] if (fl > 0 or k % 2 == 0) else "Wall_Plaster_Straight"
				elif side != 0 and k == n_cells / 2 and (fl > 0 or side != 2):
					piece = WINDOWS[rng.randi() % WINDOWS.size()]
				var xf := Transform3D.IDENTITY
				match side:
					0: xf = Transform3D(Basis.IDENTITY, Vector3(along, fl * STOREY, d / 2.0))
					1: xf = Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(w / 2.0, fl * STOREY, along))
					2: xf = Transform3D(Basis(Vector3.UP, deg_to_rad(180.0)), Vector3(-along, fl * STOREY, -d / 2.0))
					3: xf = Transform3D(Basis(Vector3.UP, deg_to_rad(-90.0)), Vector3(-w / 2.0, fl * STOREY, -along))
				_add(sts, piece, xf)
	# corner posts, one tall piece per storey
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			for fl in storeys:
				_add(sts, "Corner_ExteriorWide_Wood", Transform3D(Basis.IDENTITY, Vector3(sx * w / 2.0, fl * STOREY, sz * d / 2.0)))
	# the roof: nearest kit roof, stretched to cover the walls with a small overhang; the ridge runs front to back,
	# or side to side on every second seed
	var ridge_x := seed_ % 2 == 1
	var span := (d if ridge_x else w) + 1.4
	var run := (w if ridge_x else d) + 1.4
	var best := ""
	var best_cost := 1e9
	for r: String in ROOFS:
		var bb := _mesh_of(r).get_aabb()
		var cost := absf(bb.size.x - span) / span + absf(bb.size.z - run) / run
		if cost < best_cost:
			best_cost = cost
			best = r
	var rb := _mesh_of(best).get_aabb()
	var sc := Vector3(span / rb.size.x, (span / rb.size.x + run / rb.size.z) * 0.5, run / rb.size.z)
	var yaw := 90.0 if ridge_x else 0.0
	var rbasis := Basis(Vector3.UP, deg_to_rad(yaw)) * Basis.from_scale(sc)
	var roof_y := wall_h + 0.78 * sc.y * 0.5
	_add(sts, best, Transform3D(rbasis, Vector3(0, roof_y, 0)))
	# gable ends: the kit's roof is open at both ends, so close each triangle with plaster (its own surface, since a
	# SurfaceTool mixing the kit's vertices with hand-made ones drops the hand-made ones)
	var apex := roof_y + (rb.position.y + rb.size.y) * sc.y
	var gable_h := (apex - wall_h) * 0.8
	var gable_half := (w if not ridge_x else d) * 0.5 + 0.1
	var gable_at := (d if not ridge_x else w) * 0.5 + 0.1
	for end in [-1.0, 1.0]:
		var off: float = gable_at * end
		if ridge_x:
			_tri(sts[5], Vector3(off, wall_h - 0.1, -gable_half), Vector3(off, wall_h - 0.1, gable_half), Vector3(off, wall_h + gable_h, 0))
		else:
			_tri(sts[5], Vector3(-gable_half, wall_h - 0.1, off), Vector3(gable_half, wall_h - 0.1, off), Vector3(0, wall_h + gable_h, off))
	# the dark inside: a box just behind the plaster, normals out so windows and the doorway read as dark openings
	var iw := w - 0.5
	var idp := d - 0.5
	_box_faces(sts[4], Vector3(iw, wall_h, idp))
	# a chimney on the roof, on the side away from the door
	if rng.randf() < 0.75:
		var cx := rng.randf_range(-0.28, 0.28) * w
		var at := Vector3(cx, wall_h + 1.2, -d * 0.18)
		_add(sts, "Prop_Chimney", Transform3D(Basis.IDENTITY, at))
		var pot := _mesh_of("Prop_Chimney").get_aabb()
		_chimneys[key] = at + Vector3(pot.get_center().x, pot.end.y, pot.get_center().z)
	var mesh := ArrayMesh.new()
	for st in sts:
		if _filled.get(st, false) or st == sts[4]:
			st.commit(mesh)
		else:
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _empty_arrays())
	_cache[key] = mesh
	return mesh


static func _mesh_of(piece: String) -> Mesh:
	if _meshes.has(piece):
		return _meshes[piece]
	var inst := (load(DIR + piece + ".glb") as PackedScene).instantiate()
	var found := inst.find_children("*", "MeshInstance3D", true, false)
	var m: Mesh = (found[0] as MeshInstance3D).mesh
	_meshes[piece] = m
	inst.free()
	return m


static func _add(sts: Array[SurfaceTool], piece: String, xf: Transform3D) -> void:
	var m := _mesh_of(piece)
	for i in m.get_surface_count():
		var mat_name := m.surface_get_material(i).resource_name if m.surface_get_material(i) != null else ""
		var cat := 0
		if mat_name.contains("RoundTiles"):
			cat = 1
		elif mat_name.contains("WoodTrim"):
			cat = 2
		elif mat_name.contains("Rock") or mat_name.contains("Brick"):
			cat = 3
		sts[cat].append_from(m, i, xf)
		_filled[sts[cat]] = true


static func _empty_arrays() -> Array:
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP])
	return a


static func _box_faces(st: SurfaceTool, size: Vector3) -> void:
	_filled[st] = true
	var h := size * 0.5
	var corners := [Vector3(-h.x, 0, -h.z), Vector3(h.x, 0, -h.z), Vector3(h.x, 0, h.z), Vector3(-h.x, 0, h.z)]
	for i in 4:
		var p0: Vector3 = corners[i]
		var p1: Vector3 = corners[(i + 1) % 4]
		var up := Vector3(0, size.y, 0)
		var nrm := (p1 - p0).cross(up).normalized()
		for v: Vector3 in [p0, p1, p1 + up, p0, p1 + up, p0 + up]:
			st.set_normal(nrm)
			st.add_vertex(v)


## A triangle seen from both sides (the roof hides its back, but the walls inside don't).
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	_filled[st] = true
	var nrm := (b - a).cross(c - a).normalized()
	for v: Vector3 in [a, b, c]:
		st.set_normal(nrm)
		st.add_vertex(v)
	for v: Vector3 in [a, c, b]:
		st.set_normal(-nrm)
		st.add_vertex(v)
