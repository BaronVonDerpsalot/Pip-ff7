extends Node3D
class_name PrologueOverworld
## The Prologue's overworld (THE-172): one short stretch of 3D land between the marsh and Wickwater. Pip walks in from
## the marsh at the south end, mountains close in on every side, and the only way on is a narrow pass to the north
## where Wickwater's gate stands. Stepping through the gate opens Wickwater in 3D. No minimap, no
## encounters, no side spots: those belong to the post-Christmas overworld (docs/plans/overworld-design.md).
## Made like overworld_fancy.gd (Kenney kit scattered in MultiMesh batches, toon Pip, chase camera) and wearing
## Wickwater's golden late-afternoon light (DECISIONS 2026-12-17). Everything is rebuilt from `seed_value` at load.
## The land is a heightfield: the valley floor is flat-ish, and outside it the ground climbs into mountains steep
## enough that `walkable` says no, so there is no invisible wall to bump into, only a mountain.

const NATURE := "res://assets/fancy_world/models/%s.glb"
const TOWN := "res://assets/fancy_world/town/%s.glb"
const HOUSES := "res://assets/town3d/%s.glb"
const PIP := preload("res://assets/pip/live3d/pip_live.glb")
const PIP_TEX := preload("res://assets/pip/live3d/pip_live_pip_base_belly.png")
const PIP_BROW := preload("res://assets/pip/live3d/pip_live_pip texture.png")
const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const SWAY := preload("res://scripts/fancy_world_sway.gdshader")
const GROUND := preload("res://scripts/overworld_ground.gdshader")
const LINES := "res://lines/prologue.txt"
const BEAT := "pr_overworld"

## Where the gate leads: Wickwater in 3D (a shut region in a build that hasn't unlocked it: the end card).
const WICKWATER := "res://scenes/wickwater_3d.tscn"

@export var seed_value := 7
@export var pip_height := 1.2
@export var walk_speed := 5.5
@export var run_speed := 11.0
@export_range(0.2, 2.0) var density := 1.0

## The land, in metres: Pip arrives at z = START_Z (south) and the gate is at z = GATE_Z (north).
const START_Z := 54.0
const GATE_Z := -69.0
const SOUTH_END := 62.0
const NORTH_END := -88.0
## Half the width of the valley floor, and of the pass in the middle of the land.
const BOWL_HALF := 32.0
const PASS_HALF := 5.5
const WALK_MAX_H := 1.8
const MESH_X := 112.0
const MESH_Z_MIN := -112.0
const MESH_Z_MAX := 100.0
const CELL := 2.0
const GATE_REACH := 3.4

var _pip: Node3D
var _anim: AnimationPlayer
var _camera: Camera3D
var _noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _busy := false
var _yaw := 0.0
var _running := false
var _firefly: Node3D
var _firefly_t := 0.0
var _obstacles := {}   # Vector2i cell -> Array of Vector3(x, radius, z)
var _prop_count := 0
## For probes: what the last move did.
var last_blocked := false


func _ready() -> void:
	_rng.seed = seed_value
	_noise.seed = seed_value
	_noise.frequency = 0.03
	_build_environment()
	_build_ground()
	_scatter()
	_build_gate()
	_build_pip()
	_build_firefly()
	_camera = Camera3D.new()
	_camera.fov = 50.0
	_camera.far = 260.0
	add_child(_camera)
	_pip.position = _on_ground(road_x(START_Z), START_Z)
	_yaw = PI  # facing north, up the valley
	var back := SaveGame.take_arrival(scene_file_path)
	if not back.is_empty() and back["position"] is Vector3:  # a loaded save: where Pip stood
		_pip.position = back["position"]
		_yaw = float(back["heading"])
	_pip.rotation.y = _yaw
	_camera.position = _camera_target()
	_aim_camera()
	_firefly.position = _pip.position + Vector3(-0.8, 1.9, 0.4)
	_play("pip_idle", 1.0)
	_intro_beat.call_deferred()
	if back.is_empty():
		_autosave_arrival.call_deferred()


## Where Pip stands, for SaveGame and the pause menu: {} while something else has him.
func save_spot() -> Dictionary:
	if _pip == null or _busy:
		return {}
	return {"position": _pip.position, "heading": _yaw}


## Coming in from another scene autosaves, as on the painted screens.
func _autosave_arrival() -> void:
	if not ScreenChanger.busy or get_tree().current_scene != self:
		return
	await ScreenChanger.arrived
	if is_inside_tree():
		SaveGame.autosave(self)


# --- the land --------------------------------------------------------------------------------------------------

## The road's x at z: a lazy S-bend that comes back to the middle at the gate.
func road_x(z: float) -> float:
	return 9.0 * sin(z * 0.047) * smoothstep(GATE_Z - 4.0, GATE_Z + 40.0, z)


## Half the valley's width at z: a wide bowl round the arrival, narrowing into the pass, then a little wider again
## behind the gate for the first houses of Wickwater.
func valley_half(z: float) -> float:
	var narrow := smoothstep(-8.0, -44.0, z)  # 0 in the bowl, 1 inside the pass
	var half := lerpf(BOWL_HALF + 4.0 * sin(z * 0.07), PASS_HALF, narrow)
	return half + 6.0 * smoothstep(GATE_Z + 1.0, GATE_Z - 6.0, z)


## How far outside the valley (metres, 0 inside) the point is, counting the closed south and north ends.
func _outside(x: float, z: float) -> float:
	var side := absf(x - road_x(z)) - valley_half(z)
	return maxf(side, maxf(z - SOUTH_END, NORTH_END - z))


func ground_height(x: float, z: float) -> float:
	var out := _outside(x, z)
	var n := _noise.get_noise_2d(x, z) * 0.5 + 0.5
	var rise := smoothstep(0.0, 13.0, out)
	var peaks := 26.0 + 22.0 * n + 0.18 * maxf(out, 0.0)
	return rise * peaks + _noise.get_noise_2d(x * 3.0, z * 3.0) * 0.06 + _noise.get_noise_2d(x * 0.5, z * 0.5) * 0.35


func walkable(x: float, z: float) -> bool:
	return ground_height(x, z) < WALK_MAX_H


func _on_ground(x: float, z: float) -> Vector3:
	return Vector3(x, ground_height(x, z), z)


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
	env.fog_density = 0.008
	env.fog_sun_scatter = 0.35
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.06
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30.0, -52.0, 0.0)
	sun.light_color = Color(1.0, 0.86, 0.66)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 60.0
	sun.shadow_blur = 1.4
	add_child(sun)


func _build_ground() -> void:
	var nx := int(MESH_X * 2.0 / CELL)
	var nz := int((MESH_Z_MAX - MESH_Z_MIN) / CELL)
	var side := nx + 1
	var verts := PackedVector3Array()
	var colours := PackedColorArray()
	var heights := PackedFloat32Array()
	verts.resize(side * (nz + 1))
	colours.resize(side * (nz + 1))
	heights.resize(side * (nz + 1))
	for iz in nz + 1:
		for ix in side:
			var x := -MESH_X + ix * CELL
			var z := MESH_Z_MIN + iz * CELL
			var h := ground_height(x, z)
			heights[iz * side + ix] = h
			verts[iz * side + ix] = Vector3(x, h, z)
			# r: the road (a packed-earth strip on the valley floor), g: 0, the marsh-edge greens.
			var d := absf(x - road_x(z))
			colours[iz * side + ix] = Color(1.0 - smoothstep(1.2, 2.8, d), 0.0, 0.0, 1.0)
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for iz in nz + 1:
		for ix in side:
			var hl := heights[iz * side + maxi(ix - 1, 0)]
			var hr := heights[iz * side + mini(ix + 1, side - 1)]
			var hu := heights[maxi(iz - 1, 0) * side + ix]
			var hd := heights[mini(iz + 1, nz) * side + ix]
			normals[iz * side + ix] = Vector3(hl - hr, 2.0 * CELL, hu - hd).normalized()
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
	mi.name = "Ground"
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


# --- props -----------------------------------------------------------------------------------------------------

## Scatters the valley's trees, bushes, flowers and rocks, and the pines and boulders on the mountain sides.
func _scatter() -> void:
	var batches := {}
	var oaks := ["tree_oak", "tree_default", "tree_fat", "tree_detailed", "tree_simple"]
	var pines := ["tree_pineTallA", "tree_pineTallB", "tree_pineRoundA", "tree_thin"]
	var bushes := ["plant_bush", "plant_bushLarge", "plant_bushDetailed"]
	var rocks := ["rock_largeA", "rock_largeB", "rock_largeC", "rock_tallA", "rock_tallC"]
	var small := ["rock_smallA", "rock_smallB", "stone_smallA", "stump_round", "log"]
	var flowers := ["flower_yellowA", "flower_yellowB", "flower_redA", "flower_purpleA"]
	var tries := int(5200.0 * density)
	for i in tries:
		var x := _rng.randf_range(-MESH_X + 4.0, MESH_X - 4.0)
		var z := _rng.randf_range(MESH_Z_MIN + 6.0, MESH_Z_MAX - 6.0)
		var out := _outside(x, z)
		var off := absf(x - road_x(z))
		if z > NORTH_END + 2.0 and z < GATE_Z + 8.0 and off < 10.0:
			continue  # keep the way to the gate and the square behind it clear
		if _near_start(x, z):
			continue
		var h := ground_height(x, z)
		var pick := _rng.randf()
		if out > 2.5:
			# Mountain: pines on the lower slopes, boulders higher up, nothing above the snow line of the toon look.
			if h > 40.0:
				continue
			if pick < 0.7 and h < 24.0:
				_place(batches, pines[_rng.randi() % pines.size()], x, z, _rng.randf_range(3.4, 5.2), 0.0)
			elif pick < 0.85:
				_place(batches, rocks[_rng.randi() % rocks.size()], x, z, _rng.randf_range(3.0, 6.0), 0.0)
		elif out > -3.0:
			# The foot of the mountains: a wall of trees, solid so Pip walks round them.
			if pick < 0.8:
				var model: String = pines[_rng.randi() % pines.size()] if pick < 0.4 else oaks[_rng.randi() % oaks.size()]
				_place(batches, model, x, z, _rng.randf_range(2.8, 4.2), 0.6)
		elif off > 4.5:
			if pick < 0.12:
				_place(batches, oaks[_rng.randi() % oaks.size()], x, z, _rng.randf_range(2.6, 3.8), 0.6)
			elif pick < 0.27:
				_place(batches, bushes[_rng.randi() % bushes.size()], x, z, _rng.randf_range(2.0, 3.0), 0.0)
			elif pick < 0.31:
				_place(batches, small[_rng.randi() % small.size()], x, z, _rng.randf_range(1.8, 2.8), 0.0)
			elif pick < 0.82:
				_place(batches, flowers[_rng.randi() % flowers.size()], x, z, _rng.randf_range(1.5, 2.3), 0.0)
			else:
				_place(batches, "grass_large", x, z, _rng.randf_range(1.2, 2.0), 0.0)
	# Flowers and grass tufts need many more than trees: a second dense pass across the valley floor.
	for i in int(3400.0 * density):
		var x := _rng.randf_range(-BOWL_HALF - 6.0, BOWL_HALF + 6.0)
		var z := _rng.randf_range(GATE_Z + 6.0, SOUTH_END - 2.0)
		var off := absf(x - road_x(z))
		if _outside(x, z) > -1.0 or off < 2.2 or _near_start(x, z):
			continue
		_place(batches, "grass" if _rng.randf() < 0.6 else flowers[_rng.randi() % flowers.size()], x, z,
				_rng.randf_range(1.3, 2.2), 0.0)
	_flush(batches, NATURE)
	print("Prologue overworld: %d props" % _prop_count)


func _near_start(x: float, z: float) -> bool:
	return Vector2(x - road_x(START_Z), z - START_Z).length() < 5.0


func _place(batches: Dictionary, model: String, x: float, z: float, scale_by: float, block: float) -> void:
	if not batches.has(model):
		batches[model] = []
	var yaw := _rng.randf() * TAU
	(batches[model] as Array).append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_by),
			Vector3(x, ground_height(x, z) - 0.02, z)))
	_prop_count += 1
	if block > 0.0:
		var key := Vector2i(floori(x / 8.0), floori(z / 8.0))
		if not _obstacles.has(key):
			_obstacles[key] = []
		(_obstacles[key] as Array).append(Vector3(x, block * scale_by * 0.5 + 0.3, z))


## One MultiMesh per model and mesh, so a thousand trees are a handful of draw calls (the web build and phones).
func _flush(batches: Dictionary, pattern: String) -> void:
	for model: String in batches:
		var packed := load(pattern % model) as PackedScene
		if packed == null:
			continue
		var xforms: Array = batches[model]
		var inst := packed.instantiate() as Node3D
		var swaying := model.begins_with("tree") or model.begins_with("plant") or model.begins_with("grass") or model.begins_with("flower")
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
			mmi.visibility_range_end = 190.0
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


# --- Wickwater's gate ------------------------------------------------------------------------------------------

## Fits `model` to `height` metres tall, stands it on the ground at (x, z) turned by `yaw`.
func _stand(path: String, x: float, z: float, yaw: float, height: float) -> Node3D:
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var node := packed.instantiate() as Node3D
	var wrapper := Node3D.new()
	wrapper.add_child(node)
	var top := 0.01
	var low := 0.0
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var box := mi.global_transform * mi.get_aabb() if mi.is_inside_tree() else mi.get_aabb()
		top = maxf(top, box.end.y)
		low = minf(low, box.position.y)
	var s := height / maxf(top - low, 0.01)
	node.scale = Vector3.ONE * s
	node.position.y = -low * s
	wrapper.position = _on_ground(x, z)
	wrapper.rotation.y = yaw
	add_child(wrapper)
	return wrapper


## The gate at the end of the pass: two wooden posts with a banner and a lantern each, and past it the first roofs
## of Wickwater (Meshy-made houses already in the game), so the way on is lit and obvious from the whole valley.
func _build_gate() -> void:
	var gx := road_x(GATE_Z)
	for sx in [-1.0, 1.0]:
		_stand(TOWN % "pillar-wood", gx + sx * 3.6, GATE_Z, 0.0, 6.0)
		_stand(TOWN % "lantern", gx + sx * 2.6, GATE_Z + 1.2, 0.0, 2.6)
		_stand(TOWN % "banner-red", gx + sx * 3.6, GATE_Z + 0.8, PI * 0.5 * sx, 3.2)
	# A glowing sign-light over the way in, so it reads from the far end of the valley.
	var glow := OmniLight3D.new()
	glow.position = _on_ground(gx, GATE_Z) + Vector3(0, 4.5, 1.5)
	glow.light_color = Color(1.0, 0.72, 0.4)
	glow.light_energy = 2.4
	glow.omni_range = 16.0
	add_child(glow)
	# Wickwater beyond: houses along both sides of the little square behind the gate, the tower at the end.
	var row := [["house_a", -9.5, -74.0, 0.9, 6.0], ["house_b", 9.5, -75.0, -0.9, 6.5], ["inn", -10.0, -82.0, 1.2, 8.0],
			["shop", 10.0, -83.0, -1.2, 6.5], ["tower", gx, -87.0, 0.0, 15.0]]
	for r: Array in row:
		_stand(HOUSES % r[0], gx + float(r[1]), float(r[2]), float(r[3]), float(r[4]))
	for z in [-73.0, -79.0]:
		for sx in [-1.0, 1.0]:
			_stand(TOWN % "lantern", gx + sx * 5.0, z, 0.0, 2.6)


## Whether Pip stands in the gate's mouth.
func at_gate() -> bool:
	return Vector2(_pip.position.x - road_x(GATE_Z), _pip.position.z - (GATE_Z - 1.0)).length() < GATE_REACH


# --- Pip and Firefly -------------------------------------------------------------------------------------------

func _build_pip() -> void:
	_pip = Node3D.new()
	_pip.name = "Pip"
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


## Firefly (kept simple, as in the marsh): a warm light with a glowing body that trails Pip's shoulder and lights the way.
func _build_firefly() -> void:
	_firefly = Node3D.new()
	_firefly.name = "Firefly"
	add_child(_firefly)
	var body := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.09
	ball.height = 0.18
	body.mesh = ball
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.95, 0.6)
	body.material_override = mat
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_firefly.add_child(body)
	var halo := Sprite3D.new()
	var grad := GradientTexture2D.new()
	grad.fill = GradientTexture2D.FILL_RADIAL
	grad.fill_from = Vector2(0.5, 0.5)
	grad.fill_to = Vector2(0.5, 0.0)
	grad.width = 64
	grad.height = 64
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1.0, 0.95, 0.6, 0.9), Color(1.0, 0.85, 0.35, 0.3), Color(1.0, 0.8, 0.3, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	grad.gradient = g
	halo.texture = grad
	halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	halo.shaded = false
	halo.pixel_size = 0.012
	halo.transparent = true
	halo.double_sided = true
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.modulate = Color(1, 1, 1, 0.9)
	_firefly.add_child(halo)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.85, 0.45)
	light.light_energy = 0.9
	light.omni_range = 6.0
	light.shadow_enabled = false
	_firefly.add_child(light)


func _play(clip: String, pace: float) -> void:
	if _anim != null and _anim.has_animation(clip) and _anim.current_animation != clip:
		_anim.play(clip, 0.15)
	if _anim != null:
		_anim.speed_scale = pace


## A high chase camera, about 50 degrees down (the compact FF7-scale overworld, DECISIONS 2026-12-17).
func _camera_target() -> Vector3:
	var t := _pip.position + Vector3(0.0, 13.0, 11.0)
	t.y = maxf(t.y, ground_height(t.x, t.z) + 3.0)
	return t


func _aim_camera() -> void:
	_camera.look_at(_pip.position + Vector3(0.0, 0.5, -4.0), Vector3.UP)


# --- play ------------------------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("run_toggle"):
		_running = not _running


func _physics_process(delta: float) -> void:
	if not (_busy or ScreenChanger.busy or DialogueBox.is_open(get_tree())):
		_walk(delta)
		if at_gate():
			_enter_wickwater()
	else:
		_play("pip_idle", 1.0)
	_camera.position = _camera.position.lerp(_camera_target(), minf(1.0, delta * 5.0))
	_aim_camera()
	_firefly_t += delta
	var home := _pip.position + Vector3(-0.8, 1.9, 0.5) + Vector3(sin(_firefly_t * 2.1) * 0.18, sin(_firefly_t * 3.0) * 0.22, cos(_firefly_t * 1.7) * 0.15)
	_firefly.position = _firefly.position.lerp(home, minf(1.0, delta * 3.5))


## Moves Pip by `dir` (x, z) for `delta` seconds at `speed`: the same step the keys take, so a probe can drive it.
func step(dir: Vector2, speed: float, delta: float) -> void:
	var from := Vector2(_pip.position.x, _pip.position.z)
	var p := from + dir * speed * delta
	# Trees and the like: slide round them.
	var cell := Vector2i(floori(p.x / 8.0), floori(p.y / 8.0))
	for cx in range(cell.x - 1, cell.x + 2):
		for cz in range(cell.y - 1, cell.y + 2):
			var list: Array = _obstacles.get(Vector2i(cx, cz), [])
			for o: Vector3 in list:
				var d := p - Vector2(o.x, o.z)
				if d.length() < o.y:
					p = Vector2(o.x, o.z) + d.normalized() * o.y
	last_blocked = false
	# Mountains: no walking up them. Try the move, then each axis alone, so Pip slides along the foot.
	if not walkable(p.x, p.y):
		last_blocked = true
		if walkable(p.x, from.y):
			p.y = from.y
		elif walkable(from.x, p.y):
			p.x = from.x
		else:
			p = from
	_pip.position = _on_ground(p.x, p.y)


func _walk(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input.length() < 0.05:
		_play("pip_idle", 1.0)
		return
	var speed := run_speed if _running else walk_speed
	step(input, speed, delta)
	_yaw = rotate_toward(_yaw, atan2(input.x, input.y), 14.0 * delta)
	_pip.rotation.y = _yaw
	_play("pip_walk", speed / walk_speed)


## The first time Pip stands here: Firefly's line about the lights ahead (a draft of the final wording).
func _intro_beat() -> void:
	if not Prologue.active() or Prologue.done(BEAT):
		return
	await get_tree().create_timer(0.8).timeout
	while ScreenChanger.busy or DialogueBox.is_open(get_tree()):
		await get_tree().process_frame
	var box := DialogueBox.open(get_tree(), BEAT, true, LINES)
	if box == null:
		return
	GameState.set_flag("beat:" + BEAT)
	_busy = true
	await box.finished
	_busy = false


func _enter_wickwater() -> void:
	_busy = true
	ScreenChanger.go(WICKWATER, &"")
	await ScreenChanger.arrived
	_busy = false
