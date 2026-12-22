class_name PhotoMode
extends CanvasLayer
## Photo mode: the game holds still, the screen's words and buttons go away, and the camera is yours. In the 3D
## world move left/right orbits Pip, up/down comes closer or backs off, and the right stick tilts; on a painted
## screen the move actions pan and the right stick zooms. `talk` takes the photo (Pip captions it), `cancel`
## (or `menu`) leaves and puts everything back.

signal closed

const ORBIT := 1.6  ## radians a second
const TILT := 0.9
const DOLLY := 7.0  ## metres a second
const NEAR := 1.6
const FAR := 30.0
const PAN := 700.0  ## painted screen pixels a second

## The one open now, if any.
static var current: PhotoMode

var _hidden: Array[Node] = []
var _card: Label
var _card_time := 0.0
var _hints: ButtonHints
var _flash: ColorRect
var _busy := true
var _was_paused := false
# 3D
var _cam: Camera3D
var _old_cam: Camera3D
var _target := Vector3.ZERO
var _yaw := 0.0
var _pitch := 0.3
var _dist := 6.0
# painted
var _cam2d: Camera2D
var _home_offset := Vector2.ZERO
var _home_zoom := Vector2.ONE


static func open(tree: SceneTree) -> PhotoMode:
	if current != null:
		return current
	var mode := PhotoMode.new()
	current = mode
	tree.root.add_child(mode)
	return mode


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	get_tree().paused = true
	_hide_words()
	_take_camera()
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	_card = UIStyle.label("", 44, "name")
	_card.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1, 0.95))
	_card.add_theme_constant_override("outline_size", 12)
	_card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.position = Vector2(160, 860)
	_card.size = Vector2(1600, 80)
	add_child(_card)
	_hints = ButtonHints.new()
	_hints.at_foot()
	add_child(_hints)
	_hints.show_hints([[ButtonHints.PICK, "Take photo"], [ButtonHints.BACK, "Done"]])
	await get_tree().process_frame  # the press that opened this is still down
	_busy = false


func _process(delta: float) -> void:
	if _card_time > 0.0:
		_card_time -= delta
		if _card_time <= 0.0:
			_card.text = ""
	var move := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var look := Input.get_vector(&"camera_left", &"camera_right", &"camera_up", &"camera_down")
	if _cam != null:
		_yaw += (move.x + look.x) * ORBIT * delta
		_pitch = clampf(_pitch + look.y * TILT * delta, -0.15, 1.35)
		_dist = clampf(_dist + move.y * DOLLY * delta, NEAR, FAR)
		_place_camera()
	elif _cam2d != null:
		_cam2d.offset += move * PAN * delta / _cam2d.zoom.x
		var zoom := clampf(_cam2d.zoom.x * (1.0 - look.y * delta), _home_zoom.x, _home_zoom.x * 3.0)
		_cam2d.zoom = Vector2(zoom, zoom)
		_cam2d.force_update_scroll()


func _unhandled_input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if _busy or event.is_echo():
		return
	if event.is_action_pressed("talk"):
		take()
	elif event.is_action_pressed("cancel") or event.is_action_pressed("menu"):
		close()


func _input(event: InputEvent) -> void:
	ButtonHints.note(event)


## Takes the picture, files it in the album with Pip's caption and shows the caption for a moment.
func take() -> Dictionary:
	_busy = true
	_card.text = ""
	_hints.visible = false
	var image: Image = null
	if DisplayServer.get_name() == "headless":
		image = Image.create_empty(64, 36, false, Image.FORMAT_RGB8)  # nothing is drawn there
	else:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		image = get_viewport().get_texture().get_image()
	var place := PauseMenu._place_name()
	var photo := PhotoAlbum.add(image, PhotoAlbum.caption_for(_tags()), place)
	_hints.visible = true
	_flash.color.a = 0.85
	create_tween().tween_property(_flash, "color:a", 0.0, 0.35)
	MenuSound.play(MenuSound.Kind.PICK)
	_card.text = "The camera's broke." if photo.is_empty() else String(photo["caption"])
	_card_time = 3.0
	_busy = false
	return photo


func close() -> void:
	if current == self:
		current = null
	if _cam != null:
		if is_instance_valid(_old_cam):
			_old_cam.make_current()
		_cam.queue_free()
	if _cam2d != null:
		_cam2d.offset = _home_offset
		_cam2d.zoom = _home_zoom
	for node in _hidden:
		if is_instance_valid(node):
			node.set("visible", true)
	get_tree().paused = _was_paused
	PauseMenu.closed_frame = Engine.get_process_frames()  # so the press that left isn't also a Talk
	MenuSound.play(MenuSound.Kind.BACK)
	closed.emit()
	queue_free()


## What the caption can be about.
func _tags() -> Array[String]:
	var tags: Array[String] = []
	var scene := get_tree().current_scene
	if scene == null:
		return tags
	var path := scene.scene_file_path.get_file()
	if path.begins_with("wickwater") or path.begins_with("h1_"):
		tags.append("wickwater")
	elif path.begins_with("m1_") or path.begins_with("marsh") or path.begins_with("prologue"):
		tags.append("marsh")
	var watcher := PauseMenu.get_node_or_null("PlayStats") as PlayStats
	if watcher != null and watcher._wet:
		tags.append("water")
	var fart_left: Variant = scene.get("_fart_t")
	if fart_left != null and float(fart_left) > 0.0:
		tags.append("fart")
	return tags


## Hides the words and buttons: name tags and prompts in the world, and every overlay that isn't pure effect
## (a layer of shaded ColorRects or particles is weather or grading, and belongs in the picture).
func _hide_words() -> void:
	var root := get_tree().root
	for node in root.find_children("*", "CanvasLayer", true, false):
		if node != self and node != ScreenChanger and (node as CanvasLayer).visible and not _is_effect(node):
			_hide(node)
	var scene := get_tree().current_scene
	if scene != null:
		for node in scene.find_children("*", "Label3D", true, false):
			if (node as Label3D).visible:
				_hide(node)


func _hide(node: Node) -> void:
	node.set("visible", false)
	_hidden.append(node)


func _is_effect(layer_node: Node) -> bool:
	for child in layer_node.find_children("*", "CanvasItem", true, false):
		var effect := (child is ColorRect and (child as ColorRect).material != null) \
				or child is GPUParticles2D or child is CPUParticles2D or child.get_class() == "Node2D" \
				or child is BackBufferCopy
		if not effect:
			return false
	return layer_node.get_child_count() > 0


func _take_camera() -> void:
	var scene := get_tree().current_scene
	var old := get_viewport().get_camera_3d()
	var pip: Variant = scene.get("_pip") if scene != null else null
	if old != null and pip is Node3D:
		_old_cam = old
		_cam = Camera3D.new()
		_cam.fov = old.fov
		_cam.near = old.near
		_cam.far = old.far
		_cam.environment = old.environment
		_cam.attributes = old.attributes
		scene.add_child(_cam)
		_target = (pip as Node3D).global_position + Vector3(0, 0.8, 0)
		var from := old.global_position - _target
		_dist = clampf(from.length(), NEAR, FAR)
		_yaw = atan2(from.x, from.z)
		_pitch = clampf(asin(from.y / maxf(from.length(), 0.01)), -0.15, 1.35)
		_place_camera()
		_cam.make_current()
		return
	_cam2d = get_viewport().get_camera_2d()
	if _cam2d != null:
		_home_offset = _cam2d.offset
		_home_zoom = _cam2d.zoom


func _place_camera() -> void:
	var out := Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch))
	_cam.global_position = _target + out * _dist
	_cam.look_at(_target)
