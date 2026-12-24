extends "res://scripts/wickwater_3d.gd"
## A picture of each village sign where it stands, Pip in front of it (scripts/village_sign.gd), and of the hello snap hedgehog.
##   xvfb-run -a godot --fixed-fps 10 --resolution 960x540 --path . res://scratch/village_signs/look.tscn -- --out=<dir> [--only=prices,tree]


func _run_flags(_args: PackedStringArray) -> void:
	_go.call_deferred()


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _go() -> void:
	var out := _arg_value("--out=")
	RenderingServer.render_loop_enabled = false
	DirAccess.make_dir_recursive_absolute(out)
	_skip_story_triggers()
	GameState.set_flag("lm_welcomed")
	GameState.set_flag(FireflyFollower.FLAG)
	for only: String in _arg_value("--only=").split(","):
		var at := Vector2.INF
		var square := ""
		var yaw := 0.0
		if only == "snap":
			at = Vector2(6.5, -91.5)
			square = "E"
		else:
			for s: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string("res://data/districts/wickwater.json")) as Dictionary)["squares"]:
				for p: Dictionary in s["place"]:
					if p.get("sign", "") == only:
						at = Vector2(s["c"][0], s["c"][1]) + Vector2(p["at"][0], p["at"][1])
						yaw = deg_to_rad(float(p.get("yaw", 0.0)))
						square = s["id"]
		var front := at + Vector2(sin(yaw), cos(yaw)) * 3.0
		_pip.position = Vector3(front.x, _ground_y(front.x, front.y), front.y)
		_check(await _wait_ready([square] as Array[String], 60.0), "%s: %s is built" % [only, square])
		_check(_free(front), "%s: he can stand before it" % only)
		_pip.rotation.y = yaw + PI
		stream_frozen = true
		await _secs(0.3)
		var cam := Camera3D.new()
		add_child(cam)
		var y := _ground_y(at.x, at.y)
		cam.fov = 48.0
		var side := Vector2(cos(yaw), -sin(yaw))
		var from := at + Vector2(sin(yaw), cos(yaw)) * 5.0 + side * 1.6
		cam.look_at_from_position(Vector3(from.x, y + 1.9, from.y), Vector3(at.x, y + 1.05, at.y))
		cam.make_current()
		await _secs(0.2)
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, only])
		cam.queue_free()
		stream_frozen = false
	get_tree().quit()
