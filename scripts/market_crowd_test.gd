extends Node3D
## Market crowd test (creature kit side track, DECISIONS 2026-12-09). Throwaway: about 30 villagers from the
## frog and squirrel kits wander a market painting, each varied for free (skin, tint, bone build, props on
## bones) and all drawn in one shared 3D layer over the painting, not one viewport each like VillagerLive3D.
## The corner shows FPS, draw calls and the crowd size, to judge on the PC. Up and down change the crowd size.
## They keep to the cobbles: `WalkMask/Walk` is the walkable ground and every `WalkMask/Block_*` polygon a hole in
## it, all in painting pixels (1920x1080), so the mask is edited over the painting in the 2D view. F
## (debug_walk_area) shows it. When they stop, they stand, look around, or find a neighbour and chat in pairs.

const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const C := "res://assets/creatures/"
const BACKDROP := preload("res://assets/screens/market_test/market_test.jpg")

## Each family: its rigged body, its skins ("" is the body's own), and the props that suit it, as
## [prop, bone, offset in body heights, size in body heights].
var families := {
	"frog": {
		"model": C + "frog/frog_live.glb",
		"skins": ["", C + "frog/skins/toad_grump.png", C + "frog/skins/bulratha.png",
			C + "frog/skins/croaksworth.png", C + "frog/skins/spawnbury.png"],
		"props": [["reed_crown", "Head", Vector3(0, 0.17, -0.02), 0.6],
			["reed_crown_lily", "Head", Vector3(0, 0.17, -0.02), 0.6],
			["letter_satchel", "Hips", Vector3(0.22, -0.1, 0.08), 0.5]],
	},
	"squirrel": {
		"model": C + "squirrel/squirrel_live.glb",
		"skins": ["", C + "squirrel/skins/nutley.png", C + "squirrel/skins/pellicott.png",
			C + "squirrel/skins/twitch.png"],
		"props": [["letter_satchel", "Hips", Vector3(0.22, -0.12, 0.1), 0.55],
			["acorn_chain", "Spine02", Vector3(0, -0.04, 0.12), 0.75],
			["ledger_pencil", "LeftHand", Vector3(0, -0.05, 0.08), 0.55],
			["quill_paper", "RightHand", Vector3(0, -0.12, 0.08), 0.5]],
	},
}
@export var crowd := 30
@export var walk_speed := 0.4
@export var seed_value := 7
## Of the stops that aren't plain standing, the share spent looking around and chatting.
@export_range(0.0, 1.0) var look_chance := 0.35
@export_range(0.0, 1.0) var chat_chance := 0.3
## How far (metres) a villager looks for someone to chat with.
@export var chat_reach := 4.0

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


func _ready() -> void:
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
		probe.free()
		for path: String in families[fam]["skins"]:
			if path != "":
				_skins[path] = load(path)
		for p: Array in families[fam]["props"]:
			_props[p[0]] = load(C + "props/" + p[0] + ".glb")

	# The painting sits behind the 3D crowd, as a screen does.
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CANVAS
	env.environment.background_canvas_max_layer = -1
	add_child(env)
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	var rect := TextureRect.new()
	rect.texture = BACKDROP
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	back.add_child(rect)

	# A camera at about eye height with the horizon mid-frame, like the painting.
	_cam = Camera3D.new()
	_cam.fov = 52.0
	_cam.position = Vector3(0, 2.1, 0)
	add_child(_cam)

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

	for i in crowd:
		_spawn()


func _spawn() -> void:
	var fam: String = families.keys()[_rng.randi() % families.size()]
	var info: Dictionary = families[fam]
	var body := (_scenes[fam] as PackedScene).instantiate() as Node3D
	add_child(body)
	var height := _rng.randf_range(0.55, 0.8)
	var width := height * _rng.randf_range(0.9, 1.2)
	body.scale = Vector3(width, height, width)
	body.position = _random_spot()
	body.rotation.y = _rng.randf() * TAU

	var skins: Array = info["skins"]
	var skin_path: String = skins[_rng.randi() % skins.size()]
	var tint := Color.WHITE.lerp(Color.from_hsv(_rng.randf(), 0.6, 1.0), _rng.randf_range(0.0, 0.35))
	_dress(body, _skins.get(skin_path), tint, 0.022 / height)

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
		"speed": walk_speed * _rng.randf_range(0.75, 1.25), "props": []}
	_retarget(person)
	# Up to two props, on different bones.
	var pool: Array = (info["props"] as Array).duplicate()
	pool.shuffle()
	var used := {}
	for p: Array in pool.slice(0, _rng.randi() % 3):
		if used.has(p[1]):
			continue
		used[p[1]] = true
		person["props"].append(_attach(body, skel, p, height))
	_people.append(person)


func _process(delta: float) -> void:
	for person in _people:
		person["clock"] += delta
		match person["state"]:
			State.WALK:
				_walk_step(person, delta)
			State.STAND, State.LOOK:
				_idle_step(person, delta)
			State.CHAT:
				_chat_step(person, delta)
	_label.text = "FPS %d   draw calls %d   villagers %d   (up/down: +/-10)" % [
		Engine.get_frames_per_second(),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		_people.size()]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_walk_area"):
		$WalkMask.visible = not $WalkMask.visible
	elif event.is_action_pressed("move_up"):
		for i in 10:
			_spawn()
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
	var anim: AnimationPlayer = person["anim"]
	if not anim.is_playing():
		anim.play()
	anim.speed_scale = person["speed"] / walk_speed
	body.rotation.y = lerp_angle(body.rotation.y, atan2(to.x, to.z), minf(1.0, delta * 6.0))
	body.position += to.normalized() * minf(person["speed"] * delta, to.length())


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
		if _can_walk(from, spot):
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
	return get_viewport().get_visible_rect().size / PAINTING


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
func _attach(body: Node3D, skel: Skeleton3D, p: Array, height: float) -> Node3D:
	var ba := BoneAttachment3D.new()
	ba.bone_name = p[1]
	skel.add_child(ba)
	var prop := (_props[p[0]] as PackedScene).instantiate() as Node3D
	ba.add_child(prop)
	# Bone units per world unit (the armature's 0.01 times the body's height), times the body's height.
	var k := height / skel.global_transform.basis.get_scale().y
	prop.scale = Vector3.ONE * float(p[3]) * k
	prop.position = (p[2] as Vector3) * k
	_dress(prop, null, Color.WHITE, 0.022)
	return prop


func _dress(node: Node, skin: Texture2D, tint: Color, line: float) -> void:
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


func _find(node: Node, type: String) -> Node:
	if node.is_class(type):
		return node
	for child in node.get_children():
		var found := _find(child, type)
		if found:
			return found
	return null
