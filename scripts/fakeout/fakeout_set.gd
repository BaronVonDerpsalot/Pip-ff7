class_name FakeoutSet
extends Node3D
## The fakeout's little stage (THE-241): a real 3D room, two doors, the cartridge and Pip, drawn small by Fakeout's
## viewport and crushed by retro.gdshader. Pip wears one of the nine glitched and voxel models the user kept
## (scripts/pip_levels/, THE-108). Everything but Pip is built from boxes and textures made in code.

const LEVELS := preload("res://scripts/pip_levels/pip_levels.gd")
const MODEL := preload("res://assets/pip/live3d/pip_live.glb")
const BODY_TEX := preload("res://assets/pip/live3d/pip_live_pip_base_belly.png")
const BROW_TEX := preload("res://assets/pip/live3d/pip_live_pip texture.png")
const TOON := preload("res://scripts/pip_toon.gdshader")
const FONT := preload("res://assets/fonts/pressstart2p/PressStart2P.ttf")
## Pip's height in the model's own units, and on the stage in metres.
const MODEL_HEIGHT := 4.8
const PIP_HEIGHT := 1.9
const DOOR_X := 3.6
const DOOR_Z := -1.7

var pip: Node3D
var anim: AnimationPlayer
var camera: Camera3D
var sun: DirectionalLight3D
var env: Environment
var smudge: MeshInstance3D
var doors: Array[Node3D] = []
## The finished meshes for each level, by level then mesh node (see `build_level`).
var _levels := {}
var _bodies: Array[MeshInstance3D] = []
var _room: Node3D
var _t := 0.0
var _shake := 0.0
var _cam_home := Vector3.ZERO
var _cam_look := Vector3.ZERO


func _ready() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	sun.light_energy = 0.9
	add_child(sun)
	camera = Camera3D.new()
	camera.fov = 38.0
	add_child(camera)
	frame_room()
	_room = Node3D.new()
	add_child(_room)
	pip = Node3D.new()
	add_child(pip)
	var model := MODEL.instantiate() as Node3D
	model.scale = Vector3.ONE * (PIP_HEIGHT / MODEL_HEIGHT)
	pip.add_child(model)
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		_bodies.append(mi)
	anim = model.get_node("AnimationPlayer") as AnimationPlayer
	for clip: StringName in anim.get_animation_list():
		if clip != &"pip_fart":
			anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	smudge = _box(self, Vector3(1.3, 0.01, 0.8), Vector3.ZERO, Color(0.03, 0.03, 0.05))
	PipFace.wake(model)
	play("pip_idle")


func _process(delta: float) -> void:
	_t += delta
	smudge.position = Vector3(pip.position.x + 0.1, 0.06, pip.position.z)
	var jolt := Vector3.ZERO
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 1.6)
		jolt = Vector3(sin(_t * 71.0), sin(_t * 57.0), 0.0) * _shake * 0.35
	camera.position = _cam_home + jolt
	camera.look_at(_cam_look + jolt * 0.5)


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount * GameSettings.shake_strength())


func frame_room() -> void:
	_cam_home = Vector3(0.0, 2.5, 9.6)
	_cam_look = Vector3(0.0, 1.05, -1.0)


func frame_title() -> void:
	_cam_home = Vector3(0.0, 2.1, 8.6)
	_cam_look = Vector3(0.0, 1.05, 0.0)


func frame_cartridge() -> void:
	_cam_home = Vector3(0.0, 0.4, 7.4)
	_cam_look = Vector3(0.0, -0.25, 0.0)


# --- Pip -------------------------------------------------------------------------------------------------------

## Builds one level's meshes from the model's. Every level must be built before Pip first wears one.
func build_level(level: String) -> void:
	var made := []
	for mi in _bodies:
		made.append(LEVELS.build(mi.mesh, level, MODEL_HEIGHT))
	_levels[level] = made


## `pop` brightens and saturates him, for palettes too small to find him in.
func wear(level: String, pop := 1.0) -> void:
	var made: Array = _levels[level]
	for i in _bodies.size():
		var mi := _bodies[i]
		mi.mesh = made[i]
		for s in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(s)
			var mat_name := src.resource_name if src else ""
			var mat := ShaderMaterial.new()
			mat.shader = TOON
			if mat_name.begins_with("pip_eye"):
				mat.set_shader_parameter("use_texture", false)
				mat.set_shader_parameter("flat_tone", true)
				mat.set_shader_parameter("base_colour",
						(src as BaseMaterial3D).albedo_color if src is BaseMaterial3D else Color.WHITE)
			else:
				mat.set_shader_parameter("base_tex", BROW_TEX if mat_name == "pip_brow" else BODY_TEX)
				mat.set_shader_parameter("tex_bright", pop)
				mat.set_shader_parameter("tex_sat", pop)
			mi.set_surface_override_material(s, mat)


func play(clip: String, pace := 1.0) -> void:
	if anim.current_animation != clip:
		anim.play(clip, 0.1)
	anim.speed_scale = pace * PipLoops.beat(clip)


func face(angle: float, delta: float) -> void:
	pip.rotation.y = rotate_toward(pip.rotation.y, angle, 12.0 * delta)


# --- the rooms -------------------------------------------------------------------------------------------------

func clear() -> void:
	for c in _room.get_children():
		c.free()
	doors.clear()
	pip.visible = true
	smudge.visible = true
	pip.position = Vector3(0.0, 0.0, 0.6)
	pip.rotation.y = 0.0
	env.ambient_light_energy = 0.55
	sun.light_energy = 0.9


## A room to be let down by. `look` picks its colours and how much of the furniture survives:
## "lounge", "ega", "brick", "missing", "void" or "dead".
func room(look: String) -> void:
	clear()
	frame_room()
	var walls := {
		"lounge": [Color("c9a37a"), Color("b58a62"), Color("8a4f3a"), Color("a86a4c")],
		"ega": [Color("55aaaa"), Color("4a8a9a"), Color("aa5522"), Color("cc8844")],
		"brick": [Color("8a9a5a"), Color("707f48"), Color("5a6838"), Color("a4b468")],
		"missing": [Color("ff40ff"), Color("101010"), Color("101010"), Color("40ffff")],
		"void": [Color("300000"), Color("000000"), Color("700000"), Color("000000")],
		"dead": [Color("0a140c"), Color("000000"), Color("16301c"), Color("000000")],
	}
	var c: Array = walls[look]
	var stripes: bool = look in ["lounge", "ega"]
	_tiled(Vector3(15.0, 5.6, 0.2), Vector3(0.0, 2.8, -2.4), c[0], c[1], Vector3(12, 1, 1) if stripes else Vector3(12, 5, 1))
	_tiled(Vector3(15.0, 0.2, 9.0), Vector3(0.0, -0.1, 1.6), c[2], c[3], Vector3(12, 1, 7))
	if look in ["void", "dead"]:
		return
	_box(_room, Vector3(15.0, 0.28, 0.1), Vector3(0.0, 0.14, -2.25), Color(c[2]).darkened(0.35))
	if look == "missing":
		var sign := _words("TEXTURE\nNOT FOUND", Vector3(-3.4, 3.2, -2.2), 0.0095, Color.WHITE)
		sign.outline_size = 12
		_box(_room, Vector3(0.8, 0.8, 0.8), Vector3(-4.4, 1.5, -1.6), Color("40ffff")).rotation = Vector3(0.6, 0.5, 0.2)
		return
	# The furniture: a picture, a rug, a pot plant and a standard lamp. Proof that somebody tried.
	_box(_room, Vector3(1.9, 1.35, 0.08), Vector3(0.0, 2.95, -2.22), Color("5a3520"))
	_box(_room, Vector3(1.65, 1.1, 0.1), Vector3(0.0, 2.95, -2.2), Color("7ec0e8"))
	_box(_room, Vector3(1.65, 0.45, 0.12), Vector3(0.0, 2.62, -2.19), Color("5a9a48"))
	_box(_room, Vector3(0.3, 0.3, 0.12), Vector3(0.45, 3.2, -2.19), Color("ffe070"))
	_box(_room, Vector3(3.6, 0.03, 2.0), Vector3(0.0, 0.02, 0.6), Color("a03048"))
	_box(_room, Vector3(3.2, 0.03, 1.6), Vector3(0.0, 0.03, 0.6), Color("d8a848"))
	_box(_room, Vector3(0.5, 0.5, 0.5), Vector3(-5.7, 0.25, -1.4), Color("b05a30"))
	for i in 5:
		var leaf := _box(_room, Vector3(0.14, 1.0, 0.05), Vector3(-5.7, 0.95, -1.4), Color("3f8a3a"))
		leaf.rotation = Vector3(0.35 * sin(i * 1.3), i * 1.25, 0.45 * cos(i * 2.1))
	_box(_room, Vector3(0.08, 2.2, 0.08), Vector3(5.7, 1.1, -1.4), Color("40302a"))
	_box(_room, Vector3(0.7, 0.5, 0.7), Vector3(5.7, 2.35, -1.4), Color("ffe9a0"))


## A door with its sign, at x. It opens on `open_door`.
func door(x: float, words: String, colour: Color) -> Node3D:
	var d := Node3D.new()
	d.position = Vector3(x, 0.0, DOOR_Z)
	_room.add_child(d)
	_box(d, Vector3(1.75, 2.75, 0.3), Vector3(0.0, 1.37, -0.16), colour.darkened(0.55))
	var hole := _box(d, Vector3(1.4, 2.5, 0.32), Vector3(0.0, 1.25, -0.15), Color.WHITE)
	(hole.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var hinge := Node3D.new()
	hinge.name = "Hinge"
	hinge.position = Vector3(-0.7, 0.0, 0.03)
	d.add_child(hinge)
	_box(hinge, Vector3(1.4, 2.5, 0.1), Vector3(0.7, 1.25, 0.0), colour)
	for y in [0.7, 1.75]:
		_box(hinge, Vector3(1.0, 0.75, 0.05), Vector3(0.7, y, 0.05), colour.darkened(0.2))
	_box(hinge, Vector3(0.14, 0.14, 0.14), Vector3(1.24, 1.15, 0.1), Color("ffd84a"))
	_box(d, Vector3(2.6, 0.58, 0.12), Vector3(0.0, 3.15, 0.05), Color("181820"))
	var l := _words(words, Vector3(0.0, 3.14, 0.13), 0.0062, Color("fff2c0"), d)
	l.name = "Sign"
	doors.append(d)
	return d


func relabel(d: Node3D, words: String) -> void:
	(d.get_node("Sign") as Label3D).text = words


func open_door(d: Node3D, seconds := 0.3) -> void:
	var tw := create_tween()
	tw.tween_property(d.get_node("Hinge"), "rotation:y", -1.9, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func shut_door(d: Node3D, seconds := 0.15) -> void:
	var tw := create_tween()
	tw.tween_property(d.get_node("Hinge"), "rotation:y", 0.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


# --- the title stage and the cartridge -------------------------------------------------------------------------

## The boast: an empty dark stage. Its three improvements arrive one at a time (light, backdrop, shadow).
func title_stage() -> void:
	clear()
	frame_title()
	smudge.visible = false
	sun.light_energy = 0.1
	env.ambient_light_energy = 0.35
	env.background_color = Color("0c1030")
	pip.position = Vector3(0.0, 0.0, 1.2)
	_tiled(Vector3(14.0, 0.2, 7.0), Vector3(0.0, -0.1, 1.0), Color("28306a"), Color("1c2250"), Vector3(14, 1, 7))
	var logo := _words("PIP 2", Vector3(0.0, 2.85, -0.6), 0.02, Color("ffd83a"))
	logo.outline_modulate = Color("c02818")
	logo.outline_size = 22
	logo.name = "Logo"


func add_light() -> void:
	sun.light_energy = 1.2
	env.ambient_light_energy = 0.75
	var lamp := Node3D.new()
	lamp.position = Vector3(-2.7, 7.0, 0.6)
	_room.add_child(lamp)
	_box(lamp, Vector3(0.06, 4.0, 0.06), Vector3(0.0, 2.2, 0.0), Color("202020"))
	_box(lamp, Vector3(0.9, 0.35, 0.9), Vector3.ZERO, Color("d8403a"))
	var bulb := _box(lamp, Vector3(0.45, 0.45, 0.45), Vector3(0.0, -0.3, 0.0), Color("fff6b0"))
	(bulb.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var tw := create_tween()
	tw.tween_property(lamp, "position:y", 3.4, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## A painted hill on a sheet of card, dropped in a bit crooked.
func add_backdrop() -> void:
	var card := Node3D.new()
	card.position = Vector3(0.0, 7.0, -1.6)
	_room.add_child(card)
	_box(card, Vector3(9.0, 3.6, 0.08), Vector3(0.0, 1.8, 0.0), Color("70b8f0"))
	_box(card, Vector3(9.0, 1.0, 0.1), Vector3(0.0, 0.5, 0.02), Color("58a848"))
	_box(card, Vector3(2.6, 0.7, 0.1), Vector3(-2.4, 1.2, 0.02), Color("58a848"))
	for at: Vector2 in [Vector2(-3.2, 3.0), Vector2(3.0, 2.6)]:
		_box(card, Vector3(1.3, 0.4, 0.1), Vector3(at.x, at.y, 0.03), Color.WHITE)
		_box(card, Vector3(0.7, 0.35, 0.1), Vector3(at.x + 0.1, at.y + 0.3, 0.03), Color.WHITE)
	var tw := create_tween()
	tw.tween_property(card, "position:y", 0.0, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "rotation:z", 0.045, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func add_shadow() -> void:
	smudge.visible = true
	smudge.scale = Vector3(3.0, 1.0, 3.0)
	create_tween().tween_property(smudge, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## The cartridge, contacts towards the player. Returns it, for the blow to rock about.
func cartridge() -> Node3D:
	clear()
	frame_cartridge()
	pip.visible = false
	smudge.visible = false
	env.background_color = Color("101418")
	env.ambient_light_energy = 0.6
	var cart := Node3D.new()
	_room.add_child(cart)
	var grey := Color("9a9aa4")
	_box(cart, Vector3(2.7, 2.6, 0.42), Vector3(0.0, 0.3, 0.0), grey)
	_box(cart, Vector3(2.2, 0.5, 0.36), Vector3(0.0, -1.2, 0.0), grey.darkened(0.25))
	_box(cart, Vector3(1.95, 0.22, 0.12), Vector3(0.0, -1.5, 0.0), Color("2a6a3a"))
	for i in 12:
		_box(cart, Vector3(0.09, 0.2, 0.15), Vector3(-0.86 + i * 0.156, -1.51, 0.0), Color("ffce50"))
	for i in 7:  # the grip ridges down the left
		_box(cart, Vector3(0.42, 0.1, 0.06), Vector3(-1.06, 1.32 - i * 0.2, 0.22), grey.darkened(0.3))
	_box(cart, Vector3(1.75, 1.85, 0.05), Vector3(0.36, 0.5, 0.22), Color("f07a3a"))
	_box(cart, Vector3(1.75, 0.5, 0.06), Vector3(0.36, -0.17, 0.22), Color("3a8a5a"))
	for i in 3:
		_box(cart, Vector3(1.75, 0.07, 0.07), Vector3(0.36, 0.2 + i * 0.16, 0.22), Color("ffd060"))
	var name_ := _words("PIP 2", Vector3(0.36, 1.02, 0.27), 0.0068, Color.WHITE, cart)
	name_.outline_modulate = Color("702010")
	name_.outline_size = 16
	# Pip on the label: two ears and a face are all it takes.
	for sx in [-1.0, 1.0]:
		_box(cart, Vector3(0.26, 0.26, 0.05), Vector3(0.36 + sx * 0.3, 0.42, 0.26), Color("f0a078"))
		_box(cart, Vector3(0.08, 0.1, 0.05), Vector3(0.36 + sx * 0.11, 0.16, 0.31), Color("201828"))
	_box(cart, Vector3(0.52, 0.44, 0.06), Vector3(0.36, 0.15, 0.27), Color("f0a078"))
	return cart


## Dust off the contacts, `amount` pieces.
func dust(amount: int) -> void:
	for i in amount:
		var bit := _box(_room, Vector3.ONE * randf_range(0.05, 0.13), Vector3(randf_range(-0.9, 0.9), -1.5, 0.3), Color("d8d0c0"))
		var tw := bit.create_tween().set_parallel()
		tw.tween_property(bit, "position", bit.position + Vector3(randf_range(-2.0, 2.0), randf_range(-0.9, 1.4), randf_range(0.4, 2.2)), 0.8)
		tw.tween_property(bit, "scale", Vector3.ONE * 0.05, 0.8)
		tw.chain().tween_callback(bit.queue_free)


# --- building blocks -------------------------------------------------------------------------------------------

func _box(parent: Node, size: Vector3, at: Vector3, colour: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)
	return mi


## A box with a two-colour checker (or stripes, with one repeat downwards) `repeats` tiles across.
func _tiled(size: Vector3, at: Vector3, a: Color, b: Color, repeats: Vector3) -> void:
	var img := Image.create(2, 2, false, Image.FORMAT_RGB8)
	for y in 2:
		for x in 2:
			img.set_pixel(x, y, a if (x + (y if repeats.y > 1.0 or repeats.z > 1.0 else 0)) % 2 == 0 else b)
	var mi := _box(_room, size, at, Color.WHITE)
	var mat := mi.material_override as StandardMaterial3D
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(repeats.x / size.x, repeats.y / size.y if repeats.y > 1.0 else 0.01, repeats.z / size.z if repeats.z > 1.0 else 0.01) * 0.5


func _words(text: String, at: Vector3, pixel: float, colour: Color, parent: Node = null) -> Label3D:
	var l := Label3D.new()
	l.font = FONT
	l.font_size = 48
	l.pixel_size = pixel
	l.text = text
	l.modulate = colour
	l.position = at
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	(parent if parent != null else _room).add_child(l)
	return l
