extends Node3D
## The overworld, built the fancy-world way and grown into the picked design (THE-28, THE-90, THE-145; DECISIONS
## 2026-12-17): a compact FF7-scale land of about 1.2 by 0.8 km laid out by `tools/map_board/specs/overworld.json`
## (the map board's Overworld view makes it), the four regions as small models Pip walks up to, a high chase camera
## that turns in 45-degree steps, the land wearing each region's look and light and crossing from one to the next,
## off-road random encounters, and the inked minimap that fills in as Pip walks (overworld_minimap.gd).
## Props are Kenney CC0 kits (assets/fancy_world/CREDITS.md) scattered by rules per biome from each stretch's seed
## and drawn as MultiMesh batches in chunks. The landmarks come from the file exactly as listed. Compatibility
## renderer, no look trials. Same hub and ring flow as overworld_flat.gd: step on a region's gate to enter it, on a
## ring to play its scene once, on Lowmere for the last cards and the credits; returns land beside the gate.

const NATURE := "res://assets/fancy_world/models/%s.glb"
const TOWN := "res://assets/fancy_world/town/%s.glb"
const PIP := preload("res://assets/pip/live3d/pip_live.glb")
const PIP_TEX := preload("res://assets/pip/live3d/pip_live_pip_base_belly.png")
const PIP_BROW := preload("res://assets/pip/live3d/pip_live_pip texture.png")
const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const SWAY := preload("res://scripts/fancy_world_sway.gdshader")
const GROUND := preload("res://scripts/overworld_ground.gdshader")
const WATER := preload("res://scripts/overworld_water.gdshader")
const Flat := preload("res://scripts/overworld_flat.gd")
const PROP := preload("res://scripts/overworld_prop.gdshader")
## The kit's own colours are pastel (its greens are cyan), so each material is mapped: foliage takes a region green,
## the rest a fixed colour. Anything not listed keeps its colour.
const FOLIAGE_MATS: Array[String] = ["leafsGreen", "leafsDark", "grass"]
const FIXED_MATS := {
	"wood": Color(0.45, 0.32, 0.22), "woodDark": Color(0.30, 0.21, 0.15), "woodBark": Color(0.40, 0.29, 0.20),
	"woodBarkDark": Color(0.30, 0.22, 0.16), "woodInner": Color(0.78, 0.62, 0.42), "woodBirch": Color(0.86, 0.83, 0.76),
	"dirt": Color(0.45, 0.35, 0.24), "stone": Color(0.62, 0.62, 0.58), "stoneDark": Color(0.42, 0.42, 0.42),
	"leafsFall": Color(0.82, 0.46, 0.14), "colorPurple": Color(0.62, 0.42, 0.82), "colorRed": Color(0.85, 0.25, 0.25),
	"colorYellow": Color(0.95, 0.78, 0.22), "colorTan": Color(0.80, 0.65, 0.45),
}
const FOLIAGE := {
	"wickwater": Color(0.40, 0.58, 0.16), "tidesend": Color(0.17, 0.36, 0.26),
	"tendwell": Color(0.30, 0.56, 0.14), "lowmere": Color(0.28, 0.36, 0.28),
}

@export var seed_value := 11
@export var pip_height := 1.2
@export var walk_speed := 5.5
@export var run_speed := 11.0
## The chase camera: metres from Pip, degrees down from level, and field of view (DECISIONS 2026-12-17: about 50
## degrees down, turning in 45-degree steps).
@export var cam_distance := 17.0
@export var cam_pitch := 50.0
@export var cam_fov := 50.0
## Multiplies every scatter count (lower on a weak card).
@export_range(0.2, 2.0) var density := 1.0
## Random fights off the road (more often the further from it). Off for walking tests.
@export var encounters := true

const REACH := 2.6
## Debug key (LookTrial adds it at run time): rolls the scatter again, as the layout file says (seed + 1).
const REROLL := &"debug_reroll"
const CHUNK := 48.0
## The file's scatter numbers are a starting guess per 1000 m^2; seen from the high camera they read as sparse, so the
## Godot side scales them by category.
const DENSITY_SCALE := {"trees": 1.7, "grass": 2.2, "rocks": 1.5, "reeds": 1.5}
const GRID := 3.0
const SCATTER_CHUNK := 96.0
const REACH_LAND := 150.0
## The kits each look draws its props from: trees, grass, rocks, reeds, and decor (models, per 1000 m^2, scale min, max).
const KITS := {
	"wickwater": {
		"trees": ["tree_oak", "tree_default", "tree_simple", "tree_fat"],
		"grass": ["grass", "grass_large", "grass_leafs"],
		"rocks": ["rock_smallA", "rock_smallB", "stone_smallA", "rock_largeA"],
		"reeds": ["grass_large", "plant_bush"],
		"decor": [[["flower_yellowA", "flower_yellowB", "flower_redA"], 30.0, 1.5, 2.3], [["plant_bush", "plant_bushLarge"], 4.0, 2.0, 3.0]],
	},
	"tidesend": {
		"trees": ["tree_thin", "tree_pineTallA", "tree_detailed", "tree_fat"],
		"grass": ["grass_large", "grass_leafs", "grass"],
		"rocks": ["rock_smallC", "rock_smallB", "stone_smallA"],
		"reeds": ["grass_large", "grass_leafs"],
		"decor": [[["mushroom_redGroup", "mushroom_tanGroup"], 3.0, 1.8, 2.6], [["log", "stump_old", "stump_round"], 1.6, 1.7, 2.4]],
	},
	"tendwell": {
		"trees": ["tree_default", "tree_oak", "tree_plateau", "tree_simple"],
		"grass": ["grass", "grass_large", "grass_leafs"],
		"rocks": ["rock_largeA", "stone_largeA", "rock_smallA"],
		"reeds": ["grass_large"],
		"decor": [[["flower_yellowA", "flower_yellowB", "flower_purpleA"], 44.0, 1.5, 2.3], [["plant_bush", "plant_bushDetailed"], 4.0, 2.0, 3.0]],
	},
	"lowmere": {
		"trees": ["tree_thin", "tree_pineTallB", "tree_thin", "stump_old", "tree_oak_fall"],
		"grass": ["grass_leafs", "grass", "grass_large"],
		"rocks": ["rock_tallA", "rock_tallC", "rock_largeB", "rock_largeC", "stone_largeA"],
		"reeds": ["grass_leafs", "grass_large"],
		"decor": [[["flower_purpleA", "flower_purpleB"], 14.0, 1.5, 2.2], [["log", "stump_round", "mushroom_tanGroup"], 2.2, 1.7, 2.4]],
	},
}

var _lay: OverworldLayout
var _pip: Node3D
var _anim: AnimationPlayer
var _camera: Camera3D
var _sun: DirectionalLight3D
var _env: Environment
var _noise := FastNoiseLite.new()
var _noise_low := FastNoiseLite.new()
var _noise_hill := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _spots := {}          # chain id -> Vector3 on the ground: every ring, and each region's main gate
var _gates2 := {}         # chain id -> Vector3 of a region's second gate
var _marks := {}          # id -> StandardMaterial3D of its ring
var _obstacles := {}      # Vector2i cell -> Array of Vector3(x, radius, z), fixed things
var _scatter_obs := {}    # the same for scattered props, thrown away on a reroll
var _keep_clear: Array[Vector3] = []   # x, z, radius around regions, gates, rings and landmarks: no props
var _scatter_root: Node3D
var _scatter_bump := 0
var _tree_marks := PackedVector2Array()
var _plaza_h := {}        # region id -> ground height of its square
var _busy := false
var _yaw := 0.0
var _cam_step := 0
var _cam_yaw := 0.0
var _running := false
var _prop_count := 0
var _look_w := Vector4(1, 0, 0, 0)
var _motes: Array[GPUParticles3D] = []
var _minimap: OverworldMinimap
var _enc_charge := 0.0
var _enc_limit := 90.0
var _walked := 0.0

## Where Pip stood when a fight began, so he is put back there.
static var _resume := Vector3.INF


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	LookTrial.add_key(REROLL, KEY_BACKSLASH)
	_lay = OverworldLayout.load_file()
	if not _lay.ok():
		push_error("The overworld has no layout")
		return
	seed_value = _lay.seed_value
	_noise.seed = seed_value
	_noise.frequency = 0.03
	_noise_low.seed = seed_value + 1
	_noise_low.frequency = 0.008
	_noise_hill.seed = seed_value + 2
	_noise_hill.frequency = 0.012
	_enc_limit = randf_range(80.0, 150.0)
	_prepare_land()
	_build_environment()
	var t1 := Time.get_ticks_msec()
	_build_terrain()
	_build_water()
	var t2 := Time.get_ticks_msec()
	_build_regions()
	_place_landmarks()
	_scatter()
	var t3 := Time.get_ticks_msec()
	_build_markers()
	_build_pip()
	_camera = Camera3D.new()
	_camera.fov = cam_fov
	_camera.far = 260.0
	add_child(_camera)
	_place_pip()
	_cam_yaw = 0.0
	_camera.position = _pip.position + _cam_offset()
	_aim_camera()
	_look_w = OverworldLooks.region_weights(_lay, _pip.position.x, _pip.position.z)
	_apply_look(true)
	_minimap = OverworldMinimap.new()
	add_child(_minimap)
	_minimap.setup(_lay, _ground_height, _tree_marks, _goal_done)
	_minimap.reveal(Vector2(_pip.position.x, _pip.position.z))
	print("Overworld: %d props, %d markers, built in %d ms (look %d, land %d, props %d, rest %d)" % [_prop_count, _spots.size(),
			Time.get_ticks_msec() - t0, t1 - t0, t2 - t1, t3 - t2, Time.get_ticks_msec() - t3])


func _exit_tree() -> void:
	if _minimap != null:
		_minimap.save_fog()


# --- the land --------------------------------------------------------------------------------------------------

## Heights along the roads, the squares' heights, and the keep-clear list.
func _prepare_land() -> void:
	for id: String in _lay.regions:
		var r: Dictionary = _lay.regions[id]
		_plaza_h[id] = 0.9 if id == "tidesend" else 1.1
		_keep_clear.append(Vector3(r.p.x, r.p.y, float(r.radius) + 3.0))
		for gate: Vector2 in [r.main, r.second]:
			_keep_clear.append(Vector3(gate.x, gate.y, 5.0))
	for i in _lay.pts.size():
		var p := _lay.pts[i]
		var h := 0.95 + _noise_low.get_noise_1d(_lay.arc[i] * 0.9 + float(i) * 0.0 + p.x * 0.05) * 0.9
		for id: String in _lay.regions:
			var r: Dictionary = _lay.regions[id]
			var k := 1.0 - smoothstep(float(r.radius) + 4.0, float(r.radius) + 46.0, p.distance_to(r.p))
			h = lerpf(h, _plaza_h[id], k)
		_lay.route_h[i] = maxf(h, 0.6)
	for id: String in _lay.chokepoints:
		var c: Dictionary = _lay.chokepoints[id]
		_keep_clear.append(Vector3(c.p.x, c.p.y, 4.0))


func _ground_height(x: float, z: float) -> float:
	var lw := OverworldLooks.region_weights(_lay, x, z)
	var info := _lay.road_info(x, z)
	var d := info.x
	var band := info.z - d
	var n := _noise.get_noise_2d(x, z) * 0.5 + 0.5
	var low := _noise_low.get_noise_2d(x, z) * 0.5 + 0.5
	var hill := _noise_hill.get_noise_2d(x, z) * 0.5 + 0.5
	var h := 0.9 + (n - 0.5) * 1.6 + (low - 0.5) * 3.2 - lw.y * 1.1
	if lw.z > 0.12:
		h = lerpf(h, floorf(h / 1.5 + 0.5) * 1.5 + 0.7, lw.z * 0.6)
	h += smoothstep(-2.0, 40.0, -band) * (3.0 + 13.0 * hill)
	for id: String in _lay.regions:
		var r: Dictionary = _lay.regions[id]
		var dd := Vector2(x - r.p.x, z - r.p.y).length()
		if dd < float(r.radius) + 24.0:
			h = lerpf(h, _plaza_h[id], 1.0 - smoothstep(float(r.radius) + 2.0, float(r.radius) + 24.0, dd))
	if d < 14.0:
		h = lerpf(h, _lay.road_height(info.y), 1.0 - smoothstep(3.5, 13.0, d))
	var pd := _lay.pond(x, z)
	if pd > -9.0:
		h = lerpf(h, -1.4, smoothstep(-9.0, 3.0, pd) * smoothstep(7.0, 15.0, d))
	h = lerpf(h, -2.6, 1.0 - smoothstep(-4.0, 12.0, _lay.inland(x, z)))
	return h


func _on_ground(x: float, z: float) -> Vector3:
	return Vector3(x, _ground_height(x, z), z)


func _walkable(x: float, z: float) -> bool:
	return _lay.margin(x, z) > 0.0 and _ground_height(x, z) > -0.25


func _build_terrain() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = GROUND
	for k in 4:
		var look: Dictionary = OverworldLooks.LOOKS[OverworldLooks.NAMES[k]]
		mat.set_shader_parameter("a%d" % k, look.ground_a)
		mat.set_shader_parameter("b%d" % k, look.ground_b)
		mat.set_shader_parameter("h%d" % k, look.hill)
		mat.set_shader_parameter("r%d" % k, look.road)
	var tex := NoiseTexture2D.new()
	tex.noise = _noise
	tex.width = 512
	tex.height = 512
	tex.seamless = true
	mat.set_shader_parameter("patches", tex)
	var b := _lay.bounds
	var nx := ceili(b.size.x / CHUNK)
	var nz := ceili(b.size.y / CHUNK)
	var cells := int(CHUNK / GRID)
	var side := cells + 3
	var terrain := Node3D.new()
	terrain.name = "Terrain"
	add_child(terrain)
	var count := 0
	for cz in nz:
		for cx in nx:
			var o := b.position + Vector2(cx, cz) * CHUNK
			var centre := o + Vector2(CHUNK, CHUNK) * 0.5
			if _lay.road_dist(centre.x, centre.y) > REACH_LAND or _lay.inland(centre.x, centre.y) < -30.0:
				continue
			var heights := PackedFloat32Array()
			heights.resize(side * side)
			for iz in side:
				for ix in side:
					heights[iz * side + ix] = _ground_height(o.x + (ix - 1) * GRID, o.y + (iz - 1) * GRID)
			var verts := PackedVector3Array()
			var norms := PackedVector3Array()
			var cols := PackedColorArray()
			var uv := PackedVector2Array()
			var uv2 := PackedVector2Array()
			for iz in cells + 1:
				for ix in cells + 1:
					var x := o.x + ix * GRID
					var z := o.y + iz * GRID
					var hi := (iz + 1) * side + ix + 1
					verts.append(Vector3(x, heights[hi], z))
					norms.append(Vector3(heights[hi - 1] - heights[hi + 1], 2.0 * GRID, heights[hi - side] - heights[hi + side]).normalized())
					var lw := OverworldLooks.region_weights(_lay, x, z)
					uv.append(Vector2(lw.x, lw.y))
					uv2.append(Vector2(lw.z, lw.w))
					cols.append(Color(minf(_lay.road_dist(x, z) / 16.0, 1.0), 0, 0, 1))
			var idx := PackedInt32Array()
			for iz in cells:
				for ix in cells:
					var i0 := iz * (cells + 1) + ix
					var i2 := i0 + cells + 1
					idx.append_array([i0, i0 + 1, i2, i0 + 1, i2 + 1, i2])
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = verts
			arrays[Mesh.ARRAY_NORMAL] = norms
			arrays[Mesh.ARRAY_COLOR] = cols
			arrays[Mesh.ARRAY_TEX_UV] = uv
			arrays[Mesh.ARRAY_TEX_UV2] = uv2
			arrays[Mesh.ARRAY_INDEX] = idx
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = mat
			terrain.add_child(mi)
			count += 1
	print("Overworld: %d terrain chunks" % count)


func _build_water() -> void:
	var plane := PlaneMesh.new()
	plane.size = _lay.bounds.size + Vector2(400, 400)
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = WATER
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(_lay.bounds.get_center().x, 0.0, _lay.bounds.get_center().y)
	add_child(mi)


# --- light and looks -------------------------------------------------------------------------------------------

func _build_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.42, 0.78)
	sky_mat.sky_horizon_color = Color(0.97, 0.74, 0.52)
	sky_mat.ground_horizon_color = Color(0.97, 0.74, 0.52)
	sky_mat.ground_bottom_color = Color(0.30, 0.38, 0.30)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.glow_enabled = true
	_env.glow_intensity = 0.28
	_env.glow_bloom = 0.1
	_env.glow_hdr_threshold = 0.9
	_env.fog_enabled = true
	_env.fog_sun_scatter = 0.25
	_env.adjustment_enabled = true
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.directional_shadow_max_distance = 60.0
	_sun.shadow_blur = 1.4
	add_child(_sun)
	var dot := GradientTexture2D.new()
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	dot.width = 64
	dot.height = 64
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	dot.gradient = g
	for k in 4:
		var look: Dictionary = OverworldLooks.LOOKS[OverworldLooks.NAMES[k]]
		var p := GPUParticles3D.new()
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(34, 4, 34)
		pm.direction = Vector3(0, 1, 0)
		pm.spread = 180.0
		pm.initial_velocity_min = float(look.mote_speed) * 0.4
		pm.initial_velocity_max = float(look.mote_speed)
		pm.gravity = Vector3(0, float(look.mote_rise), 0)
		pm.scale_min = 0.7
		pm.scale_max = 1.3
		p.process_material = pm
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * float(look.mote_size)
		var qm := StandardMaterial3D.new()
		qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		qm.albedo_texture = dot
		qm.albedo_color = look.mote
		qm.disable_receive_shadows = true
		quad.material = qm
		p.draw_pass_1 = quad
		p.amount = 90 if look.mote_size < 1.0 else 28
		p.lifetime = 9.0
		p.local_coords = false
		p.visibility_aabb = AABB(Vector3(-40, -10, -40), Vector3(80, 30, 80))
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		_motes.append(p)


## Mixes the four looks by `_look_w` and puts the result on the sun, the air and the motes.
func _apply_look(_snap: bool) -> void:
	var look := OverworldLooks.blend(_look_w)
	_sun.light_color = look.sun_colour
	_sun.light_energy = look.sun_energy
	_sun.rotation_degrees = Vector3(look.sun_pitch, look.sun_yaw, 0.0)
	_env.ambient_light_color = look.ambient
	_env.ambient_light_energy = look.ambient_energy
	_env.fog_light_color = look.fog
	_env.fog_density = look.fog_density
	_env.adjustment_saturation = look.saturation
	_env.adjustment_contrast = look.contrast
	_env.tonemap_exposure = look.exposure
	for k in 4:
		_motes[k].emitting = _look_w[k] > 0.05
		_motes[k].amount_ratio = clampf(_look_w[k], 0.05, 1.0)
		_motes[k].position = _pip.position + Vector3(0, 3.0, 0) if _pip != null else Vector3.ZERO


# --- regions and landmarks -------------------------------------------------------------------------------------

func _build_regions() -> void:
	for id: String in _lay.regions:
		var r: Dictionary = _lay.regions[id]
		var m := OverworldRegions.build(id, float(r.radius), seed_value + id.hash() % 1000)
		m.position = Vector3(r.p.x, _plaza_h[id], r.p.y)
		add_child(m)
		add_obstacle_circle(r.p, float(r.radius) * 0.72, true)
		var label := Label3D.new()
		label.text = String(r.name)
		label.pixel_size = 0.02
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.outline_size = 14
		label.position = Vector3(r.p.x, _plaza_h[id] + 11.0, r.p.y)
		add_child(label)


func add_obstacle_circle(p: Vector2, radius: float, fixed: bool) -> void:
	# A big circle is a ring of small ones so the hash grid stays cheap.
	var steps := maxi(1, int(radius / 2.2))
	if steps == 1:
		_add_obstacle(p.x, p.y, radius, fixed)
		return
	_add_obstacle(p.x, p.y, radius * 0.55, fixed)
	for i in 14:
		var a := TAU * float(i) / 14.0
		_add_obstacle(p.x + cos(a) * radius * 0.82, p.y + sin(a) * radius * 0.82, radius * 0.3, fixed)


func _place_landmarks() -> void:
	var blocks := {"windmill": 3.4, "ruin": 3.0, "shrine": 1.8, "signpost": 0.7, "lone_tree": 1.1, "rock_arch": 2.0}
	for lm: Dictionary in _lay.landmarks:
		var p := Vector2(lm.p[0], lm.p[1])
		var kind := String(lm.get("kind", ""))
		var s := float(lm.get("scale", 1.0))
		var n := OverworldRegions.landmark(kind, s)
		var y := float(lm.get("yaw", 0.0))
		n.position = _on_ground(p.x, p.y)
		n.rotation.y = deg_to_rad(y)
		add_child(n)
		_keep_clear.append(Vector3(p.x, p.y, 6.0 * s))
		var r: float = blocks.get(kind, 1.5) * s
		if kind == "rock_arch":
			var side := Vector2(cos(deg_to_rad(y)), -sin(deg_to_rad(y))) * 3.2 * s
			_add_obstacle(p.x + side.x, p.y + side.y, r, true)
			_add_obstacle(p.x - side.x, p.y - side.y, r, true)
		else:
			_add_obstacle(p.x, p.y, r, true)


# --- props, by rule --------------------------------------------------------------------------------------------

## Scatters every chunk from its stretch's seed (a reroll adds to it), then flushes one MultiMesh per model per chunk.
func _scatter() -> void:
	if _scatter_root != null:
		_scatter_root.queue_free()
	_scatter_root = Node3D.new()
	_scatter_root.name = "Scatter"
	add_child(_scatter_root)
	_scatter_obs.clear()
	_tree_marks = PackedVector2Array()
	_prop_count = 0
	var b := _lay.bounds
	var nx := ceili(b.size.x / SCATTER_CHUNK)
	var nz := ceili(b.size.y / SCATTER_CHUNK)
	for cz in nz:
		for cx in nx:
			var o := b.position + Vector2(cx, cz) * SCATTER_CHUNK
			var centre := o + Vector2(SCATTER_CHUNK, SCATTER_CHUNK) * 0.5
			if _lay.road_dist(centre.x, centre.y) > REACH_LAND + 30.0 or _lay.inland(centre.x, centre.y) < -30.0:
				continue
			var st := maxi(_lay.pt_stretch[_lay.nearest_index(centre.x, centre.y)], 0)
			var stretch_seed := int((_lay.stretches[st] as Dictionary).get("scatterSeed", 1000 + st)) if st < _lay.stretches.size() else 1000
			_rng.seed = stretch_seed * 1000003 + cx * 7919 + cz * 104729 + _scatter_bump * 31
			var batches := {}
			_scatter_chunk(o, batches)
			_flush(batches, NATURE)
	_roadside()
	print("Overworld: %d props" % _prop_count)


func _near_clear(x: float, z: float, extra := 0.0) -> bool:
	for c in _keep_clear:
		if Vector2(x - c.x, z - c.y).length() < c.z + extra:
			return true
	return false


## A model and the look it belongs to, picked by the biome weights at a point.
func _kit_for(w: PackedFloat32Array, category: String) -> Array:
	var u := _rng.randf()
	var pick := 0
	var acc := 0.0
	for i in w.size():
		acc += w[i]
		if u <= acc:
			pick = i
			break
	var parts := _lay.biome_look[pick].split("+")
	var look: String = parts[_rng.randi() % parts.size()]
	var models: Array = (KITS.get(look, KITS["wickwater"]) as Dictionary)[category]
	return [models[_rng.randi() % models.size()], look]


func _foliage_tint(look: String) -> Color:
	var c: Color = FOLIAGE.get(look, FOLIAGE["wickwater"])
	var v := _rng.randf_range(0.82, 1.15)
	return Color(c.r * v, c.g * v * _rng.randf_range(0.94, 1.06), c.b * v, 1.0)


func _scatter_chunk(o: Vector2, batches: Dictionary) -> void:
	var area := SCATTER_CHUNK * SCATTER_CHUNK / 1000.0
	var max_n := {"trees": 0.0, "grass": 0.0, "rocks": 0.0, "reeds": 0.0}
	for sc: Dictionary in _lay.biome_scatter:
		for key: String in max_n:
			max_n[key] = maxf(max_n[key], float(sc.get(key, 0.0)) * float(DENSITY_SCALE[key]))
	# category: [road clear, scale min, scale max, block, tries multiplier]
	var cats := {
		"trees": [6.0, 2.6, 3.8, 0.6, 2.5], "grass": [2.2, 1.8, 3.0, 0.0, 1.0],
		"rocks": [4.0, 2.2, 4.0, 0.6, 1.0], "reeds": [3.0, 2.0, 3.2, 0.0, 1.0],
	}
	for cat: String in cats:
		var spec: Array = cats[cat]
		var tries := int(float(max_n[cat]) * area * density * float(spec[4]))
		for i in tries:
			var x := o.x + _rng.randf() * SCATTER_CHUNK
			var z := o.y + _rng.randf() * SCATTER_CHUNK
			var info := _lay.road_info(x, z)
			var d := info.x
			if d < float(spec[0]) or d > REACH_LAND + 20.0:
				continue
			var band := info.z - d
			var inl := _lay.inland(x, z)
			if inl < 8.0:
				continue
			var wall := band < 0.0
			var wall_ok := cat == "trees" or cat == "rocks"
			if wall and (not wall_ok or band < -70.0):
				continue
			var pd := _lay.pond(x, z)
			if cat == "reeds":
				if pd > 3.0 or pd < -16.0:
					continue
			elif pd > -2.0:
				continue
			if _near_clear(x, z):
				continue
			var w := _lay.biome_weights(x, z)
			var dens := 0.0
			for k in w.size():
				dens += w[k] * float((_lay.biome_scatter[k] as Dictionary).get(cat, 0.0)) * float(DENSITY_SCALE[cat])
			var boost := 2.5 if (wall and cat == "trees") else 1.0
			if _rng.randf() * float(max_n[cat]) * float(spec[4]) > dens * boost:
				continue
			if cat == "reeds":
				boost = 1.0
			var kit := _kit_for(w, cat)
			var model: String = kit[0]
			var sc_by := _rng.randf_range(float(spec[1]), float(spec[2]))
			if cat == "reeds":
				sc_by *= 1.2
			_place(batches, model, Vector3(x, 0.0, z), _rng.randf() * TAU, sc_by, float(spec[3]) if band > -4.0 else 0.0, -0.02, _foliage_tint(kit[1]))
			if cat == "trees" and _rng.randf() < 0.6:
				_tree_marks.append(Vector2(x, z))
	# Decor per look: flowers, bushes, mushrooms, logs.
	for k in 4:
		var look: Dictionary = KITS[OverworldLooks.NAMES[k]]
		for decor: Array in look.decor:
			var tries := int(float(decor[1]) * area * density)
			for i in tries:
				var x := o.x + _rng.randf() * SCATTER_CHUNK
				var z := o.y + _rng.randf() * SCATTER_CHUNK
				var info := _lay.road_info(x, z)
				if info.x < 2.4 or info.x > info.z + 4.0 or _lay.inland(x, z) < 8.0 or _lay.pond(x, z) > -2.0:
					continue
				if _near_clear(x, z):
					continue
				if _rng.randf() > OverworldLooks.region_weights(_lay, x, z)[k]:
					continue
				var models: Array = decor[0]
				_place(batches, models[_rng.randi() % models.size()], Vector3(x, 0.0, z), _rng.randf() * TAU,
						_rng.randf_range(float(decor[2]), float(decor[3])), 0.0, -0.02, _foliage_tint(OverworldLooks.NAMES[k]))
	# Lily pads on the ponds.
	for i in int(5.0 * area * density):
		var x := o.x + _rng.randf() * SCATTER_CHUNK
		var z := o.y + _rng.randf() * SCATTER_CHUNK
		var pd := _lay.pond(x, z)
		if pd > 2.0 and pd < 30.0:
			_place(batches, "lily_large", Vector3(x, 0.0, z), _rng.randf() * TAU, _rng.randf_range(1.6, 2.6), 0.0, 0.03, _foliage_tint("tidesend"))


## Lanterns, fences and posts along the road, by region: festival leftovers near Wickwater, fences near Tendwell.
func _roadside() -> void:
	var towns := {}
	var orchard := {}
	_rng.seed = seed_value + _scatter_bump * 17
	var i := 2
	while i < _lay.pts.size() - 2:
		i += 2
		if i >= _lay.pts.size() - 2:
			break
		if _lay.pt_start[i] == 1:
			continue
		var p := _lay.pts[i]
		var dir := (_lay.pts[i + 1] - _lay.pts[i - 1]).normalized()
		var side := Vector2(-dir.y, dir.x) * (1.0 if _rng.randf() < 0.5 else -1.0)
		var at := p + side * _rng.randf_range(4.6, 6.4)
		if (i >> 1) % 4 != 0 and OverworldLooks.region_weights(_lay, p.x, p.y).x > 0.45:
			continue
		if _near_clear(at.x, at.y) or _lay.pond(at.x, at.y) > -2.0 or _lay.inland(at.x, at.y) < 8.0:
			continue
		var lw := OverworldLooks.region_weights(_lay, at.x, at.y)
		if lw.x > 0.45:
			_place(towns, "lantern", Vector3(at.x, 0.0, at.y), 0.0, 2.4, 0.0)
		elif lw.z > 0.45:
			# Orchard rows: apple-ish trees in a line beside the road.
			for off: float in [9.0, 15.0]:
				var q := p + side * off
				if not _near_clear(q.x, q.y) and _lay.pond(q.x, q.y) < -2.0 and _lay.inland(q.x, q.y) > 8.0:
					_place(orchard, "tree_default", Vector3(q.x, 0.0, q.y), _rng.randf() * TAU, 2.5, 0.6, -0.02, _foliage_tint("tendwell"))
	_flush(towns, TOWN)
	_flush(orchard, NATURE)


func _place(batches: Dictionary, model: String, pos: Vector3, yaw: float, scale_by: float, block: float, lift := -0.02, tint := Color.WHITE) -> void:
	if not batches.has(model):
		batches[model] = {"x": [], "c": []}
	pos.y = maxf(_ground_height(pos.x, pos.z), 0.0) + lift if lift > 0.0 else _ground_height(pos.x, pos.z) + lift
	(batches[model]["x"] as Array).append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_by), pos))
	(batches[model]["c"] as Array).append(tint)
	_prop_count += 1
	if block > 0.0:
		_add_obstacle(pos.x, pos.z, block * scale_by * 0.5 + 0.3, false)


func _add_obstacle(x: float, z: float, r: float, fixed: bool) -> void:
	var key := Vector2i(floori(x / 8.0), floori(z / 8.0))
	var store := _obstacles if fixed else _scatter_obs
	if not store.has(key):
		store[key] = []
	(store[key] as Array).append(Vector3(x, r, z))


var _prop_mats := {}


## The kit's flat-colour materials made into `overworld_prop.gdshader` ones (textured town pieces are left alone).
func _prop_material(src: Material, model: String) -> Material:
	if not (src is BaseMaterial3D) or (src as BaseMaterial3D).albedo_texture != null:
		return src
	var m := src as BaseMaterial3D
	var key := "%s|%s" % [m.resource_name, model.begins_with("tree") or model.begins_with("plant") or model.begins_with("grass") or model.begins_with("flower")]
	if _prop_mats.has(key):
		return _prop_mats[key]
	var sm := ShaderMaterial.new()
	sm.shader = PROP
	var is_foliage := m.resource_name in FOLIAGE_MATS
	sm.set_shader_parameter("foliage", 1.0 if is_foliage else 0.0)
	sm.set_shader_parameter("base", FIXED_MATS.get(m.resource_name, m.albedo_color))
	var swaying := model.begins_with("tree") or model.begins_with("plant") or model.begins_with("grass") or model.begins_with("flower")
	sm.set_shader_parameter("sway", (0.05 if model.begins_with("tree") else 0.09) if swaying else 0.0)
	_prop_mats[key] = sm
	return sm


func _flush(batches: Dictionary, pattern: String) -> void:
	for model: String in batches:
		var packed := load(pattern % model) as PackedScene
		if packed == null:
			continue
		var xforms: Array = batches[model]["x"]
		var tints: Array = batches[model]["c"]
		var inst := packed.instantiate() as Node3D
		var no_shadow := model.begins_with("grass") or model.begins_with("flower") or model.begins_with("lily")
		for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
			var local := Transform3D.IDENTITY
			var n: Node = mi
			while n != null and n != inst:
				if n is Node3D:
					local = (n as Node3D).transform * local
				n = n.get_parent()
			var mesh := mi.mesh
			if pattern == NATURE:
				mesh = mi.mesh.duplicate() as Mesh
				for s in mesh.get_surface_count():
					mesh.surface_set_material(s, _prop_material(mi.mesh.surface_get_material(s), model))
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = pattern == NATURE
			mm.mesh = mesh
			mm.instance_count = xforms.size()
			for i in xforms.size():
				mm.set_instance_transform(i, (xforms[i] as Transform3D) * local)
				if mm.use_colors:
					mm.set_instance_color(i, tints[i])
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if no_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			mmi.visibility_range_end = 150.0
			_scatter_root.add_child(mmi)
		inst.free()


# --- gates and rings -------------------------------------------------------------------------------------------

func _build_markers() -> void:
	var stones := (load(NATURE % "path_stoneCircle") as PackedScene)
	for id: String in _lay.regions:
		var r: Dictionary = _lay.regions[id]
		var chain_id: String = r.chain
		var main := _on_ground(r.main.x, r.main.y)
		var second := _on_ground(r.second.x, r.second.y)
		_spots[chain_id] = main
		_gates2[chain_id] = second
		for gate: Vector3 in [main, second]:
			_marker(chain_id, gate, true, stones)
	for id: String in _lay.chokepoints:
		var c: Dictionary = _lay.chokepoints[id]
		var at := _on_ground(c.p.x, c.p.y)
		_spots[id] = at
		_marker(id, at, false, stones)
	for spot: Dictionary in _lay.side_spots:
		var q := _on_ground(spot.p[0], spot.p[1])
		var lab := Label3D.new()
		lab.text = "?"
		lab.pixel_size = 0.02
		lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lab.no_depth_test = true
		lab.position = q + Vector3(0, 2.5, 0)
		add_child(lab)


func _marker(id: String, at: Vector3, is_hub: bool, stones: PackedScene) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.35, 0.3) if is_hub else Color(1, 0.9, 0.3)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var ring := TorusMesh.new()
	ring.outer_radius = 3.0 if is_hub else 1.5
	ring.inner_radius = ring.outer_radius - (0.3 if is_hub else 0.2)
	var mi := MeshInstance3D.new()
	mi.mesh = ring
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at + Vector3(0, 0.15, 0)
	add_child(mi)
	if not is_hub:
		_marks[id] = mat
	else:
		var floor_stones := stones.instantiate() as Node3D
		floor_stones.position = at + Vector3(0, 0.03, 0)
		floor_stones.scale = Vector3.ONE * 4.5
		add_child(floor_stones)
	if not is_hub:
		var label := Label3D.new()
		label.text = id
		label.pixel_size = 0.008
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.outline_size = 10
		label.position = at + Vector3(0, 2.4, 0)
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


func _place_pip() -> void:
	if _resume != Vector3.INF:
		_pip.position = _on_ground(_resume.x, _resume.z)
		_resume = Vector3.INF
		return
	var marker := Playthrough.arrive_marker
	if _lay.region_by_chain.has(marker):
		var at := _lay.exit_spot(marker)
		_pip.position = _on_ground(at.x, at.y)
	elif _spots.has(marker):
		var s: Vector3 = _spots[marker]
		var dir := Vector2.ZERO
		var j := _lay.nearest_index(s.x, s.z)
		if j > 0 and j < _lay.pts.size() - 1:
			dir = (_lay.pts[j + 1] - _lay.pts[j - 1]).normalized()
		_pip.position = _on_ground(s.x + dir.x * 4.0, s.z + dir.y * 4.0)
	else:
		var at := _lay.exit_spot("H1")
		_pip.position = _on_ground(at.x, at.y)


func _play(clip: String, pace: float) -> void:
	if _anim.has_animation(clip) and _anim.current_animation != clip:
		_anim.play(clip, 0.15)
	_anim.speed_scale = pace


func _cam_offset() -> Vector3:
	var pitch := deg_to_rad(cam_pitch)
	return Basis(Vector3.UP, _cam_yaw) * Vector3(0.0, sin(pitch) * cam_distance, cos(pitch) * cam_distance)


func _aim_camera() -> void:
	_camera.look_at(_pip.position + Vector3(0, 1.0, 0), Vector3.UP)


# --- play ------------------------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("run_toggle"):
		_running = not _running
	elif event.is_action_pressed("camera_left"):
		_cam_step -= 1
	elif event.is_action_pressed("camera_right"):
		_cam_step += 1
	elif event.is_action_pressed("map"):
		if _minimap != null:
			_minimap.toggle_full()
	elif event.is_action_pressed(REROLL):
		_scatter_bump += 1
		_scatter()
		_minimap.set_trees(_tree_marks)


func _physics_process(delta: float) -> void:
	var frozen := _busy or ScreenChanger.busy or DialogueBox.is_open(get_tree()) or (_minimap != null and _minimap.is_full())
	if not frozen:
		_walk(delta)
		_check_triggers()
	else:
		_play("pip_idle", 1.0)
	_cam_yaw = lerp_angle(_cam_yaw, float(_cam_step) * PI * 0.25, minf(1.0, delta * 7.0))
	_camera.position = _camera.position.lerp(_pip.position + _cam_offset(), minf(1.0, delta * 6.0))
	_aim_camera()
	var target := OverworldLooks.region_weights(_lay, _pip.position.x, _pip.position.z)
	_look_w = _look_w.lerp(target, minf(1.0, delta * 1.5))
	_apply_look(false)
	_minimap.follow(Vector2(_pip.position.x, _pip.position.z), _yaw, _cam_yaw)


func _walk(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input.length() < 0.05:
		_play("pip_idle", 1.0)
		return
	var speed := run_speed if _running else walk_speed
	var dir3 := Basis(Vector3.UP, _cam_yaw) * Vector3(input.x, 0.0, input.y)
	var dir := Vector2(dir3.x, dir3.z)
	var from := Vector2(_pip.position.x, _pip.position.z)
	var p := _slide(from, dir * speed * delta)
	_pip.position = _on_ground(p.x, p.y)
	_yaw = rotate_toward(_yaw, atan2(dir.x, dir.y), 14.0 * delta)
	_pip.rotation.y = _yaw
	_play("pip_walk", speed / walk_speed)
	var moved := from.distance_to(p)
	_walked += moved
	_minimap.reveal(p)
	if encounters and moved > 0.0 and _walked > 40.0:
		var road_d := _lay.road_dist(p.x, p.y)
		if road_d > 12.0:
			_enc_charge += moved * clampf((road_d - 12.0) / 70.0, 0.15, 1.0)
			if _enc_charge >= _enc_limit:
				_enc_charge = 0.0
				_enc_limit = randf_range(80.0, 150.0)
				_run(_encounter)


## Tries the whole step, then each axis alone, so Pip slides along an edge instead of sticking to it.
func _slide(from: Vector2, step: Vector2) -> Vector2:
	for attempt: Vector2 in [step, Vector2(step.x, 0.0), Vector2(0.0, step.y)]:
		var q := _collide(from + attempt)
		if q.distance_to(from + attempt) < 0.01 and _walkable(q.x, q.y):
			return q
	return from


func _collide(p: Vector2) -> Vector2:
	var cell := Vector2i(floori(p.x / 8.0), floori(p.y / 8.0))
	for store: Dictionary in [_obstacles, _scatter_obs]:
		for cx in range(cell.x - 1, cell.x + 2):
			for cz in range(cell.y - 1, cell.y + 2):
				var list: Array = store.get(Vector2i(cx, cz), [])
				for o: Vector3 in list:
					var d := p - Vector2(o.x, o.z)
					if d.length() < o.y:
						p = Vector2(o.x, o.z) + (d.normalized() if d.length() > 0.001 else Vector2.RIGHT) * o.y
	return p


func _near(id: String) -> bool:
	var s: Vector3 = _spots[id]
	if Vector2(_pip.position.x - s.x, _pip.position.z - s.z).length() < REACH + (0.8 if _lay.region_by_chain.has(id) else 0.0):
		return true
	if _gates2.has(id):
		var g: Vector3 = _gates2[id]
		return Vector2(_pip.position.x - g.x, _pip.position.z - g.z).length() < REACH + 0.8
	return false


func _check_triggers() -> void:
	for id: String in _lay.chokepoints:
		var scene_id: String = Flat.ZONES[id][1]
		var done := Playthrough.done(scene_id)
		(_marks[id] as StandardMaterial3D).albedo_color = Color(0.3, 0.3, 0.3) if done else Color(1, 0.9, 0.3)
		if not done and _near(id):
			_run(func() -> void: await Playthrough.play(get_tree(), scene_id))
			return
	for hub: String in _lay.region_by_chain:
		if _near(hub):
			if hub == "Lowmere":
				_run(_lowmere)
			elif Playthrough.arrive_marker != hub or not Playthrough.done("enter:" + hub):
				_run(func() -> void: _enter_hub(hub))
			return
	# Walking off a region's gate lets it be entered again.
	if _spots.has(Playthrough.arrive_marker):
		var far := true
		var here := Vector2(_pip.position.x, _pip.position.z)
		for gate: Variant in [_spots[Playthrough.arrive_marker], _gates2.get(Playthrough.arrive_marker, Vector3(1e9, 0, 1e9))]:
			var g := gate as Vector3
			far = far and here.distance_to(Vector2(g.x, g.z)) > 9.0
		if far:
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
	_minimap.save_fog()
	ScreenChanger.go(screen, &"")
	await ScreenChanger.arrived


func _lowmere() -> void:
	for id in Playthrough.scenes_at("lowmere"):
		await Playthrough.play(get_tree(), id)
	get_tree().change_scene_to_file("res://scenes/credits.tscn")


## A random fight off the road: the murk swirl, the battle, and back here where he stood.
func _encounter() -> void:
	_resume = _pip.position
	_minimap.save_fog()
	Combat.return_to = scene_file_path
	Combat.last_result = ""
	ScreenChanger.go(Combat.TURN_SCENE, &"", ScreenChanger.Style.MURK_SWIRL)
	await ScreenChanger.arrived


## Whether a chain id (a region or a ring) is finished, for the minimap's "next goal" marker and reached icons.
func _goal_done(id: String) -> bool:
	if _lay.region_by_chain.has(id):
		return bool(GameState.get_flag("enter:" + id))
	return Playthrough.done(Flat.ZONES[id][1])
