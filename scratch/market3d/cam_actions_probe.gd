extends SceneTree
## godot --headless --path . -s scratch/market3d/cam_actions_probe.gd : the district camera answers camera_* actions.

func _init() -> void:
	_go.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _axis(axis: int, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis as JoyAxis
	e.axis_value = v
	Input.parse_input_event(e)


func _key(code: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code as Key
	e.pressed = down
	Input.parse_input_event(e)


func _check(label: String, scene: Node, field: String, sign: float) -> void:
	var was: float = scene.get(field)
	await _wait(10)
	var d: float = scene.get(field) - was
	print("%s %s: %s changed %.4f" % ["PASS" if (d * sign > 0.0 if sign != 0.0 else is_zero_approx(d)) else "FAIL", label, field, d])


func _go() -> void:
	var scene: Node = (load("res://scenes/lantern_market_3d.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await _wait(20)
	await _check("idle", scene, "_cam_yaw", 0.0)
	for c: Array in [["stick right", JOY_AXIS_RIGHT_X, 1.0, "_cam_yaw", -1.0], ["stick left", JOY_AXIS_RIGHT_X, -1.0, "_cam_yaw", 1.0], ["stick up", JOY_AXIS_RIGHT_Y, -1.0, "_cam_pitch", -1.0], ["stick down", JOY_AXIS_RIGHT_Y, 1.0, "_cam_pitch", 1.0]]:
		_axis(c[1], c[2])
		await _wait(2)
		await _check(c[0], scene, c[3], c[4])
		_axis(c[1], 0.0)
		await _wait(2)
	for c: Array in [["Q", KEY_Q, "_cam_yaw", 1.0], ["E", KEY_E, "_cam_yaw", -1.0], ["keypad 4", KEY_KP_4, "_cam_yaw", 1.0], ["keypad 6", KEY_KP_6, "_cam_yaw", -1.0], ["keypad 8", KEY_KP_8, "_cam_pitch", -1.0], ["keypad 2", KEY_KP_2, "_cam_pitch", 1.0]]:
		_key(c[1], true)
		await _wait(2)
		await _check(c[0], scene, c[2], c[3])
		_key(c[1], false)
		await _wait(2)
	quit()
