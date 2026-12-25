extends Node3D
## A test, not the game (THE-339): Pip loose in one room made of Gaussian splats, with the frame rate on the screen and a
## Measure button that tries four settings and says how fast each ran. README.md.
##   -- --shots=<folder>   takes the pictures and stops; --feet as well: only the close-ups of his feet
##   -- --measure          measures at once, prints the result and stops

const PIP_SCALE := 0.115         ## about 56 cm tall: a real room is big to him
const WALK := 0.95
const RUN := 2.1
const STEP_UP := 0.19            ## he walks up onto anything lower than this
const GIRTH := 0.11
const JUMP := 3.6
const GRAVITY := 9.8
const LINES := 1080              ## 3D picture height at 100%, as the game caps it
const MEASURES := [[1.0, 1.0], [1.0, 0.7], [0.5, 1.0], [0.5, 0.7], [0.25, 0.7]]   ## share of the splats, sharpness

var _splats: Splats
var _pip := Node3D.new()
var _anim: AnimationPlayer
var _camera := Camera3D.new()
var _yaw := 0.6
var _pitch := 0.32
var _near := 1.7                 ## how far back the camera is just now
var _lift := 0.0                 ## how much it has had to look down from above to stay clear of the furniture
var _aim := 0.42                 ## how far up him it looks
var _fall := 0.0
var _air := false
var _flat := false               ## feet on one straight floor in place of following the splats
var _bumpy := false
var _share := 1.0
var _sharp := 1.0
var _boxes: MeshInstance3D
var _text := Label.new()
var _card := Label.new()
var _stick := Vector2.ZERO
var _stick_finger := -1
var _stick_from := Vector2.ZERO
var _look_finger := -1
var _buttons := {}
var _measuring := false
var _run := false
var _gait := ""
var _times: Array[float] = []
var _hull: ShaderMaterial
var _t := 0.0


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color.BLACK
	if RenderingServer.get_rendering_device() != null:
		world.compositor = GammaBlend.pair()
	add_child(world)
	add_child(_camera)
	_camera.fov = 62.0
	_camera.near = 0.05
	_camera.far = 60.0
	_make_pip()
	_make_ui()
	_open("smooth")
	_put_pip(_splats.start)
	get_viewport().size_changed.connect(_sharpen)
	_sharpen()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots.call_deferred(arg.trim_prefix("--shots="))
		elif arg == "--measure":
			await _measure()
			get_tree().quit()


func _open(which: String) -> void:
	if _splats:
		_splats.queue_free()
		remove_child(_splats)
	_splats = Splats.new()
	add_child(_splats)
	_splats.open(which)
	_splats.share = _share
	if _boxes:
		_boxes.queue_free()
		_boxes = null
		_show_boxes()


func _put_pip(at: Vector2) -> void:
	_pip.position = Vector3(at.x, _splats.floor_at(at.x, at.y), at.y)


func _make_pip() -> void:
	add_child(_pip)
	var model := (load("res://pip/pip_live.glb") as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * PIP_SCALE
	_pip.add_child(model)
	_dress(model)
	_anim = model.get_node("AnimationPlayer") as AnimationPlayer
	PipLoops.learn(_anim)
	_anim.play("pip_idle")


## As PipLive3D dresses him in the game.
func _dress(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var kind := src.resource_name if src else ""
			var mat := ShaderMaterial.new()
			mat.shader = load("res://pip/pip_toon.gdshader")
			if kind.begins_with("pip_eye"):
				mat.set_shader_parameter("use_texture", false)
				mat.set_shader_parameter("flat_tone", true)
				mat.set_shader_parameter("base_colour", (src as BaseMaterial3D).albedo_color if src is BaseMaterial3D else Color.WHITE)
			elif kind == "pip_brow":
				mat.set_shader_parameter("base_tex", load("res://pip/pip_live_pip texture.png"))
			else:
				mat.set_shader_parameter("base_tex", load("res://pip/pip_live_pip_base_belly.png"))
				_hull = ShaderMaterial.new()
				_hull.shader = load("res://pip/pip_hull.gdshader")
				mat.next_pass = _hull
			mi.set_surface_override_material(i, mat)
	for child in node.get_children():
		_dress(child)


func _make_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	for label: Label in [_text, _card]:
		label.add_theme_font_size_override("font_size", 26)
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		label.add_theme_constant_override("outline_size", 8)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(label)
	_text.position = Vector2(48, 28)
	_card.position = Vector2(48, 300)
	var credit := Label.new()
	credit.text = "Room: SA3D_R&D_XP47 by Stephane Agullo (sa3d.fr), CC BY 4.0, floor roughened in the bumpy copy"
	credit.add_theme_font_size_override("font_size", 16)
	credit.modulate.a = 0.6
	credit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	credit.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	credit.position += Vector2(48, -34)
	layer.add_child(credit)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	column.position += Vector2(-420, 28)
	layer.add_child(column)
	for row: Array in [["measure", _measure], ["share", _next_share], ["sharp", _next_sharp], ["floor", _swap_floor], ["feet", _swap_feet], ["boxes", _show_boxes]]:
		var b := Button.new()
		b.custom_minimum_size = Vector2(372, 62)
		b.add_theme_font_size_override("font_size", 25)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(row[1])
		column.add_child(b)
		_buttons[row[0]] = b
	var jump := Button.new()
	jump.text = "Jump"
	jump.add_theme_font_size_override("font_size", 32)
	jump.focus_mode = Control.FOCUS_NONE
	jump.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	jump.custom_minimum_size = Vector2(190, 150)
	jump.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	jump.position += Vector2(-250, -210)
	jump.pressed.connect(_jump)
	jump.visible = DisplayServer.is_touchscreen_available()
	layer.add_child(jump)
	_name_buttons()


func _name_buttons() -> void:
	var keys := not DisplayServer.is_touchscreen_available()
	var names := {
		"measure": "Measure (half a minute)",
		"share": "Splats: %s" % {1.0: "all", 0.5: "half", 0.25: "a quarter"}[_share],
		"sharp": "Sharpness: %d%%" % roundi(_sharp * 100.0),
		"floor": "Floor: %s" % ("bumpy" if _bumpy else "smooth"),
		"feet": "Feet: %s" % ("one flat floor" if _flat else "follow the floor"),
		"boxes": "Boxes: %s" % ("shown" if _boxes else "hidden"),
	}
	var n := 1
	for key: String in names:
		(_buttons[key] as Button).text = ("%d  " % n if keys else "") + names[key]
		n += 1


func _next_share() -> void:
	_share = {1.0: 0.5, 0.5: 0.25, 0.25: 1.0}[_share]
	_splats.share = _share
	_name_buttons()


func _next_sharp() -> void:
	_sharp = {1.0: 0.7, 0.7: 0.5, 0.5: 1.0}[_sharp]
	_sharpen()
	_name_buttons()


func _sharpen() -> void:
	var tall := float(get_window().size.y)
	get_viewport().scaling_3d_scale = clampf(minf(1.0, LINES / tall) * _sharp, 0.25, 1.0)


func _swap_floor() -> void:
	_bumpy = not _bumpy
	_open("bumpy" if _bumpy else "smooth")
	_name_buttons()


func _swap_feet() -> void:
	_flat = not _flat
	_name_buttons()


## The hidden boxes, drawn over the room.
func _show_boxes() -> void:
	if _boxes:
		_boxes.queue_free()
		_boxes = null
		_name_buttons()
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_LINES)
	for b: Array in _splats.boxes:
		if b[4] > 2.0:
			continue   # the walls would hide everything
		var x: float = _splats.origin.x + b[0] * _splats.cell
		var z: float = _splats.origin.y + b[1] * _splats.cell
		var w: float = b[2] * _splats.cell
		var d: float = b[3] * _splats.cell
		var y := _splats.floor_at(x + w * 0.5, z + d * 0.5)
		var c := [Vector3(x, 0, z), Vector3(x + w, 0, z), Vector3(x + w, 0, z + d), Vector3(x, 0, z + d)]
		for i in 4:
			for h: float in [y, y + b[4]]:
				st.add_vertex(c[i] + Vector3.UP * h)
				st.add_vertex(c[(i + 1) % 4] + Vector3.UP * h)
			st.add_vertex(c[i] + Vector3.UP * y)
			st.add_vertex(c[i] + Vector3.UP * (y + b[4]))
	_boxes = MeshInstance3D.new()
	_boxes.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.3, 1.0, 0.6, 0.5)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = true
	mat.render_priority = 10
	_boxes.material_override = mat
	add_child(_boxes)
	_name_buttons()


func _unhandled_input(event: InputEvent) -> void:
	var tall := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if not touch.pressed:
			if touch.index == _stick_finger:
				_stick_finger = -1
				_stick = Vector2.ZERO
			if touch.index == _look_finger:
				_look_finger = -1
		elif touch.position.x < tall.x * 0.45 and _stick_finger < 0:
			_stick_finger = touch.index
			_stick_from = touch.position
		elif _look_finger < 0:
			_look_finger = touch.index
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _stick_finger:
			_stick = ((drag.position - _stick_from) / 130.0).limit_length(1.0)
		elif drag.index == _look_finger:
			_turn(drag.relative * 0.005)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION and (event as InputEventMouseMotion).button_mask != 0:
		_turn((event as InputEventMouseMotion).relative * 0.005)
	elif event.is_action_pressed(&"talk"):
		_jump()
	elif event.is_action_pressed(&"run_toggle"):
		_run = not _run
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		var n := (event as InputEventKey).physical_keycode - KEY_1
		if n >= 0 and n < _buttons.size():
			(_buttons.values()[n] as Button).pressed.emit()


func _turn(by: Vector2) -> void:
	_yaw -= by.x
	_pitch = clampf(_pitch + by.y, -0.12, 1.2)


func _jump() -> void:
	if not _air and not _measuring:
		_air = true
		_fall = JUMP


## The height he'd stand at here, on the floor or on the furniture.
func _ground(x: float, z: float) -> float:
	return (_level(x, z) if _flat else _splats.floor_at(x, z)) + _splats.thing_at(x, z)


## One flat floor per room, as a plain box would give.
func _level(x: float, _z: float) -> float:
	return 0.004 if x < -5.2 else -0.139


## The highest thing under his body, not only under his middle.
func _under(x: float, z: float) -> float:
	var y := _ground(x, z)
	for i in 8:
		var way := Vector2.from_angle(i * TAU / 8.0) * GIRTH
		if _splats.thing_at(x + way.x, z + way.y) > 0.0:
			y = maxf(y, _ground(x + way.x, z + way.y))
	return y


func _process(delta: float) -> void:
	_t += delta
	_times.append(delta)
	if _times.size() > 30:
		_times.pop_front()
	if not _measuring:
		_walk(minf(delta, 0.05))
	_look(delta)
	_splats.follow(_camera)
	var ground := _under(_pip.position.x, _pip.position.z)
	_splats.shadow(Vector3(_pip.position.x, ground, _pip.position.z), 0.24, 0.6 * clampf(1.0 - (_pip.position.y - ground) * 1.2, 0.0, 1.0))
	if _hull:
		_hull.set_shader_parameter("seed", floorf(_t * 4.0))
	var sum := 0.0
	for t in _times:
		sum += t
	var seen := Vector2(get_window().size) * get_viewport().scaling_3d_scale
	_text.text = "%d frames a second\n%d x %d, %dk splats in view, sorted in %.0f ms\n%s" % [roundi(_times.size() / maxf(sum, 0.0001)),
		int(seen.x), int(seen.y), roundi(_splats.multimesh.visible_instance_count * Splats.BATCH / 1000.0), _splats.sort_ms, RenderingServer.get_video_adapter_name()]


func _walk(delta: float) -> void:
	var push := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var running := _run
	if _stick != Vector2.ZERO:
		push = _stick
		running = _stick.length() > 0.8
	_turn(Input.get_vector(&"camera_left", &"camera_right", &"camera_up", &"camera_down") * delta * 2.4)
	_move(push, running, delta)


func _move(push: Vector2, running: bool, delta: float) -> void:
	var at := _pip.position
	if push.length() > 0.15:
		var way := push.rotated(-_yaw)
		var speed := (RUN if running else WALK) * minf(push.length(), 1.0)
		var step := way.normalized() * speed * delta
		for part: Vector2 in [Vector2(step.x, 0.0), Vector2(0.0, step.y)]:
			if _under(at.x + part.x, at.z + part.y) <= at.y + (0.03 if _air else STEP_UP):
				at.x += part.x
				at.z += part.y
		_pip.rotation.y = lerp_angle(_pip.rotation.y, atan2(way.x, way.y), 1.0 - exp(-12.0 * delta))
		var gait := PipLoops.gait(speed / PIP_SCALE, running)
		_play(gait[0], gait[1])
	else:
		_play("pip_idle", 1.0)
	var ground := _under(at.x, at.z)
	if _air or at.y > ground + STEP_UP + 0.02:
		_air = true
		_fall -= GRAVITY * delta
		at.y += _fall * delta
		if at.y <= ground:
			at.y = ground
			_air = false
			_fall = 0.0
	else:
		at.y = lerpf(at.y, ground, 1.0 - exp(-18.0 * delta))
	_pip.position = at


func _play(clip: String, pace: float) -> void:
	if clip != _gait:
		_gait = clip
		_anim.play(clip)
	_anim.speed_scale = pace


## Behind him, and pulled in when a wall or something tall is in the way.
func _look(delta: float) -> void:
	var focus := _pip.position + Vector3.UP * _aim
	# up and over anything close behind him, before it's pulled in tight
	var over := 0.0
	var far := _clear(focus, _pitch)
	while far < 1.0 and _pitch + over < 1.15:
		over += 0.1
		far = _clear(focus, _pitch + over)
	_lift = lerpf(_lift, over, 1.0 - exp(-7.0 * delta))
	far = minf(far, _clear(focus, _pitch + _lift))
	_near = far if far < _near else lerpf(_near, far, 1.0 - exp(-4.0 * delta))
	_camera.look_at_from_position(focus + _back(_pitch + _lift) * _near, focus)


func _back(pitch: float) -> Vector3:
	return Vector3(sin(_yaw) * cos(pitch), sin(pitch), cos(_yaw) * cos(pitch))


## How far back the camera can go before it's in something.
func _clear(focus: Vector3, pitch: float) -> float:
	var back := _back(pitch)
	var far := 0.3
	while far < 1.7:
		var p := focus + back * (far + 0.12)
		if p.y < _splats.floor_at(p.x, p.z) + _splats.thing_at(p.x, p.z) + 0.05:
			break
		far += 0.05
	return far


## Turns right round on the spot at each setting, and reports the average and the slowest moments.
func _measure() -> void:
	if _measuring:
		return
	if _card.text != "":
		_card.text = ""
		return
	_measuring = true
	var kept := [_share, _sharp]
	var lines: Array[String] = []
	_put_pip(_splats.start)
	_play("pip_idle", 1.0)
	_near = 1.7
	for m: Array in MEASURES:
		_share = m[0]
		_sharp = m[1]
		_splats.share = _share
		_sharpen()
		_name_buttons()
		_card.text = "Measuring, don't touch...\n" + "\n".join(lines)
		var times: Array[float] = []
		var spent := 0.0
		while spent < 6.0:
			await get_tree().process_frame
			var d := get_process_delta_time()
			spent += d
			_yaw += d * TAU / 5.0
			_pitch = 0.2
			if spent > 1.0:
				times.append(d)
		var sum := 0.0
		for t in times:
			sum += t
		times.sort()
		var worst := times[mini(int(times.size() * 0.99), times.size() - 1)]
		lines.append("%s splats, %d%% sharp: %d average, %d at its slowest" % [{1.0: "All", 0.5: "Half", 0.25: "A quarter of"}[_share],
			roundi(_sharp * 100.0), roundi(times.size() / sum), roundi(1.0 / worst)])
	_share = kept[0]
	_sharp = kept[1]
	_splats.share = _share
	_sharpen()
	_name_buttons()
	var report := "Frames a second at %d x %d:\n%s" % [get_window().size.x, get_window().size.y, "\n".join(lines)]
	_card.text = report + "\nSend a picture of this. Press Measure to clear it."
	var file := FileAccess.open("user://splat_test.txt", FileAccess.WRITE)
	file.store_string("%s\n%s, %s\n" % [report, RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method()])
	print(report)
	_measuring = false


func _shots(folder: String) -> void:
	_measuring = true   # keeps the pad's hands off
	if OS.get_cmdline_user_args().has("--feet"):
		await _feet_shots(folder)
		get_tree().quit()
		return
	for shot: Array in [
			["lounge", Vector2(-7.6, 4.1), 0.6, 0.3], ["sofa", Vector2(-7.0, 6.6), -1.2, 0.35], ["table", Vector2(-9.4, 3.6), 2.4, 0.2],
			["courtyard", Vector2(-3.6, 3.4), -0.6, 0.25], ["behind", Vector2(-8.9, 6.9), 0.1, 0.45]]:
		_put_pip(shot[1])
		_yaw = shot[2]
		_pitch = shot[3]
		_near = 1.7
		await _still()
		_snap(folder, shot[0])
	_show_boxes()
	await _still()
	_snap(folder, "boxes")
	_show_boxes()
	# a walk across both rooms by itself, to see that he gets about
	_put_pip(_splats.start)
	_yaw = -PI / 2.0
	var low := 99.0
	var high := -99.0
	for i in 400:
		_move(Vector2(0, -1), true, 1.0 / 60.0)
		low = minf(low, _pip.position.y - _under(_pip.position.x, _pip.position.z))
		high = maxf(high, _pip.position.y - _under(_pip.position.x, _pip.position.z))
	print("ran from ", _splats.start, " to ", Vector2(_pip.position.x, _pip.position.z), ", feet between ", snappedf(low, 0.001), " and ", snappedf(high, 0.001), " of the ground")
	get_tree().quit()


## His feet, close to, on the bumpy floor.
func _feet_shots(folder: String) -> void:
	_swap_floor()
	_aim = 0.12
	_pitch = 0.3
	_camera.fov = 26.0
	# where the bumpy floor stands 4 cm proud of a flat one, and where it dips 3 cm below
	for spot: Array in [["bump", Vector2(-6.17, 3.12), 2.6], ["dip", Vector2(-1.82, 3.82), -1.2]]:
		for flat: bool in [false, true]:
			_flat = flat
			var at: Vector2 = spot[1]
			_pip.position = Vector3(at.x, _under(at.x, at.y), at.y)
			_yaw = spot[2]
			_pip.rotation.y = _yaw - 0.5
			await _still(1.0)
			_snap(folder, "feet_%s_%s" % [spot[0], "flat" if flat else "follow"])


func _still(near := 0.0) -> void:
	for i in 7:
		if near > 0.0:
			_near = near
		await RenderingServer.frame_post_draw


func _snap(folder: String, name_: String) -> void:
	get_viewport().get_texture().get_image().save_jpg(folder.path_join(name_ + ".jpg"), 0.9)
