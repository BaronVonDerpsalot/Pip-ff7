extends "res://scripts/wickwater_3d.gd"
## The statue in Hall Square (THE-308): does he keep still while he's looked at, move when he isn't, and own up over lunch?
##   godot --headless --fixed-fps 30 --path . res://tools/statue_probe/probe.tscn
##   xvfb-run -a godot --fixed-fps 10 --resolution 960x540 --path . res://tools/statue_probe/probe.tscn -- --out=<dir>    (pictures)

var _out := ""
var _statue: ShyStatue


func _run_flags(_args: PackedStringArray) -> void:
	_go.call_deferred()


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _snap(name_: String) -> void:
	if _out != "":
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name_])


## Stands Pip in front of him, or walks him off across the square with the camera behind.
func _look_at_him(yes: bool) -> void:
	var c: Vector2 = squares["CH.c"]["c"]
	var him := Vector2(_statue.global_position.x, _statue.global_position.z)
	var out := (c - him).normalized()
	var at := him + out * (3.6 if yes else 23.0)
	_pip.position = Vector3(at.x, _ground_y(at.x, at.y), at.y)
	_cam_yaw = atan2(out.x, out.y) + (0.0 if yes else PI)
	_pip.rotation.y = _cam_yaw + PI
	_cam_focus = Vector3.INF


## A picture from close by, out in front of him.
func _close(name_: String) -> void:
	if _out == "":
		return
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 40.0
	cam.look_at_from_position(_statue.to_global(Vector3(1.2, 1.7, 5.2)), _statue.to_global(Vector3(0.0, 1.6, 0.0)))
	cam.make_current()
	await get_tree().process_frame
	_snap(name_)
	_cam.make_current()
	cam.queue_free()


func _through(label: String, shots: Array = []) -> String:
	while not _story.can_talk():
		await _secs(0.1)
	_story.talk(ShyStatue.ID)
	var n := 0
	var said := ""
	while _story.busy and n < 60:
		await _secs(0.3)
		var found := get_tree().root.find_children("*", "DialogueBox", true, false)
		if found.is_empty():
			continue
		var box := found[0] as DialogueBox
		if n == 0:
			for i in 30:
				said += box.text_at(i) if i < box._lines.size() else ""
		if n in shots:
			await _secs(1.2)
			_snap("%s_%02d" % [label, n])
		n += 1
		box._shown = 9999.0
		box._text.visible_characters = -1
		if box._choices.is_empty():
			box._next()
		else:
			box._take_choice()
	await _secs(0.3)
	return said


func _go() -> void:
	_out = _arg_value("--out=")
	if _out != "":
		RenderingServer.render_loop_enabled = false
		DirAccess.make_dir_recursive_absolute(_out)
	_skip_story_triggers()
	GameState.set_flag("lm_welcomed")
	var c: Vector2 = squares["CH.c"]["c"]
	_pip.position = Vector3(c.x, _ground_y(c.x, c.y), c.y)
	_check(await _wait_ready(["CH.c"] as Array[String], 100.0), "Hall Square is built")
	var stand := npc_stand(ShyStatue.ID)
	_check(stand != Vector3.INF, "with a statue")
	if stand == Vector3.INF:
		get_tree().quit()
		return
	_statue = npc_entry(ShyStatue.ID)["talker"]
	_look_at_him(true)
	await _secs(1.5)
	_check(_statue.in_view() and ShyStatue.step() == 0, "he's in view, pointing")
	await _secs(6.0)
	_check(ShyStatue.step() == 0, "and never moves while he is")
	await _close("step_0")
	_snap("wide_0")
	for i in range(1, ShyStatue.LUNCH + 1):
		_look_at_him(false)
		await _secs(0.4)
		_check(not _statue.in_view(), "out of view (%d)" % i)
		await _secs(1.6)
		_check(ShyStatue.step() == i, "he has moved on (%s)" % ShyStatue.STEPS[i][0])
		await _secs(3.0)
		_check(ShyStatue.step() == i, "and only the once")
		_look_at_him(true)
		await _secs(0.9)
		if i == ShyStatue.LUNCH:
			_check(not _statue.frozen, "he's caught chewing")
			await _close("chewing")
		await _secs(1.4)
		_check(_statue.frozen and ShyStatue.step() == i, "still again")
		await _close("step_%d" % i)
	_pip.position = Vector3(stand.x, _ground_y(stand.x, stand.z), stand.z)
	await _secs(0.6)
	_check(_fixed_in_way(Vector2(stand.x, stand.z)) == "" and _story_npc_near() == ShyStatue.ID, "Pip can stand at him and Talk is for him (%s)" % _story_npc_near())
	_check((await _through("lunch", [1, 8, 9])).contains("sandwich"), "they have it out")
	_check(ShyStatue.met(), "and he owns up")
	_check((await _through("after", [0])).contains("Is anyone looking"), "after that he talks out of the side of his mouth")
	for i in 3:
		_look_at_him(false)
		await _secs(2.0)
		_look_at_him(true)
		await _secs(1.0)
		await _close("rest_%d" % i)
	_check(ShyStatue.step() == 3, "and still only rests when nobody's looking (%d)" % ShyStatue.step())
	get_tree().quit()
