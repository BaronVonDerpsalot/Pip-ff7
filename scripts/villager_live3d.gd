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
##
## Kit creatures (assets/creatures/<name>, Villager's `creature`) come in too: their clips and bones have other
## names, which are found by looking (any clip with "walk" in it, Spine01, Head); a model with no rig or clips
## just turns. They can also take a skin, a tint (whole, or by area), a bone build and props on bones.

const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const INK := preload("res://scripts/pip_ink.gdshader")
const SWIRL := preload("res://scripts/villager_swirl.gdshader")
const GRAIN_TEX := preload("res://assets/pip/live3d/pip_paper_grain_320.png")

## Pip's frame (pip_live3d.gd): 320px at orthographic size 6.4, feet at pixel (160, 276).
const PIP_FRAME := 320.0

## The camera's elevation in degrees (Screen.camera_elevation), as for Pip. Set it before adding him, or any time after.
var elevation := PipLive3D.ELEVATION:
	set(value):
		elevation = value
		if _camera:
			PipLive3D.pose_camera(_camera, elevation, _grow)
var _camera: Camera3D
var _grow := 1.0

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
## Where his eyes are, for the hypnotised swirls: centres in the model's own (bind pose) space, the way each
## eye looks, the swirls' width in the model's units, and the bone they ride on. No eyes, no swirls.
var eyes := PackedVector3Array()
var eyes_facing := PackedVector3Array()
var eye_size := 0.1
## How much round each eye tint by area leaves alone, in eye widths.
var eye_guard := 0.62
var eye_bone := "mixamorig_Head"
## Kit options. fit_height, when above 0, sets model_scale so the model stands this tall (in this viewport's
## units) and puts its lowest point on the ground. skin replaces the model's base colour (same UVs), tint
## multiplies over it, bone_scales maps bone names to pose scales (a build), and props are
## [PackedScene, KitProp] (fitted to the body or placed by hand, then nudged).
var fit_height := 0.0
var skin: Texture2D
var tint := Color.WHITE
var bone_scales := {}
var props: Array = []
## Tint by area (VillagerLook.tint_areas): fur, belly and marking colours, and a painted mask and fur reach
## if given. Empty: the body's own colours under the tint.
var areas := {}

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
var _swirl_mat: ShaderMaterial
var _swirls: BoneAttachment3D
var _swirl_tween: Tween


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
	PipLive3D.pose_camera(camera, elevation, grow)
	_camera = camera
	_grow = grow

	_model = model.instantiate() as Node3D
	viewport.add_child(_model)
	if fit_height > 0.0:
		var box := _bounds(_model)
		model_scale = fit_height / maxf(box.size.y, 0.001)
		_model.position.y = -box.position.y * model_scale
	_model.scale = Vector3.ONE * model_scale
	_anim = _find(_model, "AnimationPlayer") as AnimationPlayer
	_skeleton = _find(_model, "Skeleton3D") as Skeleton3D
	if _skeleton:
		breath_bone = _first_bone([breath_bone, "Spine01", "Spine1", "Spine"])
		eye_bone = _first_bone([eye_bone, "Head"])
		_breath_idx = _skeleton.find_bone(breath_bone)
	if _anim:
		_find_clips()
		for clip: StringName in _anim.get_animation_list():
			var a := _anim.get_animation(clip)
			a.loop_mode = Animation.LOOP_LINEAR
			# A build is set on the pose once, so the clips mustn't key scale over it (as the market crowd).
			if not bone_scales.is_empty():
				for t in range(a.get_track_count() - 1, -1, -1):
					if a.track_get_type(t) == Animation.TYPE_SCALE_3D:
						a.remove_track(t)
		_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if _skeleton:
		for bone: String in bone_scales:
			var i := _skeleton.find_bone(bone)
			if i >= 0:
				_skeleton.set_bone_pose_scale(i, bone_scales[bone])
	_dress(_model, skin, tint, true)
	for p: Array in props:
		_attach(p)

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


## Gives the sprite frames one frame, this viewport, under every animation name the sprite uses. With no
## sheets to copy the names from (a kit creature), the villager's idle and walk names are used.
func make_frames(like: SpriteFrames) -> SpriteFrames:
	var names := like.get_animation_names() if like != null else PackedStringArray()
	if names.is_empty():
		for dir: String in ["right", "downright", "down", "upright", "up"]:
			names.append("idle_" + dir)
			names.append("walk_" + dir)
	for anim in names:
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
	if _anim == null:
		_boil(floorf(_time))
		_time += delta * idle_fps
		return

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


## Shows or hides the swirls in his eyes. Hiding with `pop` shrinks them away instead of blinking out.
func set_swirl(on: bool, pop := false) -> void:
	if on and _swirls == null:
		_make_swirls()
	if _swirls == null:
		return
	if _swirl_tween:
		_swirl_tween.kill()
	if on or not pop:
		_swirls.visible = on
		_swirl_mat.set_shader_parameter("size", 1.0)
		return
	_swirl_tween = create_tween()
	_swirl_tween.tween_method(func(v: float) -> void: _swirl_mat.set_shader_parameter("size", v), 1.0, 0.0, 0.35) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_swirl_tween.tween_callback(func() -> void: _swirls.visible = false)


## A spiral disc just in front of each eye, on the head bone so it follows every clip.
func _make_swirls() -> void:
	if eyes.is_empty() or _skeleton == null:
		return
	var bone := _skeleton.find_bone(eye_bone)
	if bone < 0:
		push_warning("VillagerLive3D: no bone %s for the swirly eyes" % eye_bone)
		return
	# The eyes are given in the mesh's bind pose; the skin's bind for the head takes them into the bone's space.
	var to_bone := _skeleton.get_bone_global_rest(bone).affine_inverse()
	var mesh := _find(_model, "MeshInstance3D") as MeshInstance3D
	if mesh != null and mesh.skin != null:
		for i in mesh.skin.get_bind_count():
			if mesh.skin.get_bind_bone(i) == bone or mesh.skin.get_bind_name(i) == StringName(eye_bone):
				to_bone = mesh.skin.get_bind_pose(i)
				break
	_swirls = BoneAttachment3D.new()
	_swirls.name = "Swirls"
	_swirls.bone_name = eye_bone
	_skeleton.add_child(_swirls)
	_swirl_mat = ShaderMaterial.new()
	_swirl_mat.shader = SWIRL
	var quad := QuadMesh.new()
	quad.size = Vector2(eye_size, eye_size)
	for i in eyes.size():
		var look := eyes_facing[i] if i < eyes_facing.size() else Vector3.BACK
		var at := to_bone * eyes[i]
		var facing := (to_bone.basis * look).normalized()
		var up := (to_bone.basis * Vector3.UP).normalized()
		var eye := MeshInstance3D.new()
		eye.mesh = quad
		eye.material_override = _swirl_mat
		# A quad faces +Z; looking_at points -Z, so look away from where the eye faces.
		eye.transform = Transform3D(Basis.looking_at(-facing, up), at)
		_swirls.add_child(eye)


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


## Replaces Meshy's material with Pip's toon fill over its own base colour (or the skin, tinted), with the hull
## lines.
func _dress(node: Node, with_skin: Texture2D = null, with_tint := Color.WHITE, body := false) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var guard_eyes := body and not areas.is_empty() and not eyes.is_empty()
		if guard_eyes:
			KitEyes.bake(mi)
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var mat := ShaderMaterial.new()
			mat.shader = TOON
			mat.set_shader_parameter("base_colour", with_tint)
			if guard_eyes:
				KitEyes.mark(mat, {"eyes": eyes, "facing": eyes_facing, "eye_size": eye_size,
						"eye_guard": eye_guard})
			var tex: Texture2D = with_skin
			if tex == null and src is BaseMaterial3D:
				tex = (src as BaseMaterial3D).albedo_texture
			if tex:
				mat.set_shader_parameter("base_tex", tex)
				if body and not areas.is_empty():
					VillagerLook.tint_areas(mat, tex, areas.get("fur", Color(1, 1, 1, 0)),
							areas.get("belly", Color(1, 1, 1, 0)), areas.get("marking", Color(1, 1, 1, 0)),
							areas.get("mask"), areas.get("reach", 0.0))
			else:
				mat.set_shader_parameter("use_texture", false)
			if _hull_mat == null:
				_hull_mat = ShaderMaterial.new()
				_hull_mat.shader = HULL
				_hull_mat.set_shader_parameter("thickness", line_thickness)
			mat.next_pass = _hull_mat
			mi.set_surface_override_material(i, mat)
	for child in node.get_children():
		_dress(child, with_skin, with_tint, body)


## The model's clips by name, or found: Meshy kit packs name their one walk "Armature|walking_man|baselayer".
func _find_clips() -> void:
	var clips := _anim.get_animation_list()
	if clips.is_empty():
		_anim = null
		return
	if not _anim.has_animation(walk_clip):
		walk_clip = clips[0]
		for c in clips:
			if "walk" in c.to_lower():
				walk_clip = c
				break
	if not _anim.has_animation(idle_clip):
		idle_clip = walk_clip


func _first_bone(names: Array) -> String:
	for n: String in names:
		if _skeleton.find_bone(n) >= 0:
			return n
	return names[0]


## Puts a prop on a bone, fitted to this body or placed by hand (KitProp). The bone's space carries the
## armature's own scale, so sizes and offsets (in the creature's heights) are turned into the bone's units, as
## the market crowd test does.
func _attach(p: Array) -> void:
	if _skeleton == null:
		push_warning("VillagerLive3D: no skeleton for a prop")
		return
	var kp := p[1] as KitProp
	var height := _bounds(_model).size.y if fit_height <= 0.0 else fit_height
	var k := height / _skeleton.global_transform.basis.get_scale().y
	var mesh := _find(_model, "MeshInstance3D") as MeshInstance3D
	var place := kp.place_on(_skeleton, mesh, k, _skeleton.global_transform.basis)
	if place.is_empty():
		push_warning("VillagerLive3D: no bone for prop %s" % kp.prop)
		return
	var ba := BoneAttachment3D.new()
	ba.bone_name = place["bone"]
	_skeleton.add_child(ba)
	var prop := (p[0] as PackedScene).instantiate() as Node3D
	ba.add_child(prop)
	prop.transform = place["transform"]
	_dress(prop)


## The model's meshes' box, in the viewport's space (scale and position as they are now). A skinned mesh is
## placed by its skin at rest, not by its node: the kit's meshes sit under a 0.01 armature with binds that
## undo it, so the node alone gives a box a hundred times too small.
func _bounds(node: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var place := mi.global_transform
		var skel := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		if mi.skin != null and skel != null and mi.skin.get_bind_count() > 0:
			var bone := mi.skin.get_bind_bone(0)
			if bone < 0:
				bone = skel.find_bone(mi.skin.get_bind_name(0))
			if bone >= 0:
				place = skel.global_transform * skel.get_bone_global_rest(bone) * mi.skin.get_bind_pose(0)
		var b := place * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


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
