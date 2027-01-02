extends "res://scripts/towns/the_divide.gd"
## Plays the joining in with real presses, and keeps a few pictures.  xvfb-run ... --fixed-fps 30 scratch/nebula_divide/play.tscn -- --out=<dir> [--night]
var _bad_ := 0


func _raise() -> void:
	RenderingServer.render_loop_enabled = false
	await super()
	_go.call_deferred()


func _wait(secs: float) -> void:
	for i in int(secs * 60.0):
		await get_tree().physics_frame


func _press(action: String, secs := 0.1) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	await _wait(secs)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await _wait(0.1)


func _snap(out: String, called: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, called])
	RenderingServer.render_loop_enabled = false


func _say(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])


func _go() -> void:
	var out := "/tmp/play"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	folk._arrived = true
	folk.heard["dv_arrive_sight"] = 1
	if OS.get_cmdline_user_args().has("--night"):
		TownDusk.of(self).turn("night")
	put_pip(Vector2(164.9, 121.3))
	pip.look.rotation.y = -2.4
	_yaw = 0.6
	await _wait(1.5)
	_say(_offer(_near()) == "talk", "Talk is offered by the pool: %s" % _hint.text)
	await _snap(out, "1_before")
	await _press("talk")
	await _wait(1.0)
	_say(folk.talking, "they talk")
	await _snap(out, "2_talk")
	for i in 24:
		if folk.splashers.joined:
			break
		await _press("talk")
		await _wait(0.25)
	_say(folk.splashers.joined, "the first choice has him in")
	await _wait(1.6)
	var top := 0.0
	for j in 3:
		await _press("talk")
		for i in 24:
			await get_tree().physics_frame
			top = maxf(top, pip.look.position.y)
		if j == 1:
			await _snap(out, "3_jump")
		await _wait(0.5)
	_say(folk.splashers.jumps >= 3 and top > 0.4, "he jumps when Talk is pressed: %d, %.2f m up" % [folk.splashers.jumps, top])
	_say(ground.nebula_at(Vector2(pip.position.x, pip.position.z)) > 1.0, "in the pool")
	await _wait(0.9)
	await _snap(out, "4_copy")
	await _press("move_right", 0.3)
	await _wait(3.5)
	_say(not folk.splashers.joined and folk.heard.has("dv_splashers_out"), "a step has him out, with a word about his feet")
	await _snap(out, "5_out")
	for i in 20:
		if not folk.talking:
			break
		await _press("talk")
		await _wait(0.25)
	_say(not folk.talking and pip.look.position.y < 0.05 and folk.view.is_empty(), "and he has himself back")
	var was := pip.position
	await _press("move_right", 0.8)
	_say(pip.position.distance_to(was) > 0.8, "he walks off")
	put_pip(Vector2(29.5, 172.5))
	_yaw = -0.5
	await _wait(1.5)
	await _snap(out, "6_quiet")
	get_tree().quit()
