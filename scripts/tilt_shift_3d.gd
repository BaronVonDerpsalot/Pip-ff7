class_name TiltShift3D
extends CanvasLayer
## Tilt-shift blur over a 3D scene (THE-267): sharp in a band round Pip, soft towards the top and bottom, so the town
## reads like a miniature. The same shader as the painted screens' trial (post_pass.gd, THE-45), which never reached 3D.
## A scene adds one with `TiltShift3D.attach(scene, camera)`; Quality.register does it for the districts, and GreyTown for its towns.
## Off switch: Options > Tilt-shift, or the debug menu's Picture and frame rate page (ViewPrefs). The Low graphics tier has none.

const GROUP := &"tilt_shift"
## Under the paper overlay (layer 5) and everything 2D, the plain layer 0 and 1 too, so only the 3D picture is blurred.
const LAYER := -1
## Blur radius at full strength, in pixels of a 1080-line picture, and half the sharp band's height as a share of it.
const BLUR_PX := 5.0
const SHARP_BAND := 0.16
const KEEP_MAX := 32          ## as many pieces of 3D writing as are kept sharp at once (the shader's array)
const KEEP_PAD := 0.006       ## of the view, round each

var _cam: Camera3D
var _mat: ShaderMaterial
var _focus := 0.6
## How much of the blur to show, 0 to 1. A scene turns it down while its camera is on something to be read.
var strength := 1.0
## Who is kept sharp, for a scene that has no `_pip`.
var whom: Node3D
var _words: Array[Label3D] = []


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
	for label: Label3D in get_parent().find_children("*", "Label3D", true, false):
		_words.append(label)
	get_tree().node_added.connect(_heard_of)
	refresh()


func _exit_tree() -> void:
	get_tree().node_added.disconnect(_heard_of)


func _heard_of(node: Node) -> void:
	if node is Label3D and get_parent().is_ancestor_of(node):
		_words.append(node)


## Where each piece of writing in front of the camera falls on the view, nearest first, up to KEEP_MAX.
func keep_rects(cam: Camera3D, view_size: Vector2) -> PackedVector4Array:
	var found: Array[Vector2] = []   # distance, index into all
	var all: Array[Vector4] = []
	var gone := false
	for label in _words:
		if not is_instance_valid(label):
			gone = true
			continue
		if not label.is_inside_tree() or not label.is_visible_in_tree() or label.text == "":
			continue
		var box := label.get_aabb()
		if box.size == Vector3.ZERO:
			continue
		var centre := label.global_transform * box.get_center()
		if cam.is_position_behind(centre):
			continue
		var low := Vector2(INF, INF)
		var high := -low
		for i in 8:
			var corner: Vector3
			if label.billboard == BaseMaterial3D.BILLBOARD_DISABLED:
				corner = label.global_transform * box.get_endpoint(i)
			else:   # it turns to face us: as wide and as tall as it is, square to the camera
				corner = centre + cam.global_basis.x * box.size.x * (0.5 if i & 1 else -0.5) * label.global_basis.get_scale().x \
						+ cam.global_basis.y * box.size.y * (0.5 if i & 2 else -0.5) * label.global_basis.get_scale().y
			if cam.is_position_behind(corner):
				continue
			var at := cam.unproject_position(corner) / view_size
			low = low.min(at)
			high = high.max(at)
		if low.x > 1.0 or low.y > 1.0 or high.x < 0.0 or high.y < 0.0:
			continue
		found.append(Vector2(cam.global_position.distance_to(centre), all.size()))
		all.append(Vector4(low.x - KEEP_PAD, low.y - KEEP_PAD, high.x + KEEP_PAD, high.y + KEEP_PAD))
	if gone:
		_words = _words.filter(func(l: Variant) -> bool: return is_instance_valid(l))
	found.sort()
	var out := PackedVector4Array()
	for f in found.slice(0, KEEP_MAX):
		out.append(all[int(f.y)])
	return out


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
	# Under a town's stars (TownDusk sets `sky_up`), the sky stays sharp down to the horizon.
	var starry: float = get_parent().get("sky_up") if get_parent().get("sky_up") != null else 0.0
	var cam := view.get_camera_3d()
	var line := 0.0
	if starry > 0.0 and cam != null:
		var ahead := -cam.global_basis.z
		var flat := Vector3(ahead.x, 0.0, ahead.z).normalized()
		line = cam.unproject_position(cam.global_position + flat * 1000.0).y / view.get_visible_rect().size.y
	_mat.set_shader_parameter("starry", starry)
	_mat.set_shader_parameter("sky_line", line)
	# Focus on Pip's middle; on the middle of the picture's lower half when a cutscene looks elsewhere.
	var want := 0.6
	var pip := whom if whom != null else get_parent().get("_pip") as Node3D
	if cam != null:
		var rects := keep_rects(cam, view.get_visible_rect().size)
		_mat.set_shader_parameter("kept", rects.size())
		rects.resize(KEEP_MAX)
		_mat.set_shader_parameter("keep", rects)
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
