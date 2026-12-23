extends Node
## Where the district's own frame goes, call by call, and the long frames while standing still or walking (THE-314).
##   python3 scratch/perf/split.py on
##   godot --headless --path . res://scratch/perf/split.tscn -- --nocap --no-crash-log --at=OC.c [--walk]
##   python3 scratch/perf/split.py off

func _ready() -> void:
	var w := (load("res://scenes/wickwater_3d.tscn") as PackedScene).instantiate()
	add_child(w)
	_run.call_deferred(w)


func _run(w: Node) -> void:
	var id := "OC.c"
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--at="):
			id = a.get_slice("=", 1)
	w.set("debug_frozen", true)
	w.call("_skip_story_triggers")
	var pip: Node3D = w.get("_pip")
	var sq: Dictionary = w.get("squares")[id]
	var c: Vector2 = sq["c"] + Vector2(0, float(sq["r"]) * 0.55)
	pip.position = Vector3(c.x, w.call("_ground_y", c.x, c.y), c.y)
	w.set("_cam_focus", Vector3.INF)
	var quiet := 0
	while quiet < 120:
		await get_tree().process_frame
		quiet = 0 if w.get("_building") or not (w.get("_queue") as Array).is_empty() or not w.call("ground_cover_ready", c) or not w.get("_preloaded") else quiet + 1
	var pt: Variant = w.get_script().get_base_script().get("PT") if w.get_script().get_base_script() != null else null
	if pt == null:
		pt = w.get("PT")
	if pt != null:
		(pt as Dictionary).clear()
	var ms: Array[float] = []
	var last := _cpu_ns()
	for i in 600:
		await get_tree().process_frame
		var now := _cpu_ns()
		ms.append((now - last) / 1000000.0)
		last = now
	var line := ""
	for i in ms.size():
		if ms[i] > 12.0:
			line += " %d:%.0f" % [i, ms[i]]
	var total := 0.0
	for m in ms:
		total += m
	ms.sort()
	print("FRAME %s mean %.2f median %.2f p95 %.2f p99 %.2f max %.2f ms of main-thread time" % [id, total / 600.0, ms[300], ms[570], ms[594], ms[599]])
	print("LONG frames", line)
	if pt != null:
		var keys := (pt as Dictionary).keys()
		keys.sort_custom(func(a: String, b: String) -> bool: return pt[a] > pt[b])
		for k: String in keys:
			print("SPLIT %-28s %.3f ms a frame" % [k, pt[k] / 600000.0])
	get_tree().quit()


func _cpu_ns() -> int:
	return int(FileAccess.open("/proc/self/task/%d/schedstat" % OS.get_process_id(), FileAccess.READ).get_line().get_slice(" ", 0))
