class_name CombatFoeLive3D
extends Node
## The combat spike's foe as a live 3D model with Pip's look (toon fill, hull lines, paper grain), rendered in its
## own transparent viewport like VillagerLive3D, so a Sprite2D can show it on a screen or in the battle scene.
## The murk blob has no rig, so all its motion is made here: a wobble while idle, a squash before it lunges, a
## stretch as it does, and a splat when it's beaten. Throwaway, for the spike.

const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const INK := preload("res://scripts/pip_ink.gdshader")
const GRAIN_TEX := preload("res://assets/pip/live3d/pip_paper_grain_320.png")

## Pip's height in his frame's model units: 245 of 320 pixels at orthographic size 6.4 (pip_live3d.gd).
const PIP_UNITS := 6.4 * 245.0 / 320.0

## The model (a static or rigged .glb).
var model: PackedScene
## Or a creature from the kit (battle depth): drawn by KitCreature, so a rigged one plays the shared clips.
var kit := ""
## Its own clips in place of the usual ones ("idle" -> "lurch"), for a foe with a character of its own.
var clips := {}
## The kit creature's swirling hypnotised eyes.
var swirl := false
## Its height in Pip-heights.
var height := 1.0
## The frame's size in pixels; the camera grows with it, so pixels per unit stay Pip's.
var frame := 400
## Line width in model units after scaling (Pip's).
var line_thickness := 0.022
## How fast it turns toward where it faces, in radians per second.
var turn_speed := 10.0

## Squash (negative) or stretch (positive), set by the fight: 0 is its own shape.
var squash := 0.0
## Wobble while it idles, 0 to 1.
var wobble := 1.0

var viewport: SubViewport
var _pivot: Node3D
var _model: Node3D
var _hull_mat: ShaderMaterial
var _ink_mat: ShaderMaterial
var _yaw := 0.0
var _time := 0.0
var _base_scale := 1.0
var _kit: KitCreature
var _clip := ""


func _ready() -> void:
	var grow := frame / 320.0
	viewport = SubViewport.new()
	viewport.size = Vector2i(frame, frame)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)

	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = PipLive3D.ORTHO_SIZE * grow
	camera.near = 0.5
	camera.far = 80.0
	viewport.add_child(camera)
	camera.look_at_from_position(PipLive3D.CAMERA_AT * grow, PipLive3D.CAMERA_LOOKS_AT * grow, Vector3.UP)

	# The pivot sits at its feet, so squash and stretch keep it on the ground.
	_pivot = Node3D.new()
	viewport.add_child(_pivot)
	if kit != "":
		_add_kit()
	else:
		_model = model.instantiate() as Node3D
		_pivot.add_child(_model)
		var box := _bounds(_model)
		_base_scale = height * PIP_UNITS / maxf(box.size.y, 0.001)
		_model.scale = Vector3.ONE * _base_scale
		_model.position = -Vector3(box.position.x + box.size.x / 2.0, box.position.y, box.position.z + box.size.z / 2.0) * _base_scale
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
	_ink_mat.set_shader_parameter("edge_lines", false)
	_ink_mat.set_shader_parameter("far_cut", 40.0 * grow)
	quad.material_override = _ink_mat
	quad.extra_cull_margin = 1000.0
	camera.add_child(quad)
	quad.position = Vector3(0, 0, -1)


## Called every frame: heading is where it faces on the ground (screen x, and screen y meaning toward the camera).
func step(heading: Vector2, delta: float) -> void:
	_time += delta
	if heading.length() > 0.01:
		_yaw = rotate_toward(_yaw, atan2(heading.x, heading.y), turn_speed * delta)
	_pivot.rotation.y = _yaw
	# Wobble on twos (12 a second), like the lines boil, so it reads as drawn.
	var t := floorf(_time * 12.0) / 12.0
	var w := sin(t * 5.0) * 0.06 * wobble
	var sy := 1.0 + squash + w
	var sxz := 1.0 / sqrt(maxf(sy, 0.2))
	_pivot.scale = Vector3(sxz, sy, sxz)
	var boil := floorf(_time * 4.0)
	if _hull_mat:
		_hull_mat.set_shader_parameter("seed", boil)
	_ink_mat.set_shader_parameter("seed", boil)


## Its model, to stand in a world of somebody else's (BattleStage). step() still moves it; its own viewport stops drawing.
func take_out() -> Node3D:
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	return _pivot


## Plays a clip from the kit's shared set on a kit creature (looped ones loop, the rest hold their last frame).
## Does nothing for a plain model, whose motion is all squash and wobble.
func play(clip: String) -> void:
	clip = clips.get(clip, clip)
	if _kit == null or clip == _clip:
		return
	_clip = clip
	_kit.action = clip
	_kit.walking = true


## Turns its swirling eyes on or off (a kit creature only).
func set_swirl(on: bool) -> void:
	swirl = on
	if _kit:
		_kit.swirl_eyes = on


func _add_kit() -> void:
	# KitCreature sizes itself in Pip-heights of one unit with its feet at its origin; this viewport's Pip is
	# PIP_UNITS tall. It brings its own fill and lines.
	_kit = KitCreature.new()
	_kit.creature = kit
	_kit.height = height
	_kit.swirl_eyes = swirl
	_kit.action = clips.get("idle", "idle")
	_kit.walking = true
	_clip = _kit.action
	_kit.scale = Vector3.ONE * PIP_UNITS
	_pivot.add_child(_kit)


func _dress(node: Node) -> void:
	_hull_mat = ShaderMaterial.new()
	_hull_mat.shader = HULL
	_hull_mat.set_shader_parameter("thickness", line_thickness / _base_scale)
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var mat := ShaderMaterial.new()
			mat.shader = TOON
			if src is BaseMaterial3D and (src as BaseMaterial3D).albedo_texture:
				mat.set_shader_parameter("base_tex", (src as BaseMaterial3D).albedo_texture)
			else:
				mat.set_shader_parameter("use_texture", false)
			mat.next_pass = _hull_mat
			mi.set_surface_override_material(i, mat)


func _bounds(node: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var b := mi.get_aabb()
		if not mi.skin:
			b = _relative(node, mi) * b
		box = b if first else box.merge(b)
		first = false
	return box


## A mesh's transform relative to the model's root, before either is in the tree.
func _relative(root: Node3D, node: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node = node
	while n != null and n != root:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t
