extends Node
## THE-227: Pip runs a fixed route through Wickwater while the camera turns; every frame is timed.
## Lap 1 is a cold first visit (chunks and cover still loading), lap 2 the same ground again.
## godot --path . --resolution 1920x1080 res://scratch/groundcover/cover_run.tscn -- --no-crash-log --nocap --quality=medium --cover=full|now20|off|nobuild

var _w: Node
var _args := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=")
		_args[p[0]] = p[1] if p.size() > 1 else "1"
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_w = (load("res://scenes/wickwater_3d.tscn") as PackedScene).instantiate()
	add_child(_w)
	_run.call_deferred()


func _run() -> void:
	var mode := String(_args.get("cover", "full"))
	_w.set("debug_frozen", true)
	if _w.has_method("_skip_story_triggers"):
		_w.call("_skip_story_triggers")
	_w.set("cover_density", {"now20": 0.2, "half": 0.5}.get(mode, 1.0))
	var holder: Node3D = _w.get("_tuft_holder")
	holder.visible = mode != "off" and mode != "nobuild"
	if mode == "nobuild":
		(_w.get("_tuft_pending") as Array).clear()
	await get_tree().create_timer(8.0).timeout
	var sq: Dictionary = _w.get("squares")
	var start: Vector2 = _w.get("start_spot")
	var route: Array[Vector2] = [start, Vector2(-80, 222), Vector2(-42, 200), Vector2(-30, 160), Vector2(-60, 200), Vector2(-100, 240), start]
	for lap in 2:
		await _lap(route, "%s lap%d" % [mode, lap + 1])
	get_tree().quit()


func _lap(route: Array[Vector2], label: String) -> void:
	var pip: Node3D = _w.get("_pip")
	var speed: float = 3.45 * float(_w.get("speed_scale"))
	var ms: Array[float] = []
	var gpu := 0.0
	var hitch := {"cover": 0, "chunk": 0, "neither": 0}
	var leg := 0
	var at := route[0]
	var yaw := 0.0
	var t := 0.0
	var last := Time.get_ticks_usec()
	var rid := get_viewport().get_viewport_rid()
	while leg < route.size() - 1:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var dt := (now - last) / 1000000.0
		last = now
		ms.append(dt * 1000.0)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		var chunk := bool(_w.get("_building")) or not (_w.get("_queue") as Array).is_empty()
		var cover := not (_w.get("_tuft_job") as Dictionary).is_empty()
		if dt > 0.0334:
			if chunk:
				hitch["chunk"] += 1
			elif cover:
				hitch["cover"] += 1
			else:
				hitch["neither"] += 1
		t += dt
		var step := speed * minf(dt, 0.1)
		at = at.move_toward(route[leg + 1], step)
		if at.distance_to(route[leg + 1]) < 0.01:
			leg += 1
		pip.position = Vector3(at.x, _w.call("_ground_y", at.x, at.y), at.y)
		# the camera sweeps round and back, as when he looks about on the run
		yaw = wrapf(yaw + 1.2 * minf(dt, 0.1), -PI, PI)
		_w.set("_cam_yaw", yaw)
	var sorted := ms.duplicate()
	sorted.sort()
	var n := sorted.size()
	var sum := 0.0
	var over50 := 0
	for v: float in sorted:
		sum += v
		if v > 50.0:
			over50 += 1
	var low := 0.0
	var k := maxi(1, n / 100)
	for i in k:
		low += sorted[n - 1 - i]
	print("R %s | %.0f s | avg %.2f ms (%.0f fps) | p95 %.1f | 1%%low %.1f ms (%.0f fps) | worst %.0f | >33ms %d >50ms %d | gpu %.2f ms | hitches %s" % [label, t, sum / n, 1000.0 * n / sum, sorted[int(n * 0.95)], low / k, 1000.0 * k / low, sorted[n - 1], hitch["cover"] + hitch["chunk"] + hitch["neither"], over50, gpu / n, hitch])
