extends Node3D
## CEL VERSION (2026-12-15): the market with the squirrel's original and its two cel-concept versions (A and B), one at a time,
## so they can be judged against the painting. Set `only` to a family name (orig, cel_a, cel_b) or pass --only=NAME after --.
## Original header: Market crowd test (creature kit side track, DECISIONS 2026-12-09). Throwaway: about 30 villagers from the
## frog and squirrel kits wander a market painting, each varied for free (skin, tint, bone build, props on
## bones) and all drawn in one shared 3D layer over the painting, not one viewport each like VillagerLive3D.
## The corner shows FPS, draw calls and the crowd size, to judge on the PC. Up and down change the crowd size.
## They keep to the cobbles: `WalkMask/Walk` is the walkable ground and every `WalkMask/Block_*` polygon a hole in
## it, all in painting pixels (1920x1080), so the mask is edited over the painting in the 2D view. F
## (debug_walk_area) shows it. When they stop, they stand, look around, or find a neighbour and chat in pairs.
## They step around each other as they walk instead of through (a little steering, below), and the whole crowd
## gets the look Pip and the mole get from shader lab B (painterly, sun rim, ground bounce, paper grain) in one
## pass: the crowd is rendered into its own transparent layer and crowd_paint.gdshader draws that over the
## painting. Left turns the look off and on, right the stepping-around, to compare them and their cost.
## Shadows: a soft patch under each villager's feet and a shadow cast along the sun, drawn into a shadow layer
## of their own between the painting and the crowd. Talk cycles them: off, feet only, feet and cast.

const TOON := preload("res://scripts/pip_toon.gdshader")
const SHADOW_CAST := preload("res://scripts/crowd_shadow_cast.gdshader")
const SHADOW_BLOB := preload("res://scripts/crowd_shadow_blob.gdshader")
const SHADOW_COMP := preload("res://scripts/crowd_shadow_comp.gdshader")
## The render layer (20) the shadow twins and patches live on: only the shadow layer's camera sees it.
const SHADOW_LAYER := 1 << 19
const HULL := preload("res://scripts/pip_hull.gdshader")
const PAINT := preload("res://scripts/crowd_paint.gdshader")
const GRAIN_TEX := preload("res://assets/pip/live3d/pip_paper_grain_320.png")
const C := "res://assets/creatures/"
const BACKDROP := preload("res://assets/screens/market_test/market_test.jpg")

## Each family: its rigged body, its skins ("" is the body's own), and the props that suit it, as
## [prop, bone, offset in body heights, size in body heights].
var families := {
	"orig": {
		"model": C + "squirrel/squirrel_live.glb",
		"skins": [""], "props": [], "line": 1.0, "tint": 0.0,
	},
	"cel_a": {
		"model": C + "squirrel_cel_a/squirrel_cel_a_live.glb",
		"skins": [""], "props": [], "line": 0.3, "tint": 0.0,
	},
	"cel_b": {
		"model": C + "squirrel_cel/squirrel_cel_live.glb",
		"skins": [""], "props": [], "line": 0.3, "tint": 0.0,
	},
}
## Show one family only ("" mixes them): orig, cel_a or cel_b.
@export var only := ""
@export var crowd := 30
@export var walk_speed := 0.4
@export var seed_value := 7
## Of the stops that aren't plain standing, the share spent looking around and chatting.
@export_range(0.0, 1.0) var look_chance := 0.35
@export_range(0.0, 1.0) var chat_chance := 0.3
## How far (metres) a villager looks for someone to chat with.
@export var chat_reach := 4.0

@export_group("Look")
## The shader lab B look on the crowd; off draws them crisp, as before.
@export var painted := true
## The Kuwahara radius in layer pixels: bigger is broader strokes. Pip's is 2; the crowd is smaller on screen, so 3.
@export_range(0, 6) var painterly_radius := 3
## Antialiasing on the crowd's layer.
@export var msaa := Viewport.MSAA_4X
## The layer's resolution, as a share of the screen's: below 1 the strokes grow and the cost falls.
@export_range(0.25, 1.0) var paint_scale := 1.0
## As pip_light's sun_rim (0 to 1), toward sun_dir, a screen direction (Screen.shadow_dir's default, reversed).
## Kept low (the user, 2026-12-10: the first 1.0 was far too strong): a faint lit edge, not an outline.
@export_range(0.0, 1.0) var sun_rim := 0.25
@export var sun_dir := Vector2(-0.3, -0.35)
## As Pip's light_strength and light_spread, and pip_light's bounce.
@export_range(0.0, 1.0) var light_strength := 0.5
@export_range(0.0, 1.0) var light_spread := 0.35
@export_range(0.0, 1.0) var ground_bounce := 1.0
## Pip's paper grain strength, and how many screen pixels one grain texel covers.
@export_range(0.0, 1.0) var grain_strength := 0.15
@export var grain_px := 1.0

@export_group("Stepping around")
## Villagers steer round each other rather than walking through.
@export var avoidance := true
## Room each keeps round them, in metres, on top of their own width.
@export var personal_space := 0.12
## How far ahead (metres) a walker looks for someone in the way.
@export var look_ahead := 1.2

@export_group("Shadows")
enum Shadows { OFF, FEET, CAST }
## Off, a soft patch under the feet, or that plus a shadow cast along the sun.
@export var shadows := Shadows.CAST
## The way the sunlight travels (crowd_shadow_cast.gdshader's light_dir): +x is right on screen, +z toward
## the camera. Set to fall like Screen.shadow_dir, down and right, away from the painting's sun.
@export var shadow_light := Vector3(0.55, -0.75, 0.5)
## How dark the shadows get, and their colour.
@export_range(0.0, 1.0) var shadow_strength := 0.9
@export var shadow_tint := Color(0.10, 0.09, 0.17)
## Blur on the shadows' edges, in shadow-layer pixels.
@export var shadow_soft := 1.5
## The shadow layer's resolution as a share of the screen's: lower is softer and cheaper.
@export_range(0.25, 1.0) var shadow_scale := 0.5
## How much fatter props' shadows are drawn (metres), so thin ones like the reed crown still show.
@export var prop_shadow_grow := 0.025
## The feet patch's width, as a share of the villager's own width.
@export var feet_patch := 0.5

enum State { WALK, STAND, LOOK, CHAT }

const PAINTING := Vector2(1920, 1080)

var _rng := RandomNumberGenerator.new()
var _scenes := {}
var _skins := {}
var _props := {}
var _people: Array[Dictionary] = []
var _label: Label
var _cam: Camera3D
var _walk: PackedVector2Array
var _blocks: Array[PackedVector2Array] = []
var _ground_box := Rect2()
## Per family, the time in the walk where the feet are closest: the pose they stand in when they stop.
var _stand_time := {}
## Per family, the rigged body's height in metres at scale 1, for the bounce.
var _model_height := {}
var _layer: SubViewport
var _paint: TextureRect
var _light_map: ImageTexture
## Ground positions (x, z) of everyone, refreshed each frame for the stepping around.
var _spots := PackedVector2Array()
var _shadow_layer: SubViewport
var _shadow_cam: Camera3D
var _shadow_rect: TextureRect
var _cast_mat: ShaderMaterial
var _prop_cast_mat: ShaderMaterial
var _blob_mat: ShaderMaterial
var _blob_mesh: PlaneMesh


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	_rng.seed = seed_value
	for fam: String in families:
		var scene := load(families[fam]["model"]) as PackedScene
		_scenes[fam] = scene
		# Bone builds are set once on the pose, so the shared walk mustn't key scale.
		var probe := scene.instantiate()
		var anim := _find(probe, "AnimationPlayer") as AnimationPlayer
		for clip: StringName in anim.get_animation_list():
			var a := anim.get_animation(clip)
			for t in range(a.get_track_count() - 1, -1, -1):
				if a.track_get_type(t) == Animation.TYPE_SCALE_3D:
					a.remove_track(t)
			a.loop_mode = Animation.LOOP_LINEAR
		_stand_time[fam] = _feet_together(probe, anim)
		_model_height[fam] = _height_of(probe)
		probe.free()
		for path: String in families[fam]["skins"]:
			if path != "":
				_skins[path] = load(path)
		for p: Array in families[fam]["props"]:
			_props[p[0]] = load(C + "props/" + p[0] + ".glb")

	# The painting sits behind the 3D crowd, as a screen does.
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	var rect := TextureRect.new()
	rect.texture = BACKDROP
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	back.add_child(rect)

	# The crowd renders into its own transparent layer (it shares this scene's 3D world), drawn over the painting.
	_layer = SubViewport.new()
	_layer.transparent_bg = true
	# Smoothed edges: the stair-stepped outlines are much of what reads as an old pre-rendered sprite.
	_layer.msaa_3d = msaa
	_layer.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_layer)
	var front := CanvasLayer.new()
	add_child(front)
	_paint = TextureRect.new()
	_paint.texture = _layer.get_texture()
	_paint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_paint.stretch_mode = TextureRect.STRETCH_SCALE
	_paint.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	front.add_child(_paint)
	_light_map = ImageTexture.create_from_image(Pip.make_light_map(BACKDROP.get_image()))
	get_viewport().size_changed.connect(_fit_layer)

	# A camera at about eye height with the horizon mid-frame, like the painting.
	_cam = Camera3D.new()
	_cam.fov = 52.0
	_cam.position = Vector3(0, 2.1, 0)
	_cam.cull_mask &= ~SHADOW_LAYER
	_layer.add_child(_cam)
	_make_shadow_layer()
	_fit_layer()

	_walk = ($WalkMask/Walk as Polygon2D).polygon
	for n in $WalkMask.get_children():
		if n is Polygon2D and n.name.begins_with("Block_"):
			_blocks.append((n as Polygon2D).polygon)

	var hud := CanvasLayer.new()
	add_child(hud)
	_label = Label.new()
	_label.position = Vector2(16, 12)
	_label.add_theme_font_size_override("font_size", 28)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	hud.add_child(_label)
	_apply_look()

	for i in crowd:
		_spawn()


func _spawn() -> void:
	var fam: String = only if only != "" else families.keys()[_rng.randi() % families.size()]
	var info: Dictionary = families[fam]
	var body := (_scenes[fam] as PackedScene).instantiate() as Node3D
	add_child(body)
	var height := _rng.randf_range(0.55, 0.8)
	var width := height * _rng.randf_range(0.9, 1.2)
	body.scale = Vector3(width, height, width)
	body.position = _free_spot()
	body.rotation.y = _rng.randf() * TAU

	var skins: Array = info["skins"]
	var skin_path: String = skins[_rng.randi() % skins.size()]
	var tint := Color.WHITE.lerp(Color.from_hsv(_rng.randf(), 0.6, 1.0), _rng.randf_range(0.0, 0.35) * float(info.get("tint", 1.0)))
	var mats: Array[ShaderMaterial] = []
	_dress(body, _skins.get(skin_path), tint, 0.022 * float(info.get("line", 1.0)) / height, mats)

	var skel := _find(body, "Skeleton3D") as Skeleton3D
	# A build: head size, belly, and arm length, set on the pose (the walk only turns bones).
	_scale_bone(skel, "Head", Vector3.ONE * _rng.randf_range(0.85, 1.25))
	var belly := _rng.randf_range(0.85, 1.3)
	_scale_bone(skel, "Spine01", Vector3(belly, 1.0, belly))
	var arms := _rng.randf_range(0.85, 1.2)
	_scale_bone(skel, "LeftArm", Vector3(1.0, arms, 1.0))
	_scale_bone(skel, "RightArm", Vector3(1.0, arms, 1.0))

	var anim := _find(body, "AnimationPlayer") as AnimationPlayer
	anim.play(anim.get_animation_list()[0])
	anim.seek(_rng.randf() * anim.current_animation_length, true)

	var person := {"body": body, "anim": anim, "skel": skel, "family": fam, "target": _random_spot(),
		"state": State.WALK, "timer": 0.0, "clock": _rng.randf() * 10.0, "partner": {}, "turn": 0.0,
		"speed": walk_speed * _rng.randf_range(0.75, 1.25), "props": [], "mats": mats,
		"radius": 0.2 * width, "stuck": 0.0, "best": INF, "side": 1.0 if _rng.randf() < 0.5 else -1.0}
	_retarget(person)
	# Up to two props, on different bones.
	var pool: Array = (info["props"] as Array).duplicate()
	pool.shuffle()
	var used := {}
	for p: Array in pool.slice(0, _rng.randi() % 3):
		if used.has(p[1]):
			continue
		used[p[1]] = true
		person["props"].append(_attach(skel, p, height, mats))
	var body_height: float = _model_height[fam] * height
	for m in mats:
		m.set_shader_parameter("body_height", body_height)
	_add_shadows(person, width, height)
	_people.append(person)
	_apply_look_to(person)


func _process(delta: float) -> void:
	_spots.resize(_people.size())
	for i in _people.size():
		var at: Vector3 = (_people[i]["body"] as Node3D).position
		_spots[i] = Vector2(at.x, at.z)
	for person in _people:
		person["clock"] += delta
		match person["state"]:
			State.WALK:
				_walk_step(person, delta)
			State.STAND, State.LOOK:
				_idle_step(person, delta)
			State.CHAT:
				_chat_step(person, delta)
	if painted:
		_place_feet()
	_label.text = "FPS %d   draw calls %d   villagers %d   (up/down: +/-10)\nlook %s   stepping around %s   (left/right)\nshadows %s   (talk)" % [
		Engine.get_frames_per_second(),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		_people.size(), "painted" if painted else "crisp", "on" if avoidance else "off",
		["off", "feet", "feet and cast"][shadows]]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_walk_area"):
		$WalkMask.visible = not $WalkMask.visible
	elif event.is_action_pressed("move_up"):
		for i in 10:
			_spawn()
	elif event.is_action_pressed("move_left"):
		painted = not painted
		_apply_look()
	elif event.is_action_pressed("move_right"):
		avoidance = not avoidance
	elif event.is_action_pressed("talk"):
		shadows = ((shadows + 1) % Shadows.size()) as Shadows
		_apply_shadows()
	elif event.is_action_pressed("move_down"):
		for i in mini(10, _people.size()):
			var person: Dictionary = _people.pop_back()
			var partner: Dictionary = person["partner"]
			if not partner.is_empty():
				partner["partner"] = {}
				_go(partner)
			(person["body"] as Node).queue_free()


func _walk_step(person: Dictionary, delta: float) -> void:
	var body: Node3D = person["body"]
	var to: Vector3 = person["target"] - body.position
	to.y = 0.0
	if to.length() < 0.15:
		if not (person["partner"] as Dictionary).is_empty():
			_arrive_for_chat(person)
		else:
			_stop(person)
		return
	if avoidance and _blocked_at_target(person, to.length()):
		# Someone is standing on the spot: stop just short of them.
		if not (person["partner"] as Dictionary).is_empty():
			_arrive_for_chat(person)
		else:
			_stop(person)
		return
	var anim: AnimationPlayer = person["anim"]
	if not anim.is_playing():
		anim.play()
	anim.speed_scale = person["speed"] / walk_speed
	var step := to.normalized() * minf(person["speed"] * delta, to.length())
	if avoidance:
		step = _steer(person, to, delta)
	if step.length() > 0.0001:
		body.rotation.y = lerp_angle(body.rotation.y, atan2(step.x, step.z), minf(1.0, delta * 6.0))
	body.position += step
	if avoidance:
		_check_stuck(person, to.length(), delta)


## Stopping: stand still, look around, or go and chat with someone nearby.
func _stop(person: Dictionary) -> void:
	var roll := _rng.randf()
	if roll < chat_chance and _start_chat(person):
		return
	_hold(person)
	person["state"] = State.LOOK if roll < chat_chance + look_chance else State.STAND
	person["timer"] = _rng.randf_range(2.0, 5.0) if person["state"] == State.LOOK else _rng.randf_range(0.5, 3.0)


func _idle_step(person: Dictionary, delta: float) -> void:
	person["timer"] -= delta
	var t: float = person["clock"]
	var yaw := 0.0
	if person["state"] == State.LOOK:
		# A slow look left and right, the head leading and the body following a little.
		yaw = sin(t * 1.3) * 0.75
		var body: Node3D = person["body"]
		body.rotation.y += sin(t * 0.6) * 0.15 * delta
	_pose_head(person, yaw, 0.0, t)
	if person["timer"] <= 0.0:
		_go(person)


## Two villagers walk to spots facing each other and chat. Fails when nobody free is near, or no meeting spot
## on the cobbles can be reached by both in a straight line.
func _start_chat(person: Dictionary) -> bool:
	var body: Node3D = person["body"]
	var best: Dictionary = {}
	var best_d := chat_reach
	for other in _people:
		if is_same(other, person) or not (other["partner"] as Dictionary).is_empty() or other["state"] == State.CHAT:
			continue
		var d := body.position.distance_to((other["body"] as Node3D).position)
		if d < best_d:
			best_d = d
			best = other
	if best.is_empty():
		return false
	var a: Vector3 = body.position
	var b: Vector3 = (best["body"] as Node3D).position
	var mid := (a + b) * 0.5
	var dir := (b - a).normalized() if a.distance_to(b) > 0.01 else Vector3.RIGHT
	var gap := 0.33
	var spot_a := mid - dir * gap
	var spot_b := mid + dir * gap
	if not (_can_walk(a, spot_a) and _can_walk(b, spot_b)):
		return false
	for pair: Array in [[person, best, spot_a], [best, person, spot_b]]:
		var p: Dictionary = pair[0]
		p["partner"] = pair[1]
		p["target"] = pair[2]
		p["state"] = State.WALK
		_unhold(p)
	return true


func _arrive_for_chat(person: Dictionary) -> void:
	_hold(person)
	person["state"] = State.CHAT
	var partner: Dictionary = person["partner"]
	# The chat's length is set once, by whoever arrives first; the other takes it on arrival.
	person["timer"] = partner["timer"] if partner["state"] == State.CHAT else _rng.randf_range(4.0, 9.0)
	person["turn"] = 0.0 if partner["state"] == State.CHAT else 1.0


func _chat_step(person: Dictionary, delta: float) -> void:
	var partner: Dictionary = person["partner"]
	if partner.is_empty():
		person["partner"] = {}
		_go(person)
		return
	var body: Node3D = person["body"]
	var to: Vector3 = (partner["body"] as Node3D).position - body.position
	body.rotation.y = lerp_angle(body.rotation.y, atan2(to.x, to.z), minf(1.0, delta * 4.0))
	if partner["state"] != State.CHAT:
		_pose_head(person, 0.0, 0.0, person["clock"])
		return  # Waiting for the partner to arrive.
	person["timer"] -= delta
	# They take turns: the talker nods and bobs, the listener tilts their head.
	var t: float = person["clock"]
	var talking := fmod(t * 0.35 + person["turn"], 2.0) < 1.0
	var nod := sin(t * 9.0) * 0.12 if talking else 0.0
	var tilt := 0.0 if talking else 0.18
	_pose_head(person, 0.0, nod, t, tilt)
	if person["timer"] <= 0.0:
		# Both leave together.
		person["partner"] = {}
		partner["partner"] = {}
		_go(person)
		_go(partner)


func _go(person: Dictionary) -> void:
	person["state"] = State.WALK
	_unhold(person)
	_retarget(person)


## Freezes the walk in its standing pose, so the head can be turned by hand.
func _hold(person: Dictionary) -> void:
	var anim: AnimationPlayer = person["anim"]
	anim.active = true
	anim.speed_scale = 1.0
	anim.seek(_stand_time[person["family"]], true)
	anim.pause()
	anim.active = false
	var skel: Skeleton3D = person["skel"]
	var head := skel.find_bone("Head")
	person["head_rest"] = skel.get_bone_pose_rotation(head)


func _unhold(person: Dictionary) -> void:
	(person["anim"] as AnimationPlayer).active = true


## Turns the head from its standing pose: yaw (look side to side), nod (up and down) and tilt, plus a slow
## breath through the spine.
func _pose_head(person: Dictionary, yaw: float, nod: float, t: float, tilt := 0.0) -> void:
	var skel: Skeleton3D = person["skel"]
	var head := skel.find_bone("Head")
	if head < 0 or not person.has("head_rest"):
		return
	var q: Quaternion = person["head_rest"]
	q = q * Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.RIGHT, nod) * Quaternion(Vector3.FORWARD, tilt)
	skel.set_bone_pose_rotation(head, q)
	var body: Node3D = person["body"]
	body.position.y = absf(sin(t * 1.8)) * 0.004


## A new destination on the cobbles that can be walked to in a straight line.
func _retarget(person: Dictionary) -> void:
	var from: Vector3 = (person["body"] as Node3D).position
	for i in 40:
		var spot := _random_spot()
		if _can_walk(from, spot) and (i > 30 or _room_at(spot, person)):
			person["target"] = spot
			return
	person["target"] = from  # Boxed in: stop again where they are.


## A random point on the walkable ground. Half are picked evenly in the painting and half evenly per square
## metre: by pixels alone they crowd the front, where a metre covers the most pixels, and by metres alone they
## drift to the far lane, which is long but thin on screen.
func _random_spot() -> Vector3:
	if _rng.randf() < 0.5:
		var box := Rect2(_walk[0], Vector2.ZERO)
		for v in _walk:
			box = box.expand(v)
		for i in 200:
			var p := Vector2(_rng.randf_range(box.position.x, box.end.x), _rng.randf_range(box.position.y, box.end.y))
			if _on_ground(p):
				return _to_ground(p)
	if _ground_box.size == Vector2.ZERO:
		var g0 := _to_ground(_walk[0])
		_ground_box = Rect2(Vector2(g0.x, g0.z), Vector2.ZERO)
		for v in _walk:
			var g := _to_ground(v)
			_ground_box = _ground_box.expand(Vector2(g.x, g.z))
	for i in 400:
		var g := Vector3(_rng.randf_range(_ground_box.position.x, _ground_box.end.x), 0,
			_rng.randf_range(_ground_box.position.y, _ground_box.end.y))
		if _on_ground(_to_painting(g)):
			return g
	return Vector3(0, 0, -10)


## Whether a straight walk between two ground points stays on the mask, checked every 4 painting pixels.
func _can_walk(a: Vector3, b: Vector3) -> bool:
	var pa := _to_painting(a)
	var pb := _to_painting(b)
	var steps := maxi(1, ceili(pa.distance_to(pb) / 4.0))
	for i in steps + 1:
		if not _on_ground(pa.lerp(pb, float(i) / steps)):
			return false
	return true


func _on_ground(p: Vector2) -> bool:
	if not Geometry2D.is_point_in_polygon(p, _walk):
		return false
	for block in _blocks:
		if Geometry2D.is_point_in_polygon(p, block):
			return false
	return true


func _painting_scale() -> Vector2:
	return Vector2(_layer.size) / PAINTING


func _to_painting(world: Vector3) -> Vector2:
	return _cam.unproject_position(world) / _painting_scale()


func _to_ground(p: Vector2) -> Vector3:
	var sp := p * _painting_scale()
	var origin := _cam.project_ray_origin(sp)
	var normal := _cam.project_ray_normal(sp)
	if absf(normal.y) < 0.0001:
		return Vector3(0, 0, -10)
	return origin + normal * (-origin.y / normal.y)


## The time in the walk where the two feet are closest together: the passing pose, the nearest it has to standing.
func _feet_together(probe: Node, anim: AnimationPlayer) -> float:
	var skel := _find(probe, "Skeleton3D") as Skeleton3D
	var lf := skel.find_bone("LeftFoot")
	var rf := skel.find_bone("RightFoot")
	var clip := anim.get_animation_list()[0]
	var length := anim.get_animation(clip).length
	add_child(probe)  # The pose only updates in the tree.
	anim.play(clip)
	var best := 0.0
	var best_d := INF
	for i in 32:
		var t := length * i / 32.0
		anim.seek(t, true)
		var d := skel.get_bone_global_pose(lf).origin.distance_to(skel.get_bone_global_pose(rf).origin)
		if d < best_d:
			best_d = d
			best = t
	remove_child(probe)
	return best


func _scale_bone(skel: Skeleton3D, bone: String, s: Vector3) -> void:
	var i := skel.find_bone(bone)
	if i >= 0:
		skel.set_bone_pose_scale(i, s)


## Puts a prop on a bone. The bone's space carries the armature's 0.01 scale, so the prop's size and offset
## are worked out from the body's height instead and turned into the bone's units.
func _attach(skel: Skeleton3D, p: Array, height: float, mats: Array[ShaderMaterial]) -> Node3D:
	var ba := BoneAttachment3D.new()
	ba.bone_name = p[1]
	skel.add_child(ba)
	var prop := (_props[p[0]] as PackedScene).instantiate() as Node3D
	ba.add_child(prop)
	# Bone units per world unit (the armature's 0.01 times the body's height), times the body's height.
	var k := height / skel.global_transform.basis.get_scale().y
	prop.scale = Vector3.ONE * float(p[3]) * k
	prop.position = (p[2] as Vector3) * k
	_dress(prop, null, Color.WHITE, 0.022, mats)
	return prop


func _dress(node: Node, skin: Texture2D, tint: Color, line: float, mats: Array[ShaderMaterial]) -> void:
	var hull := ShaderMaterial.new()
	hull.shader = HULL
	hull.set_shader_parameter("thickness", line)
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var mat := ShaderMaterial.new()
			mat.shader = TOON
			mat.set_shader_parameter("base_colour", tint)
			if skin:
				mat.set_shader_parameter("base_tex", skin)
			elif src is BaseMaterial3D and (src as BaseMaterial3D).albedo_texture:
				mat.set_shader_parameter("base_tex", (src as BaseMaterial3D).albedo_texture)
			else:
				mat.set_shader_parameter("use_texture", false)
			mat.next_pass = hull
			mi.set_surface_override_material(i, mat)
			mats.append(mat)


func _find(node: Node, type: String) -> Node:
	if node.is_class(type):
		return node
	for child in node.get_children():
		var found := _find(child, type)
		if found:
			return found
	return null


# --- Stepping around ---------------------------------------------------------------------------------------

## This frame's step for a walker: toward the target, pushed away from anyone too close and round anyone in the
## way ahead. Everyone passes on the same side they picked at the start, so two meeting head-on swerve apart
## rather than mirror each other. A step that would leave the cobbles falls back to the plain one, or none.
func _steer(person: Dictionary, to: Vector3, delta: float) -> Vector3:
	var body: Node3D = person["body"]
	var me := Vector2(body.position.x, body.position.z)
	var dir := Vector2(to.x, to.z).normalized()
	var push := Vector2.ZERO
	var my_r: float = person["radius"]
	var partner: Dictionary = person["partner"]
	for i in _people.size():
		var other: Dictionary = _people[i]
		if is_same(other, person):
			continue
		var off := me - _spots[i]
		var d := off.length()
		var room: float = my_r + float(other["radius"]) + personal_space
		if d > look_ahead + room:
			continue
		if is_same(other, partner) and d < room * 1.5:
			continue  # Walking up to chat: they're meant to get close.
		var away := off / d if d > 0.001 else Vector2(-dir.y, dir.x)
		if d < room:
			push += away * (room - d) / room * 2.0  # Too close: ease apart.
		var ahead := -off.dot(dir)
		var across := -off.dot(Vector2(-dir.y, dir.x))
		if ahead > 0.0 and ahead < look_ahead and absf(across) < room:
			# In the way: swerve to our side of them, harder the nearer they are.
			var side: float = person["side"] if absf(across) < 0.05 else -signf(across)
			push += Vector2(-dir.y, dir.x) * side * (1.0 - ahead / look_ahead) * 1.5
	var v := (dir + push).limit_length(1.0) * float(person["speed"])
	if v.dot(dir) < -0.2 * float(person["speed"]):
		v = v.slide(dir)  # Never walk backwards; sidestep instead.
	var step := Vector3(v.x, 0.0, v.y) * delta
	if step.length() > to.length():
		step = step.normalized() * to.length()
	if _on_ground(_to_painting(body.position + step)):
		return step
	var plain := Vector3(dir.x, 0.0, dir.y) * minf(float(person["speed"]) * delta, to.length())
	return plain if _on_ground(_to_painting(body.position + plain)) else Vector3.ZERO


## Whether someone standing still is on (or right by) the walker's target, with the walker nearly there.
func _blocked_at_target(person: Dictionary, left: float) -> bool:
	if left > 0.8:
		return false
	var target: Vector3 = person["target"]
	var t := Vector2(target.x, target.z)
	for i in _people.size():
		var other: Dictionary = _people[i]
		if is_same(other, person) or other["state"] == State.WALK or is_same(other, person["partner"]):
			continue
		var room: float = float(person["radius"]) + float(other["radius"]) + personal_space
		if t.distance_to(_spots[i]) < room and left < room + 0.1:
			return true
	return false


## Gives up on a target that hasn't come nearer for a few seconds (boxed in by a crowd) and picks another.
func _check_stuck(person: Dictionary, left: float, delta: float) -> void:
	if left < float(person["best"]) - 0.05:
		person["best"] = left
		person["stuck"] = 0.0
		return
	person["stuck"] += delta
	if person["stuck"] > 3.0:
		person["stuck"] = 0.0
		person["best"] = INF
		var partner: Dictionary = person["partner"]
		if not partner.is_empty():
			# The chat is off: both walk on.
			person["partner"] = {}
			partner["partner"] = {}
			if partner["state"] == State.CHAT:
				_go(partner)
		_retarget(person)


## Whether a spot is clear of anyone standing still, so nobody picks somewhere already taken.
func _room_at(spot: Vector3, person: Dictionary) -> bool:
	for i in mini(_spots.size(), _people.size()):
		var other: Dictionary = _people[i]
		if is_same(other, person) or other["state"] == State.WALK:
			continue
		if Vector2(spot.x, spot.z).distance_to(_spots[i]) < 0.6:
			return false
	return true


## A spawn spot away from everyone already there.
func _free_spot() -> Vector3:
	var spot := _random_spot()
	for i in 20:
		var clear := true
		for other in _people:
			if (other["body"] as Node3D).position.distance_to(spot) < 0.5:
				clear = false
				break
		if clear:
			return spot
		spot = _random_spot()
	return spot


# --- The painted look --------------------------------------------------------------------------------------

## Sizes the crowd's layer to the window (times paint_scale).
func _fit_layer() -> void:
	var screen := get_viewport().get_visible_rect().size
	var size := screen * (paint_scale if painted else 1.0)
	_layer.size = Vector2i(maxi(1, roundi(size.x)), maxi(1, roundi(size.y)))
	if _shadow_layer:
		var s := screen * shadow_scale
		_shadow_layer.size = Vector2i(maxi(1, roundi(s.x)), maxi(1, roundi(s.y)))
	if _paint and _paint.material:
		_set_grain_tiles(_paint.material as ShaderMaterial)


func _apply_look() -> void:
	if painted:
		var mat := ShaderMaterial.new()
		mat.shader = PAINT
		mat.set_shader_parameter("light_map", _light_map)
		mat.set_shader_parameter("painterly", painterly_radius)
		mat.set_shader_parameter("sun_rim", sun_rim)
		mat.set_shader_parameter("sun_dir", sun_dir)
		mat.set_shader_parameter("grain_tex", GRAIN_TEX)
		mat.set_shader_parameter("grain_strength", grain_strength)
		mat.set_shader_parameter("grain_norm", _grain_median(grain_strength))
		_paint.material = mat
	else:
		_paint.material = null
	_fit_layer()
	for person in _people:
		_apply_look_to(person)


func _apply_look_to(person: Dictionary) -> void:
	for m: ShaderMaterial in person["mats"]:
		m.set_shader_parameter("light_map", _light_map)
		m.set_shader_parameter("light_strength", light_strength if painted else 0.0)
		m.set_shader_parameter("light_spread", light_spread)
		m.set_shader_parameter("bounce", ground_bounce if painted else 0.0)


## The grain's texels are grain_px screen pixels, however big the layer is.
func _set_grain_tiles(mat: ShaderMaterial) -> void:
	var screen := get_viewport().get_visible_rect().size
	mat.set_shader_parameter("grain_tiles", screen / (320.0 * grain_px))
	mat.set_shader_parameter("rim_px", 2.0 * paint_scale)
	# The blotch is about one character's size, as on Pip's 320px frame.
	mat.set_shader_parameter("blotch_scale", 2.2 * screen.x / 320.0)


## Tells each villager's materials where their feet are on the painting, for the light under them.
func _place_feet() -> void:
	var size := Vector2(_layer.size)
	for person in _people:
		var uv := _cam.unproject_position((person["body"] as Node3D).position) / size
		for m: ShaderMaterial in person["mats"]:
			m.set_shader_parameter("feet_uv", uv)


## The body's height at scale 1, from its meshes' bounds in the rest pose.
func _height_of(probe: Node) -> float:
	add_child(probe)  # Global transforms only hold in the tree.
	var top := 0.0
	for mi: MeshInstance3D in probe.find_children("*", "MeshInstance3D", true, false):
		var box := mi.get_aabb()
		var corners := mi.global_transform * box
		top = maxf(top, corners.end.y)
	remove_child(probe)
	return top if top > 0.01 else 1.0


## The grain multiplier's median, so it keeps the overall brightness (as VillagerLive3D's).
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


# --- Shadows -----------------------------------------------------------------------------------------------

## The shadow layer: a second transparent layer seeing only the shadow twins and feet patches, through a camera
## the same as the crowd's, drawn between the painting and the crowd by crowd_shadow_comp.gdshader.
func _make_shadow_layer() -> void:
	_shadow_layer = SubViewport.new()
	_shadow_layer.transparent_bg = true
	_shadow_layer.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_shadow_layer)
	_shadow_cam = Camera3D.new()
	_shadow_cam.fov = _cam.fov
	_shadow_cam.position = _cam.position
	_shadow_cam.cull_mask = SHADOW_LAYER
	_shadow_layer.add_child(_shadow_cam)
	var mid := CanvasLayer.new()
	mid.layer = 0
	add_child(mid)
	move_child(mid, _layer.get_index())  # Under the crowd's own layer in the tree, for clarity.
	_shadow_rect = TextureRect.new()
	_shadow_rect.texture = _shadow_layer.get_texture()
	_shadow_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shadow_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_shadow_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_shadow_rect.material = ShaderMaterial.new()
	(_shadow_rect.material as ShaderMaterial).shader = SHADOW_COMP
	mid.add_child(_shadow_rect)
	_cast_mat = ShaderMaterial.new()
	_cast_mat.shader = SHADOW_CAST
	_prop_cast_mat = ShaderMaterial.new()
	_prop_cast_mat.shader = SHADOW_CAST
	_blob_mat = ShaderMaterial.new()
	_blob_mat.shader = SHADOW_BLOB
	_blob_mesh = PlaneMesh.new()
	_blob_mesh.size = Vector2.ONE
	_apply_shadows()


## Gives a villager a feet patch and a shadow twin of each of their meshes (props too). A twin shares its mesh's
## skeleton, so it walks, chats and looks around with them.
func _add_shadows(person: Dictionary, width: float, height: float) -> void:
	var body: Node3D = person["body"]
	var twins: Array[Node3D] = []
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var twin := MeshInstance3D.new()
		twin.name = "ShadowTwin"
		twin.mesh = mi.mesh
		twin.skin = mi.skin
		twin.transform = mi.transform
		twin.layers = SHADOW_LAYER
		twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.get_parent().add_child(twin)
		var skel := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		if skel:
			twin.skeleton = twin.get_path_to(skel)
		twin.material_override = _cast_mat if skel else _prop_cast_mat
		twins.append(twin)
	var patch := MeshInstance3D.new()
	patch.name = "FeetPatch"
	patch.mesh = _blob_mesh
	patch.material_override = _blob_mat
	patch.layers = SHADOW_LAYER
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The body's scale is (width, height, width): this makes the patch feet_patch of a metre-wide villager across.
	patch.scale = Vector3.ONE * feet_patch * 0.6
	patch.position.y = 0.002 / height
	body.add_child(patch)
	person["shadow_twins"] = twins
	person["feet_patch"] = patch
	_show_shadows(person)


func _apply_shadows() -> void:
	var on := shadows != Shadows.OFF
	_shadow_layer.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	_shadow_rect.visible = on
	var comp := _shadow_rect.material as ShaderMaterial
	comp.set_shader_parameter("strength", shadow_strength)
	comp.set_shader_parameter("tint", shadow_tint)
	comp.set_shader_parameter("soft_px", shadow_soft)
	_cast_mat.set_shader_parameter("light_dir", shadow_light)
	_prop_cast_mat.set_shader_parameter("light_dir", shadow_light)
	_prop_cast_mat.set_shader_parameter("grow", prop_shadow_grow)
	for person in _people:
		_show_shadows(person)


func _show_shadows(person: Dictionary) -> void:
	(person["feet_patch"] as Node3D).visible = shadows != Shadows.OFF
	for twin: Node3D in person["shadow_twins"]:
		twin.visible = shadows == Shadows.CAST
