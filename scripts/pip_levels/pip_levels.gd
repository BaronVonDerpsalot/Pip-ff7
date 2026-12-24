extends RefCounted
## Glitched (G1 to G4) and voxel (X1 to X4) copies of Pip's meshes, built at run time from pip_live.glb
## (THE-108). Bones and weights ride along, so his animations still play on every level. The levels are a
## stand-in for the Blender versions on the contact sheet, so the user can judge them in the game's own
## light; the chosen ones get exported as .glb afterwards.

const LEVELS: Array[String] = ["ORIG", "G1", "G2", "G3", "G4", "X1", "X2", "X3", "X4"]

## Glitch: grid a vertex snaps to (share of Pip's height), and how far a few vertices are thrown out.
const GLITCH := {
	"G1": {"grid": 1.0 / 90.0, "jitter": 0.004, "spike": 0.0, "flat": false},
	"G2": {"grid": 1.0 / 45.0, "jitter": 0.010, "spike": 0.0, "flat": true},
	"G3": {"grid": 1.0 / 22.0, "jitter": 0.030, "spike": 0.08, "flat": true},
	"G4": {"grid": 1.0 / 13.0, "jitter": 0.060, "spike": 0.30, "flat": true},
}
## Voxel: cells across Pip's height.
const VOXEL := {"X1": 56, "X2": 36, "X3": 24, "X4": 15}


static func is_level(id: String) -> bool:
	return id in LEVELS


## Returns the mesh for `level`, built from `src`. `height` is Pip's height in the mesh's own units.
static func build(src: Mesh, level: String, height: float) -> Mesh:
	if level == "ORIG":
		return src
	return joined(src, arrays_of(src).map(func(arrays: Array) -> Array: return shape(arrays, level, height)))


## The three steps of `build`, for making a level on another thread. Only `shape` may run there: the other two talk to the
## renderer, which answers on the main thread, so a main thread waiting for them would wait for ever.
static func arrays_of(src: Mesh) -> Array:
	return range(src.get_surface_count()).map(func(s: int) -> Array: return src.surface_get_arrays(s))


static func shape(arrays: Array, level: String, height: float) -> Array:
	if GLITCH.has(level):
		return _glitch(arrays, GLITCH[level], height)
	return _voxel(arrays, height / float(VOXEL[level])) if VOXEL.has(level) else []


static func joined(src: Mesh, surfaces: Array) -> Mesh:
	var out := ArrayMesh.new()
	for s in surfaces.size():
		var made: Array = surfaces[s]
		if made.is_empty():
			continue
		var flags := 0
		var bones: PackedInt32Array = made[ArrayMesh.ARRAY_BONES] if made[ArrayMesh.ARRAY_BONES] != null else PackedInt32Array()
		var count: int = (made[ArrayMesh.ARRAY_VERTEX] as PackedVector3Array).size()
		if count > 0 and bones.size() == count * 8:
			flags = Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made, [], {}, flags)
		out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(s))
	return out


static func _hash(p: Vector3) -> Vector3:
	var h := Vector3(
		sin(p.dot(Vector3(127.1, 311.7, 74.7))) * 43758.5453,
		sin(p.dot(Vector3(269.5, 183.3, 246.1))) * 43758.5453,
		sin(p.dot(Vector3(113.5, 271.9, 124.6))) * 43758.5453)
	return Vector3(h.x - floorf(h.x), h.y - floorf(h.y), h.z - floorf(h.z)) * 2.0 - Vector3.ONE


static func _glitch(a: Array, p: Dictionary, height: float) -> Array:
	var verts: PackedVector3Array = a[ArrayMesh.ARRAY_VERTEX]
	var grid: float = height * float(p["grid"])
	var jitter: float = height * float(p["jitter"])
	var spike: float = height * float(p["spike"])
	var moved := PackedVector3Array()
	moved.resize(verts.size())
	for i in verts.size():
		var v := verts[i]
		# Same position in, same position out, so UV seams don't tear (apart from on purpose).
		var snapped := Vector3(roundf(v.x / grid), roundf(v.y / grid), roundf(v.z / grid)) * grid
		var key := snapped / grid
		var r := _hash(key)
		var w := snapped + r * jitter
		if spike > 0.0 and absf(_hash(key + Vector3(7.0, 3.0, 1.0)).x) > 0.8:
			w += _hash(key + Vector3(2.0, 9.0, 5.0)) * spike
		moved[i] = w
	var out: Array = a.duplicate()
	out[ArrayMesh.ARRAY_VERTEX] = moved
	if p["flat"]:
		out = _unindex_flat(out)
	else:
		out[ArrayMesh.ARRAY_TANGENT] = null
	return out


## Unindexes the mesh and gives each triangle one flat normal, so wrecked faces catch the light separately.
static func _unindex_flat(a: Array) -> Array:
	var verts: PackedVector3Array = a[ArrayMesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[ArrayMesh.ARRAY_INDEX] if a[ArrayMesh.ARRAY_INDEX] != null else PackedInt32Array()
	if idx.is_empty():
		idx.resize(verts.size())
		for i in verts.size():
			idx[i] = i
	var uvs: PackedVector2Array = a[ArrayMesh.ARRAY_TEX_UV] if a[ArrayMesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var bones: PackedInt32Array = a[ArrayMesh.ARRAY_BONES] if a[ArrayMesh.ARRAY_BONES] != null else PackedInt32Array()
	var weights: PackedFloat32Array = a[ArrayMesh.ARRAY_WEIGHTS] if a[ArrayMesh.ARRAY_WEIGHTS] != null else PackedFloat32Array()
	var stride := 0 if verts.is_empty() else bones.size() / verts.size()
	var nv := PackedVector3Array()
	var nn := PackedVector3Array()
	var nu := PackedVector2Array()
	var nb := PackedInt32Array()
	var nw := PackedFloat32Array()
	for t in range(0, idx.size() - 2, 3):
		var n := (verts[idx[t + 1]] - verts[idx[t]]).cross(verts[idx[t + 2]] - verts[idx[t]]).normalized()
		for k in 3:
			var i := idx[t + k]
			nv.append(verts[i])
			nn.append(n)
			if not uvs.is_empty():
				nu.append(uvs[i])
			for j in stride:
				nb.append(bones[i * stride + j])
				nw.append(weights[i * stride + j])
	var out := []
	out.resize(ArrayMesh.ARRAY_MAX)
	out[ArrayMesh.ARRAY_VERTEX] = nv
	out[ArrayMesh.ARRAY_NORMAL] = nn
	if not nu.is_empty():
		out[ArrayMesh.ARRAY_TEX_UV] = nu
	if stride > 0:
		out[ArrayMesh.ARRAY_BONES] = nb
		out[ArrayMesh.ARRAY_WEIGHTS] = nw
	return out


const _FACES := [
	[Vector3i(1, 0, 0), [Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(1, 0, 1)]],
	[Vector3i(-1, 0, 0), [Vector3(0, 0, 1), Vector3(0, 1, 1), Vector3(0, 1, 0), Vector3(0, 0, 0)]],
	[Vector3i(0, 1, 0), [Vector3(0, 1, 0), Vector3(0, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, 0)]],
	[Vector3i(0, -1, 0), [Vector3(0, 0, 1), Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1)]],
	[Vector3i(0, 0, 1), [Vector3(1, 0, 1), Vector3(1, 1, 1), Vector3(0, 1, 1), Vector3(0, 0, 1)]],
	[Vector3i(0, 0, -1), [Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 0, 0)]],
]


## Cells and faces of the last voxel build, for the probe.
static func voxel_report(src: Mesh, level: String, height: float) -> Dictionary:
	var rep := {"cells": 0, "open_cells": 0, "non_cube_faces": 0, "bad_quads": 0}
	var cell := height / float(VOXEL[level])
	for sidx in src.get_surface_count():
		var made := _voxel(src.surface_get_arrays(sidx), cell)
		if made.is_empty():
			continue
		var v: PackedVector3Array = made[ArrayMesh.ARRAY_VERTEX]
		var n: PackedVector3Array = made[ArrayMesh.ARRAY_NORMAL]
		var b: PackedInt32Array = made[ArrayMesh.ARRAY_BONES] if made[ArrayMesh.ARRAY_BONES] != null else PackedInt32Array()
		var stride := 0 if v.is_empty() else b.size() / v.size()
		# The mesh knows its own cell size (small parts use finer cells): recover it from the first quad's edge.
		var edge := v[0].distance_to(v[1]) if v.size() > 1 else cell
		var faces := {}  # cell Vector3i -> {dir Vector3i: signature}
		for q in range(0, v.size() - 3, 4):
			var d := Vector3i(n[q].round())
			var centre := (v[q] + v[q + 1] + v[q + 2] + v[q + 3]) * 0.25
			var e1 := v[q].distance_to(v[q + 1])
			var e2 := v[q + 1].distance_to(v[q + 2])
			var same_normal := n[q] == n[q + 1] and n[q] == n[q + 2] and n[q] == n[q + 3]
			if not same_normal or absf(e1 - edge) > edge * 0.01 or absf(e2 - edge) > edge * 0.01 or absf(n[q].length() - 1.0) > 0.01:
				rep["bad_quads"] += 1
			var ck := Vector3i(((centre - Vector3(d) * edge * 0.5) / edge).floor())
			var sg := ""
			var w: PackedFloat32Array = made[ArrayMesh.ARRAY_WEIGHTS] if stride > 0 else PackedFloat32Array()
			for j in stride:
				sg += "%d:%.3f," % [b[q * stride + j], w[q * stride + j]]
			if not faces.has(ck):
				faces[ck] = {}
			faces[ck][d] = sg
		rep["cells"] += faces.size()
		for ck: Vector3i in faces:
			var fd: Dictionary = faces[ck]
			var sg0: String = fd.values()[0]
			for f in _FACES:
				var d: Vector3i = f[0]
				if fd.has(d):
					continue
				# A missing face must be hidden by a neighbour cube that moves with this one.
				# (A neighbour with no quads at all is buried inside Pip and moves with it by construction.)
				var ok := true
				if faces.has(ck + d):
					var other: Dictionary = faces[ck + d]
					ok = other.values()[0] == sg0
				# All six faces of one cube must carry the same bones, or the cube would tear apart in motion.
				for sgv: String in fd.values():
					if sgv != sg0:
						ok = false
				if not ok:
					rep["non_cube_faces"] += 1
					rep["open_cells"] += 1
					break
	return rep


static func _voxel(a: Array, cell_in: float) -> Array:
	var verts: PackedVector3Array = a[ArrayMesh.ARRAY_VERTEX]
	if verts.is_empty():
		return []
	var idx: PackedInt32Array = a[ArrayMesh.ARRAY_INDEX] if a[ArrayMesh.ARRAY_INDEX] != null else PackedInt32Array()
	if idx.is_empty():
		idx.resize(verts.size())
		for i in verts.size():
			idx[i] = i
	var uvs: PackedVector2Array = a[ArrayMesh.ARRAY_TEX_UV] if a[ArrayMesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var bones: PackedInt32Array = a[ArrayMesh.ARRAY_BONES] if a[ArrayMesh.ARRAY_BONES] != null else PackedInt32Array()
	var weights: PackedFloat32Array = a[ArrayMesh.ARRAY_WEIGHTS] if a[ArrayMesh.ARRAY_WEIGHTS] != null else PackedFloat32Array()
	var stride := bones.size() / verts.size()
	# Small parts (the eyes) get finer cells so they still read as something.
	var lo := verts[0]
	var hi := verts[0]
	for v in verts:
		lo = lo.min(v)
		hi = hi.max(v)
	var cell := minf(cell_in, (hi - lo).length() / 6.0)
	var cells := {}  # Vector3i -> [uv, nearest vertex index]
	for t in range(0, idx.size() - 2, 3):
		var i0 := idx[t]
		var i1 := idx[t + 1]
		var i2 := idx[t + 2]
		var v0 := verts[i0]
		var v1 := verts[i1]
		var v2 := verts[i2]
		var area := (v1 - v0).cross(v2 - v0).length() * 0.5
		var nrm := (v1 - v0).cross(v2 - v0).normalized()
		var steps := clampi(int(ceil(sqrt(area) / (cell * 0.3))) + 1, 1, 24)
		for ui in steps + 1:
			for vi in steps + 1 - ui:
				var bu := float(ui) / steps
				var bv := float(vi) / steps
				var bw := 1.0 - bu - bv
				var pt := v0 * bw + v1 * bu + v2 * bv
				var key := Vector3i(floori(pt.x / cell), floori(pt.y / cell), floori(pt.z / cell))
				var list: Array = cells.get(key, [])
				if list.size() >= 8:
					continue
				var near := i0 if bw >= bu and bw >= bv else (i1 if bu >= bv else i2)
				var uv := Vector2.ZERO
				if not uvs.is_empty():
					uv = uvs[i0] * bw + uvs[i1] * bu + uvs[i2] * bv
				list.append([uv, near, nrm])
				cells[key] = list
	_fill_solid(cells)
	var nv := PackedVector3Array()
	var nn := PackedVector3Array()
	var nu := PackedVector2Array()
	var nb := PackedInt32Array()
	var nw := PackedFloat32Array()
	var ni := PackedInt32Array()
	# A face is hidden only when the cube behind it moves exactly with this one (same bones and weights).
	# Where they differ, both cubes keep that face, so animating Pip never opens a gap or leaves a lone panel.
	var sig := {}
	for key: Vector3i in cells:
		var near: int = (cells[key] as Array)[0][1]
		var sg := PackedStringArray()
		for j in stride:
			sg.append("%d:%.3f" % [bones[near * stride + j], weights[near * stride + j]])
		sig[key] = ",".join(sg)
	for key: Vector3i in cells:
		var cands: Array = cells[key]
		for f in _FACES:
			var dir: Vector3i = f[0]
			if cells.has(key + dir) and sig[key + dir] == sig[key]:
				continue
			# Colour this face from the surface sample that faces the same way, not from an inner wall.
			var info: Array = cands[0]
			var best := -2.0
			for c: Array in cands:
				var d := (c[2] as Vector3).dot(Vector3(dir))
				if d > best:
					best = d
					info = c
			var base := nv.size()
			for corner: Vector3 in f[1]:
				nv.append((Vector3(key) + corner) * cell)
				nn.append(Vector3(dir))
				nu.append(info[0])
				# Colour from the outward-facing sample, but bones from the cell's own first sample, so all six faces
				# move as one rigid cube.
				var rigid: int = (cands[0] as Array)[1]
				for j in stride:
					nb.append(bones[rigid * stride + j])
					nw.append(weights[rigid * stride + j])
			ni.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
	var out := []
	out.resize(ArrayMesh.ARRAY_MAX)
	out[ArrayMesh.ARRAY_VERTEX] = nv
	out[ArrayMesh.ARRAY_NORMAL] = nn
	out[ArrayMesh.ARRAY_TEX_UV] = nu
	if stride > 0:
		out[ArrayMesh.ARRAY_BONES] = nb
		out[ArrayMesh.ARRAY_WEIGHTS] = nw
	out[ArrayMesh.ARRAY_INDEX] = ni
	return out


const _DIRS: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]


## Makes the voxel shell solid: every cell the outside can't reach joins `cells`, taking the colour and bone
## weights of the nearest shell cell. Gaps the surface sampling left then close up, so no one looks through
## Pip into his empty insides.
static func _fill_solid(cells: Dictionary) -> void:
	var lo := Vector3i(1 << 30, 1 << 30, 1 << 30)
	var hi := Vector3i(-(1 << 30), -(1 << 30), -(1 << 30))
	for k: Vector3i in cells:
		lo = Vector3i(mini(lo.x, k.x), mini(lo.y, k.y), mini(lo.z, k.z))
		hi = Vector3i(maxi(hi.x, k.x), maxi(hi.y, k.y), maxi(hi.z, k.z))
	lo -= Vector3i.ONE
	hi += Vector3i.ONE
	var outside := {lo: true}
	var queue: Array[Vector3i] = [lo]
	var qi := 0
	while qi < queue.size():
		var c := queue[qi]
		qi += 1
		for d in _DIRS:
			var n := c + d
			if n.x < lo.x or n.y < lo.y or n.z < lo.z or n.x > hi.x or n.y > hi.y or n.z > hi.z:
				continue
			if outside.has(n) or cells.has(n):
				continue
			outside[n] = true
			queue.append(n)
	# Everything else that is empty is inside: take it from the nearest shell cell, layer by layer.
	var frontier: Array[Vector3i] = []
	for k: Vector3i in cells:
		frontier.append(k)
	while not frontier.is_empty():
		var next: Array[Vector3i] = []
		for c in frontier:
			for d in _DIRS:
				var n := c + d
				if n.x < lo.x or n.y < lo.y or n.z < lo.z or n.x > hi.x or n.y > hi.y or n.z > hi.z:
					continue
				if outside.has(n) or cells.has(n):
					continue
				cells[n] = cells[c]
				next.append(n)
		frontier = next
