extends Node3D
## Level picker for the pre-game fakeout's glitched and voxel Pip (THE-108, THE-88).
## Shows Pip at each level (ORIG, G1 to G4, X1 to X4) in the toon light the live 3D Pip uses.
## move_left / move_right: previous / next level. move_up / move_down: next / previous animation.
## ui_accept: spin or hold still. (Voxel levels are filled solid inside, THE-108.) Drag with the mouse to walk round him, wheel to zoom.
## Run: open scenes/pip_level_picker.tscn in Godot and press F6.

const LevelsScript := preload("res://scripts/pip_levels/pip_levels.gd")
const MODEL := preload("res://assets/pip/live3d/pip_live.glb")
const BODY_TEX := preload("res://assets/pip/live3d/pip_live_pip_base_belly.png")
const BROW_TEX := preload("res://assets/pip/live3d/pip_live_pip texture.png")
const TOON := preload("res://scripts/pip_toon.gdshader")
const CLIPS: Array[String] = ["pip_idle", "pip_walk", "pip_run"]
## Pip's height in the model's own units (body mesh, bind pose).
const HEIGHT := 4.8

var level_index := 0
var clip_index := 0
var spinning := true
var yaw := 0.4
var pitch := 0.15
var distance := 12.0
var model: Node3D
var _originals := {}  # MeshInstance3D -> Mesh
var _anim: AnimationPlayer
var _label: Label
var _cam: Camera3D
var _pivot := Node3D.new()


func _ready() -> void:
	_build_world()
	model = MODEL.instantiate()
	_pivot.add_child(model)
	for mi in _meshes(model):
		_originals[mi] = mi.mesh
	_anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_set_level(0)
	_set_clip(0)


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.86, 0.87, 0.84)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	add_child(_pivot)
	_pivot.position = Vector3.ZERO
	_cam = Camera3D.new()
	_cam.fov = 35.0
	add_child(_cam)
	var layer := CanvasLayer.new()
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(24, 18)
	_label.add_theme_font_size_override("font_size", 28)
	_label.add_theme_color_override("font_color", Color(0.1, 0.1, 0.1))
	layer.add_child(_label)
	_place_camera()


func _meshes(n: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_meshes(c))
	return out


func level_id() -> String:
	return LevelsScript.LEVELS[level_index]


func _set_level(i: int) -> void:
	level_index = posmod(i, LevelsScript.LEVELS.size())
	var id := level_id()
	for mi in _originals:
		var src: Mesh = _originals[mi]
		mi.mesh = LevelsScript.build(src, id, HEIGHT)
		_dress(mi)
	_refresh_label()


func _set_clip(i: int) -> void:
	clip_index = posmod(i, CLIPS.size())
	if _anim and _anim.has_animation(CLIPS[clip_index]):
		_anim.play(CLIPS[clip_index])
	_refresh_label()


func _refresh_label() -> void:
	var id := level_id()
	var kind := "original" if id == "ORIG" else ("glitched" if id.begins_with("G") else "voxel")
	_label.text = "%s  (%s)    %s\nleft / right: level    up / down: animation    accept: spin on/off    drag: walk round    wheel: zoom" % [
		id, kind, CLIPS[clip_index].trim_prefix("pip_")]


## The toon fill the live 3D Pip uses, without his ink lines.
func _dress(mi: MeshInstance3D) -> void:
	for i in mi.mesh.get_surface_count():
		var src := mi.mesh.surface_get_material(i)
		var mat_name := src.resource_name if src else ""
		var mat := ShaderMaterial.new()
		mat.shader = TOON
		if mat_name.begins_with("pip_eye"):
			mat.set_shader_parameter("use_texture", false)
			mat.set_shader_parameter("flat_tone", true)
			var colour := (src as BaseMaterial3D).albedo_color if src is BaseMaterial3D else Color.WHITE
			mat.set_shader_parameter("base_colour", colour)
		elif mat_name == "pip_brow":
			mat.set_shader_parameter("base_tex", BROW_TEX)
		else:
			mat.set_shader_parameter("base_tex", BODY_TEX)
		mi.set_surface_override_material(i, mat)


func _place_camera() -> void:
	var target := Vector3(0, 2.3, 0)
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	_cam.position = target + dir * distance
	_cam.look_at(target)


func _process(delta: float) -> void:
	if spinning:
		yaw += delta * 0.6
	_place_camera()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("move_right"):
		_set_level(level_index + 1)
	elif event.is_action_pressed("move_left"):
		_set_level(level_index - 1)
	elif event.is_action_pressed("move_up"):
		_set_clip(clip_index + 1)
	elif event.is_action_pressed("move_down"):
		_set_clip(clip_index - 1)
	elif event.is_action_pressed("ui_accept"):
		spinning = not spinning
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		spinning = false
		yaw -= event.relative.x * 0.01
		pitch = clampf(pitch + event.relative.y * 0.01, -0.3, 1.2)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(5.0, distance - 0.5)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(24.0, distance + 0.5)
