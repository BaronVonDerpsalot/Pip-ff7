extends Node
## The camera and sprint, checked in The Divide: PASS or FAIL lines with the numbers behind them.
##   godot --headless --path . res://tools/camera_probe/probe.tscn
##   godot --headless --path . res://tools/camera_probe/probe.tscn -- --wickwater      that Wickwater plays as before
##   xvfb-run -a godot --path . res://tools/camera_probe/probe.tscn -- --shot=<dir>     also pictures of the see-through Pip

var _town: Node3D
var _fails := 0


func _ok(good: bool, what: String) -> void:
	_fails += 0 if good else 1
	print("%s  %s" % ["PASS" if good else "FAIL", what])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _let_go() -> void:
	for a: StringName in [&"move_up", &"move_down", &"move_left", &"move_right", &"sprint"]:
		Input.action_release(a)


func _ready() -> void:
	GameSettings.ensure()
	var follow_was: int = GameSettings.value("camera_follow")
	if "--wickwater" in OS.get_cmdline_user_args():
		await _wickwater()
		GameSettings.set_value("camera_follow", follow_was)
		print("%d failed" % _fails)
		get_tree().quit(1 if _fails > 0 else 0)
		return
	_town = (load("res://scenes/grey/the_divide.tscn") as PackedScene).instantiate()
	add_child(_town)
	while _town.get("cam") == null:
		await get_tree().process_frame
	await _frames(30)
	var shot := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot = a.get_slice("=", 1)
	_town.set("folk", null)   # no arrival scene holding him still
	if shot == "":
		await _sprint()
		await _follow()
		await _cave()
	await _xray(shot)
	GameSettings.set_value("camera_follow", follow_was)
	print("%d failed" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


## Walks him back and forth on the spot he started, and times it.
func _pace(seconds: float) -> float:
	var far := 0.0
	var was: Vector3 = _town.pip.position
	var back := false
	for i in int(seconds * 60.0):
		if i % 30 == 29:
			back = not back
			Input.action_release("move_up" if back else "move_down")
		Input.action_press("move_down" if back else "move_up")
		await get_tree().physics_frame
		far += Vector2(_town.pip.position.x - was.x, _town.pip.position.z - was.z).length()
		was = _town.pip.position
	Input.action_release("move_up")
	Input.action_release("move_down")
	return far / seconds


func _sprint() -> void:
	GameSettings.set_value("camera_follow", 0)
	_let_go()
	Sprint.puff = 1.0
	Sprint.blown = false
	var run: float = await _pace(2.0)
	_ok(absf(run - 6.9) < 0.6, "the run is as it was: %.1f m/s" % run)
	Input.action_press("sprint")
	var fast: float = await _pace(2.0)
	_ok(fast > 9.0, "sprinting: %.1f m/s" % fast)
	_ok(Sprint.puff < 0.65 and Sprint.puff > 0.5, "puff after 2 s: %.2f" % Sprint.puff)
	await _pace(3.5)
	var spent: float = await _pace(0.5)
	_ok(spent < 7.5, "run right out with the button still held, he runs: %.1f m/s, blown %s" % [spent, Sprint.blown])
	Input.action_release("sprint")
	await _frames(240)
	_ok(Sprint.puff > 0.99 and not Sprint.blown, "standing 4 s fills him: %.2f" % Sprint.puff)


func _follow() -> void:
	_let_go()
	GameSettings.set_value("camera_follow", 1)
	var help := CamFollow.new()
	var at := Vector3.ZERO
	var yaw := 0.0   # behind a walk towards -z
	for i in 180:
		at.x += 6.9 / 60.0
		yaw = help.turn(yaw, at, 1.0 / 60.0)
	_ok(yaw < -0.6 and yaw > -1.3, "walking across the picture, 3 s brings it round %.0f degrees" % rad_to_deg(-yaw))
	var last := -yaw
	for level: int in [2, 3]:
		GameSettings.set_value("camera_follow", level)
		var keener := CamFollow.new()
		var from := Vector3.ZERO
		var round_by := 0.0
		for i in 60:
			from.x += 6.9 / 60.0
			round_by = keener.turn(round_by, from, 1.0 / 60.0)
		var full := round_by
		for i in 120:
			from.x += 6.9 / 60.0
			full = keener.turn(full, from, 1.0 / 60.0)
		_ok(-full > last and -round_by > 0.3, "%s: %.0f degrees in 1 s, %.0f in 3 s" % [GameSettings.FOLLOW_NAMES[level], rad_to_deg(-round_by), rad_to_deg(-full)])
		last = -full
	GameSettings.set_value("camera_follow", 1)
	help.looked()
	var was := yaw
	for i in 120:
		at.x += 6.9 / 60.0
		yaw = help.turn(yaw, at, 1.0 / 60.0)
	_ok(yaw == was, "after a look about, it stays put")
	for i in 120:
		yaw = help.turn(yaw, at, 1.0 / 60.0)
	_ok(yaw == was, "standing still, it stays put")
	for i in 180:
		at.z += 6.9 / 60.0
		yaw = help.turn(yaw if i > 0 else 0.0, at, 1.0 / 60.0)
	_ok(absf(yaw) < 0.01, "walking at the camera, it stays put: %.2f" % yaw)
	GameSettings.set_value("camera_follow", 0)
	for i in 180:
		at.x += 6.9 / 60.0
		yaw = help.turn(yaw, at, 1.0 / 60.0)
	_ok(absf(yaw) < 0.01, "switched off, it stays put")


## Runs him through every cave while the camera is swung about, counting the frames it is in the rock.
func _cave() -> void:
	_let_go()
	_town.set_physics_process(false)
	for rock in _town.ground.rocks:
		if rock.cave.is_empty():
			continue
		var line: PackedVector2Array = rock.cave["line"]
		var bad := 0
		var n := 0
		for swing: float in [0.0, 1.0, -1.0, 2.0]:
			_town.put_pip(line[0], rock.cave["floor"][0] + 1.0)
			_town.set("_yaw", atan2(line[0].x - line[1].x, line[0].y - line[1].y))
			var i := 1
			for f in 2400:
				var here := Vector2(_town.pip.position.x, _town.pip.position.z)
				if here.distance_to(line[i]) < 1.0:
					i += 1
					if i >= line.size():
						break
				_town.pip.walk(line[i] - here, 10.0, 1.0 / 60.0)
				_town.set("_yaw", _town.get("_yaw") + swing * sin(f * 0.05) * 0.04)
				await get_tree().process_frame
				n += 1
				if _town.call("_in_rock", rock, _town.cam.position):
					bad += 1
					if bad % 3 == 1:
						var c: Vector3 = _town.cam.position
						var h: Vector2 = rock.hollow(Vector2(c.x, c.z))
						var p: Vector3 = _town.pip.position
						print("  i=%d cam hollow %.2f over floor %.2f inside %.2f dist %.2f pip hollow %.2f inside %.2f cave %s" % [i, h.x, c.y - h.y, rock.inside(Vector2(c.x, c.z)), _town.get("_dist"), rock.hollow(Vector2(p.x, p.z)).x, rock.inside(Vector2(p.x, p.z)), _town.call("_cave_round") != null])
		_ok(bad == 0, "the cave under %s: camera in the rock on %d of %d frames" % [rock.name, bad, n])
	_town.set_physics_process(true)


func _xray(shot: String) -> void:
	var on := 0
	for mi: MeshInstance3D in _town.pip.find_children("*", "MeshInstance3D", true, false):
		on += 1 if mi.material_overlay != null else 0
	_ok(on > 0, "the see-through shape is on %d of Pip's meshes" % on)
	_town.set("folk", null)   # no arrival scene holding him still
	if shot == "":
		return
	_town.set_physics_process(false)
	_town.set_process(false)
	var cam := Camera3D.new()   # its own, so nothing in the town moves it
	cam.fov = 46.0
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cam)
	cam.make_current()
	var at: Vector3 = _town.pip.global_position + Vector3.UP * 0.6
	var wall := MeshInstance3D.new()
	wall.mesh = BoxMesh.new()
	(wall.mesh as BoxMesh).size = Vector3(1.6, 2.4, 0.2)
	wall.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(wall)
	await _frames(300)   # The Divide moves him on arrival
	at = _town.pip.global_position + Vector3.UP * 0.6
	for side in ["clear", "half", "hidden"]:
		cam.global_position = at + Vector3(0, 1.4, 5.0)
		cam.look_at(at, Vector3.UP)
		wall.visible = side != "clear"
		wall.global_position = at + Vector3(0.8 if side == "half" else 0.0, 0.3, 2.0)
		await _frames(20)
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.get_region(Rect2i(img.get_width() / 2 - 200, img.get_height() / 2 - 200, 400, 400)).save_png("%s/%s.png" % [shot, side])


## The places before The Divide play as they did (the user, 28 Dec 2026): none of this reaches Wickwater.
func _wickwater() -> void:
	var w: Node3D = (load("res://scenes/wickwater_3d.tscn") as PackedScene).instantiate()
	add_child(w)
	while w.get("_pip") == null:
		await get_tree().process_frame
	await _frames(120)
	w.set_physics_process(false)
	var pip: Node3D = w.get("_pip")
	w.set("_run", true)
	Input.action_press("sprint")
	var far := 0.0
	for i in 120:
		var was := pip.position
		w.call("_step_pip", Vector2(-1, 0) if i / 30 % 2 == 1 else Vector2(1, 0), 1.0 / 60.0)
		far += Vector2(pip.position.x - was.x, pip.position.z - was.z).length()
		await get_tree().process_frame
	Input.action_release("sprint")
	_ok(far / 2.0 > 1.0 and far / 2.0 < 7.5, "Wickwater: the button does nothing, he runs at %.1f m/s" % (far / 2.0))
	var on := 0
	for mi: MeshInstance3D in pip.find_children("*", "MeshInstance3D", true, false):
		on += 1 if mi.material_overlay != null else 0
	_ok(on == 0, "no see-through shape on him there")
