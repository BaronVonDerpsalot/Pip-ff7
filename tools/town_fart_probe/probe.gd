extends "res://scripts/wickwater_3d.gd"
## Holding the fart button in the 3D town (TownFart): do a tap, a short hold and a long one give the three sizes, and does a scene end it?
##   godot --headless --fixed-fps 30 --path . res://tools/town_fart_probe/probe.tscn
##   xvfb-run -a godot --fixed-fps 10 --resolution 960x540 --path . res://tools/town_fart_probe/probe.tscn -- --out=<dir>    (pictures)

var _out := ""


func _run_flags(_args: PackedStringArray) -> void:
	_go.call_deferred()


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _snap(name_: String) -> void:
	if _out != "":
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name_])


func _go() -> void:
	_out = _arg_value("--out=")
	if _out != "":
		RenderingServer.render_loop_enabled = false
		DirAccess.make_dir_recursive_absolute(_out)
	_skip_story_triggers()
	GameState.set_flag("lm_welcomed")
	GameState.set_flag(FireflyFollower.FLAG)
	_pip.position = Vector3(5.5, _ground_y(5.5, 5.5), 5.5)
	_check(await _wait_ready(["A"] as Array[String], 100.0), "the Market Square is built")
	await _secs(1.0)
	var parts := {}
	for part: Node in _pip.get_children():
		if part is Node3D:
			parts[part] = (part as Node3D).position
	for want: Array in [["tap", 0.05, 1.0], ["blast", 0.8, 1.5], ["mega", 1.5, 2.2]]:
		var before := farts_let
		Input.action_press("fart")
		await _secs(want[1])
		_snap("%s_held" % want[0])
		_check(farts_let == before, "%s: nothing while it is held" % want[0])
		Input.action_release("fart")
		await _secs(0.2)
		_check(farts_let == before + 1 and is_equal_approx(fart_size, want[2]), "%s: one fart, size %.1f" % [want[0], fart_size])
		_check(parts.keys().all(func(p: Node3D) -> bool: return p.position.distance_to(parts[p]) < 0.2), "%s: he is back in one piece" % want[0])
		RenderingServer.render_loop_enabled = true   # the cloud works itself out as it is drawn
		await _secs(1.1)
		_snap("%s_out" % want[0])
		RenderingServer.render_loop_enabled = _out == ""
		await _secs(3.0)
	var let := farts_let
	Input.action_press("fart")
	await _secs(0.6)
	_story.busy = true
	await _secs(0.2)
	_check(not _town_fart.charging, "a scene ends the hold")
	Input.action_release("fart")
	await _secs(0.2)
	_story.busy = false
	await _secs(0.3)
	_check(farts_let == let, "and nothing comes of it")
	get_tree().quit()
