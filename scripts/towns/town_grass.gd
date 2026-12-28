class_name TownGrass
extends Node3D
## Grass on a town's bare ground and reeds along its water: Wickwater's swaying tufts (grass_clump.gdshader), grown a cell at a time round
## Pip, so a town costs nothing to enter. Off every path, square and house. The grass parts round him.

const CELL := 12.0
const REACH := 46.0          ## cells are grown this far round him
const FADE := Vector2(26.0, 36.0)
const BLADES := 9
const TUFT := BLADES * 6     ## triangles in one
const REEDS := Vector2(-1.4, 1.0)   ## how far inside the water's edge they stand

var ground: TownGround
var density := 3.0           ## tufts a square metre where it is thick
var roots := PackedVector3Array()   ## where each tuft stands, kept only for a check (`remember`)
var remember := false
var _own := Rect2()          ## the drawn ground: none past it, where the next district lies
var _cells := {}             ## Vector2i -> [MultiMeshInstance3D ...]
var _growing := {}           ## the cell being grown: {key, rng, left, ways, grass, reeds}
var _meshes: Array[Mesh] = []
var _patches := FastNoiseLite.new()


func _init(town: TownGround) -> void:
	ground = town
	_own = Rect2(-Vector2.ONE * TownGround.MARGIN, town.size + Vector2.ONE * TownGround.MARGIN * 2.0)
	name = "TownGrass"
	_patches.frequency = 0.045
	_patches.seed = 5
	for k in 2:
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/grass_clump.gdshader")
		m.set_shader_parameter("fade_start", FADE.x)
		m.set_shader_parameter("fade_end", FADE.y)
		m.set_shader_parameter("bends", 1.0)
		m.set_shader_parameter("color_base", [Color("56694a"), Color("5f6b3c")][k])
		m.set_shader_parameter("color_tip", [Color("8fa45f"), Color("b3a56c")][k])
		m.set_shader_parameter("gust_light", 0.2)
		_meshes.append(_tuft(k + 1, m))


## Nine leaning blades. UV.y runs from 1 at the root to 0 at the tip, as the shader wants.
func _tuft(seed_: int, mat: Material) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in BLADES:
		var at := Vector3(rng.randf_range(-0.22, 0.22), 0.0, rng.randf_range(-0.22, 0.22))
		var yaw := Basis(Vector3.UP, rng.randf() * TAU)
		var h := rng.randf_range(0.26, 0.52)
		var lean := yaw * Vector3(0, 0, rng.randf_range(0.05, 0.2))
		for r in 3:
			var q: Array[Array] = []
			for y: int in [r, r + 1]:
				var f := y / 3.0
				for x: float in [-0.5, 0.5]:
					q.append([at + yaw * Vector3(x * 0.1 * (1.0 - f), 0, 0) + Vector3(0, f * h, 0) + lean * f * f, Vector2(x + 0.5, 1.0 - f)])
			for k: int in [0, 2, 1, 1, 2, 3]:
				st.set_uv(q[k][1])
				st.set_normal(Vector3.UP)
				st.add_vertex(q[k][0])
	st.set_material(mat)
	return st.commit()


func set_density(to: float) -> void:
	density = to
	_growing = {}
	for key: Vector2i in _cells:
		for mmi: Node in _cells[key]:
			mmi.queue_free()
	_cells.clear()


## Grows what is missing round `at` for at most `budget` microseconds, and bends the grass out of his way.
func tick(at: Vector2, budget := 1500) -> void:
	for mesh in _meshes:
		var m := mesh.surface_get_material(0) as ShaderMaterial
		m.set_shader_parameter("stir", Vector3(at.x, at.y, 1.2))
		m.set_shader_parameter("stir_steps", PackedVector4Array([Vector4(at.x, at.y, 1.0, 1.1), Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO,
				Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]))
		m.set_shader_parameter("stir_step_count", 1)
	if density <= 0.0:
		return
	var until := Time.get_ticks_usec() + budget
	while Time.get_ticks_usec() < until:
		if _growing.is_empty() and not _begin(at):
			return
		_grow()


func grown(at: Vector2) -> bool:
	return density <= 0.0 or (_growing.is_empty() and not _begin(at, false))


func _begin(at: Vector2, really := true) -> bool:
	var best := Vector2i.MAX
	var near := REACH
	var here := Vector2i((at / CELL).floor())
	var n := ceili(REACH / CELL)
	for x in range(-n, n + 1):
		for y in range(-n, n + 1):
			var key := here + Vector2i(x, y)
			var d := ((Vector2(key) + Vector2(0.5, 0.5)) * CELL).distance_to(at)
			if d < near and not _cells.has(key) and _own.intersects(Rect2(Vector2(key) * CELL, Vector2(CELL, CELL))):
				near = d
				best = key
	if best == Vector2i.MAX:
		return false
	if really:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(best)
		var box := Rect2(Vector2(best) * CELL, Vector2(CELL, CELL))
		_growing = {"key": best, "rng": rng, "left": int(density * CELL * CELL), "grass": [], "reeds": [],
				"ways": ground.ways.filter(func(w: Dictionary) -> bool: return (w["box"] as Rect2).intersects(box))}
	return true


## A dozen more tufts of the cell in hand, or, when it has them all, the cell itself.
func _grow() -> void:
	var key: Vector2i = _growing["key"]
	var rng: RandomNumberGenerator = _growing["rng"]
	var from := Vector2(key) * CELL
	for i in mini(12, _growing["left"]):
		_growing["left"] = int(_growing["left"]) - 1
		var p := from + Vector2(rng.randf(), rng.randf()) * CELL
		var chance := rng.randf()
		if not _own.has_point(p):
			continue
		var wet := ground.water_at(p)
		var reeds := wet > REEDS.x and wet < REEDS.y
		if not reeds and (wet >= REEDS.y or chance > 0.35 + 0.65 * smoothstep(-0.25, 0.15, _patches.get_noise_2dv(p))):
			continue
		if reeds and chance > 0.3 + 0.7 * smoothstep(-0.1, 0.1, _patches.get_noise_2dv(p * 1.7)):
			continue
		if ground.bare(p) or ground.house_at(p, 0.15) >= 0 or ground.space_at(p) >= 0 or (_growing["ways"] as Array).any(func(w: Dictionary) -> bool: return ground.deck(w, p, -0.15) > -INF):
			continue
		var big := rng.randf_range(1.5, 2.4) if reeds else rng.randf_range(0.7, 1.2)
		var turn := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(minf(big, 1.2), big, minf(big, 1.2)))
		if remember:
			roots.append(Vector3(p.x, ground.top(p), p.y))
		(_growing["reeds" if reeds else "grass"] as Array).append(Transform3D(turn, Vector3(p.x - from.x, ground.top(p), p.y - from.y)))
	if int(_growing["left"]) > 0:
		return
	var made: Array[MultiMeshInstance3D] = []
	for k in 2:
		var at: Array = _growing[["grass", "reeds"][k]]
		if at.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _meshes[k]
		mm.instance_count = at.size()
		for i in at.size():
			mm.set_instance_transform(i, at[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.position = Vector3(from.x, 0.0, from.y)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = FADE.y + CELL * 0.75
		add_child(mmi)
		made.append(mmi)
	_cells[key] = made
	_growing = {}


func tufts() -> int:
	var n := 0
	for key: Vector2i in _cells:
		for mmi: MultiMeshInstance3D in _cells[key]:
			n += mmi.multimesh.instance_count
	return n


## About how many triangles of it are in view.
func in_view(cam: Camera3D) -> int:
	var n := 0
	for key: Vector2i in _cells:
		var mid := (Vector2(key) + Vector2(0.5, 0.5)) * CELL
		var at := Vector3(mid.x, TownGround.LAND, mid.y)
		if at.distance_to(cam.position) > FADE.y + CELL * 0.75:
			continue
		var seen := false
		for q: Vector2 in [Vector2.ZERO, Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5)]:
			seen = seen or cam.is_position_in_frustum(at + Vector3(q.x, 0, q.y) * CELL)
		if seen:
			for mmi: MultiMeshInstance3D in _cells[key]:
				n += mmi.multimesh.instance_count * TUFT
	return n
