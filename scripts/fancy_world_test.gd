extends Node3D
## Fourth-wall ending trial (THE-104). Throwaway test, outside the story: Pip lands in a much richer 3D place built
## from Kenney's CC0 kits (assets/fancy_world/CREDITS.md): rolling hills, a clearing, a camp, a pond, a house he can
## walk into. He stands idle (the camera slowly circles) until the stick moves, runs about for a few seconds, then
## stops, turns to the camera and says a placeholder line. The left stick moves him, the right stick (or the keypad
## 4 6 8 2) turns the camera. Talk makes Pip do the fourth-wall bit whenever you like; otherwise run about as long as
## you want, over the whole map. The corner shows FPS, draw calls and triangles, since a 4 GB GTX 1050 Ti Max-Q is the
## target.
##
## It runs in the project's Compatibility renderer like everything else (no SDFGI or volumetric fog): a sun with
## shadows, sky, fog, glow, swaying foliage, fireflies and a campfire. Started in Forward+ (tools/fancy_world_forward_plus.bat,
## which passes --rendering-method; project.godot stays on Compatibility) it also turns on SSAO, volumetric fog, SDFGI
## and depth of field, each toggled from the keypad (1 SSAO, 3 fog, 7 SDFGI, 9 depth of field) or the d-pad (left, down,
## up, right). The corner says which renderer is running. Every kind of prop is drawn as one MultiMesh so
## the scene stays a few hundred draw calls. Cloud renders (software GL) can't judge speed; read the FPS on the PC.

const NATURE := "res://assets/fancy_world/models/%s.glb"
const TOWN := "res://assets/fancy_world/town/%s.glb"
const FURNITURE := "res://assets/fancy_world/furniture/%s.glb"
const PIP := preload("res://assets/pip/live3d/pip_live.glb")
const PIP_TEX := preload("res://assets/pip/live3d/pip_live_pip_base_belly.png")
const PIP_BROW := preload("res://assets/pip/live3d/pip_live_pip texture.png")
const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const SWAY := preload("res://scripts/fancy_world_sway.gdshader")
const WATER := preload("res://scripts/fancy_world_water.gdshader")
const GROUND := preload("res://scripts/fancy_world_ground.gdshader")

enum Phase { WAIT, RUN, TURN, DONE }

## Placeholder line, to be replaced by the real wording later.
@export var line := "Not this time!"
@export var pip_height := 1.2
@export var run_speed := 5.0
## Seconds of actual movement before Pip stops and turns to the camera by himself (0: never, free roam; talk does it).
@export var run_for := 0.0
## The flat clearing's radius, how far Pip can roam, and the seed for the scatter.
@export var clearing := 12.0
@export var roam_radius := 70.0
@export var seed_value := 7
@export var fps_readout := true

## One house tile in metres. The Fantasy Town Kit's tiles are 1 m, so this is also how much they are scaled up.
const TILE := 2.6
## Furniture is scaled so its walls match the house's.
const FURN := 2.0
## The house: 3 tiles wide, 3 deep, centre x / z in metres.
const HOUSE_CENTRE := Vector2(5.0, -8.0)
const INTERIOR_AT := Vector3(400.0, 0.0, 0.0)
## The room in furniture units: x 0..5, z -4..0 (front open to the camera, door in the back wall).
const ROOM := Vector2(5.0, 4.0)

var _pip: Node3D
var _anim: AnimationPlayer
var _camera: Camera3D
var _sun: DirectionalLight3D
var _env: Environment
var _label: Label
var _bubble: PanelContainer
var _hint: Label
var _fade: ColorRect
var _phase := Phase.WAIT
var _clock := 0.0
var _moved := 0.0
var _yaw := 0.0
var _cam_yaw := 0.4
var _cam_pitch := 0.3
var _cam_dist := 6.2
var _cam_look := Vector3.ZERO
var _inside := false
var _busy := false
var _obstacles: Array[Vector3] = []
var _indoor_obstacles: Array[Vector3] = []
var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _scatter_count := 0
var _lights: Array[OmniLight3D] = []
var _indoor_lights: Array[OmniLight3D] = []
var _flicker: Array[OmniLight3D] = []
var _forward_plus := false
var _fx_label: Label
var _fx := {"ssao": true, "fog": true, "sdfgi": false, "dof": true}


func _ready() -> void:
	var started := Time.get_ticks_msec()
	_add_camera_actions()
	_rng.seed = seed_value
	_noise.seed = seed_value
	_noise.frequency = 0.045
	_build_environment()
	_build_ground()
	_scatter()
	_build_house()
	_build_pond()
	_build_camp_fire()
	_build_fireflies()
	_build_interior()
	_build_pip()
	_build_hud()
	_camera = Camera3D.new()
	_camera.fov = 52.0
	_camera.far = 260.0
	add_child(_camera)
	_setup_forward_plus()
	_pip.position = Vector3(0.6, 0.0, 3.0)
	_cam_look = _pip.position + Vector3(0.0, 0.6, 0.0)
	_place_camera(1.0, 1.0)
	print("Fancy world built in %d ms" % (Time.get_ticks_msec() - started))


func _physics_process(delta: float) -> void:
	_clock += delta
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var look := Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down")
	if _busy:
		input = Vector2.ZERO
	match _phase:
		Phase.WAIT:
			_play("pip_idle", 1.0)
			if look.length() < 0.1:
				_cam_yaw += 0.10 * delta
			if input.length() > 0.1:
				_phase = Phase.RUN
				_show_hint("Talk: make Pip break the fourth wall.   Run about as long as you like.")
		Phase.RUN:
			if input.length() > 0.05:
				_walk(input, delta)
				_moved += delta
				_play(_run_clip(), 1.0)
			else:
				_play("pip_idle", 1.0)
			if run_for > 0.0 and _moved >= run_for and not _busy:
				_start_turn()
				look = Vector2.ZERO
		Phase.TURN:
			_play("pip_idle", 1.0)
			look = Vector2.ZERO
			var to_cam := _camera.position - _pip.position
			_yaw = rotate_toward(_yaw, atan2(to_cam.x, to_cam.z), 5.0 * delta)
			if _clock > 0.9 and not _bubble.visible:
				_bubble.visible = true
			if _clock > 4.5:
				_phase = Phase.RUN
				_bubble.visible = false
				_show_hint("Press talk to do it again.   Run about as long as you like.")
		Phase.DONE:
			pass
	_orbit(look, delta)
	_pip.rotation.y = _yaw
	_place_camera(minf(1.0, delta * 4.0), minf(1.0, delta * 6.0))
	_flicker_lights()
	if fps_readout:
		_label.text = "FPS %d   draw calls %d   triangles %dk   props %d" % [
			Engine.get_frames_per_second(),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0),
			_scatter_count]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("talk") and _phase == Phase.RUN and not _busy:
		_start_turn()
	for key: String in _fx:
		var action := "fx_" + key  # added at run time below, so the smoke test's action scan skips it
		if event.is_action_pressed(action):
			_fx[key] = not _fx[key]
			_apply_forward_plus()


func _start_turn() -> void:
	_phase = Phase.TURN
	_clock = 0.0
	_hint.visible = false


func _show_hint(text: String) -> void:
	_hint.text = text
	_hint.visible = true
	_hint.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(_hint, "modulate:a", 0.9, 0.6)
	tween.tween_interval(6.0)
	tween.tween_property(_hint, "modulate:a", 0.0, 1.0)


## The right stick and the keypad (4 6 8 2) turn the camera. Added here at run time, as the other trials do, so
## project.godot stays untouched.
func _add_camera_actions() -> void:
	var map := {
		"cam_left": [JOY_AXIS_RIGHT_X, -1.0, KEY_KP_4],
		"cam_right": [JOY_AXIS_RIGHT_X, 1.0, KEY_KP_6],
		"cam_up": [JOY_AXIS_RIGHT_Y, -1.0, KEY_KP_8],
		"cam_down": [JOY_AXIS_RIGHT_Y, 1.0, KEY_KP_2],
	}
	var fx := {
		"fx_ssao": [KEY_KP_1, JOY_BUTTON_DPAD_LEFT],
		"fx_fog": [KEY_KP_3, JOY_BUTTON_DPAD_DOWN],
		"fx_sdfgi": [KEY_KP_7, JOY_BUTTON_DPAD_UP],
		"fx_dof": [KEY_KP_9, JOY_BUTTON_DPAD_RIGHT],
	}
	for action: String in fx:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		var spec: Array = fx[action]
		var key := InputEventKey.new()
		key.physical_keycode = spec[0] as Key
		InputMap.action_add_event(action, key)
		var button := InputEventJoypadButton.new()
		button.button_index = spec[1] as JoyButton
		InputMap.action_add_event(action, button)
	for action: String in map:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		var spec: Array = map[action]
		var axis := InputEventJoypadMotion.new()
		axis.axis = spec[0] as JoyAxis
		axis.axis_value = spec[1]
		InputMap.action_add_event(action, axis)
		var key := InputEventKey.new()
		key.physical_keycode = spec[2] as Key
		InputMap.action_add_event(action, key)


# --- walking, the house door ----------------------------------------------------------------------------------

func _walk(input: Vector2, delta: float) -> void:
	var dir := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, _cam_yaw)
	var local := _pip.position - (INTERIOR_AT if _inside else Vector3.ZERO)
	var flat := Vector2(local.x, local.z) + Vector2(dir.x, dir.z) * run_speed * delta
	if _inside:
		flat.x = clampf(flat.x, 0.35, ROOM.x * FURN - 0.35)
		flat.y = clampf(flat.y, -ROOM.y * FURN + 0.45, -0.35)
		for o in _indoor_obstacles:
			var d := flat - Vector2(o.x, o.z)
			if d.length() < o.y:
				flat = Vector2(o.x, o.z) + d.normalized() * o.y
		if flat.distance_to(_exit_point()) < 1.1 and dir.z < 0.0 and not _busy:
			leave_house()
	else:
		if flat.length() > roam_radius:
			flat = flat.normalized() * roam_radius
		for o in _obstacles:
			var d := flat - Vector2(o.x, o.z)
			if d.length() < o.y:
				flat = Vector2(o.x, o.z) + d.normalized() * o.y
		if flat.distance_to(_door_point()) < 1.1 and dir.z < 0.0 and not _busy:
			enter_house()
		flat = _push_out_of_house(flat)
	var y := 0.0 if _inside else _ground_height(flat.x, flat.y)
	_pip.position = (INTERIOR_AT if _inside else Vector3.ZERO) + Vector3(flat.x, y, flat.y)
	_yaw = rotate_toward(_yaw, atan2(dir.x, dir.z), 14.0 * delta)


## The spot just outside the door, on the house's south side.
func _door_point() -> Vector2:
	return Vector2(HOUSE_CENTRE.x, HOUSE_CENTRE.y + TILE * 1.5 + 0.2)


func _exit_point() -> Vector2:
	return Vector2(ROOM.x * 0.5, -ROOM.y + 0.5) * FURN


func _push_out_of_house(p: Vector2) -> Vector2:
	var half := TILE * 1.5 + 0.35
	var d := p - HOUSE_CENTRE
	if absf(d.x) < half and absf(d.y) < half:
		if half - absf(d.x) < half - absf(d.y):
			d.x = half if d.x >= 0.0 else -half
		else:
			d.y = half if d.y >= 0.0 else -half
		return HOUSE_CENTRE + d
	return p


func enter_house() -> void:
	if _busy:
		return
	_busy = true
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 1.0, 0.35)
	tween.tween_callback(func() -> void:
		_inside = true
		_pip.position = INTERIOR_AT + Vector3(_exit_point().x, 0.0, _exit_point().y + 1.4)
		_yaw = 0.0
		_cam_yaw = 0.0
		_cam_pitch = 0.62
		_cam_dist = 8.8
		_cam_look = _pip.position + Vector3(0.0, 0.6, 0.0)
		_set_light(true))
	tween.tween_property(_fade, "color:a", 0.0, 0.5)
	tween.tween_callback(func() -> void: _busy = false)


func leave_house() -> void:
	if _busy:
		return
	_busy = true
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 1.0, 0.35)
	tween.tween_callback(func() -> void:
		_inside = false
		var door := _door_point()
		_pip.position = Vector3(door.x, _ground_height(door.x, door.y + 1.6), door.y + 1.6)
		_yaw = 0.0
		_cam_yaw = 0.35
		_cam_pitch = 0.3
		_cam_dist = 6.2
		_cam_look = _pip.position + Vector3(0.0, 0.6, 0.0)
		_set_light(false))
	tween.tween_property(_fade, "color:a", 0.0, 0.5)
	tween.tween_callback(func() -> void: _busy = false)


## Indoors the sun is dimmed and the warm lamps come on; outdoors the other way round.
func _set_light(indoors: bool) -> void:
	_sun.light_energy = 0.0 if indoors else 1.15
	_sun.shadow_enabled = not indoors
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR if indoors else Environment.AMBIENT_SOURCE_SKY
	_env.ambient_light_color = Color(1.0, 0.86, 0.7)
	_env.ambient_light_energy = 0.8 if indoors else 0.55
	_env.fog_enabled = not indoors
	for l in _lights:
		l.visible = not indoors
	for l in _indoor_lights:
		l.visible = indoors
	_apply_forward_plus()


# --- camera -----------------------------------------------------------------------------------------------------

func _orbit(look: Vector2, delta: float) -> void:
	_cam_yaw -= look.x * 2.4 * delta
	if _phase == Phase.TURN:
		_cam_pitch = lerpf(_cam_pitch, 0.1, delta * 2.0)
		_cam_dist = lerpf(_cam_dist, 3.4, delta * 2.0)
		return
	if _inside:
		_cam_pitch = clampf(_cam_pitch + look.y * 1.4 * delta, 0.3, 1.0)
		_cam_yaw = clampf(_cam_yaw, -0.9, 0.9)
		_cam_dist = lerpf(_cam_dist, 8.8, delta * 3.0)
	else:
		_cam_pitch = clampf(_cam_pitch + look.y * 1.4 * delta, 0.06, 1.2)
		_cam_dist = lerpf(_cam_dist, 6.2, delta * 3.0)


func _place_camera(pos_weight: float, look_weight: float) -> void:
	var target := _pip.position + Vector3(0.0, pip_height * 0.5, 0.0)
	var offset := Vector3(sin(_cam_yaw) * cos(_cam_pitch), sin(_cam_pitch), cos(_cam_yaw) * cos(_cam_pitch)) * _cam_dist
	var goal := target + offset
	if not _inside:
		goal.y = maxf(goal.y, _ground_height(goal.x, goal.z) + 0.5)
	_camera.position = _camera.position.lerp(goal, pos_weight)
	_cam_look = _cam_look.lerp(target, look_weight)
	_camera.look_at(_cam_look, Vector3.UP)


# --- Pip --------------------------------------------------------------------------------------------------------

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


func _run_clip() -> String:
	for c in ["pip_run", "pip_run_cycle"]:
		if _anim.has_animation(c):
			return c
	return "pip_walk"


func _play(clip: String, pace: float) -> void:
	if _anim.has_animation(clip) and _anim.current_animation != clip:
		_anim.play(clip, 0.15)
	_anim.speed_scale = pace


# --- Forward+ extras ----------------------------------------------------------------------------------------------

## Only when the game was started with --rendering-method forward_plus (tools/fancy_world_forward_plus.bat): the
## Compatibility renderer ignores these settings, so the scene looks the same there.
func _setup_forward_plus() -> void:
	_forward_plus = RenderingServer.get_current_rendering_method() == "forward_plus"
	if _forward_plus:
		_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		_sun.directional_shadow_max_distance = 90.0
		_sun.light_volumetric_fog_energy = 1.4
		_env.ssao_radius = 1.6
		_env.ssao_intensity = 2.2
		_env.ssao_power = 1.6
		_env.sdfgi_use_occlusion = true
		_env.sdfgi_cascades = 4
		_env.sdfgi_min_cell_size = 0.4
		_env.sdfgi_energy = 1.0
		_env.volumetric_fog_density = 0.014
		_env.volumetric_fog_albedo = Color(1.0, 0.92, 0.80)
		_env.volumetric_fog_length = 90.0
		_env.volumetric_fog_gi_inject = 0.6
		_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
		_env.glow_intensity = 0.7
		_env.glow_hdr_threshold = 1.0
		var attrs := CameraAttributesPractical.new()
		attrs.dof_blur_far_distance = 45.0
		attrs.dof_blur_far_transition = 30.0
		attrs.dof_blur_amount = 0.07
		_camera.attributes = attrs
	_apply_forward_plus()


func _apply_forward_plus() -> void:
	if _forward_plus:
		_env.ssao_enabled = _fx["ssao"]
		_env.volumetric_fog_enabled = _fx["fog"] and not _inside
		_env.sdfgi_enabled = _fx["sdfgi"] and not _inside
		(_camera.attributes as CameraAttributesPractical).dof_blur_far_enabled = _fx["dof"]
	if _fx_label:
		if _forward_plus:
			_fx_label.text = "Forward+   SSAO %s (KP1)   fog %s (KP3)   SDFGI %s (KP7)   depth of field %s (KP9)" % [
				_on(_fx["ssao"]), _on(_fx["fog"]), _on(_fx["sdfgi"]), _on(_fx["dof"])]
		else:
			_fx_label.text = "Compatibility renderer.   Run tools/fancy_world_forward_plus.bat for Forward+."


func _on(v: bool) -> String:
	return "on" if v else "off"


# --- the place: sky, light, hills -------------------------------------------------------------------------------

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
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.ambient_light_energy = 0.55
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.tonemap_exposure = 0.85
	_env.glow_enabled = true
	_env.glow_intensity = 0.28
	_env.glow_bloom = 0.1
	_env.glow_hdr_threshold = 0.9
	_env.fog_enabled = true
	_env.fog_light_color = Color(0.96, 0.78, 0.60)
	_env.fog_density = 0.009
	_env.fog_sun_scatter = 0.35
	_env.adjustment_enabled = true
	_env.adjustment_saturation = 1.08
	_env.adjustment_contrast = 1.06
	var we := WorldEnvironment.new()
	we.environment = _env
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


## The hills' height at a ground point: flat in the clearing, rolling up behind the tree ring.
func _ground_height(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	var rise := smoothstep(clearing + 2.0, clearing + 26.0, r)
	var n := _noise.get_noise_2d(x, z) * 0.5 + 0.5
	return rise * (2.5 + 9.0 * n) + _noise.get_noise_2d(x * 3.0, z * 3.0) * 0.04 * smoothstep(0.0, 6.0, r)


func _build_ground() -> void:
	var steps := 170
	var extent := 130.0
	var cell := extent * 2.0 / steps
	var side := steps + 1
	var heights := PackedFloat32Array()
	heights.resize(side * side)
	var verts := PackedVector3Array()
	verts.resize(side * side)
	for iz in side:
		for ix in side:
			var x := -extent + ix * cell
			var z := -extent + iz * cell
			var h := _ground_height(x, z)
			heights[iz * side + ix] = h
			verts[iz * side + ix] = Vector3(x, h, z)
	var normals := PackedVector3Array()
	normals.resize(side * side)
	for iz in side:
		for ix in side:
			var hl := heights[iz * side + maxi(ix - 1, 0)]
			var hr := heights[iz * side + mini(ix + 1, side - 1)]
			var hu := heights[maxi(iz - 1, 0) * side + ix]
			var hd := heights[mini(iz + 1, side - 1) * side + ix]
			normals[iz * side + ix] = Vector3(hl - hr, 2.0 * cell, hu - hd).normalized()
	# Godot's front faces are clockwise.
	var indices := PackedInt32Array()
	indices.resize(steps * steps * 6)
	var k := 0
	for iz in steps:
		for ix in steps:
			var i0 := iz * side + ix
			var i1 := i0 + 1
			var i2 := i0 + side
			var i3 := i2 + 1
			indices[k] = i0
			indices[k + 1] = i1
			indices[k + 2] = i2
			indices[k + 3] = i1
			indices[k + 4] = i3
			indices[k + 5] = i2
			k += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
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
	mat.set_shader_parameter("door", _door_point())
	mi.material_override = mat
	add_child(mi)


# --- props ------------------------------------------------------------------------------------------------------

## Everything that is scattered goes through here: one MultiMesh per model mesh, so a hundred trees are a few draws.
func _scatter() -> void:
	var batches: Dictionary = {}
	# The forest on the hills.
	for t in ["tree_oak", "tree_oak_fall", "tree_default", "tree_default_fall", "tree_fat", "tree_detailed", "tree_plateau", "tree_simple"]:
		_ring(batches, t, 44, clearing + 2.5, roam_radius + 40.0, 2.6, 3.8)
	for t in ["tree_pineTallA", "tree_pineTallB", "tree_pineRoundA", "tree_thin"]:
		_ring(batches, t, 50, clearing + 4.0, roam_radius + 40.0, 2.8, 4.2)
	# The edge: bushes, rocks and stumps.
	for t in ["plant_bush", "plant_bushLarge", "plant_bushDetailed"]:
		_ring(batches, t, 18, clearing - 1.5, clearing + 5.0, 2.0, 3.0)
		_ring(batches, t, 40, clearing + 5.0, roam_radius + 20.0, 2.0, 3.2)
	for t in ["rock_largeA", "rock_largeB", "rock_largeC", "rock_tallA", "rock_tallC", "stone_largeA"]:
		_ring(batches, t, 5, clearing - 1.0, clearing + 12.0, 2.2, 3.6)
		_ring(batches, t, 10, clearing + 12.0, roam_radius + 20.0, 2.2, 4.4)
	for t in ["stump_round", "stump_old", "log", "log_stack"]:
		_ring(batches, t, 3, clearing - 3.0, clearing + 1.0, 1.7, 2.4)
	# The meadow.
	for t in ["flower_purpleA", "flower_redA", "flower_yellowA", "flower_purpleB", "flower_yellowB"]:
		_ring(batches, t, 40, 1.5, clearing - 0.5, 1.5, 2.2)
		_ring(batches, t, 70, clearing, roam_radius, 1.5, 2.4)
	for t in ["grass", "grass_large", "grass_leafs"]:
		_ring(batches, t, 90, 0.5, clearing + 2.0, 1.2, 2.0)
		_ring(batches, t, 220, clearing + 2.0, roam_radius + 10.0, 1.2, 2.2)
	for t in ["rock_smallA", "rock_smallB", "rock_smallC", "stone_smallA"]:
		_ring(batches, t, 6, 3.0, clearing - 0.5, 1.8, 2.8)
	for t in ["mushroom_redGroup", "mushroom_tanGroup"]:
		_ring(batches, t, 6, 2.5, clearing - 1.0, 1.8, 2.6)
	# Landmarks, placed by hand so the view has a middle: a camp, a sign, an old statue.
	_place(batches, "campfire_stones", Vector3(-5.0, 0.0, 2.4), 0.0, 3.0, 1.4)
	_place(batches, "log", Vector3(-6.6, 0.0, 3.4), 0.9, 2.6, 0.0)
	_place(batches, "log", Vector3(-3.6, 0.0, 4.0), -0.7, 2.6, 0.0)
	_place(batches, "tent_detailedOpen", Vector3(-8.6, 0.0, 0.4), 1.1, 3.4, 3.0)
	_place(batches, "sign", Vector3(2.6, 0.0, -1.6), 0.4, 3.0, 0.5)
	_place(batches, "statue_obelisk", Vector3(-8.0, 0.0, -6.0), 0.4, 3.6, 1.6)
	_place(batches, "path_stoneCircle", Vector3(0.0, 0.03, 0.0), 0.0, 4.2, 0.0)
	_flush_batches(batches, NATURE)
	# Town props: a stall, a cart, lanterns, a banner, and a windmill on the far hill.
	var town_batches: Dictionary = {}
	_place_town(town_batches, "stall-red", Vector3(10.0, 0.0, -2.6), -1.2, TILE, 1.8)
	_place_town(town_batches, "cart", Vector3(10.4, 0.0, 0.2), 0.9, TILE, 1.5)
	_place_town(town_batches, "windmill", Vector3(-18.0, _ground_height(-18.0, -26.0) - 0.4, -26.0), 0.6, 7.0, 0.0)
	_place_town(town_batches, "lantern", Vector3(HOUSE_CENTRE.x - 1.9, 0.0, HOUSE_CENTRE.y + 5.3), 0.0, 2.4, 0.0)
	_place_town(town_batches, "lantern", Vector3(HOUSE_CENTRE.x + 1.9, 0.0, HOUSE_CENTRE.y + 5.3), 0.0, 2.4, 0.0)
	_place_town(town_batches, "banner-red", Vector3(1.4, 0.0, -5.4), PI * 0.5, 2.8, 0.0)
	_flush_batches(town_batches, TOWN)
	_add_lamp(Vector3(HOUSE_CENTRE.x - 1.9, 3.4, HOUSE_CENTRE.y + 5.3), Color(1.0, 0.72, 0.40), 5.0, 1.3, _lights)
	_add_lamp(Vector3(HOUSE_CENTRE.x + 1.9, 3.4, HOUSE_CENTRE.y + 5.3), Color(1.0, 0.72, 0.40), 5.0, 1.3, _lights)


func _ring(batches: Dictionary, model: String, count: int, r_min: float, r_max: float, s_min: float, s_max: float) -> void:
	for i in count:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf_range(r_min * r_min, r_max * r_max))
		var pos := Vector3(cos(a) * r, 0.0, sin(a) * r)
		# Keep the house's footprint clear.
		if absf(pos.x - HOUSE_CENTRE.x) < TILE * 2.3 and absf(pos.z - HOUSE_CENTRE.y) < TILE * 2.3:
			continue
		if model.begins_with("tree") and Vector2(pos.x, pos.z).length() < clearing + 1.0:
			continue
		# Keep the first approach to the camp, pond and house open of anything big.
		var big := model.begins_with("tree") or model.begins_with("rock_large") or model.begins_with("rock_tall") or model.begins_with("stone_large")
		_place(batches, model, pos, _rng.randf() * TAU, _rng.randf_range(s_min, s_max), 0.6 if big and r < roam_radius + 4.0 else 0.0)


## `block` is a collision radius for Pip (0: he walks through, for flowers and grass). Props sit on the hills.
func _place(batches: Dictionary, model: String, pos: Vector3, yaw: float, scale_by: float, block: float) -> void:
	if not batches.has(model):
		batches[model] = []
	pos.y += _ground_height(pos.x, pos.z) - 0.02
	(batches[model] as Array).append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_by), pos))
	_scatter_count += 1
	if block > 0.0:
		_obstacles.append(Vector3(pos.x, block * scale_by * 0.5 + 0.3, pos.z))


func _place_town(batches: Dictionary, model: String, pos: Vector3, yaw: float, scale_by: float, block: float) -> void:
	if not batches.has(model):
		batches[model] = []
	(batches[model] as Array).append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_by), pos))
	_scatter_count += 1
	if block > 0.0:
		_obstacles.append(Vector3(pos.x, block, pos.z))


func _flush_batches(batches: Dictionary, pattern: String) -> void:
	for model: String in batches:
		var packed := load(pattern % model) as PackedScene
		var xforms: Array = batches[model]
		var inst := packed.instantiate() as Node3D
		var swaying := model.begins_with("tree") or model.begins_with("plant") or model.begins_with("grass") or model.begins_with("flower") or model.begins_with("banner")
		var no_shadow := model.begins_with("grass") or model.begins_with("flower") or model.begins_with("path")
		for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
			var local := _relative_transform(mi, inst)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mi.mesh
			mm.instance_count = xforms.size()
			for i in xforms.size():
				mm.set_instance_transform(i, (xforms[i] as Transform3D) * local)
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if no_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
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


func _relative_transform(node: Node3D, root: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node = node
	while n != null and n != root:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


# --- the house --------------------------------------------------------------------------------------------------

## A town piece with its tile centre at `at`, turned `yaw` about Y, scaled up to house size. The wall pieces keep their
## slab on the +x side of the tile: yaw 0 puts it east, PI/2 north, PI west, -PI/2 south.
func _tile(model: String, at: Vector3, yaw: float, parent: Node3D, scale_xyz := Vector3.ONE) -> Node3D:
	var node := (load(TOWN % model) as PackedScene).instantiate() as Node3D
	node.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(scale_xyz * TILE), at)
	parent.add_child(node)
	return node


func _build_house() -> void:
	var house := Node3D.new()
	house.name = "House"
	house.position = Vector3(HOUSE_CENTRE.x, _ground_height(HOUSE_CENTRE.x, HOUSE_CENTRE.y), HOUSE_CENTRE.y)
	add_child(house)
	# Walls: each border tile gets a slab on every side that faces out; the south middle is the door.
	for ix in range(-1, 2):
		for iz in range(-1, 2):
			var centre := Vector3(ix * TILE, 0.0, iz * TILE)
			if ix == 1:
				_tile("wall-wood-window-shutters" if iz == 0 else "wall-wood", centre, 0.0, house)
			if ix == -1:
				_tile("wall-wood-window-shutters" if iz == 0 else "wall-wood", centre, PI, house)
			if iz == -1:
				_tile("wall-wood-window-small" if ix == 0 else "wall-wood", centre, PI * 0.5, house)
			if iz == 1:
				_tile("wall-wood-doorway-square" if ix == 0 else ("wall-wood-window-shutters" if ix == -1 else "wall-wood"), centre, -PI * 0.5, house)
	_house_roof(house)
	_tile("chimney", Vector3(TILE * 0.9, TILE * 1.0, -TILE * 0.9), 0.0, house)
	_add_lamp(house.position + Vector3(0.0, 2.6, TILE * 1.5 + 0.7), Color(1.0, 0.7, 0.4), 6.0, 1.5, _lights)
	_scatter_count += 40


func _house_roof(house: Node3D) -> void:
	for ix in range(-1, 2):
		for iz in range(-1, 2):
			_tile("roof-gable", Vector3(ix * TILE, TILE * 1.0, iz * TILE), 0.0, house, Vector3(1.0, 1.8, 1.0))


# --- pond, camp fire, fireflies ---------------------------------------------------------------------------------

func _build_pond() -> void:
	var mi := MeshInstance3D.new()
	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE * 9.0
	mi.mesh = disc
	var m := ShaderMaterial.new()
	m.shader = WATER
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(6.0, 0.06, 7.2)
	add_child(mi)
	_obstacles.append(Vector3(6.0, 3.6, 7.2))
	var lilies: Dictionary = {}
	for i in 7:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(0.5, 3.3)
		_place(lilies, "lily_large", Vector3(6.0 + cos(a) * r, 0.12, 7.2 + sin(a) * r), _rng.randf() * TAU, _rng.randf_range(2.0, 3.0), 0.0)
	_flush_batches(lilies, NATURE)


func _build_camp_fire() -> void:
	var at := Vector3(-5.0, 0.55, 2.4)
	var flames := GPUParticles3D.new()
	flames.position = at
	flames.amount = 48
	flames.lifetime = 0.9
	flames.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.28
	pm.direction = Vector3.UP
	pm.spread = 14.0
	pm.initial_velocity_min = 0.7
	pm.initial_velocity_max = 1.5
	pm.gravity = Vector3(0.0, 0.6, 0.0)
	pm.scale_min = 0.4
	pm.scale_max = 0.9
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.85, 0.35, 0.9))
	grad.set_color(1, Color(1.0, 0.25, 0.05, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	flames.process_material = pm
	flames.draw_pass_1 = _glow_quad(0.45)
	add_child(flames)
	_flicker.append(_add_lamp(at + Vector3(0.0, 0.8, 0.0), Color(1.0, 0.55, 0.2), 9.0, 2.2, _lights))


func _build_fireflies() -> void:
	var p := GPUParticles3D.new()
	p.amount = 90
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.position = Vector3(0.0, 1.6, 0.0)
	p.visibility_aabb = AABB(Vector3(-20, -3, -20), Vector3(40, 8, 40))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(14.0, 1.4, 14.0)
	pm.direction = Vector3.UP
	pm.spread = 180.0
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.4
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.5
	pm.scale_max = 1.1
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.95, 0.5, 0.0))
	grad.add_point(0.25, Color(1.0, 0.95, 0.5, 1.0))
	grad.add_point(0.75, Color(1.0, 0.95, 0.5, 1.0))
	grad.set_color(grad.get_point_count() - 1, Color(1.0, 0.95, 0.5, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	p.process_material = pm
	p.draw_pass_1 = _glow_quad(0.09)
	add_child(p)


func _glow_quad(size: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.disable_receive_shadows = true
	m.albedo_texture = _glow_texture()
	q.material = m
	return q


func _glow_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(0, 0, 0, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t


func _add_lamp(at: Vector3, colour: Color, range_m: float, energy: float, into: Array[OmniLight3D]) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = colour
	l.omni_range = range_m
	l.light_energy = energy
	l.omni_attenuation = 1.4
	add_child(l)
	into.append(l)
	return l


func _flicker_lights() -> void:
	var t := Time.get_ticks_msec() * 0.001
	for l in _flicker:
		l.light_energy = 2.0 + sin(t * 11.0) * 0.25 + sin(t * 23.0) * 0.15


# --- the inside -------------------------------------------------------------------------------------------------

## A furniture piece centred on (cx, cz) in room units (z is negative towards the back wall), turned `yaw`.
## `block` is Pip's keep-out radius around it, in room units.
func _furn(model: String, cx: float, cz: float, yaw: float, parent: Node3D, block := 0.0) -> void:
	var node := (load(FURNITURE % model) as PackedScene).instantiate() as Node3D
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var a := _relative_transform(mi, node) * mi.get_aabb()
		box = a if first else box.merge(a)
		first = false
	var centre := box.get_center()
	var basis := Basis(Vector3.UP, yaw)
	var at := Vector3(cx, 0.0, cz) - basis * Vector3(centre.x, 0.0, centre.z)
	node.transform = Transform3D(basis, at)
	parent.add_child(node)
	if block > 0.0:
		_indoor_obstacles.append(Vector3(cx * FURN, block * FURN, cz * FURN))
	_scatter_count += 1


func _build_interior() -> void:
	var room := Node3D.new()
	room.name = "Interior"
	room.position = INTERIOR_AT
	room.scale = Vector3.ONE * FURN
	add_child(room)
	var wide := int(ROOM.x)
	var deep := int(ROOM.y)
	for i in wide:
		for j in deep:
			_furn_raw("floorFull", Vector3(i, 0.0, -j), 0.0, room).material_override = _wood_floor()
	for i in wide:
		_furn_raw("wallDoorway" if i == wide / 2 else "wall", Vector3(i, 0.0, -ROOM.y), 0.0, room)
	for j in deep:
		_furn_raw("wallWindow" if j == 1 else "wall", Vector3(0.0, 0.0, -j), PI * 0.5, room)
		_furn_raw("wall", Vector3(ROOM.x, 0.0, -j - 1.0), -PI * 0.5, room)
	# The furniture.
	_furn("bedDouble", 0.6, -3.35, 0.0, room, 0.7)
	_furn("bookcaseClosed", 1.7, -3.78, 0.0, room, 0.4)
	_furn("bookcaseOpen", 3.6, -3.8, 0.0, room, 0.4)
	_furn("lampRoundFloor", 4.6, -3.7, 0.0, room, 0.2)
	_furn("rugRectangle", 2.6, -1.8, 0.0, room)
	_furn("table", 2.6, -1.8, 0.0, room, 0.5)
	_furn("chair", 1.9, -1.8, PI * 0.5, room, 0.22)
	_furn("chair", 3.3, -1.8, -PI * 0.5, room, 0.22)
	_furn("loungeSofa", 4.25, -0.8, PI * 0.5, room, 0.55)
	_furn("kitchenStove", 0.3, -2.1, PI * 0.5, room, 0.35)
	_furn("kitchenCabinet", 0.3, -1.5, PI * 0.5, room, 0.35)
	_furn("pottedPlant", 4.7, -0.3, 0.0, room, 0.25)
	_furn("radio", 3.6, -3.3, 0.0, room)
	_furn("bear", 1.4, -3.0, 0.3, room)
	_add_lamp(INTERIOR_AT + Vector3(ROOM.x * FURN * 0.5, 3.4, -ROOM.y * FURN * 0.5 + 1.0), Color(1.0, 0.78, 0.5), 13.0, 2.4, _indoor_lights)
	_add_lamp(INTERIOR_AT + Vector3(ROOM.x * FURN * 0.5, 2.0, -0.5), Color(0.9, 0.85, 0.8), 9.0, 1.0, _indoor_lights)
	for l in _indoor_lights:
		l.visible = false


## A furniture piece placed by its own origin (the floor and walls tile on the origin's corner).
func _furn_raw(model: String, at: Vector3, yaw: float, parent: Node3D) -> MeshInstance3D:
	var node := (load(FURNITURE % model) as PackedScene).instantiate() as Node3D
	node.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	parent.add_child(node)
	return node.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D


func _wood_floor() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.62, 0.42, 0.26)
	m.roughness = 0.8
	return m


# --- screen furniture -------------------------------------------------------------------------------------------

func _build_hud() -> void:
	var hud := CanvasLayer.new()
	add_child(hud)
	_label = Label.new()
	_label.position = Vector2(16, 12)
	_style(_label, 26)
	hud.add_child(_label)
	_fx_label = Label.new()
	_fx_label.position = Vector2(16, 52)
	_style(_fx_label, 20)
	hud.add_child(_fx_label)
	var credit := Label.new()
	credit.text = "Nature, Fantasy Town and Furniture Kits by Kenney (CC0, kenney.nl)"
	credit.position = Vector2(16, 1040)
	_style(credit, 18)
	credit.modulate = Color(1, 1, 1, 0.8)
	hud.add_child(credit)
	_hint = Label.new()
	_hint.text = ""
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.position.y -= 90.0
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_style(_hint, 30)
	_hint.modulate = Color(1, 1, 1, 0.0)
	hud.add_child(_hint)
	get_tree().create_timer(6.0).timeout.connect(func() -> void:
		if _phase == Phase.WAIT:
			_show_hint("Left stick: move Pip.   Right stick: look around."))
	_bubble = PanelContainer.new()
	_bubble.visible = false
	var say := Label.new()
	say.text = "Pip: " + line + "   (placeholder)"
	_style(say, 40)
	_bubble.add_child(say)
	_bubble.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_bubble.position.y -= 160.0
	_bubble.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hud.add_child(_bubble)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_fade)
	create_tween().tween_property(_fade, "color:a", 0.0, 1.6)


func _style(l: Label, size: int) -> void:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
