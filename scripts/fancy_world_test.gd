extends Node3D
## Fourth-wall ending trial (THE-104). Throwaway test, outside the story: Pip lands in a small, much richer 3D
## clearing built from Kenney's CC0 Nature Kit (assets/fancy_world/CREDITS.md). He stands idle (the camera slowly
## circles) until the stick moves, runs about for a few seconds, then stops, turns to the camera and says a
## placeholder line. The corner shows FPS, draw calls and triangles, since a 4 GB GTX 1050 Ti Max-Q is the target.
##
## It runs in the project's Compatibility renderer like everything else (no SDFGI or volumetric fog): a sun with
## shadows, sky, fog, glow, and every kind of prop drawn as one MultiMesh so the scene stays a few dozen draw calls.
## Cloud renders (software GL) can't judge speed; read the FPS on the PC.

const MODELS := "res://assets/fancy_world/models/%s.glb"
const PIP := preload("res://assets/pip/live3d/pip_live.glb")
const PIP_TEX := preload("res://assets/pip/live3d/pip_live_pip_base_belly.png")
const PIP_BROW := preload("res://assets/pip/live3d/pip_live_pip texture.png")
const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")

enum Phase { WAIT, RUN, TURN, DONE }

## Placeholder line, to be replaced by the real wording later.
@export var line := "Not this time!"
@export var pip_height := 1.0
@export var run_speed := 4.6
## Seconds of actual movement before Pip stops and turns to the camera.
@export var run_for := 7.0
## The clearing's radius (Pip can't leave it) and the seed for the scatter.
@export var clearing := 11.0
@export var seed_value := 7
## Slow-motion factor for cloud probes only (1.0 in play).
@export var fps_readout := true

var _pip: Node3D
var _anim: AnimationPlayer
var _camera: Camera3D
var _label: Label
var _bubble: PanelContainer
var _hint: Label
var _fade: ColorRect
var _phase := Phase.WAIT
var _clock := 0.0
var _moved := 0.0
var _yaw := 0.0
var _obstacles: Array[Vector3] = []
var _rng := RandomNumberGenerator.new()
var _scatter_count := 0


func _ready() -> void:
	_rng.seed = seed_value
	_build_environment()
	_build_ground()
	_scatter()
	_build_pip()
	_build_hud()
	_camera = Camera3D.new()
	_camera.fov = 50.0
	_camera.far = 200.0
	add_child(_camera)
	_camera_to(_wait_camera(0.0), 1.0)


func _physics_process(delta: float) -> void:
	_clock += delta
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	match _phase:
		Phase.WAIT:
			_play("pip_idle", 1.0)
			if input.length() > 0.1:
				_phase = Phase.RUN
				_hint.visible = false
		Phase.RUN:
			if input.length() > 0.05:
				_walk(input, delta)
				_moved += delta
				_play(_run_clip(), 1.0)
			else:
				_play("pip_idle", 1.0)
			if _moved >= run_for:
				_phase = Phase.TURN
				_clock = 0.0
		Phase.TURN:
			_play("pip_idle", 1.0)
			var to_cam := _camera.position - _pip.position
			_yaw = rotate_toward(_yaw, atan2(to_cam.x, to_cam.z), 5.0 * delta)
			if _clock > 0.9 and not _bubble.visible:
				_bubble.visible = true
			if _clock > 4.5:
				_phase = Phase.DONE
				_hint.text = "Press talk to go again"
				_hint.visible = true
		Phase.DONE:
			_play("pip_idle", 1.0)
	_pip.rotation.y = _yaw
	_follow(minf(1.0, delta * 3.0))
	if fps_readout:
		_label.text = "FPS %d   draw calls %d   triangles %dk   props %d" % [
			Engine.get_frames_per_second(),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0),
			_scatter_count]


func _unhandled_input(event: InputEvent) -> void:
	if _phase == Phase.DONE and event.is_action_pressed("talk"):
		get_tree().reload_current_scene()


func _walk(input: Vector2, delta: float) -> void:
	var at := _pip.position + Vector3(input.x, 0.0, input.y) * run_speed * delta
	var flat := Vector2(at.x, at.z)
	if flat.length() > clearing:
		flat = flat.normalized() * clearing
	for o in _obstacles:
		var d := flat - Vector2(o.x, o.z)
		if d.length() < o.y:
			flat = Vector2(o.x, o.z) + d.normalized() * o.y
	_pip.position = Vector3(flat.x, 0.0, flat.y)
	_yaw = rotate_toward(_yaw, atan2(input.x, input.y), 14.0 * delta)


# --- camera -----------------------------------------------------------------------------------------------------

## Waiting: the camera circles Pip slowly, so the place can be looked at.
func _wait_camera(t: float) -> Vector3:
	var a := 0.6 + t * 0.12
	return _pip_at() + Vector3(sin(a) * 5.2, 1.9 + sin(t * 0.3) * 0.3, cos(a) * 5.2)


func _pip_at() -> Vector3:
	return _pip.position if _pip else Vector3.ZERO


func _camera_goal() -> Vector3:
	match _phase:
		Phase.WAIT:
			return _wait_camera(_clock)
		Phase.RUN:
			return _pip.position + Vector3(0.0, 3.0, 5.6)
		_:
			# Low and close in front of Pip, looking up a little, so the glance at the camera lands.
			return _pip.position + Vector3(1.2, 0.9, 3.4)


func _follow(weight: float) -> void:
	_camera_to(_camera_goal(), weight)


func _camera_to(goal: Vector3, weight: float) -> void:
	_camera.position = _camera.position.lerp(goal, weight)
	var aim := _pip_at() + Vector3(0.0, pip_height * (0.55 if _phase >= Phase.TURN else 0.5), 0.0)
	_camera.look_at(aim, Vector3.UP)


# --- Pip --------------------------------------------------------------------------------------------------------

func _build_pip() -> void:
	_pip = Node3D.new()
	add_child(_pip)
	_yaw = 0.0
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
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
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


# --- the place --------------------------------------------------------------------------------------------------

func _build_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.30, 0.48, 0.80)
	sky_mat.sky_horizon_color = Color(0.98, 0.78, 0.55)
	sky_mat.ground_horizon_color = Color(0.98, 0.78, 0.55)
	sky_mat.ground_bottom_color = Color(0.36, 0.42, 0.34)
	sky_mat.sun_angle_max = 25.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.3
	env.glow_bloom = 0.08
	env.fog_enabled = true
	env.fog_light_color = Color(0.98, 0.82, 0.62)
	env.fog_density = 0.007
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.05
	env.tonemap_exposure = 0.85
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34.0, -52.0, 0.0)
	sun.light_color = Color(1.0, 0.88, 0.70)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	sun.shadow_blur = 1.5
	add_child(sun)


func _build_ground() -> void:
	var disc := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 120.0
	disc.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.27, 0.46, 0.18)
	mat.roughness = 1.0
	disc.material_override = mat
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disc)


## Everything that is scattered goes through here: one MultiMesh per model mesh, so a hundred trees are a few draws.
func _scatter() -> void:
	var batches: Dictionary = {}
	# Forest ring.
	for t in ["tree_oak", "tree_oak_fall", "tree_default", "tree_default_fall", "tree_fat", "tree_detailed", "tree_plateau", "tree_simple"]:
		_ring(batches, t, 10, clearing + 3.0, clearing + 16.0, 1.5, 2.3)
	for t in ["tree_pineTallA", "tree_pineTallB", "tree_pineRoundA", "tree_thin"]:
		_ring(batches, t, 12, clearing + 5.0, clearing + 24.0, 1.6, 2.6)
	# The edge: bushes, rocks and stumps.
	for t in ["plant_bush", "plant_bushLarge", "plant_bushDetailed"]:
		_ring(batches, t, 14, clearing - 1.5, clearing + 4.0, 1.1, 1.8)
	for t in ["rock_largeA", "rock_largeB", "rock_largeC", "rock_tallA", "rock_tallC", "stone_largeA"]:
		_ring(batches, t, 4, clearing - 2.0, clearing + 8.0, 1.2, 2.2)
	for t in ["stump_round", "stump_old", "log", "log_stack"]:
		_ring(batches, t, 3, clearing - 3.0, clearing + 1.0, 1.0, 1.4)
	# The meadow: flowers, grass, small stones and mushrooms.
	for t in ["flower_purpleA", "flower_redA", "flower_yellowA", "flower_purpleB", "flower_yellowB"]:
		_ring(batches, t, 26, 1.5, clearing - 0.5, 1.0, 1.5)
	for t in ["grass", "grass_large", "grass_leafs"]:
		_ring(batches, t, 60, 0.5, clearing, 0.7, 1.3)
	for t in ["rock_smallA", "rock_smallB", "rock_smallC", "stone_smallA"]:
		_ring(batches, t, 6, 3.0, clearing - 0.5, 1.0, 1.8)
	for t in ["mushroom_redGroup", "mushroom_tanGroup"]:
		_ring(batches, t, 6, 2.5, clearing - 1.0, 1.2, 1.8)
	# Landmarks, placed by hand so the view has a middle and a story: a camp, a sign, an old statue.
	_place(batches, "campfire_stones", Vector3(-3.4, 0.0, -2.2), 0.0, 1.6, 0.9)
	_place(batches, "tent_detailedOpen", Vector3(-5.6, 0.0, -3.4), 0.9, 2.0, 1.8)
	_place(batches, "log", Vector3(-3.0, 0.0, -0.6), 1.2, 1.5, 0.0)
	_place(batches, "sign", Vector3(2.4, 0.0, 3.6), -0.5, 1.8, 0.4)
	_place(batches, "statue_obelisk", Vector3(5.6, 0.0, -5.4), 0.4, 2.2, 1.0)
	_place(batches, "path_stoneCircle", Vector3(0.0, 0.01, 0.0), 0.0, 2.6, 0.0)
	for i in 7:
		var a := 0.6 + i * 0.12
		_place(batches, "path_stone", Vector3(1.5 + i * 1.1, 0.01, 1.2 + sin(a * 4.0) * 0.8), a, 1.6, 0.0)
	_flush(batches)


func _ring(batches: Dictionary, model: String, count: int, r_min: float, r_max: float, s_min: float, s_max: float) -> void:
	for i in count:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf_range(r_min * r_min, r_max * r_max))
		var big := model.begins_with("tree") or model.begins_with("rock_large") or model.begins_with("rock_tall") or model.begins_with("stone_large")
		var pos := Vector3(cos(a) * r, 0.0, sin(a) * r)
		_place(batches, model, pos, _rng.randf() * TAU, _rng.randf_range(s_min, s_max), 0.5 if big and r < clearing + 6.0 else 0.0)


## `block` is a collision radius for Pip (0: he walks through, for flowers and grass).
func _place(batches: Dictionary, model: String, pos: Vector3, yaw: float, scale_by: float, block: float) -> void:
	if not batches.has(model):
		batches[model] = []
	(batches[model] as Array).append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_by), pos))
	_scatter_count += 1
	if block > 0.0:
		_obstacles.append(Vector3(pos.x, block * scale_by, pos.z))


func _flush(batches: Dictionary) -> void:
	for model: String in batches:
		var packed := load(MODELS % model) as PackedScene
		var xforms: Array = batches[model]
		var inst := packed.instantiate() as Node3D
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
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if model.begins_with("grass") or model.begins_with("flower") or model.begins_with("path") else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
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


# --- screen furniture -------------------------------------------------------------------------------------------

func _build_hud() -> void:
	var hud := CanvasLayer.new()
	add_child(hud)
	_label = Label.new()
	_label.position = Vector2(16, 12)
	_style(_label, 26)
	hud.add_child(_label)
	var credit := Label.new()
	credit.text = "Nature Kit by Kenney (CC0, kenney.nl)"
	credit.position = Vector2(16, 1040)
	_style(credit, 18)
	credit.modulate = Color(1, 1, 1, 0.8)
	hud.add_child(credit)
	_hint = Label.new()
	_hint.text = "Move to wake Pip up"
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.position.y -= 90.0
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_style(_hint, 30)
	_hint.modulate = Color(1, 1, 1, 0.0)
	hud.add_child(_hint)
	create_tween().tween_property(_hint, "modulate:a", 0.9, 1.0).set_delay(8.0)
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
