class_name TiltShift3D
extends CanvasLayer
## Tilt-shift blur over a 3D scene (THE-267): sharp in a band round Pip, soft towards the top and bottom, so the town
## reads like a miniature. The same shader as the painted screens' trial (post_pass.gd, THE-45), which never reached 3D.
## A scene adds one with `TiltShift3D.attach(scene, camera)`; Quality.register does it for the districts, and GreyTown for its towns.
## Off switch: Options > Tilt-shift, or the debug menu's Picture and frame rate page (ViewPrefs). The Low graphics tier has none.

const GROUP := &"tilt_shift"
## Under the paper overlay (layer 5) and every HUD layer, so only the 3D picture is blurred.
const LAYER := 1
## Blur radius at full strength, in pixels of a 1080-line picture, and half the sharp band's height as a share of it.
const BLUR_PX := 5.0
const SHARP_BAND := 0.16

var _cam: Camera3D
var _mat: ShaderMaterial
var _focus := 0.6
## How much of the blur to show, 0 to 1. A scene turns it down while its camera is on something to be read.
var strength := 1.0
## Who is kept sharp, for a scene that has no `_pip`.
var whom: Node3D


static func attach(scene: Node, cam: Camera3D) -> TiltShift3D:
	if scene == null or cam == null or scene.has_node("TiltShift"):
		return null
	var t := TiltShift3D.new()
	t.name = "TiltShift"
	t._cam = cam
	scene.add_child(t)
	return t


func _ready() -> void:
	layer = LAYER
	add_to_group(GROUP)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://scripts/tilt_shift.gdshader")
	_mat.set_shader_parameter("band", SHARP_BAND)
	rect.material = _mat
	add_child(rect)
	# The paper overlay reads the screen too. Without a fresh copy it would see the unblurred picture and paint over this.
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(copy)
	refresh()


## Shows or hides it to match the saved switch and the graphics tier. Hidden, it costs nothing.
func refresh() -> void:
	visible = ViewPrefs.tilt_shift() and Quality.tilt_shift() and strength > 0.0 and get_parent().get("asleep") != true   # a town next door has one too
	set_process(visible)


## Turns it up or down over half a second, for a scene that wants it only some of the time.
func ease_to(on: bool, delta: float) -> void:
	var was := strength
	strength = move_toward(strength, 1.0 if on else 0.0, delta * 2.0)
	if (was > 0.0) != (strength > 0.0):
		refresh()


func _process(delta: float) -> void:
	var view := get_viewport()
	_mat.set_shader_parameter("max_blur", BLUR_PX * strength * view.get_texture().get_height() / 1080.0)
	# Focus on Pip's middle; on the middle of the picture's lower half when a cutscene looks elsewhere.
	var want := 0.6
	var pip := whom if whom != null else get_parent().get("_pip") as Node3D
	var cam := view.get_camera_3d()
	if cam == _cam and is_instance_valid(pip):
		var at := pip.global_position + Vector3.UP * 0.6
		if not cam.is_position_behind(at):
			want = clampf(cam.unproject_position(at).y / view.get_visible_rect().size.y, 0.2, 0.8)
	_focus = lerpf(_focus, want, minf(1.0, delta * 6.0))
	_mat.set_shader_parameter("focus_y", _focus)


## Puts the sharp band at `y`, 0 the top of the picture and 1 the bottom, at once: for photo mode, where this node is paused.
func focus_on(y: float) -> void:
	_focus = clampf(y, 0.1, 0.9)
	_mat.set_shader_parameter("focus_y", _focus)
