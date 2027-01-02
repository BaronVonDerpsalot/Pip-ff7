class_name TownPuddles
extends Node3D
## Puddles in a Tidesend town's lanes that hold the town upside down (THE-453, docs/recipes/puddles.md). They find their own places: flat spots in
## the streets and earth squares, clear of walls and of each other. All but one are a single draw that reads what is already on the screen, so the
## town isn't drawn twice. In the other, Pip's own reflection is a second late (TownLatePip). Nobody mentions it.

const PAINT := preload("res://scripts/towns/town_puddle.gdshader")
const APART := 20.0          ## metres between two
const LEVEL := 0.07          ## the most the ground under one may rise or fall
const PROUD := 0.03          ## the water lies this far over the lane
const RIM := 0.7             ## and its mesh goes this far past its edge, for the ragged lip and the wet earth round it
const ROUND := 28
const RINGS := 6
const TREAD := 0.34          ## seconds between the rings his steps leave

var spots: Array[Dictionary] = []   ## {at: Vector2, r: Vector2, turn, y}
var also: Array[Dictionary] = []    ## puddles somebody needs, {at, r, turn}, set before `prepare`
var late_spot := {}
var late: TownLatePip
var _keep: Array[Vector3] = []
var _meshes: Array[ArrayMesh] = []
var _ground: TownGround
var _town: Node3D
var _paint: ShaderMaterial
var _late_paint: ShaderMaterial
var _rings := PackedVector4Array()
var _next := 0
var _since := 0.0
var _clock := 0.0
var _was := Vector3.INF
var _sky: Variant
var _tier := -1


## `late_at` is where the late one lies. `keep` are places to leave dry: x, z and a radius.
func _init(town: Node3D, late_at: Vector2, keep: Array[Vector3] = []) -> void:
	name = "TownPuddles"
	_town = town
	_ground = town.get("ground")
	process_priority = 50   # after Pip and the camera have moved
	_rings.resize(RINGS)
	late_spot = {"at": late_at, "r": Vector2(2.4, 1.3), "turn": 0.2, "y": _ground.stand(late_at)}
	_keep = keep


## Finds the places and makes the meshes: a sixth of a second, so a town built next door does it on another thread (grey_town.gd's _apart). Before
## it goes into the scene.
func prepare() -> void:
	for s in also:
		spots.append(s.merged({"y": _ground.stand(s["at"])}))
	_find(_keep)
	_meshes = [_mesh(spots), _mesh([late_spot] as Array[Dictionary])]


func _ready() -> void:
	_paint = _make_paint()
	_late_paint = _make_paint()
	_show(_meshes[0], _paint)
	_show(_meshes[1], _late_paint)


func _make_paint() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PAINT
	m.render_priority = -50   # after the haze and before every glow, mist and fart, which would vanish behind it
	m.set_shader_parameter("sky_paint", preload("res://assets/houses/tidesend/ground_paint_base.png"))
	TownEffects.add("puddles", m, "mirror", 1.0)
	return m


func _find(keep: Array[Vector3]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 453
	for w in _ground.ways:
		if w["kind"] != "street" or w["open"] != "" or w["over"] != "" or float(w["up"]) > 0.0:
			continue
		var line: PackedVector2Array = w["line"]
		for i in range(1, line.size() - 1):
			var on := (line[i + 1] - line[i - 1]).normalized()
			var half := float(w["w"]) * 0.5
			var r := Vector2(rng.randf_range(1.5, 2.3), rng.randf_range(0.8, 1.2)) * minf(1.35, half / 2.6)   # longer the way the carts go, and bigger in a broad street
			var at := line[i] + on.orthogonal() * rng.randf_range(-1.0, 1.0) * maxf(half - r.y - 0.5, 0.0)
			if _dry(at, r.x, keep):
				continue
			spots.append({"at": at, "r": r, "turn": on.angle() + rng.randf_range(-0.25, 0.25), "y": _ground.stand(at)})


## Somewhere no puddle could lie.
func _dry(at: Vector2, r: float, keep: Array[Vector3]) -> bool:
	var on := _ground.space_at(at)
	if on >= 0 and not _ground.earth.has(String(_ground.spaces[on]["name"])):   # boards
		return true
	if at.distance_to(late_spot["at"]) < APART or _ground.lane_at(at) < 0.9 or _ground.house_at(at, r + 0.3) >= 0 or _ground.water_at(at) > -2.0:
		return true
	if spots.any(func(s: Dictionary) -> bool: return at.distance_to(s["at"]) < APART) or keep.any(func(k: Vector3) -> bool: return at.distance_to(Vector2(k.x, k.y)) < k.z + r):
		return true
	for w in _ground.ways:   # nor where boards come down on to the lane
		if w["kind"] != "street" and w["kind"] != "ferry" and float(w["up"]) <= 0.0 and _off(at, w["line"]) < float(w["w"]) * 0.5 + r + RIM:
			return true
	return not flat(at, r + RIM)


func _off(at: Vector2, line: PackedVector2Array) -> float:
	var least := INF
	for i in line.size() - 1:
		least = minf(least, at.distance_to(Geometry2D.get_closest_point_to_segment(at, line[i], line[i + 1])))
	return least


func flat(at: Vector2, r: float) -> bool:
	var y := _ground.stand(at)
	for k in 8:
		var p := at + Vector2.from_angle(k * TAU / 8.0) * r
		if absf(_ground.stand(p) - y) > LEVEL or _ground.space_at(p) != _ground.space_at(at):
			return false
	return true


## The top of what is drawn at p. Each way is drawn a hair over the one before it (TownGround.way_mesh), which buried the puddles of the later ones.
func _floor(p: Vector2) -> float:
	var y := _ground.stand(p, _ground.height(p))
	for i in _ground.ways.size():
		var w := _ground.ways[i]
		if w["kind"] != "planks" and _ground.is_open(w) and float(w["up"]) <= 0.0:
			y = maxf(y, _ground.deck(w, p) + TownGround.LIFT + 0.004 * i)
	return y


## Each is a round of triangles laid on the ground as it goes, so that no hump stands through it. The shader gives it its edge.
func _mesh(these: Array[Dictionary]) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in these:
		var r: Vector2 = s["r"]
		var rows: Array[PackedVector3Array] = []
		var depth := PackedFloat32Array()
		for ring in 5:
			var t := ring / 4.0
			var row := PackedVector3Array()
			for k in ROUND:
				var p: Vector2 = s["at"] + (Vector2.from_angle(k * TAU / ROUND) * (r + Vector2.ONE * RIM) * t).rotated(s["turn"])
				row.append(Vector3(p.x, _floor(p) + PROUD, p.y))
			rows.append(row)
			depth.append(r.y - (r.y + RIM) * t)
		for ring in 4:
			for k in ROUND:
				var j := (k + 1) % ROUND
				for c: Vector2i in [Vector2i(ring, k), Vector2i(ring + 1, k), Vector2i(ring + 1, j), Vector2i(ring, k), Vector2i(ring + 1, j), Vector2i(ring, j)]:
					st.set_uv(Vector2(depth[c.x], s["y"]))
					st.add_vertex(rows[c.x][c.y])
	return st.commit()


func _show(mesh: ArrayMesh, paint: ShaderMaterial) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = paint
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## The puddle his feet are in at `p`, in the town's own metres, or {}.
func under(p: Vector2) -> Dictionary:
	for s: Dictionary in spots + [late_spot]:
		var d := (p - (s["at"] as Vector2)).rotated(-float(s["turn"])) / (s["r"] as Vector2)
		if d.length() < 0.95:
			return s
	return {}


func _process(delta: float) -> void:
	_clock += delta
	_since += delta
	_match_sky()
	var pip := _town.get("pip") as TownWalker
	if pip == null:
		return
	var at := pip.global_position
	if _since > TREAD and at.distance_to(_was) > 0.12 and not under(Vector2(pip.position.x, pip.position.z)).is_empty():
		_since = 0.0
		_was = at
		_rings[_next] = Vector4(at.x, at.z, _clock, 1.0)
		_next = (_next + 1) % RINGS
	for m: ShaderMaterial in [_paint, _late_paint]:
		m.set_shader_parameter("rings", _rings)
		m.set_shader_parameter("now", _clock)
	if late == null:
		late = TownLatePip.new(_town)
		add_child(late)
	late.tick(delta, to_global(Vector3(late_spot["at"].x, float(late_spot["y"]) + PROUD, late_spot["at"].y)), _late_paint)


## The evening reaches the harbour's water (TownDusk), and these take after it. On Low they hold the sky alone.
func _match_sky() -> void:
	var water := (_town.get("_water") as MeshInstance3D).material_override as ShaderMaterial
	var haze: Variant = [water.get_shader_parameter("haze"), water.get_shader_parameter("stars")]
	if haze == _sky and Quality.current() == _tier:
		return
	_sky = haze
	_tier = Quality.current()
	for m: ShaderMaterial in [_paint, _late_paint]:
		for k: String in TownDusk.SKY + ["stars", "milky_way", "star_depth", "sun_way"] as Array[String]:
			var v: Variant = water.get_shader_parameter(k)
			if v != null:
				m.set_shader_parameter(k, v)
		m.set_shader_parameter("mirror", 1.0 if TownEffects.on["puddles"] and _tier > Quality.Tier.LOW else 0.0)
