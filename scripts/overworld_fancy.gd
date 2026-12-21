extends Node3D
## The overworld built the fancy-world way (THE-28, THE-90): a long rolling meadow with a road running east through
## the hubs (H1, H2, H3, Lowmere), props scattered by rules per area and drawn as MultiMesh batches in chunks (Kenney
## CC0 kits, assets/fancy_world/CREDITS.md), the fancy world's sky, sun, fog and glow, Pip toon-shaded. Compatibility
## renderer, no look trials. Same flow as overworld_flat.gd and overworld_3d.gd: step on a hub square to enter it,
## on a ring to play its scene once, on Lowmere for the last cards and the credits; hub returns land beside the square.
## Everything is made from `seed_value` when the scene loads. The first guesses are the spots and densities below.

const NATURE := "res://assets/fancy_world/models/%s.glb"
const TOWN := "res://assets/fancy_world/town/%s.glb"
const PIP := preload("res://assets/pip/live3d/pip_live.glb")
const PIP_TEX := preload("res://assets/pip/live3d/pip_live_pip_base_belly.png")
const PIP_BROW := preload("res://assets/pip/live3d/pip_live_pip texture.png")
const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const SWAY := preload("res://scripts/fancy_world_sway.gdshader")
const GROUND := preload("res://scripts/overworld_ground.gdshader")
const Flat := preload("res://scripts/overworld_flat.gd")

@export var seed_value := 11
@export var pip_height := 1.2
@export var walk_speed := 5.5
@export var run_speed := 11.0
## Metres between hubs along the road, and how far from the road Pip can walk.
@export var hub_gap := 120.0
@export var roam_half_width := 48.0
## How many MultiMesh chunks (along the road) the props are split into, so far ones are culled.
@export var chunk_length := 48.0
## Multiplies every scatter count (lower on a weak card).
@export_range(0.2, 2.0) var density := 1.0

## Where each hub is along the road (x, metres) and which rings sit between them, in the order the story has them.
const CHAIN := ["H1", "A1", "A2", "A3", "A4", "H2", "B1", "B2", "B3", "B4", "H3", "C1", "C2", "C3", "Lowmere"]
const HUBS := ["H1", "H2", "H3", "Lowmere"]
const REACH := 2.6

## The lake square (THE-234): an oval basin north of the road between the first two hubs, open water for the
## in-place stone skimming host and other water minigames. Centre x, how far north of the road, half-widths in x and z,
## the water's height and the basin floor. Pip can walk the beach but not into the water.
const LAKE_X := 60.0
const LAKE_OFF := -48.0
const LAKE_RX := 44.0
const LAKE_RZ := 26.0
const LAKE_LEVEL := -0.3
const LAKE_FLOOR := -1.6
const LAKE_WATER := preload("res://scripts/overworld_lake.gdshader")

var _pip: Node3D
var _anim: AnimationPlayer
var _camera: Camera3D
var _sun: DirectionalLight3D
var _noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _spots := {}          # id -> Vector3 on the ground, for every hub and ring
var _marks := {}          # id -> StandardMaterial3D of its ring
var _obstacles := {}      # Vector2i cell -> Array of Vector3(x, radius, z)
var _keep_clear: Array[Vector3] = []   # x, z, radius around hubs and rings: no props
var _busy := false
var _yaw := 0.0
var _running := false
var _x_min := -34.0
var _x_max := 0.0
var _prop_count := 0


func _ready() -> void:
	_rng.seed = seed_value
	_noise.seed = seed_value
	_noise.frequency = 0.03
	_x_max = hub_gap * 3.0 + 34.0
	_lay_out_spots()
	_build_environment()
	_build_ground()
	_scatter()
	_build_markers()
	_build_pip()
	_camera = Camera3D.new()
	_camera.fov = 52.0
	_camera.far = 240.0
	add_child(_camera)
	var at: Vector3 = _spots.get(Playthrough.arrive_marker, _spots["H1"])
	_pip.position = _on_ground(at.x + 0.0, at.z + 4.0)
	_camera.position = _pip.position + _cam_offset()
	_aim_camera()


# --- the road and the land -------------------------------------------------------------------------------------

## The road's z at x: a lazy S-bend.
func _road_z(x: float) -> float:
	return 14.0 * sin(x * 0.021) + 6.0 * sin(x * 0.057 + 1.3)


## 1 at the lake's centre, 1 on the oval's rim, more outside it.
func _lake_r(x: float, z: float) -> float:
	var dx := (x - LAKE_X) / LAKE_RX
	var dz := (z - (_road_z(LAKE_X) + LAKE_OFF)) / LAKE_RZ
	return sqrt(dx * dx + dz * dz)


## Where the shore meets the road side: a spot on the beach to stand at, facing the water (for the skimming host).
func lake_shore_point() -> Vector3:
	var z := _road_z(LAKE_X) + LAKE_OFF + LAKE_RZ * 1.18
	return _on_ground(LAKE_X, z)


func _ground_height(x: float, z: float) -> float:
	var h := _land_height(x, z)
	var w := 1.0 - smoothstep(0.85, 1.35, _lake_r(x, z))
	return lerpf(h, LAKE_FLOOR, w) if w > 0.0 else h


func _land_height(x: float, z: float) -> float:
	var off := absf(z - _road_z(x))
	var rise := smoothstep(7.0, 34.0, off)
	var n := _noise.get_noise_2d(x, z) * 0.5 + 0.5
	return rise * (1.5 + 10.0 * n) * (1.0 + smoothstep(46.0, 75.0, off)) + _noise.get_noise_2d(x * 3.0, z * 3.0) * 0.05


func _on_ground(x: float, z: float) -> Vector3:
	return Vector3(x, _ground_height(x, z), z)


## Hub and ring spots along the road, then the no-prop zones round them.
func _lay_out_spots() -> void:
	var last_hub := 0
	for i in range(1, CHAIN.size()):
		if CHAIN[i] in HUBS:
			var x0 := hub_gap * HUBS.find(CHAIN[last_hub])
			var x1 := hub_gap * HUBS.find(CHAIN[i])
			for j in range(last_hub, i + 1):
				var x := lerpf(x0, x1, float(j - last_hub) / float(i - last_hub))
				_spots[CHAIN[j]] = _on_ground(x, _road_z(x))
			last_hub = i
	for id: String in _spots:
		var s: Vector3 = _spots[id]
		_keep_clear.append(Vector3(s.x, s.z, 9.0 if id in HUBS else 3.2))


func _build_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.42, 0.78)
	sky_mat.sky_horizon_color = Color(0.97, 0.74, 0.52)
	sky_mat.sky_curve = 0.18
	sky_mat.ground_horizon_color = Color(0.97, 0.74, 0.52)
	sky_mat.ground_bottom_color = Color(0.30, 0.38, 0.30)
	sky_mat.sun_angle_max = 30.0
	sky_mat.sun_curve = 0.12
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.85
	env.glow_enabled = true
	env.glow_intensity = 0.28
	env.glow_bloom = 0.1
	env.glow_hdr_threshold = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color(0.96, 0.78, 0.60)
	env.fog_density = 0.007
	env.fog_sun_scatter = 0.35
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.06
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-30.0, -52.0, 0.0)
	_sun.light_color = Color(1.0, 0.86, 0.66)
	_sun.light_energy = 1.15
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.directional_shadow_max_distance = 55.0
	_sun.shadow_blur = 1.4
	add_child(_sun)


func _build_ground() -> void:
	var cell := 1.6
	var z_half := 92.0
	var nx := int((_x_max - _x_min) / cell)
	var nz := int(z_half * 2.0 / cell)
	var side := nx + 1
	var verts := PackedVector3Array()
	var colours := PackedColorArray()
	verts.resize(side * (nz + 1))
	colours.resize(side * (nz + 1))
	var heights := PackedFloat32Array()
	heights.resize(side * (nz + 1))
	for iz in nz + 1:
		for ix in side:
			var x := _x_min + ix * cell
			var z := -z_half + iz * cell + _road_z(x) * 0.0
			var zz := z + _road_z(x)
			var h := _ground_height(x, zz)
			heights[iz * side + ix] = h
			verts[iz * side + ix] = Vector3(x, h, zz)
			var d := absf(z)
			colours[iz * side + ix] = Color(1.0 - smoothstep(1.2, 2.6, d), clampf((x - 0.0) / (hub_gap * 3.0), 0.0, 1.0), 0, 1)
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for iz in nz + 1:
		for ix in side:
			var hl := heights[iz * side + maxi(ix - 1, 0)]
			var hr := heights[iz * side + mini(ix + 1, side - 1)]
			var hu := heights[maxi(iz - 1, 0) * side + ix]
			var hd := heights[mini(iz + 1, nz) * side + ix]
			normals[iz * side + ix] = Vector3(hl - hr, 2.0 * cell, hu - hd).normalized()
	var indices := PackedInt32Array()
	indices.resize(nx * nz * 6)
	var k := 0
	for iz in nz:
		for ix in nx:
			var i0 := iz * side + ix
			var i2 := i0 + side
			indices[k] = i0
			indices[k + 1] = i0 + 1
			indices[k + 2] = i2
			indices[k + 3] = i0 + 1
			indices[k + 4] = i2 + 1
			indices[k + 5] = i2
			k += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = GROUND
	var tex := NoiseTexture2D.new()
	tex.noise = _noise
	tex.width = 512
	tex.height = 512
	tex.seamless = true
	mat.set_shader_parameter("patches", tex)
	mi.material_override = mat
	add_child(mi)
	_build_lake()


## One flat plane of water over the basin: a single draw call. The shoreline is wherever the ground rises above it.
func _build_lake() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(LAKE_RX * 2.0 * 1.3, LAKE_RZ * 2.0 * 1.3)
	var water := MeshInstance3D.new()
	water.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = LAKE_WATER
	water.material_override = mat
	water.position = Vector3(LAKE_X, LAKE_LEVEL, _road_z(LAKE_X) + LAKE_OFF)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)


# --- props, by rule --------------------------------------------------------------------------------------------

## One rule: the models, how many per 1000 square metres at the area where `centre` (0 marsh edge ... 1 swirl meadow)
## is, how wide that area is, how far off the road they keep, their scale, and a collision radius (0: walk through).
func _rule(models: Array, per_1000: float, centre: float, width: float, road_min: float, road_max: float,
		s_min: float, s_max: float, block: float) -> Dictionary:
	return {"models": models, "n": per_1000, "c": centre, "w": width, "rmin": road_min, "rmax": road_max,
			"smin": s_min, "smax": s_max, "block": block}


func _rules() -> Array[Dictionary]:
	var oaks := ["tree_oak", "tree_default", "tree_fat", "tree_detailed", "tree_simple"]
	var autumn := ["tree_oak_fall", "tree_default_fall", "tree_plateau"]
	var pines := ["tree_pineTallA", "tree_pineTallB", "tree_pineRoundA", "tree_thin"]
	var bushes := ["plant_bush", "plant_bushLarge", "plant_bushDetailed"]
	var rocks := ["rock_largeA", "rock_largeB", "rock_largeC", "rock_tallA", "rock_tallC", "stone_largeA"]
	return [
		_rule(oaks, 9.0, 0.15, 0.35, 6.0, 80.0, 2.6, 3.8, 0.6),
		_rule(autumn, 8.0, 0.55, 0.35, 6.0, 80.0, 2.6, 3.8, 0.6),
		_rule(pines, 10.0, 0.9, 0.45, 6.0, 80.0, 2.8, 4.2, 0.6),
		_rule(oaks, 1.6, 0.5, 0.6, 6.0, 80.0, 2.6, 3.4, 0.6),
		_rule(bushes, 6.0, 0.15, 0.5, 3.2, 80.0, 2.0, 3.0, 0.0),
		_rule(bushes, 3.0, 0.8, 0.8, 3.2, 80.0, 2.0, 3.0, 0.0),
		_rule(rocks, 0.9, 0.5, 1.2, 5.0, 80.0, 2.2, 4.0, 0.6),
		_rule(["rock_smallA", "rock_smallB", "rock_smallC", "stone_smallA"], 2.0, 0.5, 1.2, 2.6, 60.0, 1.8, 2.8, 0.0),
		_rule(["stump_round", "stump_old", "log", "log_stack"], 1.2, 0.1, 0.4, 3.5, 40.0, 1.7, 2.4, 0.0),
		_rule(["mushroom_redGroup", "mushroom_tanGroup"], 2.5, 0.12, 0.35, 2.8, 30.0, 1.8, 2.6, 0.0),
		_rule(["mushroom_redGroup", "mushroom_tanGroup"], 2.5, 0.9, 0.3, 2.8, 30.0, 1.8, 2.6, 0.0),
		_rule(["flower_yellowA", "flower_yellowB", "flower_redA"], 36.0, 0.55, 0.4, 2.4, 60.0, 1.5, 2.3, 0.0),
		_rule(["flower_purpleA", "flower_purpleB", "flower_redA"], 44.0, 0.9, 0.4, 2.4, 60.0, 1.5, 2.3, 0.0),
		_rule(["flower_purpleA", "flower_yellowA"], 12.0, 0.15, 0.6, 2.4, 40.0, 1.5, 2.2, 0.0),
		_rule(["grass", "grass_large", "grass_leafs"], 110.0, 0.5, 1.4, 1.8, 70.0, 1.2, 2.2, 0.0),
	]


## Scatters every rule over the whole strip, then flushes one MultiMesh per model per chunk.
func _scatter() -> void:
	var chunks: Dictionary = {}   # Vector2i(chunk, 0) -> batches dictionary
	var z_span := 160.0
	var length := _x_max - _x_min
	for rule in _rules():
		var east_width: float = rule.w
		var area := length * z_span
		var tries := int(area / 1000.0 * float(rule.n) * density * 1.6)
		for i in tries:
			var x := _rng.randf_range(_x_min, _x_max)
			var east := clampf(x / (hub_gap * 3.0), 0.0, 1.0)
			var weight := clampf(1.0 - absf(east - float(rule.c)) / east_width, 0.0, 1.0)
			if _rng.randf() > weight:
				continue
			var off := _rng.randf_range(-z_span * 0.5, z_span * 0.5)
			var d := absf(off)
			if d < float(rule.rmin) or d > float(rule.rmax):
				continue
			var z := _road_z(x) + off
			if _near_clear(x, z):
				continue
			var models: Array = rule.models
			var model: String = models[_rng.randi() % models.size()]
			var key := Vector2i(int((x - _x_min) / chunk_length), 0)
			if not chunks.has(key):
				chunks[key] = {}
			_place(chunks[key], model, Vector3(x, 0.0, z), _rng.randf() * TAU, _rng.randf_range(float(rule.smin), float(rule.smax)), float(rule.block))
	# The wall of trees past the walkable strip, as obstacles too, so the edge reads as woods and not as a cliff.
	for i in int(length * 0.9 * density):
		var x := _rng.randf_range(_x_min, _x_max)
		var side := -1.0 if _rng.randf() < 0.5 else 1.0
		var z := _road_z(x) + side * _rng.randf_range(roam_half_width - 4.0, roam_half_width + 22.0)
		if _lake_r(x, z) < 1.45:
			continue
		var key := Vector2i(int((x - _x_min) / chunk_length), 0)
		if not chunks.has(key):
			chunks[key] = {}
		var pick: Array = ["tree_oak", "tree_pineTallA", "tree_default", "tree_pineTallB", "tree_fat"]
		_place(chunks[key], pick[_rng.randi() % pick.size()], Vector3(x, 0.0, z), _rng.randf() * TAU, _rng.randf_range(2.8, 4.2), 0.6)
	# Town props at each hub.
	var towns: Dictionary = {}
	for hub in HUBS:
		var s: Vector3 = _spots[hub]
		for sx in [-1.0, 1.0]:
			_place_town(towns, "lantern", Vector3(s.x + sx * 4.2, 0.0, s.z - 3.0), 0.0, 2.4, 0.0)
		_place_town(towns, "stall-red", Vector3(s.x + 6.0, 0.0, s.z + 3.5), -1.2, 2.6, 1.8)
		_place_town(towns, "banner-red", Vector3(s.x - 5.5, 0.0, s.z + 3.0), PI * 0.5, 2.8, 0.0)
	_place_town(towns, "cart", Vector3(_spots["H2"].x + 7.0, 0.0, _spots["H2"].z - 3.0), 0.9, 2.6, 1.5)
	_place_town(towns, "windmill", Vector3(_spots["H3"].x - 12.0, 0.0, _spots["H3"].z + 20.0), 0.6, 7.0, 3.0)
	_flush(towns, TOWN, 0)
	for key: Vector2i in chunks:
		_flush(chunks[key], NATURE, key.x)
	print("Overworld: %d props in %d chunks" % [_prop_count, chunks.size()])


func _near_clear(x: float, z: float) -> bool:
	if _lake_r(x, z) < 1.45:
		return true
	for c in _keep_clear:
		if Vector2(x - c.x, z - c.y).length() < c.z:
			return true
	return false


func _place(batches: Dictionary, model: String, pos: Vector3, yaw: float, scale_by: float, block: float) -> void:
	if not batches.has(model):
		batches[model] = []
	pos.y = _ground_height(pos.x, pos.z) - 0.02
	(batches[model] as Array).append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_by), pos))
	_prop_count += 1
	if block > 0.0:
		_add_obstacle(pos.x, pos.z, block * scale_by * 0.5 + 0.3)


func _place_town(batches: Dictionary, model: String, pos: Vector3, yaw: float, scale_by: float, block: float) -> void:
	if not batches.has(model):
		batches[model] = []
	pos.y = _ground_height(pos.x, pos.z) - 0.02
	(batches[model] as Array).append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_by), pos))
	_prop_count += 1
	if block > 0.0:
		_add_obstacle(pos.x, pos.z, block)


func _add_obstacle(x: float, z: float, r: float) -> void:
	var key := Vector2i(floori(x / 8.0), floori(z / 8.0))
	if not _obstacles.has(key):
		_obstacles[key] = []
	(_obstacles[key] as Array).append(Vector3(x, r, z))


func _flush(batches: Dictionary, pattern: String, chunk: int) -> void:
	for model: String in batches:
		var packed := load(pattern % model) as PackedScene
		var xforms: Array = batches[model]
		var inst := packed.instantiate() as Node3D
		var swaying := model.begins_with("tree") or model.begins_with("plant") or model.begins_with("grass") or model.begins_with("flower") or model.begins_with("banner")
		var no_shadow := model.begins_with("grass") or model.begins_with("flower")
		for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
			var local := Transform3D.IDENTITY
			var n: Node = mi
			while n != null and n != inst:
				if n is Node3D:
					local = (n as Node3D).transform * local
				n = n.get_parent()
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mi.mesh
			mm.instance_count = xforms.size()
			for i in xforms.size():
				mm.set_instance_transform(i, (xforms[i] as Transform3D) * local)
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if no_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			mmi.visibility_range_end = 170.0
			if swaying:
				var src := mi.mesh.surface_get_material(0)
				if src is BaseMaterial3D and (src as BaseMaterial3D).albedo_texture:
					var sm := ShaderMaterial.new()
					sm.shader = SWAY
					sm.set_shader_parameter("tex", (src as BaseMaterial3D).albedo_texture)
					sm.set_shader_parameter("sway", 0.05 if model.begins_with("tree") else 0.09)
					sm.set_shader_parameter("height_ref", 1.2)
					mmi.material_override = sm
			add_child(mmi)
		inst.free()


# --- hubs and rings --------------------------------------------------------------------------------------------

func _build_markers() -> void:
	var stones := (load(NATURE % "path_stoneCircle") as PackedScene)
	for id: String in _spots:
		var at: Vector3 = _spots[id]
		var is_hub := id in HUBS
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.9, 0.35, 0.3) if is_hub else Color(1, 0.9, 0.3)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var ring := TorusMesh.new()
		ring.outer_radius = 3.4 if is_hub else 1.5
		ring.inner_radius = ring.outer_radius - (0.3 if is_hub else 0.2)
		var mi := MeshInstance3D.new()
		mi.mesh = ring
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = at + Vector3(0, 0.15, 0)
		add_child(mi)
		_marks[id] = mat
		if is_hub:
			var floor_stones := stones.instantiate() as Node3D
			floor_stones.position = at + Vector3(0, 0.03, 0)
			floor_stones.scale = Vector3.ONE * 5.0
			add_child(floor_stones)
		var label := Label3D.new()
		label.text = id
		label.pixel_size = 0.012 if is_hub else 0.008
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.outline_size = 10
		label.position = at + Vector3(0, 4.0 if is_hub else 2.4, 0)
		add_child(label)


# --- Pip -------------------------------------------------------------------------------------------------------

func _build_pip() -> void:
	_pip = Node3D.new()
	add_child(_pip)
	var model := PIP.instantiate() as Node3D
	_pip.add_child(model)
	var hull := ShaderMaterial.new()
	hull.shader = HULL
	var top := 0.0
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		top = maxf(top, mi.get_aabb().end.y)
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var mat_name := src.resource_name if src else ""
			var mat := ShaderMaterial.new()
			mat.shader = TOON
			if mat_name.begins_with("pip_eye"):
				mat.set_shader_parameter("use_texture", false)
				mat.set_shader_parameter("flat_tone", true)
				mat.set_shader_parameter("base_colour", (src as BaseMaterial3D).albedo_color if src is BaseMaterial3D else Color.WHITE)
			elif mat_name == "pip_brow":
				mat.set_shader_parameter("base_tex", PIP_BROW)
			else:
				mat.set_shader_parameter("base_tex", PIP_TEX)
				mat.next_pass = hull
			mi.set_surface_override_material(i, mat)
	model.scale = Vector3.ONE * (pip_height / maxf(top, 0.01))
	hull.set_shader_parameter("thickness", 0.022)
	_anim = model.get_node("AnimationPlayer") as AnimationPlayer
	for clip: StringName in _anim.get_animation_list():
		_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR


func _play(clip: String, pace: float) -> void:
	if _anim.has_animation(clip) and _anim.current_animation != clip:
		_anim.play(clip, 0.15)
	_anim.speed_scale = pace


func _cam_offset() -> Vector3:
	return Vector3(0.0, 4.6, 7.8)


func _aim_camera() -> void:
	_camera.look_at(_pip.position + Vector3(2.0, 1.0, -2.5), Vector3.UP)


# --- play ------------------------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("run_toggle"):
		_running = not _running


func _physics_process(delta: float) -> void:
	if not (_busy or ScreenChanger.busy or DialogueBox.is_open(get_tree())):
		_walk(delta)
		_check_triggers()
	else:
		_play("pip_idle", 1.0)
	_camera.position = _camera.position.lerp(_pip.position + _cam_offset(), minf(1.0, delta * 5.0))
	_aim_camera()


func _walk(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input.length() < 0.05:
		_play("pip_idle", 1.0)
		return
	var speed := run_speed if _running else walk_speed
	var p := Vector2(_pip.position.x, _pip.position.z) + input * speed * delta
	p.x = clampf(p.x, _x_min + 4.0, _x_max - 4.0)
	var rz := _road_z(p.x)
	p.y = clampf(p.y, rz - roam_half_width, rz + roam_half_width)
	var cell := Vector2i(floori(p.x / 8.0), floori(p.y / 8.0))
	for cx in range(cell.x - 1, cell.x + 2):
		for cz in range(cell.y - 1, cell.y + 2):
			var list: Array = _obstacles.get(Vector2i(cx, cz), [])
			for o: Vector3 in list:
				var d := p - Vector2(o.x, o.z)
				if d.length() < o.y:
					p = Vector2(o.x, o.z) + d.normalized() * o.y
	var lr := _lake_r(p.x, p.y)
	if lr < 1.12:
		# Out of the water: slide along the shore.
		var c := Vector2(LAKE_X, _road_z(LAKE_X) + LAKE_OFF)
		var k := (p - c) / Vector2(LAKE_RX, LAKE_RZ)
		k = k.normalized() * 1.12 if k.length() > 0.001 else Vector2(0.0, 1.12)
		p = c + k * Vector2(LAKE_RX, LAKE_RZ)
	_pip.position = _on_ground(p.x, p.y)
	_yaw = rotate_toward(_yaw, atan2(input.x, input.y), 14.0 * delta)
	_pip.rotation.y = _yaw
	_play("pip_walk", speed / walk_speed)


func _near(id: String) -> bool:
	var s: Vector3 = _spots[id]
	return Vector2(_pip.position.x - s.x, _pip.position.z - s.z).length() < (REACH + (0.8 if id in HUBS else 0.0))


func _check_triggers() -> void:
	for id: String in _spots:
		if id in HUBS:
			continue
		var scene_id: String = Flat.ZONES[id][1]
		var done := Playthrough.done(scene_id)
		(_marks[id] as StandardMaterial3D).albedo_color = Color(0.3, 0.3, 0.3) if done else Color(1, 0.9, 0.3)
		if not done and _near(id):
			_run(func() -> void: await Playthrough.play(get_tree(), scene_id))
			return
	for hub in HUBS:
		if _near(hub):
			if hub == "Lowmere":
				_run(_lowmere)
			elif Playthrough.arrive_marker != hub or not Playthrough.done("enter:" + hub):
				_run(func() -> void: _enter_hub(hub))
			return
	# Walking off a hub's square lets it be entered again.
	if Playthrough.arrive_marker in _spots:
		var s: Vector3 = _spots[Playthrough.arrive_marker]
		if Vector2(_pip.position.x - s.x, _pip.position.z - s.z).length() > 8.0:
			Playthrough.arrive_marker = ""


func _run(job: Callable) -> void:
	_busy = true
	await job.call()
	_busy = false


func _enter_hub(hub: String) -> void:
	var screen := Playthrough.hub_screen(hub)
	if screen.ends_with("/.tscn"):
		return
	GameState.set_flag("enter:" + hub)
	Playthrough.arrive_marker = hub
	ScreenChanger.go(screen, &"")
	await ScreenChanger.arrived


func _lowmere() -> void:
	for id in Playthrough.scenes_at("lowmere"):
		await Playthrough.play(get_tree(), id)
	get_tree().change_scene_to_file("res://scenes/credits.tscn")
