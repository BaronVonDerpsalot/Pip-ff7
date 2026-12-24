extends Node3D
class_name PrologueOverworld
## The Prologue's overworld (THE-172): one short stretch of 3D land between the marsh and Wickwater. Pip walks in from
## the marsh at the south end, mountains close in on every side, and the only way on is a narrow pass to the north
## where Wickwater's gate stands. Stepping through the gate opens Wickwater in 3D. No minimap, no
## encounters, no side spots: those belong to the post-Christmas overworld (docs/plans/overworld-design.md).
## Dressed like Wickwater (THE-241): the painted ground tiles, painted trees, bushes and reeds stood up as cards, the
## nature kit's grass and flowers underfoot, painted clouds overhead, pools that hold the sky, and Wickwater's golden
## late-afternoon light (DECISIONS 2026-12-17). Everything is rebuilt from `seed_value` at load.
## The land is a heightfield: the valley floor is flat-ish, and outside it the ground climbs into mountains steep
## enough that `walkable` says no, so there is no invisible wall to bump into, only a mountain.

const LILY := "res://assets/fancy_world/models/lily_large.glb"
const TOWN := "res://assets/fancy_world/town/%s.glb"
const HOUSES := "res://assets/town3d/%s.glb"
const PIP := preload("res://assets/pip/live3d/pip_live.glb")
const PIP_TEX := preload("res://assets/pip/live3d/pip_live_pip_base_belly.png")
const PIP_BROW := preload("res://assets/pip/live3d/pip_live_pip texture.png")
const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const GROUND := preload("res://scripts/prologue_ground.gdshader")
const CARD := preload("res://scripts/prologue_card.gdshader")
const WATER := preload("res://scripts/prologue_water.gdshader")
const SKY := preload("res://scripts/prologue_sky.gdshader")
const MIST := preload("res://scripts/prologue_mist.gdshader")
const CARDS := "res://assets/look3d/foliage/%s.png"
const KIT := "res://assets/nature_kit/%s.gltf"
const GRASS_TILE := preload("res://assets/look3d/ground/grass_tile.png")
const DIRT_TILE := preload("res://assets/look3d/ground/dirt_tile.png")
const CLOUDS := preload("res://assets/generated/the177_sky.png")
const LINES := "res://lines/prologue.txt"
const BEAT := "pr_overworld"
const NIGHT := "pr_nightfall"

## Where the gate leads: Wickwater in 3D (a shut region in a build that hasn't unlocked it: the end card).
const WICKWATER := "res://scenes/wickwater_3d.tscn"

@export var seed_value := 7
@export var pip_height := 1.5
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
const CELL := 1.6
## Pools: how far the ground dips under one, and where the water lies.
const POOL_DEPTH := 1.1
const WATER_Y := -0.32
const GATE_REACH := 3.4

## The camera in the talks here, one row for each line, in the form `_film_talk` takes. In the valley: up the valley to the
## gap, his face, Firefly, his face, the two of them, the lanterns through a long lens, and the walk's own camera.
const FOV := 46.0
const TWO := [Vector3(0.9, 1.7, -3.7), Vector3(-0.45, 1.35, 0.1), Vector3(-0.05, 0.0, 0.04), 180.0]
const VALLEY_LOOKS := [
	[Vector3(-1.2, 2.4, 6.8), Vector3(0.6, 0.6, -14.0), Vector3(0.05, 0.12, -0.12), 180.0],
	[Vector3(0.9, 1.0, -2.9), Vector3(0.0, 1.1, 0.0), Vector3(-0.06, 0.0, 0.05), 180.0],
	[Vector3(-0.2, 2.0, -2.2), Vector3(-0.85, 1.6, 0.4), Vector3(0.03, 0.0, 0.03), 180.0],
	[Vector3(-1.3, 0.9, -3.2), Vector3(-0.1, 1.3, 0.0), Vector3(0.05, 0.0, 0.03), 195.0],
	TWO,
	[Vector3(0.0, 5.0, -4.0), Vector3(2.0, 13.0, -60.0), Vector3(0.0, 0.05, -0.5), 180.0, 26.0],
	[Vector3(0.0, 3.3, 8.6), Vector3(0.0, 1.2, -9.0), Vector3(0.0, 0.0, 0.2), 180.0]]
const VALLEY_HOPS: Array[int] = [1, 5]
## And at the gate: the way in with the two of them before it, his face twice (the second time asleep), and both.
const NIGHT_LOOKS := [
	[Vector3(1.6, 1.5, 5.2), Vector3(-0.3, 2.3, -4.0), Vector3(-0.05, 0.04, -0.08), 180.0],
	[Vector3(0.7, 1.15, -2.6), Vector3(0.0, 1.2, 0.0), Vector3(0.0, 0.0, 0.06), 180.0],
	[Vector3(0.7, 1.15, -2.6), Vector3(0.0, 1.2, 0.0), Vector3(0.0, 0.0, 0.06), 180.0],
	TWO]
const NIGHT_RESTING := 2   ## the line he rests his eyes from: he never sleeps

var _pip: Node3D
var _anim: AnimationPlayer
var _rester: PipRester
var _resting := 0.0   # how shut his eyes are in the night talk
var _sounds := PipSounds.new()
var _camera: Camera3D
var _noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _busy := false
var _yaw := 0.0
var _model_scale := 1.0   # his model's size, for how long his strides are
var _running := false
var _firefly: Node3D
var _firefly_t := 0.0
## Pools of water, each (x, z, radius). A scene fills them in `_place_pools`, before anything is built.
var pools: Array[Vector3] = []
var _patches: NoiseTexture2D
var _sun: DirectionalLight3D
var _env: Environment
var _sky_mat: ShaderMaterial
var water_mat: ShaderMaterial
## The evening that comes down once he has seen the lights. Only the last stretch has one.
var dusk: PrologueDusk
## Where the camera sits from Pip, and what it looks at.
var camera_offset := Vector3(0.0, 8.6, 11.5)
var camera_aim := Vector3(0.0, 1.0, -3.5)
## The least it stays above the ground under it.
var camera_clear := 3.0
## The land only stands behind the title (TitleWorld): no music, story, saving or walking, and somebody else holds the camera.
var backdrop := false
## A talk being filmed (`_film_talk`): its rows, the lines he hops on, and the line whose row the camera is on (-1: his own).
var _looks: Array = []
var _hops: Array[int] = []
var _look := -1
var _look_t := 0.0
var _obstacles := {}   # Vector2i cell -> Array of Vector3(x, radius, z)
var _prop_count := 0
## For probes: what the last move did.
var last_blocked := false


func _ready() -> void:
	if not backdrop:
		ScreenMusic.play(self, "marsh", Music.DEFAULT_TRACK)
	add_child(_sounds)
	_rng.seed = seed_value
	_noise.seed = seed_value
	_noise.frequency = 0.03
	_patches = NoiseTexture2D.new()
	var soft := FastNoiseLite.new()
	soft.seed = seed_value
	soft.frequency = 0.012
	_patches.noise = soft
	_patches.width = 512
	_patches.height = 512
	_patches.seamless = true
	_patches.generate_mipmaps = true
	_place_pools()
	_build_environment()
	_build_ground()
	_build_pools()
	_scatter()
	_build_grass()
	_build_gate()
	_build_pip()
	_build_frog_chorus()
	_build_firefly()
	_camera = Camera3D.new()
	_camera.fov = FOV
	_camera.far = 320.0
	add_child(_camera)
	TiltShift3D.attach(self, _camera)
	_pip.position = _on_ground(road_x(START_Z), START_Z)
	_yaw = PI  # facing north, up the valley
	var back := SaveGame.take_arrival(scene_file_path)
	if not back.is_empty() and back["position"] is Vector3:  # a loaded save: where Pip stood
		_pip.position = back["position"]
		_yaw = float(back["heading"])
	_pip.rotation.y = _yaw
	_camera.position = _camera_target()
	_aim_camera()
	_firefly.position = _pip.position + Vector3(-1.15, 2.0, 0.4)
	_play("pip_idle", 1.0)
	if scene_has_gate():
		dusk = PrologueDusk.new()
		dusk.name = "Dusk"
		add_child(dusk)
		dusk.setup(self)
		if Prologue.active() and Prologue.done(BEAT):
			dusk.settle()
			_camera.position = _camera_target()
			_aim_camera()
	if backdrop:
		return
	PlaceSounds.in_prologue(self, SmallWildlife.in_valley(self))
	MarshSteps.give(self, self, func() -> Vector3: return _pip.global_position)
	_intro_beat.call_deferred()
	if back.is_empty():
		_autosave_arrival.call_deferred()


## The marsh frogs, gathered on one pool near the start of the walk so there is somewhere to go to hear them.
func _build_frog_chorus() -> void:
	var best := Vector3.ZERO
	var best_score := INF
	for p in pools:
		var score := absf(p.x - road_x(p.y)) - p.z + absf(p.y - (START_Z - 26.0)) * 0.5
		if score < best_score:
			best_score = score
			best = p
	if best_score == INF:
		return
	var chorus := FrogChorus.new()
	chorus.name = "FrogChorus"
	chorus.pool = best
	chorus.facing = Vector2(road_x(best.y) - best.x, 0.0).normalized()
	chorus.water_y = WATER_Y
	chorus.listener = _pip
	add_child(chorus)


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
	while is_inside_tree() and save_spot().is_empty():  # an opening shot or a talk has him
		await get_tree().process_frame
	if is_inside_tree():
		SaveGame.autosave(self)


# --- the land --------------------------------------------------------------------------------------------------

## The road's x at z: a lazy S-bend that comes back to the middle at the gate.
func road_x(z: float) -> float:
	return 9.0 * sin(z * 0.047) * smoothstep(GATE_Z - 4.0, GATE_Z + 40.0, z)


## How far (x, z) is from the middle of the path. A scene whose path isn't one line up the valley overrides it.
func road_off(x: float, z: float) -> float:
	return absf(x - road_x(z))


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
	for p: Vector3 in pools:
		var d := Vector2(x - p.x, z - p.y).length()
		if d < p.z * 1.35:
			return _noise.get_noise_2d(x * 0.5, z * 0.5) * 0.1 * smoothstep(p.z * 0.9, p.z * 1.35, d) - POOL_DEPTH * smoothstep(p.z * 1.2, p.z * 0.7, d)
	return rise * peaks + _noise.get_noise_2d(x * 3.0, z * 3.0) * 0.06 + _noise.get_noise_2d(x * 0.5, z * 0.5) * 0.35


func walkable(x: float, z: float) -> bool:
	return ground_height(x, z) < WALK_MAX_H


## The height of the ground as drawn: its triangles are CELL wide, so between their corners it isn't quite `ground_height`.
func drawn_height(x: float, z: float) -> float:
	var gx := (x + MESH_X) / CELL
	var gz := (z - MESH_Z_MIN) / CELL
	var x0 := -MESH_X + floorf(gx) * CELL
	var z0 := MESH_Z_MIN + floorf(gz) * CELL
	var fx := gx - floorf(gx)
	var fz := gz - floorf(gz)
	var right := ground_height(x0 + CELL, z0)
	var below := ground_height(x0, z0 + CELL)
	if fx + fz <= 1.0:
		var h := ground_height(x0, z0)
		return h + (right - h) * fx + (below - h) * fz
	var far := ground_height(x0 + CELL, z0 + CELL)
	return far + (below - far) * (1.0 - fx) + (right - far) * (1.0 - fz)


func _on_ground(x: float, z: float) -> Vector3:
	return Vector3(x, ground_height(x, z), z)


## Fog, sky and sun in one place. The scene that inherits this restyles them by setting the same few values.
func _build_environment() -> void:
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = SKY
	_sky_mat.set_shader_parameter("clouds", CLOUDS)
	var sky := Sky.new()
	sky.sky_material = _sky_mat
	sky.process_mode = Sky.PROCESS_MODE_QUALITY  # lit once: the drift is too slow to matter to the light
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_env.glow_enabled = true
	_env.glow_intensity = 0.35
	_env.glow_bloom = 0.04
	_env.glow_hdr_threshold = 1.0
	_env.fog_enabled = true
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_sky_affect = 0.0
	_env.adjustment_enabled = true
	_env.adjustment_saturation = 1.08
	_env.adjustment_contrast = 1.04
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.directional_shadow_max_distance = 60.0
	_sun.shadow_blur = 1.4
	add_child(_sun)
	set_light(Vector3(-30.0, -52.0, 0.0), Color(1.0, 0.86, 0.66), 1.15, Color(0.62, 0.66, 0.80), 0.55,
			Color(0.98, 0.84, 0.66), 40.0, 170.0, Color(1.0, 0.94, 0.86))


func set_light(sun_angle: Vector3, sun_colour: Color, sun_energy: float, ambient: Color, ambient_energy: float,
		haze: Color, haze_from: float, haze_to: float, sky_tint: Color) -> void:
	_sun.rotation_degrees = sun_angle
	_sun.light_color = sun_colour
	_sun.light_energy = sun_energy
	_env.ambient_light_color = ambient
	_env.ambient_light_energy = ambient_energy
	_env.fog_light_color = haze
	_env.fog_depth_begin = haze_from
	_env.fog_depth_end = haze_to
	_env.fog_density = 0.92
	_sky_mat.set_shader_parameter("tint", sky_tint)
	_sky_mat.set_shader_parameter("horizon", haze)
	_sky_mat.set_shader_parameter("sun_colour", sun_colour)
	_sky_mat.set_shader_parameter("sun_dir", _sun.basis.z)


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
			# r: the road (a worn strip on the valley floor), g: how near a pool.
			var d := road_off(x, z)
			var road := (1.0 - smoothstep(0.6, 3.0, d)) * (1.0 - smoothstep(0.0, 2.5, _outside(x, z)))   # no path up a mountainside
			colours[iz * side + ix] = Color(road, _wet(x, z), 0.0, 1.0)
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
	mat.set_shader_parameter("patches", _patches)
	mat.set_shader_parameter("grass", GRASS_TILE)
	mat.set_shader_parameter("dirt", DIRT_TILE)
	mi.material_override = mat
	# The mountains would throw one great shade over the valley, cut off wherever the sun's shadows end.
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# --- pools -----------------------------------------------------------------------------------------------------

## The overworld's two pools, the last of the marsh.
func _place_pools() -> void:
	pools = [Vector3(-14.0, 36.0, 6.5), Vector3(21.0, 14.0, 5.0)]


## 1 at a pool's edge and in it, falling to 0 a couple of metres out.
func _wet(x: float, z: float) -> float:
	var wet := 0.0
	for p: Vector3 in pools:
		wet = maxf(wet, 1.0 - smoothstep(p.z * 0.95, p.z * 0.95 + 2.2, Vector2(x - p.x, z - p.y).length()))
	return wet


func _build_pools() -> void:
	if pools.is_empty():
		return
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.001
	disc.radial_segments = 48
	disc.rings = 1
	var mat := ShaderMaterial.new()
	mat.shader = WATER
	water_mat = mat
	mat.set_shader_parameter("patches", _patches)
	mat.set_shader_parameter("sky", CLOUDS)
	mat.set_shader_parameter("sheen", _env.fog_light_color.lerp(Color.WHITE, 0.4))
	var pads: Array[Transform3D] = []
	for p: Vector3 in pools:
		var water := MeshInstance3D.new()
		water.mesh = disc
		water.material_override = mat
		water.scale = Vector3(p.z * 1.2, 1.0, p.z * 1.2)
		water.position = Vector3(p.x, WATER_Y, p.y)
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(water)
		_block(p.x, p.y, p.z * 1.02)
		for i in int(p.z * 2.2):
			var at := Vector2.from_angle(_rng.randf() * TAU) * p.z * _rng.randf_range(0.25, 0.9)
			var size := _rng.randf_range(1.4, 3.2)
			pads.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(size, size, size)),
					Vector3(p.x + at.x, WATER_Y + 0.01, p.y + at.y)))
		# Reeds standing in the shallows, thick at the back and left open where the path looks in.
		for i in int(p.z * 7.0):
			var a := _rng.randf() * TAU
			var rim := Vector2(p.x, p.y) + Vector2.from_angle(a) * p.z * _rng.randf_range(0.88, 1.18)
			var to_road := Vector2(road_x(rim.y) - p.x, 0.0).normalized()
			if Vector2.from_angle(a).dot(to_road) > 0.35 and _rng.randf() < 0.7 or absf(rim.x - road_x(rim.y)) < 2.6:
				continue
			_card("reeds", rim.x, rim.y, _rng.randf_range(1.7, 2.9), 0.0)
	_flush_kit(LILY, pads, 90.0)


# --- plants ----------------------------------------------------------------------------------------------------

## Cards waiting to be drawn: name -> Array of [Transform3D, Color]. `_flush_cards` draws them.
var _cards := {}
var _shades: Array[Transform3D] = []
## The cards' materials, told where Pip is so that what stands in front of him thins out.
var _card_mats: Array[ShaderMaterial] = []


## Stands a painted plant at (x, z), `height` metres tall, solid to `block` metres.
func _card(plant: String, x: float, z: float, height: float, block: float, tint := Color.WHITE) -> void:
	if not _cards.has(plant):
		_cards[plant] = []
	var y := ground_height(x, z)
	var vary := _rng.randf_range(0.86, 1.06)
	var c := Color(tint.r * vary, tint.g * vary * _rng.randf_range(0.97, 1.05), tint.b * vary, _rng.randf())
	(_cards[plant] as Array).append([Transform3D(Basis.from_scale(Vector3(height, height, height)), Vector3(x, y - height * 0.04, z)), c])
	_prop_count += 1
	if height > 2.4 and y < 6.0:
		_shades.append(Transform3D(Basis.from_scale(Vector3(height * 0.7, 1.0, height * 0.45)), Vector3(x + height * 0.1, y + 0.05, z)))
	if block > 0.0:
		_block(x, z, block)


func _block(x: float, z: float, radius: float) -> void:
	var reach := ceili(radius / 8.0)
	var key := Vector2i(floori(x / 8.0), floori(z / 8.0))
	# `step` looks one cell round Pip, so a wide pool is listed in every cell it touches.
	for cx in range(key.x - reach + 1, key.x + reach):
		for cz in range(key.y - reach + 1, key.y + reach):
			var cell := Vector2i(cx, cz)
			if not _obstacles.has(cell):
				_obstacles[cell] = []
			(_obstacles[cell] as Array).append(Vector3(x, radius, z))


## The valley's trees and bushes, and the forest that climbs the mountains.
func _scatter() -> void:
	var trees := ["tree_round", "tree_round", "tree_crooked", "tree_tall"]
	for i in int(5200.0 * density):
		var x := _rng.randf_range(-MESH_X + 4.0, MESH_X - 4.0)
		var z := _rng.randf_range(MESH_Z_MIN + 6.0, MESH_Z_MAX - 6.0)
		var out := _outside(x, z)
		var off := road_off(x, z)
		if z > NORTH_END + 2.0 and z < GATE_Z + 8.0 and off < 10.0:
			continue  # keep the way to the gate and the square behind it clear
		if _in_view(x, z, 6.5) or _wet(x, z) > 0.0:
			continue
		var pick := _rng.randf()
		if out > 2.5:
			if out < 42.0:
				# Forest all the way up the side he can see, deeper and bluer with height.
				var far := clampf(ground_height(x, z) / 46.0, 0.0, 1.0)
				_card("tree_crooked" if pick < 0.08 else "tree_round", x, z, _rng.randf_range(6.5, 10.0), 0.0,
						Color(0.74, 0.88, 0.74).lerp(Color(0.58, 0.76, 0.80), far))
		elif out > -3.0:
			# The foot of the mountains: a wall of trees, solid so Pip walks round them.
			if pick < 0.75:
				_card(trees[_rng.randi() % trees.size()], x, z, _rng.randf_range(5.0, 8.0), 0.8)
			else:
				_card("bush_round", x, z, _rng.randf_range(1.4, 2.4), 0.5)
		elif off > 5.5:
			if pick < 0.06:
				_card(trees[_rng.randi() % trees.size()], x, z, _rng.randf_range(4.6, 7.0), 0.7)
			elif pick < 0.15:
				_card("bush_round", x, z, _rng.randf_range(1.0, 1.9), 0.5)
			elif pick < 0.45:
				_card("tuft", x, z, _rng.randf_range(0.8, 1.5), 0.0)
	_scatter_more()
	_flush_cards()
	print("Prologue land: %d plants" % _prop_count)


## A scene's own extra plants (the marsh's reeds).
func _scatter_more() -> void:
	pass


## Whether a plant at (x, z) would stand in the camera's way as the scene opens: the lane from Pip back to the camera,
## `room` metres to each side. A scene with an opening shot adds the shot's path.
func _in_view(x: float, z: float, room: float) -> bool:
	return z > START_Z - 4.0 and absf(x - road_x(START_Z)) < room


## One MultiMesh a plant in each 32 m of land, so what is off screen isn't drawn; and a soft shade under the big ones.
func _flush_cards() -> void:
	for plant: String in _cards:
		var tex := load(CARDS % plant) as Texture2D
		var quad := QuadMesh.new()
		quad.size = Vector2(tex.get_width() / float(tex.get_height()), 1.0)
		quad.center_offset = Vector3(0.0, 0.5, 0.0)
		var mat := ShaderMaterial.new()
		mat.shader = CARD
		_card_mats.append(mat)
		mat.set_shader_parameter("card", tex)
		mat.set_shader_parameter("sway", 0.05 if plant in ["reeds", "tuft"] else 0.014)
		mat.set_shader_parameter("bends", 1.0 if plant in ["reeds", "tuft"] else 0.0)
		quad.material = mat
		var cells := {}
		for e: Array in _cards[plant]:
			var at := (e[0] as Transform3D).origin
			var key := Vector2i(floori(at.x / 32.0), floori(at.z / 32.0))
			if not cells.has(key):
				cells[key] = []
			(cells[key] as Array).append(e)
		for key: Vector2i in cells:
			var list: Array = cells[key]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = quad
			mm.instance_count = list.size()
			for i in list.size():
				mm.set_instance_transform(i, list[i][0])
				mm.set_instance_color(i, list[i][1])
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.extra_cull_margin = 6.0  # the cards turn in the shader
			add_child(mmi)
	_cards.clear()
	var soft := GradientTexture2D.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.05, 0.12, 0.10, 0.55), Color(0.05, 0.12, 0.10, 0.4), Color(0.05, 0.12, 0.10, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	soft.gradient = g
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE
	var shade := StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.albedo_texture = soft
	flat.material = shade
	var under := MultiMesh.new()
	under.transform_format = MultiMesh.TRANSFORM_3D
	under.mesh = flat
	under.instance_count = _shades.size()
	for i in _shades.size():
		under.set_instance_transform(i, _shades[i])
	var holder := MultiMeshInstance3D.new()
	holder.multimesh = under
	holder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(holder)
	_shades.clear()


## Real grass and flowers underfoot, from the nature kit, thickest beside the path. Each kind: how many of a hundred
## plants, and how tall it stands in metres (Pip is 1.5). The kit's own sizes are up to 9 m across.
const UNDERFOOT := {"Grass_Common_Short": [46.0, 0.42], "Grass_Common_Tall": [12.0, 0.62], "Grass_Wispy_Short": [22.0, 0.36],
		"Clover_1": [9.0, 0.22], "Fern_1": [5.0, 0.55], "Pebble_Round_1": [3.0, 0.10], "Pebble_Square_1": [3.0, 0.10]}
const FLOWERS := ["Flower_3_Group", "Flower_4_Group"]
const FLOWER_HEIGHT := 0.5


func _build_grass() -> void:
	var places := {}
	for i in int(13000.0 * density):
		var z := _rng.randf_range(GATE_Z + 4.0, SOUTH_END + 3.0)
		var side := pow(_rng.randf(), 1.6) * 30.0 + 1.7
		var at := _beside_path(side if _rng.randf() < 0.5 else -side, z)
		var x := at.x
		z = at.y
		if _outside(x, z) > 3.0 or _wet(x, z) > 0.55 or _noise.get_noise_2d(x * 2.2, z * 2.2) < -0.28 or _in_shot(x, z, 1.2):
			continue
		var kind := ""
		var tall := 0.0
		# Flowers come in a few drifts well off the path, not everywhere.
		if side > 3.4 and _noise.get_noise_2d(x * 1.7 + 200.0, z * 1.7) > 0.3 and _rng.randf() < 0.22:
			kind = FLOWERS[_rng.randi() % FLOWERS.size()]
			tall = FLOWER_HEIGHT
		else:
			var roll := _rng.randf() * 100.0
			for k: String in UNDERFOOT:
				roll -= UNDERFOOT[k][0]
				kind = k
				tall = UNDERFOOT[k][1]
				if roll <= 0.0:
					break
		tall *= _rng.randf_range(0.75, 1.2) * lerpf(0.6, 1.0, smoothstep(2.0, 5.0, side))
		if not places.has(kind):
			places[kind] = [] as Array[Transform3D]
		(places[kind] as Array[Transform3D]).append(Transform3D(
				Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * tall), Vector3(x, ground_height(x, z) - 0.02, z)))
	for kind: String in places:
		_flush_kit(KIT % kind, places[kind], 44.0, true)


## The place `side` metres to the right of the path at z.
func _beside_path(side: float, z: float) -> Vector2:
	return Vector2(road_x(z) + side, z)


## Whether (x, z) lies within `room` metres of a scene's opening shot. The overworld has none.
func _in_shot(_x: float, _z: float, _room: float) -> bool:
	return false


## Draws a model at every place in `list`, one MultiMesh a 16 m cell, gone past `range_` metres. With `one_metre` the
## model is first shrunk to 1 m tall, so a place's scale is its height.
func _flush_kit(path: String, list: Array[Transform3D], range_: float, one_metre := false) -> void:
	var packed := load(path) as PackedScene
	if packed == null or list.is_empty():
		return
	var cells := {}
	for t in list:
		var key := Vector2i(floori(t.origin.x / 16.0), floori(t.origin.z / 16.0))
		if not cells.has(key):
			cells[key] = []
		(cells[key] as Array).append(t)
	var inst := packed.instantiate() as Node3D
	var shrink := 1.0
	if one_metre:
		var top := 0.01
		for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
			top = maxf(top, (mi.transform * mi.mesh.get_aabb()).end.y)
		shrink = 1.0 / top
	for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
		var mesh := _sunlit(mi.mesh)
		var local := Transform3D.IDENTITY
		var n: Node = mi
		while n != null and n != inst:
			if n is Node3D:
				local = (n as Node3D).transform * local
			n = n.get_parent()
		local = Transform3D(Basis.from_scale(Vector3.ONE * shrink), Vector3.ZERO) * local
		for key: Vector2i in cells:
			var here: Array = cells[key]
			var middle := Vector3(key.x * 16.0 + 8.0, 0.0, key.y * 16.0 + 8.0)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh
			mm.instance_count = here.size()
			for i in here.size():
				var t: Transform3D = here[i]
				t.origin -= middle
				mm.set_instance_transform(i, t * local)
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.position = middle
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.visibility_range_end = range_
			mmi.visibility_range_end_margin = 6.0
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			add_child(mmi)
	inst.free()


## A copy of a kit mesh whose leaves let the sun through, so they glow rather than go black with the sun behind them.
func _sunlit(mesh: Mesh) -> Mesh:
	var out := mesh.duplicate() as Mesh
	for i in out.get_surface_count():
		var src := out.surface_get_material(i) as BaseMaterial3D
		if src == null:
			continue
		var mat := src.duplicate() as BaseMaterial3D
		mat.backlight_enabled = true
		mat.backlight = Color(0.62, 0.62, 0.5)
		mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		out.surface_set_material(i, mat)
	return out


## A bank of mist (or, with `shaft`, a beam of light) `size` metres, standing at `at`.
func _mist(at: Vector3, size: Vector2, colour: Color, shaft := 0.0) -> void:
	var quad := QuadMesh.new()
	quad.center_offset = Vector3(0.0, 0.5, 0.0)
	var mat := ShaderMaterial.new()
	mat.shader = MIST
	mat.set_shader_parameter("patches", _patches)
	mat.set_shader_parameter("colour", colour)
	mat.set_shader_parameter("shaft", shaft)
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = mat
	mi.position = at
	mi.scale = Vector3(size.x, size.y, 1.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = size.x
	add_child(mi)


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
	glow.name = "GateGlow"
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


## Whether Wickwater's gate stands at the end of this land (the marsh's places, built on this one, have none).
func scene_has_gate() -> bool:
	return has_node(^"GateGlow")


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
	_model_scale = model.scale.x
	PipFace.wake(model)
	_rester = PipRester.give(model)
	hull.set_shader_parameter("thickness", 0.022)
	_anim = model.get_node("AnimationPlayer") as AnimationPlayer
	for clip: StringName in _anim.get_animation_list():
		_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR


## Firefly trails Pip's shoulder and lights the way, the same body as in the marsh.
func _build_firefly() -> void:
	_firefly = Firefly3D.new()
	_firefly.name = "Firefly"
	add_child(_firefly)


func _play(clip: String, pace: float) -> void:
	if _anim != null and _anim.has_animation(clip) and _anim.current_animation != clip:
		_anim.play(clip, 0.15)
	if _anim != null:
		_anim.speed_scale = pace


## A chase camera behind and above him, low enough to see the sky the way he is going (THE-241; it was 50 degrees down).
func _camera_target() -> Vector3:
	var t := _pip.position + camera_offset
	t.y = maxf(t.y, ground_height(t.x, t.z) + camera_clear)
	return t


func _aim_camera() -> void:
	_camera.look_at(_pip.position + camera_aim, Vector3.UP)
	_show_pip()


## Plants between the camera and Pip thin out, so he is never lost behind a tree.
func _show_pip() -> void:
	for mat in _card_mats:
		mat.set_shader_parameter("pip", _pip.position + Vector3(0.0, pip_height * 0.6, 0.0))


# --- play ------------------------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not backdrop and event.is_action_pressed("run_toggle"):
		_running = not _running


func _physics_process(delta: float) -> void:
	if backdrop:
		return
	var free := not (_busy or ScreenChanger.busy or DialogueBox.is_open(get_tree()))
	if free:
		_walk(delta)
		_sounds.walk_tick(_anim, _anim != null and _anim.current_animation != "pip_idle")
		if at_gate():
			_enter_wickwater()
	else:
		_play("pip_idle", 1.0)
	_rester.tick(free and _anim.current_animation == "pip_idle", delta)
	_camera.position = _camera.position.lerp(_camera_target(), minf(1.0, delta * 5.0))
	_aim_camera()
	if _look >= 0:
		_look_t += delta
		_yaw = lerp_angle(_yaw, deg_to_rad(_looks[_look][3]), minf(1.0, delta * 9.0))
		_pip.rotation.y = _yaw
		_aim_look()
		if _looks == NIGHT_LOOKS and _look >= NIGHT_RESTING:
			_resting = move_toward(_resting, 1.0, delta)   # a second, so the leaf is up while the line says so
			_rester.pose.doze = _resting   # on his feet, where PipRester would have him lie down first
			_rester.leaf.on = _resting >= 1.0
	_firefly_t += delta
	var home := _pip.position + Vector3(-1.15, 2.0, 0.5) + Vector3(sin(_firefly_t * 2.1) * 0.18, sin(_firefly_t * 3.0) * 0.22, cos(_firefly_t * 1.7) * 0.15)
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
	var gait := PipLoops.gait(speed / _model_scale, _running)
	_play(gait[0], gait[1])


## The first time Pip stands here: Firefly's line about the lights ahead (a draft of the final wording).
func _intro_beat() -> void:
	if not Prologue.active() or Prologue.done(BEAT):
		return
	await get_tree().create_timer(0.8).timeout
	while is_inside_tree() and (ScreenChanger.busy or DialogueBox.is_open(get_tree())):
		await get_tree().process_frame
	if not is_inside_tree():
		return  # left while waiting (the title, a load)
	var box := DialogueBox.open(get_tree(), BEAT, false, LINES)
	if box == null:
		return
	GameState.set_flag("beat:" + BEAT)
	_busy = true
	_film_talk(box, VALLEY_LOOKS, VALLEY_HOPS)
	if dusk != null:
		dusk.fall()   # evening comes down as they talk, so the lanterns are out when he sees them
	await box.finished
	if dusk != null:
		dusk.fall()
	_busy = false


# --- talks, filmed ---------------------------------------------------------------------------------------------

## Films a talk while `box` is open, one row of `looks` for each line: where the camera sits and what it looks at (offsets
## from Pip), how far it drifts a second, which way he faces (degrees, 180 is up the path) and, if it isn't the usual, the
## lens. A row the same as the one before carries on without a cut. He hops on the lines in `hops`.
func _film_talk(box: DialogueBox, looks: Array, hops: Array[int] = []) -> void:
	_looks = looks
	_hops = hops
	_look = -1
	_look_at_line(0)
	box.line_shown.connect(_look_at_line)
	box.finished.connect(func() -> void:
		_look = -1
		_camera.fov = FOV)


## Line `at` has come up: its row takes the camera.
func _look_at_line(at: int) -> void:
	if at >= _looks.size():
		return
	if _look < 0 or _looks[at] != _looks[_look]:
		_look_t = 0.0
	_look = at
	_light_from(_looks[at][0].z < 0.0)
	_aim_look()
	if at in _hops:
		var model := _pip.get_child(0) as Node3D
		var hop := model.create_tween()
		for high: float in [0.22, 0.12]:
			hop.tween_property(model, "position:y", high, 0.11).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			hop.tween_property(model, "position:y", 0.0, 0.12).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func _aim_look() -> void:
	var row: Array = _looks[_look]
	var p: Vector3 = _pip.position + row[0] + row[2] * minf(_look_t, 8.0)
	p.y = maxf(p.y, ground_height(p.x, p.z) + 0.4)
	_camera.fov = row[4] if row.size() > 4 else FOV
	_camera.position = p
	_camera.look_at(_pip.position + row[1], Vector3.UP)
	_show_pip()


## The toon fill's sun shines from behind the camera, or he shows it his dark side.
func _light_from(ahead: bool) -> void:
	for mi: MeshInstance3D in _pip.find_children("*", "MeshInstance3D", true, false):
		for i in mi.get_surface_override_material_count():
			var mat := mi.get_active_material(i) as ShaderMaterial
			if mat != null:
				mat.set_shader_parameter("light_dir", Vector3(0.378, -0.620, 0.688 if ahead else -0.688))


func _enter_wickwater() -> void:
	_busy = true
	if Prologue.active() and not Prologue.done(NIGHT):
		# They get there after dark and wait for morning: Wickwater opens in daylight (FirstSight says so).
		var box := DialogueBox.open(get_tree(), NIGHT, false, LINES)
		if box != null:
			_film_talk(box, NIGHT_LOOKS)
			await box.finished
			if not is_inside_tree():
				return
		GameState.set_flag("beat:" + NIGHT)
	ScreenChanger.go(WICKWATER, &"")
	await ScreenChanger.arrived
	_busy = false
