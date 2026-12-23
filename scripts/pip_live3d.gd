class_name PipLive3D
extends Node
## Pip as a live 3D model instead of rendered sprite sheets (DECISIONS 2026-11-30; recipes/pip-blender.md,
## "Live 3D Pip"). Renders assets/pip/live3d/pip_live.glb in its own 320x320 transparent viewport, framed
## exactly like the sprite renders (orthographic, 22 degrees of elevation by default, the screen's
## camera_elevation if it sets another, feet at frame pixel (160, 276)),
## and hands that viewport to Pip's sprite as every animation's only frame. So his light tint, depth
## occlusion, shadow and reflection, which all work from his sprite's frame, keep working unchanged.
## He turns smoothly to any angle; the animation still steps at the sprite loops' frame rates.

const MODEL := preload("res://assets/pip/live3d/pip_live.glb")
const BODY_TEX := preload("res://assets/pip/live3d/pip_live_pip_base_belly.png")
const BROW_TEX := preload("res://assets/pip/live3d/pip_live_pip texture.png")
const GRAIN_TEX := preload("res://assets/pip/live3d/pip_paper_grain_320.png")
const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const INK := preload("res://scripts/pip_ink.gdshader")

## The same frame as the sprites: 320px square, and pip_sketchtest.blend's camera
## (orthographic scale 6.4, at (0, -18.54, 9.99) in Blender, tilted 68 degrees), in Godot's axes.
const FRAME := 320
const ORTHO_SIZE := 6.4
const CAMERA_AT := Vector3(0.0, 9.992, 18.544)
const CAMERA_LOOKS_AT := Vector3(0.0, 2.14, -0.866)
## That camera's elevation in degrees, and how far it sits from the point it looks at.
const ELEVATION := 22.0
const CAMERA_DISTANCE := 20.94
## How far above the frame's centre his feet sit, in world units along the camera's up: (276 - 160) px at
## 50 px a unit. Kept at every elevation, so his feet stay at frame pixel (160, 276).
const FEET_BELOW_CENTRE := 2.308

## Frames per second of each loop, as the sprite sheets play them (tools/build_pip_frames.gd).
const FPS := {"idle": 8.0, "walk": 9.0, "run": 12.0, "creep": 7.0}
## The action in the .glb that each gait loops. A gait whose action is missing from the .glb plays the walk.
const GAIT_CLIPS := {"idle": "pip_idle", "walk": "pip_walk", "run": "pip_run", "creep": "pip_creep"}
## The frame (1 to 8, as keyed on the rig) on which each moving loop puts his left foot down; the right one lands
## half a loop later. Measured on the rig: the lowest point of that foot reaches the ground on that frame.
const FOOTFALLS := {"pip_walk": 4, "pip_run": 1, "pip_creep": 1}
## The export samples each 8-frame loop at 24 frames a second, so frame k sits at k / 24 s.
const CLIP_FPS := 24.0
## Lines boil every this many animation frames (Blender's Noise modifier: step 2).
const BOIL_EVERY := 2

## Pip's fart, an action in the .glb from his rig (tools/pip_fart_gen.py). Plays once, in real time, while Pip's
## gait reads "fart"; without the action Pip stands idle and squashes instead (Pip.fart).
const FART_CLIP := "pip_fart"
## The fart is sampled at 24 fps in the file and shown on twos, stepping at 12 a second as his loops step at theirs.
const FART_FPS := 12.0

enum Lines { HULL, EDGES, BOTH }
## Escalating idles (Pip.sit_after and on): standing, then sitting, lying back, and then either asleep and
## snoring or sinking into the marsh.
enum Rest { STAND, SIT, LIE, SLEEP, SINK }

## Seconds each rest pose takes to settle into, and to get back up from all of them.
const SIT_TIME := 0.9
const LIE_TIME := 1.4
const SINK_TIME := 9.0
const GET_UP_TIME := 0.35
## How far below the ground he stops sinking: his ears and the top of his head stay out.
const SINK_STOP := 0.75
## Seconds his eyes take to close once he's lying down, and each snore's length (tools/snore_placeholder.py
## makes the sound this long). A snore breathes in over the first SNORE_IN of it and out by SNORE_OUT.
const DOZE_TIME := 2.5
const SNORE_PERIOD := 3.6
const SNORE_IN := 0.4
const SNORE_OUT := 0.78

## Each snore, as he starts breathing in (Pip plays the sound and floats a Z off his head).
signal snored

## How Pip's lines are drawn: an inverted hull, a screen-space edge pass, or both.
var lines := Lines.HULL:
	set(value):
		lines = value
		_apply_lines()
## How fast he turns toward where he's heading, in radians per second.
var turn_speed := 14.0
## The camera's elevation in degrees (Screen.camera_elevation). Set it before adding him, or any time after.
var elevation := ELEVATION:
	set(value):
		elevation = value
		if _camera:
			pose_camera(_camera, elevation)

var frames: SpriteFrames
var viewport: SubViewport
var _model: Node3D
var _anim: AnimationPlayer
var _yaw := 0.0
var _clip := ""
var _time := 0.0
var _hull_mat: ShaderMaterial
var _ink_mat: ShaderMaterial
var _camera: Camera3D
var _toon_mats: Array[ShaderMaterial] = []
var _rest_pose: PipRestPose
var _talk_pose: PipTalkPose
## Which rest pose Pip wants him in; he eases into it (and back out of it) on his own.
var rest := Rest.STAND
var _head: BoneAttachment3D
var _snore_at := 0.0


func _ready() -> void:
	viewport = SubViewport.new()
	viewport.size = Vector2i(FRAME, FRAME)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)

	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = ORTHO_SIZE
	camera.near = 0.5
	camera.far = 60.0
	viewport.add_child(camera)
	_camera = camera
	pose_camera(camera, elevation)

	_model = MODEL.instantiate() as Node3D
	viewport.add_child(_model)
	_anim = _model.get_node("AnimationPlayer") as AnimationPlayer
	for clip: StringName in _anim.get_animation_list():
		_anim.get_animation(clip).loop_mode = Animation.LOOP_NONE if clip == FART_CLIP else Animation.LOOP_LINEAR
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_dress(_model)
	var skeletons := _model.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		_rest_pose = PipRestPose.new()
		skeletons[0].add_child(_rest_pose)
		_rest_pose.shut_lids = shut_lids(_anim, SHUT_UPPER_MORE)
		_rest_pose.blink_lids = shut_lids(_anim, 1.0)
		if has_clip("pip_idle"):
			hold_lids_open(_anim.get_animation("pip_idle"))
		_blink_in = randf_range(BLINK_MIN, BLINK_MAX)
		_head = BoneAttachment3D.new()
		_head.bone_name = "head"
		skeletons[0].add_child(_head)

	var quad := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(2, 2)
	mesh.custom_aabb = AABB(Vector3(-100, -100, -100), Vector3(200, 200, 200))
	quad.mesh = mesh
	_ink_mat = ShaderMaterial.new()
	_ink_mat.shader = INK
	_ink_mat.render_priority = 100
	_ink_mat.set_shader_parameter("grain_tex", GRAIN_TEX)
	_ink_mat.set_shader_parameter("grain_norm", _grain_median(0.15))
	quad.material_override = _ink_mat
	quad.extra_cull_margin = 1000.0
	camera.add_child(quad)
	quad.position = Vector3(0, 0, -1)

	frames = SpriteFrames.new()
	_apply_lines()
	_play("pip_idle", 0.0)


## Points an orthographic camera down at `degrees` of elevation, placed so the origin (the feet) lands where it
## does in Pip's 22-degree frame. `grow` scales the setup for a bigger frame (VillagerLive3D).
## At 22 degrees this gives CAMERA_AT and CAMERA_LOOKS_AT.
static func pose_camera(camera: Camera3D, degrees: float, grow := 1.0) -> void:
	var e := deg_to_rad(degrees)
	var forward := Vector3(0.0, -sin(e), -cos(e))
	var up := Vector3(0.0, cos(e), -sin(e))
	var looks_at := up * FEET_BELOW_CENTRE * grow
	camera.look_at_from_position(looks_at - forward * CAMERA_DISTANCE * grow, looks_at, Vector3.UP)


## The layer that lets him talk and fidget (PipTalkPose), made the first time somebody asks.
func talk_pose() -> PipTalkPose:
	if _talk_pose == null:
		_talk_pose = PipTalkPose.new()
		var skeletons := _model.find_children("*", "Skeleton3D", true, false)
		if skeletons.is_empty():
			add_child(_talk_pose)
		else:
			skeletons[0].add_child(_talk_pose)
	return _talk_pose


## Gives the sprite frames one frame, this viewport, under every animation name the sprite uses.
func make_frames(like: SpriteFrames) -> SpriteFrames:
	for anim in like.get_animation_names():
		if not frames.has_animation(anim):
			frames.add_animation(anim)
			frames.add_frame(anim, viewport.get_texture())
			frames.set_animation_loop(anim, true)
	return frames


## Called by Pip every physics frame: heading is the direction he faces on the ground (screen x, and screen y
## meaning toward the camera), gait one of idle/creep/walk/run, pace the sprite's speed_scale.
func step(heading: Vector2, gait: String, pace: float, delta: float) -> void:
	if heading.length() > 0.01:
		var target := atan2(heading.x, heading.y)
		_yaw = rotate_toward(_yaw, target, turn_speed * delta)
	_model.rotation.y = _yaw

	if gait == "fart" and has_clip(FART_CLIP):
		# A one-off action plays straight through, at the speed it was keyed.
		if _clip != FART_CLIP:
			_clip = FART_CLIP
			_time = 0.0
		_time += delta
		_play(FART_CLIP, minf(floorf(_time * FART_FPS) / FART_FPS, clip_length(FART_CLIP)))
		_boil(floorf(_time * FPS["idle"] / BOIL_EVERY))
		_tick_blink(delta, false)
		_tick_life(delta, false)
		_ease_rest(delta)
		return
	var clip: String = "pip_idle" if gait == "fart" else GAIT_CLIPS.get(gait, "pip_walk")
	if not has_clip(clip):
		clip = "pip_walk"
	var fps: float = FPS.get(gait, 8.0) * maxf(pace, 0.1)
	if clip != _clip:
		_clip = clip
		_time = 0.0
	_time += delta * fps
	_play(clip, floorf(_time) / CLIP_FPS)
	_boil(floorf(_time / BOIL_EVERY))
	_tick_blink(delta, true)
	_tick_life(delta, gait == "idle")
	_ease_rest(delta)


## Moves each rest pose toward the one Pip asked for: settling one stage at a time, getting up all at once.
func _ease_rest(delta: float) -> void:
	if _rest_pose == null:
		return
	if rest == Rest.STAND:
		var up := delta / GET_UP_TIME
		_rest_pose.sink = move_toward(_rest_pose.sink, 0.0, up * 2.0)
		_rest_pose.lie = move_toward(_rest_pose.lie, 0.0, up)
		_rest_pose.sit = move_toward(_rest_pose.sit, 0.0, up)
	else:
		_rest_pose.sit = move_toward(_rest_pose.sit, 1.0, delta / SIT_TIME)
		if rest >= Rest.LIE and _rest_pose.sit >= 1.0:
			_rest_pose.lie = move_toward(_rest_pose.lie, 1.0, delta / LIE_TIME)
		if rest >= Rest.SINK and _rest_pose.lie >= 1.0:
			_rest_pose.sink = move_toward(_rest_pose.sink, SINK_STOP, delta / SINK_TIME)
	_ease_sleep(delta)
	# Below the ground is the marsh: cut him off there only while he's in it.
	var cut := 0.0 if _rest_pose.sink > 0.0 else -1000.0
	for mat in _toon_mats:
		mat.set_shader_parameter("ground_cut", cut)
	if _hull_mat:
		_hull_mat.set_shader_parameter("ground_cut", cut)


## Asleep once he's lying down: his eyes close, then he snores, breathing in and out with each snore. Woken,
## his eyes snap open as he gets up.
func _ease_sleep(delta: float) -> void:
	var asleep := rest == Rest.SLEEP and _rest_pose.lie >= 1.0
	_rest_pose.doze = move_toward(_rest_pose.doze, 1.0 if asleep else 0.0, delta / (DOZE_TIME if asleep else GET_UP_TIME * 0.5))
	if _rest_pose.doze < 1.0:
		_snore_at = 0.0
		_rest_pose.breath = 0.0
		return
	if _snore_at == 0.0:
		snored.emit()
	_snore_at += delta
	if _snore_at >= SNORE_PERIOD:
		_snore_at -= SNORE_PERIOD
		snored.emit()
	var p := _snore_at / SNORE_PERIOD
	_rest_pose.breath = smoothstep(0.0, SNORE_IN, p) * (1.0 - smoothstep(SNORE_IN, SNORE_OUT, p))


## The blink in his idle loop, at its most shut, for each lid bone: where the key strays furthest from the
## loop's first (eyes open) frame. Read from the .glb, so it follows the rig if the blink is re-keyed.
## Read once per game: hold_lids_open then flattens the lid keys in the shared idle clip, so a second Pip (a new
## screen, a test) would find no blink left to read.
static var _shut_cache := {}


static func shut_lids(anim: AnimationPlayer, upper_more: float) -> Dictionary:
	if _shut_cache.has(upper_more):
		return _shut_cache[upper_more]
	var shut := {}
	if anim == null or not anim.has_animation("pip_idle"):
		return shut
	_shut_cache[upper_more] = shut
	var idle := anim.get_animation("pip_idle")
	for track in idle.get_track_count():
		var bone := String(idle.track_get_path(track).get_concatenated_subnames())
		if not bone.begins_with("lid_") or idle.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var open: Quaternion = idle.track_get_key_value(track, 0)
		var best := open
		for k in idle.track_get_key_count(track):
			var q: Quaternion = idle.track_get_key_value(track, k)
			if open.angle_to(q) > open.angle_to(best):
				best = q
		# The blink stops just short of shut (a sliver of eye shows on a sleeping face), so the upper lid goes
		# a little further down.
		if bone.begins_with("lid_upper") and upper_more != 1.0:
			var turn := open.inverse() * best
			best = open * Quaternion(turn.get_axis(), turn.get_angle() * upper_more)
		shut[bone] = best
	return shut


## The idle loop is only a third of a second long, so the blink keyed in it came round every loop. Holds the lids
## open in that clip; PipRestPose then blinks them (_tick_blink), at random.
static func hold_lids_open(idle: Animation) -> void:
	for track in idle.get_track_count():
		var bone := String(idle.track_get_path(track).get_concatenated_subnames())
		if bone.begins_with("lid_") and idle.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			var open: Quaternion = idle.track_get_key_value(track, 0)
			for k in idle.track_get_key_count(track):
				idle.track_set_key_value(track, k, open)


## Standing idle: a slow breath, his weight drifting from foot to foot every several seconds, and now and then a
## quick little shuffle. All of it is tiny offsets in PipRestPose and fades out while he moves.
const BREATH_SECONDS := 7.0
const WEIGHT_EVERY_MIN := 5.0
const WEIGHT_EVERY_MAX := 11.0
const SHUFFLE_EVERY_MIN := 9.0
const SHUFFLE_EVERY_MAX := 20.0
const SHUFFLE_SECONDS := 0.45

var _weight_goal := 0.0
var _weight_in := 6.0
var _shuffle_in := 12.0
var _shuffle_t := -1.0


func _tick_life(delta: float, idling: bool) -> void:
	if _rest_pose == null:
		return
	var r := _rest_pose
	r.life = move_toward(r.life, 1.0 if idling else 0.0, delta / 0.6)
	r.breath_cycle = fmod(r.breath_cycle + delta / BREATH_SECONDS, 1.0)
	if idling:
		_weight_in -= delta
		if _weight_in <= 0.0:
			_weight_in = randf_range(WEIGHT_EVERY_MIN, WEIGHT_EVERY_MAX)
			_weight_goal = clampf(-signf(_weight_goal if _weight_goal != 0.0 else randf() - 0.5) * randf_range(0.6, 1.0), -1.0, 1.0)
		_shuffle_in -= delta
		if _shuffle_in <= 0.0 and _shuffle_t < 0.0:
			_shuffle_t = 0.0
			_shuffle_in = randf_range(SHUFFLE_EVERY_MIN, SHUFFLE_EVERY_MAX)
			r.shuffle_dir = 1.0 if randf() < 0.5 else -1.0
			_weight_goal = -_weight_goal if randf() < 0.5 else _weight_goal
	r.weight = lerpf(r.weight, _weight_goal, 1.0 - exp(-delta * 1.2))
	if _shuffle_t >= 0.0:
		_shuffle_t += delta
		r.shuffle = _shuffle_t / SHUFFLE_SECONDS
		if _shuffle_t >= SHUFFLE_SECONDS:
			_shuffle_t = -1.0
			r.shuffle = 0.0


## Seconds between blinks (random in this range), the chance a blink is followed by a quick second one, and
## the gap before it. One blink: lids close, hold, open.
const BLINK_MIN := 3.0
const BLINK_MAX := 7.0
const BLINK_DOUBLE := 0.15
const BLINK_DOUBLE_GAP := 0.22
const BLINK_CLOSE := 0.06
const BLINK_HOLD := 0.03
const BLINK_OPEN := 0.09

var _blink_in := 4.0
var _blink_t := -1.0
var _blink_again := false


## Counts down to the next blink and gives PipRestPose how shut the lids are. No blink during the fart action,
## which animates the lids itself.
func _tick_blink(delta: float, allowed: bool) -> void:
	if _rest_pose == null:
		return
	if _blink_t < 0.0:
		_blink_in -= delta
		if _blink_in <= 0.0:
			_blink_t = 0.0
			_blink_again = randf() < BLINK_DOUBLE
	else:
		_blink_t += delta
		if _blink_t >= BLINK_CLOSE + BLINK_HOLD + BLINK_OPEN:
			_blink_t = -1.0
			if _blink_again:
				_blink_again = false
				_blink_in = BLINK_DOUBLE_GAP
			else:
				_blink_in = randf_range(BLINK_MIN, BLINK_MAX)
	var amount := 0.0
	if _blink_t >= 0.0 and allowed:
		if _blink_t < BLINK_CLOSE:
			amount = smoothstep(0.0, 1.0, _blink_t / BLINK_CLOSE)
		else:
			amount = 1.0 - smoothstep(0.0, 1.0, (_blink_t - BLINK_CLOSE - BLINK_HOLD) / BLINK_OPEN)
	_rest_pose.blink = amount


## How much further than the idle blink the upper lids close in sleep (1 = as far as the blink).
const SHUT_UPPER_MORE := 1.3


## The top of his head in this viewport's pixels (his feet are at (160, 276)), wherever his pose has put it.
func head_in_frame() -> Vector2:
	if _head == null or _camera == null:
		return Vector2(FRAME * 0.5, FRAME * 0.3)
	return _camera.unproject_position(_head.global_position + Vector3.UP * HEAD_TOP)


## How far above the head bone the top of his head is, in model units (from the model's height).
const HEAD_TOP := 0.9


## True once he's started sitting, lying or sinking and hasn't fully got back up.
func is_resting() -> bool:
	return _rest_pose != null and (_rest_pose.sit > 0.0 or _rest_pose.lie > 0.0 or _rest_pose.sink > 0.0)


## Plays the next one-off action from its start, even straight after the last one ended (Pip calls it per fart).
func restart() -> void:
	_clip = ""


## How far through his stride the loop he's playing is, in steps: a foot lands on each whole number, and a loop
## holds two steps. -1 while no moving loop plays (standing, the fart). PipJuice times his squash and dust by it.
func stride() -> float:
	if not FOOTFALLS.has(_clip) or not has_clip(_clip):
		return -1.0
	var frames_in_loop := roundf(clip_length(_clip) * CLIP_FPS)
	return fposmod(_time - FOOTFALLS[_clip], frames_in_loop) / (frames_in_loop * 0.5)


## Whether the .glb has an action by this name.
func has_clip(clip: String) -> bool:
	return _anim != null and _anim.has_animation(clip)


## An action's length in seconds, or 0 if there's no such action.
func clip_length(clip: String) -> float:
	return _anim.get_animation(clip).length if has_clip(clip) else 0.0


func _boil(boil: float) -> void:
	_hull_mat.set_shader_parameter("seed", boil)
	_ink_mat.set_shader_parameter("seed", boil)


func _play(clip: String, at: float) -> void:
	if _anim.current_animation != clip:
		_anim.play(clip)
	var length := _anim.get_animation(clip).length
	_anim.seek(at if clip == FART_CLIP else fmod(at, length), true)


## Replaces the export's flat materials with the toon fill (and the hull lines on the body).
func _dress(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var mat_name := src.resource_name if src else ""
			var mat := ShaderMaterial.new()
			mat.shader = TOON
			_toon_mats.append(mat)
			if mat_name.begins_with("pip_eye"):
				mat.set_shader_parameter("use_texture", false)
				mat.set_shader_parameter("flat_tone", true)
				var colour := (src as BaseMaterial3D).albedo_color if src is BaseMaterial3D else Color.WHITE
				mat.set_shader_parameter("base_colour", colour)
			elif mat_name == "pip_brow":
				mat.set_shader_parameter("base_tex", BROW_TEX)
			else:
				mat.set_shader_parameter("base_tex", BODY_TEX)
				_hull_mat = ShaderMaterial.new()
				_hull_mat.shader = HULL
				mat.next_pass = _hull_mat
			mi.set_surface_override_material(i, mat)
	for child in node.get_children():
		_dress(child)


func _apply_lines() -> void:
	if _hull_mat == null or _ink_mat == null:
		return
	_hull_mat.set_shader_parameter("active", 1.0 if lines != Lines.EDGES else 0.0)
	_ink_mat.set_shader_parameter("edge_lines", lines != Lines.HULL)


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
