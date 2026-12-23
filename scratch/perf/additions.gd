extends Node
## What each node's own _process costs on a walk through Wickwater, average and worst, timed directly (THE-314, second pass).
## Nothing is subtracted, so it is steadier than who_costs.gd for small costs. Headless.
##   godot --headless --path . res://scratch/perf/additions.tscn -- --nocap --no-crash-log [--light=night]

const ROUTE: Array[Vector2] = [Vector2(0, 40), Vector2(0, 110), Vector2(-42, 200), Vector2(-60, 200), Vector2(40, 190), Vector2(120, 90)]
var _w: Node
var _sum := {}
var _worst := {}
var _over := {}   # frames in which it took over 2 ms
var _nodes: Array[Node] = []


func _ready() -> void:
	process_priority = 1000
	Engine.max_fps = 60
	_w = (load("res://scenes/wickwater_3d.tscn") as PackedScene).instantiate()
	add_child(_w)
	_run.call_deferred()


func _run() -> void:
	_w.set("debug_frozen", true)
	_w.call("_skip_story_triggers")
	var light := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--light="):
			light = a.get_slice("=", 1)
	if light != "":
		_w.call("_apply_light", light)
	var pip: Node3D = _w.get("_pip")
	pip.position = Vector3(ROUTE[0].x, 0, ROUTE[0].y)
	await get_tree().create_timer(8.0).timeout
	for n: Node in _w.find_children("*", "", true, false):
		if n.get_script() != null and n.is_processing() and n.has_method("_process"):
			_nodes.append(n)
			n.set_process(false)
	var at := ROUTE[0]
	var leg := 1
	var t := 0.0
	var frames := 0
	while leg < ROUTE.size() and t < 40.0:
		await get_tree().process_frame
		var d := minf(get_process_delta_time(), 0.1)
		t += d
		frames += 1
		for n in _nodes:
			if not is_instance_valid(n) or not n.can_process():
				continue
			var key := (n.get_script() as Script).resource_path.get_file()
			var t0 := Time.get_ticks_usec()
			n.call("_process", d)
			var us := Time.get_ticks_usec() - t0
			_sum[key] = int(_sum.get(key, 0)) + us
			_worst[key] = maxi(_worst.get(key, 0), us)
			if us > 2000:
				_over[key] = int(_over.get(key, 0)) + 1
		at = at.move_toward(ROUTE[leg], 8.0 * d)
		if at.distance_to(ROUTE[leg]) < 0.05:
			leg += 1
		pip.position = Vector3(at.x, _w.call("_ground_y", at.x, at.y), at.y)
	var keys := _sum.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return _sum[a] > _sum[b])
	print("WALKED %d frames, light %s, turfs %d" % [frames, _w.call("light_now"), (_w.get("turfs") as Array).size()])
	for k: String in keys:
		print("NODE %-26s mean %.3f ms  worst %.1f ms  over 2 ms: %d" % [k, _sum[k] / 1000.0 / frames, _worst[k] / 1000.0, _over.get(k, 0)])
	get_tree().quit()
