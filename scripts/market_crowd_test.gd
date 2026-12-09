extends Node3D
## Market crowd test (creature kit side track, DECISIONS 2026-12-09). Throwaway: about 30 villagers from the
## frog and squirrel kits wander a market painting, each varied for free (skin, tint, bone build, props on
## bones) and all drawn in one shared 3D layer over the painting, not one viewport each like VillagerLive3D.
## The corner shows FPS, draw calls and the crowd size, to judge on the PC. Up and down change the crowd size.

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
## The cobbled square they wander, on the ground plane (x across, z away from the camera).
@export var area := Rect2(-5.5, -18.0, 11.0, 11.5)
@export var walk_speed := 0.4
@export var seed_value := 7

var _rng := RandomNumberGenerator.new()
var _scenes := {}
var _skins := {}
var _props := {}
var _people: Array[Dictionary] = []
var _label: Label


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
	var cam := Camera3D.new()
	cam.fov = 52.0
	cam.position = Vector3(0, 2.1, 0)
	add_child(cam)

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

	var person := {"body": body, "anim": anim, "target": _random_spot(), "wait": _rng.randf_range(0.0, 3.0),
		"speed": walk_speed * _rng.randf_range(0.75, 1.25), "props": []}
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
		var body: Node3D = person["body"]
		var anim: AnimationPlayer = person["anim"]
		if person["wait"] > 0.0:
			person["wait"] -= delta
			anim.pause()
			continue
		var to: Vector3 = person["target"] - body.position
		to.y = 0.0
		if to.length() < 0.15:
			person["target"] = _random_spot()
			person["wait"] = _rng.randf_range(0.5, 4.0)
			continue
		if not anim.is_playing():
			anim.play()
		anim.speed_scale = person["speed"] / walk_speed
		var want := atan2(to.x, to.z)
		body.rotation.y = lerp_angle(body.rotation.y, want, minf(1.0, delta * 6.0))
		body.position += to.normalized() * person["speed"] * delta
	_label.text = "FPS %d   draw calls %d   villagers %d   (up/down: +/-10)" % [
		Engine.get_frames_per_second(),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		_people.size()]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("move_up"):
		for i in 10:
			_spawn()
	elif event.is_action_pressed("move_down"):
		for i in mini(10, _people.size()):
			var person: Dictionary = _people.pop_back()
			(person["body"] as Node).queue_free()


func _random_spot() -> Vector3:
	return Vector3(_rng.randf_range(area.position.x, area.end.x), 0, _rng.randf_range(area.position.y, area.end.y))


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
