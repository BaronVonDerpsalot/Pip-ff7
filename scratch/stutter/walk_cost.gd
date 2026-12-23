extends Node
## THE-266: Pip runs through Wickwater and farts now and then; prints every frame whose scripts ran long, and what was
## going on. Headless, so it shows script stalls only, not drawing.
## godot --headless --path . res://scratch/stutter/walk_cost.tscn -- --no-crash-log

const LONG := 30.0
const ROUTE: Array[Vector2] = [Vector2(0, 40), Vector2(0, 110), Vector2(-42, 200), Vector2(-60, 200), Vector2(40, 190), Vector2(120, 90)]
var _w: Node


func _ready() -> void:
	Engine.max_fps = 60
	_w = (load("res://scenes/wickwater_3d.tscn") as PackedScene).instantiate()
	add_child(_w)
	_run.call_deferred()


func _run() -> void:
	_w.set("debug_frozen", true)
	if _w.has_method("_skip_story_triggers"):
		_w.call("_skip_story_triggers")
	var pip: Node3D = _w.get("_pip")
	pip.position = Vector3(ROUTE[0].x, 0, ROUTE[0].y)
	await get_tree().create_timer(12.0).timeout
	var at := ROUTE[0]
	var leg := 1
	var t := 0.0
	var fart_in := 3.0
	var last := Time.get_ticks_usec()
	var frames := 0
	var long: Array[String] = []
	var since_fart := 99.0
	var pt: Dictionary = _w.get("PT") if _w.get("PT") != null else {}
	var before := {}
	while leg < ROUTE.size() and t < 45.0:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		frames += 1
		t += ms / 1000.0
		since_fart += ms / 1000.0
		if ms > LONG:
			var cost := ""
			for k: String in pt:   # filled only while scratch/perf/split.py's marks are in
				if int(pt[k]) - int(before.get(k, 0)) > 1500:
					cost += " %s=%.1f" % [k, (int(pt[k]) - int(before.get(k, 0))) / 1000.0]
			long.append("%.1fs %.0fms fart%+.1f queue%d building:%s cover:%s jam:%s at %s%s" % [t, ms, since_fart, (_w.get("_queue") as Array).size(), _w.get("_building"),
					not (_w.get("_tuft_job") as Dictionary).is_empty(), not (_w.get("_jam_job") as Dictionary).is_empty() if "_jam_job" in _w else "-", at, cost])
		before = pt.duplicate()
		fart_in -= ms / 1000.0
		if fart_in <= 0.0:
			fart_in = 5.0
			since_fart = 0.0
			_w.call("let_fart")
		at = at.move_toward(ROUTE[leg], 8.0 * minf(ms / 1000.0, 0.1))
		if at.distance_to(ROUTE[leg]) < 0.05:
			leg += 1
		pip.position = Vector3(at.x, _w.call("_ground_y", at.x, at.y), at.y)
	print("WALK %d frames in %.0f s, %d over %.0f ms" % [frames, t, long.size(), LONG])
	for l in long:
		print("LONG ", l)
	get_tree().quit()
