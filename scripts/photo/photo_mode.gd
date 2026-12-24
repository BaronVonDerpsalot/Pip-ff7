class_name PhotoMode
extends CanvasLayer
## Photo mode: the game holds still, the screen's words and buttons go away, and the camera is yours. In the 3D
## world move left/right orbits Pip, up/down comes closer or backs off, and the right stick tilts; on a painted
## screen the move actions pan and the right stick zooms. `talk` takes the photo (Pip captions it), `cancel`
## (or `menu`) leaves and puts everything back.
## In the 3D world `what_now` (Y) swaps the orbit for a walk about: move flies the way the camera looks, the right stick
## (or a mouse drag) turns it, and it stays within ROAM metres of Pip, over the ground and out of the houses.
## Pip turns to the camera and poses (PhotoPose); X on the pad, Shift on the keyboard, gives the next pose.

signal closed

const ORBIT := 1.6  ## radians a second
const TILT := 0.9
const DOLLY := 7.0  ## metres a second
const NEAR := 1.6
const FAR := 30.0
const FLOOR := 0.3  ## metres the camera keeps above the ground
const ROAM := 14.0  ## metres from Pip in free roam
const ROAM_SPEED := 4.5  ## metres a second
const ROAM_PITCH := 1.3
const HOUSE_TALL := 7.0  ## metres above the ground at which the camera clears a roof
const MOUSE := 0.004  ## radians a pixel
const PAN := 700.0  ## painted screen pixels a second

## The one open now, if any.
static var current: PhotoMode

var _hidden: Array[Node] = []
var _card: Label
var _card_time := 0.0
var _hints: ButtonHints
var _flash: ColorRect
var _flash_fade: Tween
var _busy := true
var _was_paused := false
# 3D
var _cam: Camera3D
var _host: Node  ## whose ground and houses these are: the scene, or the 3D marsh that stands in for its painting
var _pip: Node3D
var _pose: PhotoPose
var _old_cam: Camera3D
var _target := Vector3.ZERO
var _yaw := 0.0
var _pitch := 0.3
var _dist := 6.0
var _free := false
var _at := Vector3.ZERO  # free roam: where the camera is, and which way it looks
var _look_yaw := 0.0
var _look_pitch := 0.0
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
	_show_hints()
	await get_tree().process_frame  # the press that opened this is still down
	_busy = false


func _process(delta: float) -> void:
	if _card_time > 0.0:
		_card_time -= delta
		if _card_time <= 0.0:
			_card.text = ""
	var move := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var look := Input.get_vector(&"camera_left", &"camera_right", &"camera_up", &"camera_down")
	if _pose != null:
		_pose.tick(_cam.global_position, delta)
	if _cam != null and _free:
		_turn(look * Vector2(ORBIT, TILT) * delta)
		_roam(_cam.global_basis * Vector3(move.x, 0.0, move.y) * ROAM_SPEED * delta)
	elif _cam != null:
		_yaw += (move.x + look.x) * ORBIT * delta
		_pitch = clampf(_pitch + look.y * TILT * delta, -0.15, 1.35)
		_dist = clampf(_dist + move.y * DOLLY * delta, NEAR, FAR)
		_place_camera()
	elif _cam2d != null:
		_cam2d.offset += move * PAN * delta / _cam2d.zoom.x
		var zoom := clampf(_cam2d.zoom.x * (1.0 - look.y * delta), _home_zoom.x, _home_zoom.x * 3.0)
		_cam2d.zoom = Vector2(zoom, zoom)
		_cam2d.force_update_scroll()
	_keep_pip_sharp()


func _unhandled_input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if _busy or event.is_echo():
		return
	if event.is_action_pressed("talk") and not event.is_action_pressed(&"camera_right"):  # E turns the camera here
		take()
	elif InputMap.has_action(&"what_now") and event.is_action_pressed(&"what_now") and _cam != null:
		_swap_mode()
	elif _is_pose_button(event):
		if _pose != null:
			MenuSound.play(MenuSound.Kind.MOVE)
			_pose.next()
	elif event.is_action_pressed("cancel") or event.is_action_pressed("menu"):
		close()


## X (the fart button, which does nothing else here) or Shift. The keyboard's fart key turns the camera, so it doesn't count.
func _is_pose_button(event: InputEvent) -> bool:
	return (event.is_action_pressed("fart") and event is InputEventJoypadButton) \
			or (event.is_action_pressed("run_toggle") and event is InputEventKey)


## The tilt-shift blur (TiltShift3D) stopped with the game, so its sharp band has to be told where Pip is in this picture.
func _keep_pip_sharp() -> void:
	if _cam == null or not is_instance_valid(_pip) or _cam.is_position_behind(_target):
		return
	var y := _cam.unproject_position(_target).y / get_viewport().get_visible_rect().size.y
	for blur in get_tree().get_nodes_in_group(TiltShift3D.GROUP):
		(blur as TiltShift3D).focus_on(y)


func _input(event: InputEvent) -> void:
	ButtonHints.note(event)
	var drag := event as InputEventMouseMotion
	if drag != null and drag.button_mask != 0 and _cam != null and not _busy:
		if _free:
			_turn(-drag.relative * MOUSE)
		else:
			_yaw -= drag.relative.x * MOUSE
			_pitch = clampf(_pitch + drag.relative.y * MOUSE, -0.15, 1.35)


func _show_hints() -> void:
	var hints := [[ButtonHints.PICK, "Take photo"], [ButtonHints.BACK, "Done"]]
	if _cam != null:
		hints.push_front([ButtonHints.LOOK, "Look around" if _free else "Tilt"])
		hints.push_front([ButtonHints.EXTRA, "Circle Pip" if _free else "Free roam"])
	if _pose != null:
		hints.push_front([ButtonHints.OTHER, "Pose"])
	_hints.show_hints(hints)


## Orbit to free roam from where the camera is, and back to circling Pip.
func _swap_mode() -> void:
	_free = not _free
	MenuSound.play(MenuSound.Kind.PICK)
	if _free:
		_at = _cam.global_position
		var ahead := -_cam.global_basis.z
		_look_yaw = atan2(-ahead.x, -ahead.z)
		_look_pitch = asin(clampf(ahead.y, -1.0, 1.0))
		_roam(Vector3.ZERO)
	else:
		_aim_orbit(_cam.global_position)
		_place_camera()
	_show_hints()


func _turn(by: Vector2) -> void:
	_look_yaw -= by.x
	_look_pitch = clampf(_look_pitch - by.y, -ROAM_PITCH, ROAM_PITCH)


## Free roam: moves by `step`, held near Pip, over the ground, and sliding along a house instead of going in.
func _roam(step: Vector3) -> void:
	var to := _at + step
	var flat := Vector2(to.x - _target.x, to.z - _target.z).limit_length(ROAM)
	to = Vector3(_target.x + flat.x, clampf(to.y, _target.y - ROAM, _target.y + ROAM), _target.z + flat.y)
	to = _over_ground(to)
	if _in_house(to) and not _in_house(_at):
		var across := _over_ground(Vector3(to.x, to.y, _at.z))
		var along := _over_ground(Vector3(_at.x, to.y, to.z))
		to = across if not _in_house(across) else (along if not _in_house(along) else _at)
	_at = to
	_cam.global_transform = Transform3D(Basis.from_euler(Vector3(_look_pitch, _look_yaw, 0.0)), _at)


func _ground(x: float, z: float) -> float:
	if not is_instance_valid(_host):
		return -INF
	for way: StringName in [&"_ground_y", &"drawn_height"]:  # Wickwater's, and the marsh's and the road's
		if _host.has_method(way):
			return _host.call(way, x, z)
	return -INF


## `p`, lifted clear of the land. The near corners of the picture reach a little to each side, so the ground there counts.
func _over_ground(p: Vector3) -> Vector3:
	var top := _ground(p.x, p.z)
	for side: Vector2 in [Vector2(0.4, 0), Vector2(-0.4, 0), Vector2(0, 0.4), Vector2(0, -0.4)]:
		top = maxf(top, _ground(p.x + side.x, p.z + side.y))
	return Vector3(p.x, maxf(p.y, top + FLOOR), p.z)


## Whether `p` is inside one of the houses near Pip (the district's own square blockers, up to their roofs).
func _in_house(p: Vector3) -> bool:
	var blocks: Variant = _host.get("_active_blockers") if is_instance_valid(_host) else null
	if not blocks is Array or p.y > _ground(p.x, p.z) + HOUSE_TALL:
		return false
	for b: Dictionary in blocks:
		if b.has("house"):
			var d := (Vector2(p.x, p.z) - (b["c"] as Vector2)).rotated(deg_to_rad(float(b["yaw"])))
			if absf(d.x) < float(b["hx"]) and absf(d.y) < float(b["hz"]):
				return true
	return false


## Takes the picture, files it in the album with Pip's caption and shows the caption for a moment.
func take() -> Dictionary:
	_busy = true
	_card.text = ""
	_hints.visible = false
	if _flash_fade != null:
		_flash_fade.kill()  # the last photo's flash isn't in this one
	_flash.color.a = 0.0
	var image: Image = null
	if DisplayServer.get_name() == "headless":
		image = Image.create_empty(64, 36, false, Image.FORMAT_RGB8)  # nothing is drawn there
	else:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		image = get_viewport().get_texture().get_image()
	var photo := PhotoAlbum.add(image, PhotoAlbum.caption_for(_tags()), _place())
	_hints.visible = true
	_flash.color.a = 0.85
	_flash_fade = create_tween()
	_flash_fade.tween_property(_flash, "color:a", 0.0, 0.35)
	MenuSound.play(MenuSound.Kind.PICK)
	_card.text = "The camera's broke." if photo.is_empty() else String(photo["caption"])
	_card_time = 3.0
	_busy = false
	return photo


func close() -> void:
	if current == self:
		current = null
	if is_instance_valid(_pose):
		_pose.done()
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


## Where this is, for the back of the photo: "Washing Lane, Reed Row" in town, the menu's name for the place elsewhere.
func _place() -> String:
	var town := PauseMenu._place_name()
	var map := _map()
	if map == null:
		return town
	var here := Vector2(_target.x, _target.z)
	var district := String(map.district(map.district_at(here)).get("name", ""))
	var square := map.place_name_at(here)
	if district == "":
		return town
	return "%s, %s" % [district, town] if square == "" or square == district else "%s, %s" % [square, district]


func _map() -> WorldMapData:
	var hud := get_tree().get_first_node_in_group(WorldMapHud.GROUP) as WorldMapHud
	return hud.data if hud != null and _cam != null else null


## What the caption can be about: a section of lines/photo_captions.cfg each.
func _tags() -> Array[String]:
	var tags: Array[String] = []
	var scene := get_tree().current_scene
	if scene == null:
		return tags
	var path := scene.scene_file_path.get_file()
	if path.begins_with("wickwater") or path.begins_with("h1_"):
		tags.append("wickwater")
	elif path.begins_with("prologue_overworld"):
		tags.append("road")
	elif path.begins_with("m1_") or path.begins_with("marsh") or path.begins_with("prologue"):
		tags.append("marsh")
	var map := _map()
	var district := map.district_at(Vector2(_target.x, _target.z)) if map != null else ""
	if district != "":
		tags.append("district." + district)
	if scene.get("_light_name") in ["night", "dusk", "bluehour", "murk"]:
		tags.append("night")
	var watcher := PauseMenu.get_node_or_null("PlayStats") as PlayStats
	if watcher != null and watcher._wet:
		tags.append("water")
	var fart_left: Variant = scene.get("_fart_t")
	if fart_left != null and float(fart_left) > 0.0:
		tags.append("fart")
	if _pose != null and _pose.pose != PhotoPose.AS_HE_WAS:
		tags.append("pose." + _pose.pose)
	if _someone_else_in_shot():
		tags.append("company")
	return tags


## Whether a villager is near enough, and in the picture enough, to be in the photo with him.
func _someone_else_in_shot() -> bool:
	var folk: Variant = _host.get("_active_npcs") if is_instance_valid(_host) else null
	if _cam == null or not folk is Array:
		return false
	var frame := get_viewport().get_visible_rect().grow(-60.0)
	for n: Dictionary in folk:
		var body := n.get("node") as Node3D
		if not is_instance_valid(body) or not body.is_visible_in_tree():
			continue
		var at := body.global_position + Vector3.UP * 0.6
		if at.distance_to(_target) < 7.0 and not _cam.is_position_behind(at) and frame.has_point(_cam.unproject_position(at)):
			return true
	return false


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
		for node in scene.get_children():
			if node is QuestGuide:  # its gold marks and the arrow on the ground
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
	_find_pip(scene)
	if old != null and _pip != null:
		_old_cam = old
		_cam = Camera3D.new()
		_cam.fov = old.fov
		_cam.near = old.near
		_cam.far = old.far
		_cam.environment = old.environment
		_cam.attributes = old.attributes
		scene.add_child(_cam)
		_target = _pip.global_position + Vector3(0, 0.8, 0)
		_aim_orbit(old.global_position)
		_place_camera()
		_cam.make_current()
		_pose = PhotoPose.on(_pip)
		return
	_cam2d = get_viewport().get_camera_2d()
	if _cam2d != null:
		_home_offset = _cam2d.offset
		_home_zoom = _cam2d.zoom


## Pip's model and the land he stands on. In the 3D marsh the scene is still the painted screen, and MarshView3D has both.
func _find_pip(scene: Node) -> void:
	_host = scene
	if scene == null:
		return
	var marsh := scene.get_node_or_null(^"MarshView3D") as MarshView3D
	if marsh != null:
		_host = marsh.land
		_pip = marsh._people.get(marsh.screen.pip) as Node3D
	else:
		_pip = scene.get("_pip") as Node3D


## The orbit's angles and distance for a camera at `from`.
func _aim_orbit(at: Vector3) -> void:
	var from := at - _target
	_dist = clampf(from.length(), NEAR, FAR)
	_yaw = atan2(from.x, from.z)
	_pitch = clampf(asin(from.y / maxf(from.length(), 0.01)), -0.15, 1.35)


func _place_camera() -> void:
	var out := Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch))
	_cam.global_position = _over_ground(_target + out * _dist)
	_cam.look_at(_target)
