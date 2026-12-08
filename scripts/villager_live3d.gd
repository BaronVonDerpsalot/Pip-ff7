class_name VillagerLive3D
extends Node
## A villager as a live 3D model with Pip's look, instead of rendered sprite sheets (DECISIONS 2026-12-08;
## recipes/pip-blender.md, "Other characters"). The same trick as PipLive3D: the model renders in its own
## transparent viewport, framed like Pip's but grown with the villager's height so the pixel density matches,
## and that viewport is every animation's only frame in the villager's sprite. So his light tint, depth
## occlusion, shadow and reflection keep working from the sprite unchanged.
##
## Made for a Meshy model with a Mixamo rig: a walk clip loops, and since Meshy packs have no idle, the idle
## holds a clip's first frame and breathes on the spine (as the rendered sheets did).

const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const INK := preload("res://scripts/pip_ink.gdshader")
const GRAIN_TEX := preload("res://assets/pip/live3d/pip_paper_grain_320.png")

## Pip's frame (pip_live3d.gd): 320px at orthographic size 6.4, feet at pixel (160, 276).
const PIP_FRAME := 320.0

## The model, from Meshy (a .glb with a Mixamo rig).
var model: PackedScene
## The frame's size in pixels: Pip's 320 times the villager's height compared with Pip's (the mole: 400).
var frame := 400
## Scales the model so his height compared with Pip's is right (the mole: 3.37, as in his Blender renders).
var model_scale := 3.37
## The looping walk, and the clip whose first frame is his standing pose.
var walk_clip := "Walking"
var idle_clip := "Agree_Gesture"
## The walk clip's frames per second at walk_speed 1, and how many frames the idle and walk step through per
## loop, like the 8-frame sheets.
var walk_fps := 9.0
var idle_fps := 8.0
## Spine bone for the idle's breathing (Godot turns the Mixamo "mixamorig:" prefix into "mixamorig_"), and how far it sways, in degrees.
var breath_bone := "mixamorig_Spine1"
var breath_degrees := 1.5
## Line thickness in the model's own units (Pip's 0.022 divided by model_scale keeps the same line width).
var line_thickness := 0.0065
## How fast he turns toward where he faces, in radians per second.
var turn_speed := 8.0

var frames: SpriteFrames
var viewport: SubViewport
var _model: Node3D
var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _breath_idx := -1
var _yaw := 0.0
var _clip := ""
var _time := 0.0
var _hull_mat: ShaderMaterial
var _ink_mat: ShaderMaterial


func _ready() -> void:
	var grow := frame / PIP_FRAME
	viewport = SubViewport.new()
	viewport.size = Vector2i(frame, frame)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)

	# Pip's camera, moved back and widened by the same factor, so the feet land at the same fraction of the frame.
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = PipLive3D.ORTHO_SIZE * grow
	camera.near = 0.5
	camera.far = 80.0
	viewport.add_child(camera)
	camera.look_at_from_position(PipLive3D.CAMERA_AT * grow, PipLive3D.CAMERA_LOOKS_AT * grow, Vector3.UP)

	_model = model.instantiate() as Node3D
	_model.scale = Vector3.ONE * model_scale
	viewport.add_child(_model)
	_anim = _find(_model, "AnimationPlayer") as AnimationPlayer
	_skeleton = _find(_model, "Skeleton3D") as Skeleton3D
	if _skeleton:
		_breath_idx = _skeleton.find_bone(breath_bone)
	for clip: StringName in _anim.get_animation_list():
		_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_dress(_model)

	var quad := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(2, 2)
	mesh.custom_aabb = AABB(Vector3(-100, -100, -100), Vector3(200, 200, 200))
	quad.mesh = mesh
	_ink_mat = ShaderMaterial.new()
	_ink_mat.shader = INK
	_ink_mat.render_priority = 100
	_ink_mat.set_shader_parameter("grain_tex", GRAIN_TEX)
	_ink_mat.set_shader_parameter("grain_tiles", grow)
	_ink_mat.set_shader_parameter("grain_norm", _grain_median(0.15))
	_ink_mat.set_shader_parameter("edge_lines", false)
	_ink_mat.set_shader_parameter("far_cut", 40.0 * grow)
	quad.material_override = _ink_mat
	quad.extra_cull_margin = 1000.0
	camera.add_child(quad)
	quad.position = Vector3(0, 0, -1)

	frames = SpriteFrames.new()
	step(Vector2.DOWN, "idle", 1.0, 0.0)


## Gives the sprite frames one frame, this viewport, under every animation name the sprite uses.
func make_frames(like: SpriteFrames) -> SpriteFrames:
	for anim in like.get_animation_names():
		if not frames.has_animation(anim):
			frames.add_animation(anim)
			frames.add_frame(anim, viewport.get_texture())
			frames.set_animation_loop(anim, true)
	return frames


## Called by the villager every frame: heading is the direction he faces on the ground (screen x, and screen y
## meaning toward the camera), gait idle or walk, pace how fast the loop plays (1 = normal).
func step(heading: Vector2, gait: String, pace: float, delta: float) -> void:
	if heading.length() > 0.01:
		_yaw = rotate_toward(_yaw, atan2(heading.x, heading.y), turn_speed * delta)
	_model.rotation.y = _yaw

	var clip := walk_clip if gait == "walk" else idle_clip
	if clip != _clip:
		_clip = clip
		_time = 0.0
	var fps := walk_fps if gait == "walk" else idle_fps
	_time += delta * fps * maxf(pace, 0.05)
	# Stepped like the sheets: whole frames only, 8 to a loop.
	var frame_no := floorf(_time)
	if gait == "walk":
		_play(clip, fmod(frame_no / 8.0, 1.0) * _anim.get_animation(clip).length)
	else:
		_play(clip, 0.0)
		_breathe(fmod(frame_no, 8.0) / 8.0)
	_boil(floorf(frame_no / 2.0))


func _play(clip: String, at: float) -> void:
	if _anim.current_animation != clip:
		_anim.play(clip)
	_anim.seek(at, true)


## A small sway on the spine over the 8 idle frames, on top of the held pose.
func _breathe(phase: float) -> void:
	if _breath_idx < 0:
		return
	var rest := _skeleton.get_bone_pose_rotation(_breath_idx)
	var sway := Quaternion(Vector3.RIGHT, deg_to_rad(breath_degrees) * sin(phase * TAU))
	_skeleton.set_bone_pose_rotation(_breath_idx, rest * sway)


func _boil(boil: float) -> void:
	_hull_mat.set_shader_parameter("seed", boil)
	_ink_mat.set_shader_parameter("seed", boil)


## Replaces Meshy's material with Pip's toon fill over its own base colour, with the hull lines.
func _dress(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var mat := ShaderMaterial.new()
			mat.shader = TOON
			if src is BaseMaterial3D and (src as BaseMaterial3D).albedo_texture:
				mat.set_shader_parameter("base_tex", (src as BaseMaterial3D).albedo_texture)
			else:
				mat.set_shader_parameter("use_texture", false)
			if _hull_mat == null:
				_hull_mat = ShaderMaterial.new()
				_hull_mat.shader = HULL
				_hull_mat.set_shader_parameter("thickness", line_thickness)
			mat.next_pass = _hull_mat
			mi.set_surface_override_material(i, mat)
	for child in node.get_children():
		_dress(child)


func _find(node: Node, type: String) -> Node:
	if node.is_class(type):
		return node
	for child in node.get_children():
		var found := _find(child, type)
		if found:
			return found
	return null


## The grain multiplier's median, so it keeps his overall brightness (as kept-assets' grain.py does).
func _grain_median(strength: float) -> float:
	var img := GRAIN_TEX.get_image()
	if img.is_compressed():
		img.decompress()
	var values: Array[float] = []
	for y in range(0, img.get_height(), 4):
		for x in range(0, img.get_width(), 4):
			values.append(1.0 - strength * (1.0 - img.get_pixel(x, y).r))
	values.sort()
	return values[values.size() >> 1]
