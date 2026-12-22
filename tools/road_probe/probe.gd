extends "res://scripts/wickwater_3d.gd"
## The roads between Wickwater's districts (THE-252): are they clear to walk, how long are they, and how do they look?
##   godot --headless --path . res://tools/road_probe/probe.tscn -- [--road=<gate_of>]
##   xvfb-run godot --path . res://tools/road_probe/probe.tscn -- --out=<dir> [--road=<gate_of>] [--along=0.1,0.5] [--map]
## Pictures are what the player sees standing on the road, looking along it; `--map` adds the opened map.
## `gate_of` is the road's name in data/districts/wickwater.json. Works on straight and winding roads alike.

const PIP_ROOM := 0.45     # Pip needs this much free either side of him
const WALK_STEP := 0.5

var _road := "Organ Courtyard:i1~Bandstand Green:c"


func _run_flags(_args: PackedStringArray) -> void:
	if _arg_value("--road=") != "":
		_road = _arg_value("--road=")
	if _arg_value("--out=") != "":
		_pictures.call_deferred()
	else:
		_measure.call_deferred()


## The road's middle line, rim to rim, a point about every WALK_STEP metres.
func _line() -> PackedVector2Array:
	var out := PackedVector2Array()
	for st: Dictionary in streets:
		if String(st.get("gate_of", "")) != _road:
			continue
		var a: Vector2 = st["a"]
		var b: Vector2 = st["b"]
		var n := maxi(int(a.distance_to(b) / WALK_STEP), 1)
		for i in n + 1:
			var t := float(i) / n
			out.append(_wind_point(a, b, _v2(st["wind"]["ta"]), _v2(st["wind"]["tb"]), t) if st.has("wind") else a.lerp(b, t))
	return out


func _measure() -> void:
	if not await _build_all():
		print("FAIL the world did not build in time")
		get_tree().quit(1)
		return
	_refresh_active()
	var line := _line()
	var length := 0.0
	var steepest := 0.0
	for i in range(1, line.size()):
		var d := line[i].distance_to(line[i - 1])
		length += d
		if d > 0.1:
			steepest = maxf(steepest, absf(_ground_y(line[i].x, line[i].y) - _ground_y(line[i - 1].x, line[i - 1].y)) / d)
	print("ROAD %s: %.0f m, %.0f m as the crow flies" % [_road, length, line[0].distance_to(line[-1])])
	# trees, rocks and props near the road; people move aside, so they don't count
	var trees := 0
	var on_road: Array[String] = []
	for id: String in _chunks:
		for bl: Dictionary in _chunks[id]["blockers"]:
			if not bl.has("r") or bl.get("mover", false) or is_equal_approx(float(bl["r"]), 0.4):   # nor signposts, which stand in every road
				continue
			var c: Vector2 = bl["c"]
			var near := INF
			for p in line:
				near = minf(near, p.distance_to(c))
			if near < 30.0 and is_equal_approx(float(bl["r"]), 0.9):
				trees += 1
			if near < float(bl["r"]) + PIP_ROOM + 0.6:
				on_road.append("%s %.0f,%.0f" % [id, c.x, c.y])
	print("TREES within 30 m of the road: %d" % trees)
	_check(on_road.is_empty(), "the middle of the road is clear, with room to spare %s" % ", ".join(on_road))
	_check(steepest < 0.3, "no step or cliff along it (steepest %.2f)" % steepest)
	var signs: Array[String] = []
	for g: Dictionary in world_map.gates:
		if (g["pos"] as Vector2).distance_to(line[0]) < 8.0 or (g["pos"] as Vector2).distance_to(line[-1]) < 8.0:
			signs.append(String(g["text"]))
	print("SIGNS at its ends: ", ", ".join(signs), "; signs on the whole map: ", world_map.gates.size())
	print("PROBE %s" % ("OK" if on_road.is_empty() and steepest < 0.3 else "FAIL"))
	get_tree().quit()


func _pictures() -> void:
	var out := _arg_value("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	_skip_story_triggers()
	GameState.set_flag("lm_welcomed")
	GameState.set_flag("firefly_joined")
	var line := _line()
	slice_ms = 400.0   # a picture run needn't keep a frame rate while it builds
	var along := "0.05,0.25,0.45,0.65,0.85" if _arg_value("--along=") == "" else _arg_value("--along=")
	for part in along.split(","):
		var i := clampi(int(float(part) * line.size()), 0, line.size() - 8)
		var p := line[i]
		var dir := (line[i + 6] - p).normalized()
		_pip.position = Vector3(p.x, _ground_y(p.x, p.y), p.y)
		_cam_yaw = atan2(-dir.x, -dir.y)
		get_viewport().disable_3d = true   # nothing to draw until it stands: ten times quicker on a software renderer
		_update_stream(true)
		await _wait_ready(_ids_near(p), 120.0)
		while not ground_cover_ready(p):
			await get_tree().process_frame
		get_viewport().disable_3d = false
		_cam.position = Vector3.ZERO
		_cam_focus = Vector3.INF
		for k in 8:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("road_%s.png" % part))
		print("SHOT %s at %.0f,%.0f prims %d draws %d" % [part, p.x, p.y, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	if OS.get_cmdline_user_args().has("--map"):
		for d: Dictionary in world_map.districts:
			GameState.set_flag(WorldMapData.seen_flag(d["short"]))
		var view := WorldMapView.new()
		view.data = world_map
		view.size = Vector2(1100, 1100)
		view.px_per_m = 1.25
		var layer := CanvasLayer.new()
		layer.layer = 120
		add_child(layer)
		layer.add_child(view)
		await get_tree().create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("map.png"))
	get_tree().quit()
