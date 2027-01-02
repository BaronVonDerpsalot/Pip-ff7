class_name TownGrass
extends Node3D
## Grass on a town's bare ground and reeds along its water: Wickwater's swaying tufts (grass_clump.gdshader), grown a cell at a time round
## Pip, so a town costs nothing to enter. Off every path, square and house. The grass parts round him.
## Each cell is worked out on another thread, from copies of what lies in it, and drawn twice: whole tufts near by, and further off the same
## blades as one triangle each. How thick and how far is the graphics tier's (Quality.grass, Quality.reach).

const CELL := 12.0
const REACH := 46.0          ## cells are grown this far round him, times Quality.reach
const FADE := Vector2(26.0, 36.0)
const WHOLE := 44.0          ## metres to a cell's middle beyond which its blades are one triangle each
const AT_ONCE := 3           ## cells being worked out at a time
const BLADES := 9
const TUFT := BLADES * 5     ## triangles in one near by
const FART_REACH := 7.0      ## metres an everyday fart lays it flat all round; a bigger one that much further
const FART_DOWN_S := 1.1     ## seconds it stays down before the first of it gets up
const FART_OVER_S := 7.5     ## and by when all of it has (stir_sulk in grass_stir.gdshaderinc)
const REEDS := Vector2(-1.4, 1.0)   ## how far inside the water's edge they stand

var ground: TownGround
var density := Quality.grass()   ## tufts a square metre where it is thick
var reach := REACH * Quality.reach()
var fade := FADE * Quality.reach()
var roots := PackedVector3Array()   ## where each tuft stands, kept only for a check (`remember`)
var remember := false
var _own := Rect2()          ## the drawn ground: none past it, where the next district lies
var _cells := {}             ## Vector2i -> [MultiMeshInstance3D ...]
var _growing := {}           ## Vector2i -> {task, made}: cells being worked out
var _meshes: Array[Mesh] = []       ## grass and reeds as seen near
var _far_meshes: Array[Mesh] = []   ## and far off
var _whole_at := Vector2.INF
var _patches := FastNoiseLite.new()
var blasts: Array[Vector4] = []   ## farts it is getting over: x, z, seconds since, metres


func _init(town: TownGround) -> void:
	ground = town
	_own = Rect2(-Vector2.ONE * TownGround.MARGIN, town.size + Vector2.ONE * TownGround.MARGIN * 2.0)
	name = "TownGrass"
	add_to_group(FluidFartCloud.FELT)
	_patches.frequency = 0.045
	_patches.seed = 5
	for k in 2:
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/grass_clump.gdshader")
		m.set_shader_parameter("fade_start", fade.x)
		m.set_shader_parameter("fade_end", fade.y)
		m.set_shader_parameter("bends", 1.0)
		m.set_shader_parameter("color_base", [Color("56694a"), Color("5f6b3c")][k])
		m.set_shader_parameter("color_tip", [Color("8fa45f"), Color("b3a56c")][k])
		m.set_shader_parameter("gust_light", 0.2)
		m.set_shader_parameter("blown_light", 0.5)
		_meshes.append(_tuft(k + 1, m, 3))
		_far_meshes.append(_tuft(k + 1, m, 1))


## Nine leaning blades, each in `steps` pieces. UV.y runs from 1 at the root to 0 at the tip, as the shader wants.
func _tuft(seed_: int, mat: Material, steps: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in BLADES:
		var at := Vector3(rng.randf_range(-0.22, 0.22), 0.0, rng.randf_range(-0.22, 0.22))
		var yaw := Basis(Vector3.UP, rng.randf() * TAU)
		var h := rng.randf_range(0.26, 0.52)
		var lean := yaw * Vector3(0, 0, rng.randf_range(0.05, 0.2))
		for r in steps:
			var q: Array[Array] = []
			for y: int in [r, r + 1]:
				var f := y / float(steps)
				for x: float in [-0.5, 0.5]:
					q.append([at + yaw * Vector3(x * 0.1 * (1.0 - f), 0, 0) + Vector3(0, f * h, 0) + lean * f * f, Vector2(x + 0.5, 1.0 - f)])
			for k: int in ([0, 2, 1] if r == steps - 1 else [0, 2, 1, 1, 2, 3]):   # the last piece ends in a point
				st.set_uv(q[k][1])
				st.set_normal(Vector3.UP)
				st.add_vertex(q[k][0])
	st.index()
	st.set_material(mat)
	return st.commit()


func set_density(to: float) -> void:
	density = to
	_settle()
	for key: Vector2i in _cells:
		for mmi: Node in _cells[key]:
			mmi.queue_free()
	_cells.clear()
	_whole_at = Vector2.INF


## Lets whatever is being worked out finish, and forgets it.
func _settle() -> void:
	for key: Vector2i in _growing:
		WorkerThreadPool.wait_for_task_completion(_growing[key]["task"])
	_growing.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_settle()


## A fart at `at` in the world lays the grass flat in a ring that rolls out from him. None on Low.
func fart_felt(at: Vector3, size: float) -> void:
	if not can_process() or density <= 0.0 or Quality.current() == Quality.Tier.LOW:
		return
	if blasts.size() >= GrassStir.BLASTS:
		blasts.pop_front()
	blasts.append(Vector4(at.x, at.z, 0.0, FART_REACH * size))


func _process(delta: float) -> void:
	for i in blasts.size():
		blasts[i].z += delta
	while not blasts.is_empty() and blasts[0].z > FART_OVER_S:
		blasts.pop_front()


## Grows what is missing round `at`, a cell or so a frame, and bends the grass out of his way. A `budget` (microseconds) of a tenth of a second
## or more waits for it.
func tick(at: Vector2, budget := 1500) -> void:
	var far := 1.2
	var where := PackedVector4Array()
	var ways := PackedVector4Array()
	for b in blasts:
		far = maxf(far, at.distance_to(Vector2(b.x, b.y)) + b.w)
		where.append(Vector4(b.x, b.y, b.z, 1.0))
		ways.append(Vector4(0.0, 0.0, b.w, FART_DOWN_S))
	where.resize(GrassStir.BLASTS)
	ways.resize(GrassStir.BLASTS)
	for mesh in _meshes:
		var m := mesh.surface_get_material(0) as ShaderMaterial
		m.set_shader_parameter("stir", Vector3(at.x, at.y, far))
		m.set_shader_parameter("stir_blast_count", blasts.size())
		m.set_shader_parameter("stir_blasts", where)
		m.set_shader_parameter("stir_ways", ways)
		m.set_shader_parameter("stir_steps", PackedVector4Array([Vector4(at.x, at.y, 1.0, 1.1), Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO,
				Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]))
		m.set_shader_parameter("stir_step_count", 1)
	if density <= 0.0:
		return
	var until := Time.get_ticks_usec() + budget
	while true:
		while _growing.size() < AT_ONCE and _begin(at):
			pass
		if _growing.is_empty():
			return
		for key: Vector2i in _growing.keys():
			if budget >= 100000 or WorkerThreadPool.is_task_completed(_growing[key]["task"]):
				_plant(key)
				if Time.get_ticks_usec() >= until:
					return
		if budget < 100000:
			return


## Is it all there, at least as far as `within`?
func grown(at: Vector2, within := INF) -> bool:
	if density <= 0.0:
		return true
	if _growing.keys().any(func(key: Vector2i) -> bool: return ((Vector2(key) + Vector2(0.5, 0.5)) * CELL).distance_to(at) < within):
		return false
	return _next(at, minf(within, reach)) == Vector2i.MAX


## The nearest cell with nothing in it yet.
func _next(at: Vector2, within: float) -> Vector2i:
	var best := Vector2i.MAX
	var near := within
	var here := Vector2i((at / CELL).floor())
	var n := ceili(within / CELL)
	for x in range(-n, n + 1):
		for y in range(-n, n + 1):
			var key := here + Vector2i(x, y)
			var d := ((Vector2(key) + Vector2(0.5, 0.5)) * CELL).distance_to(at)
			if d < near and not _cells.has(key) and not _growing.has(key) and _own.intersects(Rect2(Vector2(key) * CELL, Vector2(CELL, CELL))):
				near = d
				best = key
	return best


func _begin(at: Vector2) -> bool:
	var key := _next(at, reach) if at != _whole_at else Vector2i.MAX   # he hasn't moved since nothing was missing
	if key == Vector2i.MAX:
		_whole_at = at
		return false
	# copies, because the town goes on changing while the other thread reads: the floating paths move, and houses are added
	var box := Rect2(Vector2(key) * CELL, Vector2(CELL, CELL))
	var ways: Array[Dictionary] = []
	for w in ground.ways:
		if (w["box"] as Rect2).intersects(box):
			ways.append({"box": w["box"], "line": w["line"], "half": float(w["w"]) * 0.5 + 0.15})
	var houses: Array[PackedFloat32Array] = []
	var seen := {}
	for x in range(floori(box.position.x / 8.0), floori(box.end.x / 8.0) + 1):
		for y in range(floori(box.position.y / 8.0), floori(box.end.y / 8.0) + 1):
			for i: int in ground._bins.get(Vector2i(x, y), PackedInt32Array()):
				if not seen.has(i):
					seen[i] = true
					var h := ground.houses[i]
					houses.append(PackedFloat32Array([h["c"].x, h["c"].y, -float(h["a"]), float(h["w"]) * 0.5 + 0.15, float(h["d"]) * 0.5 + 0.15]))
	var made := {"grass": PackedFloat32Array(), "reeds": PackedFloat32Array()}
	# high priority: the others share few threads (one, on four cores), and queued there behind a district being built next door, which can be
	# waiting for the main thread, `_settle` waited for ever and the game hung on leaving (2026-12-30)
	_growing[key] = {"made": made, "task": WorkerThreadPool.add_task(_grow.bind(key, density, ways, houses, made), true)}
	return true


## On another thread: where each tuft of a cell stands, as a MultiMesh wants it. It reads only what a town never changes once it is built.
func _grow(key: Vector2i, thick: float, ways: Array[Dictionary], houses: Array[PackedFloat32Array], made: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var from := Vector2(key) * CELL
	var out: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
	for i in int(thick * CELL * CELL):
		var p := from + Vector2(rng.randf(), rng.randf()) * CELL
		var chance := rng.randf()
		if not _own.has_point(p):
			continue
		if ground.nebula_at(p) > -0.25 - 0.5 * chance:
			continue
		var wet := ground.water_at(p)
		var reeds := wet > REEDS.x and wet < REEDS.y
		if not reeds and (wet >= REEDS.y or chance > 0.35 + 0.65 * smoothstep(-0.25, 0.15, _patches.get_noise_2dv(p))):
			continue
		if reeds and chance > (0.3 + 0.7 * smoothstep(-0.1, 0.1, _patches.get_noise_2dv(p * 1.7))) * minf(1.0, 4.5 / thick):   # a bank of reeds is thick enough
			continue
		if ground.gravel_at(p) > -0.35 + chance * 0.5 or ground.beach(p) > -0.6 - chance or ground.bare(p) or ground.space_at(p) >= 0 or _built(p, ways, houses) or _mown(p, chance):
			continue
		var big := rng.randf_range(1.5, 2.4) if reeds else rng.randf_range(0.7, 1.2)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(minf(big, 1.2), big, minf(big, 1.2)))
		out[1 if reeds else 0].append_array([b.x.x, b.y.x, b.z.x, p.x - from.x, b.x.y, b.y.y, b.z.y, ground.top(p), b.x.z, b.y.z, b.z.z, p.y - from.y])
	made["grass"] = out[0]
	made["reeds"] = out[1]


## On a path or under a house, by the copies.
func _built(p: Vector2, ways: Array[Dictionary], houses: Array[PackedFloat32Array]) -> bool:
	for h in houses:
		var q := (p - Vector2(h[0], h[1])).rotated(h[2])
		if absf(q.x) < h[3] and absf(q.y) < h[4]:
			return true
	for w in ways:
		if not (w["box"] as Rect2).has_point(p):
			continue
		var line: PackedVector2Array = w["line"]
		var half: float = w["half"]
		for i in line.size() - 1:
			if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])) <= half * half:
				return true
	return false


## Trodden short round somebody's stall, with a ragged edge.
func _mown(p: Vector2, chance: float) -> bool:
	for m in ground.mown:
		if p.distance_to(Vector2(m.x, m.y)) < m.z * (0.75 + 0.25 * chance):
			return true
	return false


## A cell that has been worked out, into the ground.
func _plant(key: Vector2i) -> void:
	WorkerThreadPool.wait_for_task_completion(_growing[key]["task"])
	var what: Dictionary = _growing[key]["made"]
	_growing.erase(key)
	var from := Vector2(key) * CELL
	var made: Array[MultiMeshInstance3D] = []
	for k in 2:
		var at: PackedFloat32Array = what[["grass", "reeds"][k]]
		if at.is_empty():
			continue
		if remember:
			for i in range(0, at.size(), 12):
				roots.append(Vector3(at[i + 3] + from.x, at[i + 7], at[i + 11] + from.y))
		for far: bool in [false, true]:
			if far and fade.y + CELL * 0.75 <= WHOLE:
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = _far_meshes[k] if far else _meshes[k]
			mm.instance_count = at.size() / 12
			mm.buffer = at
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.position = Vector3(from.x, 0.0, from.y)
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.visibility_range_begin = WHOLE if far else 0.0
			mmi.visibility_range_end = fade.y + CELL * 0.75 if far else minf(WHOLE, fade.y + CELL * 0.75)
			mmi.set_meta("far", far)
			add_child(mmi)
			made.append(mmi)
	_cells[key] = made


func tufts() -> int:
	var n := 0
	for key: Vector2i in _cells:
		for mmi: MultiMeshInstance3D in _cells[key]:
			n += 0 if mmi.get_meta("far") else mmi.multimesh.instance_count
	return n


## About how many triangles of it are in view.
func in_view(cam: Camera3D) -> int:
	var n := 0
	for key: Vector2i in _cells:
		var mid := (Vector2(key) + Vector2(0.5, 0.5)) * CELL
		var at := Vector3(mid.x, TownGround.LAND, mid.y)
		var off := at.distance_to(cam.position)
		if off > fade.y + CELL * 0.75:
			continue
		var seen := false
		for q: Vector2 in [Vector2.ZERO, Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5)]:
			seen = seen or cam.is_position_in_frustum(at + Vector3(q.x, 0, q.y) * CELL)
		if seen:
			for mmi: MultiMeshInstance3D in _cells[key]:
				if bool(mmi.get_meta("far")) == (off > WHOLE):
					n += mmi.multimesh.instance_count * (BLADES if off > WHOLE else TUFT)
	return n
