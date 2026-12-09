extends Node
## Post-processing trial (Later: Look and polish): Godot's built-in glow and colour grading on a
## WorldEnvironment, and a tilt-shift blur that keeps a band around Pip sharp. Each is off when the screen
## loads, so the slice looks as it did: F9 glow, F10 colour grade, F11 tilt-shift.

@export var glow := false:
	set(value):
		glow = value
		_apply()
@export var grade := false:
	set(value):
		grade = value
		_apply()
@export var tilt_shift := false:
	set(value):
		tilt_shift = value
		_apply()

@export_group("Glow")
## Brightness above which things bloom (0..1 of white). Lower blooms more of the sunlit painting.
@export_range(0.0, 2.0) var glow_threshold := 0.6
@export_range(0.0, 8.0) var glow_intensity := 2.5

@export_group("Colour grade")
## A grade by brightness, darkest to brightest (Environment's colour-correction texture): shadows a touch
## cool, highlights a touch warm, as late-morning sun. Replace with a LUT made from a graded screenshot.
@export var grade_ramp: Gradient
@export_range(0.5, 1.5) var grade_contrast := 1.06
@export_range(0.5, 1.5) var grade_saturation := 1.08

@export_group("Tilt-shift")
@export_range(0.0, 20.0) var blur_px := 5.0
## Half the sharp band's height, as a share of the view.
@export_range(0.0, 0.5) var sharp_band := 0.16

const KEYS := {&"debug_look_glow": KEY_F9, &"debug_look_grade": KEY_F10, &"debug_look_tilt": KEY_F11}

var _env: WorldEnvironment
var _tilt_layer: CanvasLayer
var _tilt_mat: ShaderMaterial
var _screen: Screen
var _pip: Node2D


func _ready() -> void:
	for action: StringName in KEYS:
		LookTrial.add_key(action, KEYS[action])
	_screen = get_parent() as Screen
	if grade_ramp == null:
		grade_ramp = Gradient.new()
		grade_ramp.set_color(0, Color(0.0, 0.008, 0.025))
		grade_ramp.add_point(0.5, Color(0.505, 0.5, 0.485))
		grade_ramp.set_color(grade_ramp.get_point_count() - 1, Color(1.0, 0.99, 0.95))
	_env = WorldEnvironment.new()
	_env.name = "PostEnvironment"
	_env.environment = Environment.new()
	_env.environment.background_mode = Environment.BG_CANVAS
	_tilt_layer = CanvasLayer.new()
	_tilt_layer.layer = 100
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tilt_mat = ShaderMaterial.new()
	_tilt_mat.shader = preload("res://scripts/tilt_shift.gdshader")
	rect.material = _tilt_mat
	_tilt_layer.add_child(rect)
	_apply()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"debug_look_glow"):
		glow = not glow
		LookTrial.announce(self, "Glow: " + ("on" if glow else "off"))
	elif event.is_action_pressed(&"debug_look_grade"):
		grade = not grade
		LookTrial.announce(self, "Colour grade: " + ("on" if grade else "off"))
	elif event.is_action_pressed(&"debug_look_tilt"):
		tilt_shift = not tilt_shift
		LookTrial.announce(self, "Tilt-shift: " + ("on" if tilt_shift else "off"))


## The environment is only in the tree while glow or grade is on, so with both off nothing differs from main.
func _apply() -> void:
	if _env == null:
		return
	var env := _env.environment
	env.glow_enabled = glow
	env.glow_hdr_threshold = glow_threshold
	env.glow_intensity = glow_intensity
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.adjustment_enabled = grade
	if grade:
		var ramp := GradientTexture1D.new()
		ramp.gradient = grade_ramp
		env.adjustment_color_correction = ramp
		env.adjustment_contrast = grade_contrast
		env.adjustment_saturation = grade_saturation
	var want_env := glow or grade
	if want_env and _env.get_parent() == null:
		add_child(_env)
	elif not want_env and _env.get_parent() != null:
		remove_child(_env)
	# Glow can only pick out what is brighter than white with HDR 2D; the trial turns it on with glow.
	get_viewport().use_hdr_2d = glow
	if tilt_shift and _tilt_layer.get_parent() == null:
		add_child(_tilt_layer)
	elif not tilt_shift and _tilt_layer.get_parent() != null:
		remove_child(_tilt_layer)
	_tilt_mat.set_shader_parameter("max_blur", blur_px)
	_tilt_mat.set_shader_parameter("band", sharp_band)


func _process(_delta: float) -> void:
	if not tilt_shift:
		return
	if _pip == null and _screen != null:
		_pip = _screen.get_node_or_null("World/Pip") as Node2D
	if _pip == null:
		return
	# Focus on Pip's middle, where he is in the view.
	var view_pos := _pip.get_global_transform_with_canvas().origin
	var h := _screen.height_at(_pip.global_position.y)
	var y := (view_pos.y - h * 0.4) / get_viewport().get_visible_rect().size.y
	_tilt_mat.set_shader_parameter("focus_y", clampf(y, 0.0, 1.0))

func _exit_tree() -> void:
	# The environment and blur layer may be out of the tree; free them with this node.
	for n: Node in [_env, _tilt_layer]:
		if n != null and n.get_parent() == null:
			n.queue_free()
