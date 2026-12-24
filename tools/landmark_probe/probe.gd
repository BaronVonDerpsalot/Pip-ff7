extends "res://scripts/wickwater_3d.gd"
## The districts' landmarks (THE-321): is each one up, does it leave the roads open, what does it do on Low, and what does it cost in
## draw calls?
##   godot --headless --path . res://tools/landmark_probe/probe.tscn
##   xvfb-run -a godot --rendering-method gl_compatibility --resolution 960x540 --path . res://tools/landmark_probe/probe.tscn -- --out=<dir>
## With --out it takes each view without and with the landmark (`<view>_before.jpg`, `<view>.jpg`) and prints its draw calls both ways.
## --views=street,inside picks some.

## [where Pip stands, what he looks at, light, picture quality]
const VIEWS := {
	"crossing": [Vector2(235.5, 222), Vector2(241.15, 175.34), "day", Quality.Tier.MAX],
	"street": [Vector2(237.6, 205), Vector2(241.15, 175.34), "day", Quality.Tier.MAX],
	"inside": [Vector2(240.6, 180.5), Vector2(241.15, 175.34), "day", Quality.Tier.MAX],
	"road": [Vector2(244.3, 151), Vector2(241.15, 175.34), "day", Quality.Tier.MAX],
	"corner": [Vector2(218, 182.4), Vector2(241.15, 175.34), "day", Quality.Tier.MAX],
	"street_night": [Vector2(237.6, 205), Vector2(241.15, 175.34), "night", Quality.Tier.MAX],
	"street_low": [Vector2(237.6, 205), Vector2(241.15, 175.34), "day", Quality.Tier.LOW],
	"market": [Vector2(0, 13), Vector2(6, -14), "day", Quality.Tier.MAX],
	"market_near": [Vector2(4, -3), Vector2(9.3, -11), "day", Quality.Tier.MAX],
	"market_night": [Vector2(0, 13), Vector2(6, -14), "night", Quality.Tier.MAX],
	"market_low": [Vector2(0, 13), Vector2(6, -14), "night", Quality.Tier.LOW],
	"green": [Vector2(254, -2), Vector2(280.2, -17.5), "day", Quality.Tier.MAX],
	"green_near": [Vector2(270, -12), Vector2(280.2, -17.5), "day", Quality.Tier.MAX],
	"green_low": [Vector2(254, -2), Vector2(280.2, -17.5), "day", Quality.Tier.LOW],
	"organ": [Vector2(8, 184), Vector2(-9, 204), "day", Quality.Tier.MAX],
	"organ_west": [Vector2(9, 196), Vector2(-10, 186), "day", Quality.Tier.MAX],
	"organ_low": [Vector2(8, 184), Vector2(-9, 204), "day", Quality.Tier.LOW],
	"hall": [Vector2(0, -214), Vector2(0, -240), "day", Quality.Tier.MAX],
	"hall_road": [Vector2(0, -190), Vector2(0, -222), "day", Quality.Tier.MAX],
	"hall_west": [Vector2(2, -222), Vector2(-20, -222), "day", Quality.Tier.MAX],
	"hall_low": [Vector2(0, -190), Vector2(0, -222), "day", Quality.Tier.LOW],
}
## The squares with a landmark, and how many each should have at least.
const SQUARES := {"RR.d1": 1, "A": 1, "BG.c": 1, "OC.c": 2, "CH.c": 1}

var _out := ""


func _run_flags(_args: PackedStringArray) -> void:
	_go.call_deferred()


func _go() -> void:
	_out = _arg_value("--out=")
	slice_ms = 60.0   # nobody is playing: build as fast as it can
	if _out != "":
		RenderingServer.render_loop_enabled = false
		DirAccess.make_dir_recursive_absolute(_out)
	_skip_story_triggers()
	GameState.set_flag("lm_welcomed")
	GameState.set_flag(FireflyFollower.FLAG)
	var views: Array = VIEWS.keys()
	if _arg_value("--views=") != "":
		views = _arg_value("--views=").split(",")
	for v: String in views:
		await _look_from(v)
	if _out == "":
		for id: String in SQUARES:
			await _stand(squares[id]["c"])
			_square_ok(id)
	print("LANDMARK PROBE %s" % ("PASS" if _fails.is_empty() else "FAIL"))
	get_tree().quit(0 if _fails.is_empty() else 1)


## It is up, and every road out of the square stays open. Measured from what the landmark blocks, not with `_free`: a villager
## strolling past is no fault of the landmark.
func _square_ok(id: String) -> void:
	var c: Vector2 = squares[id]["c"]
	var here: Array[Landmark] = []
	for l: Landmark in get_tree().get_nodes_in_group(Landmark.GROUP):
		if Vector2(l.global_position.x, l.global_position.z).distance_to(c) < float(squares[id]["r"]) + 2.0:
			here.append(l)
			print("  %s: %s at %.1f, %.1f from the middle" % [id, (l.get_script() as Script).resource_path.get_file(), l.global_position.x - c.x, l.global_position.z - c.y])
	_check(here.size() >= int(SQUARES[id]), "%s has its landmark" % id)
	for angle: float in _exit_angles(id):
		var road := Vector2.from_angle(angle)
		var gap := INF
		for l in here:
			for s: Vector3 in l.solids():
				var at := l.global_transform * Vector3(s.x, 0, s.y)
				var p := Vector2(at.x, at.z) - c
				if p.dot(road) > 0.0:
					gap = minf(gap, absf(p.cross(road)) - s.z)
		_check(gap > 1.5, "%s, the road at %d degrees is open (%.1f m)" % [id, roundi(rad_to_deg(road.angle())), gap])
	if id == "RR.d1":
		for who: String in ["post_runner_3", "bunting_3"]:
			var stand := npc_stand(who)
			_check(stand != Vector3.INF and _free(Vector2(stand.x, stand.z)), "%s can be reached" % who)


func _stand(p: Vector2) -> void:
	_pip.position = Vector3(p.x, _ground_y(p.x, p.y), p.y)
	_update_stream(true)
	await get_tree().process_frame
	await _wait_ready(_ids_near(p), 200.0)


func _look_from(v: String) -> void:
	var p: Vector2 = VIEWS[v][0]
	Quality.tier = VIEWS[v][3]
	Quality.apply()
	await _stand(p)
	var to: Vector2 = VIEWS[v][1]
	_cam_yaw = atan2(p.x - to.x, p.y - to.y)
	_pip.rotation.y = _cam_yaw + PI
	_apply_light(VIEWS[v][2])
	await get_tree().create_timer(6.0 if VIEWS[v][2] == "night" else 2.5).timeout
	if _out == "":
		return
	for layer: CanvasLayer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		layer.visible = layer is TiltShift3D or layer.name == "PaperOverlay"
	var draws := []
	for on: bool in [false, true]:
		for l: Landmark in get_tree().get_nodes_in_group(Landmark.GROUP):
			l.visible = on
		for i in 2:
			RenderingServer.force_draw(false)
		draws.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		get_viewport().get_texture().get_image().save_jpg("%s/%s%s.jpg" % [_out, v, "" if on else "_before"], 0.92)
	print("DRAWS %s: %d without, %d with" % [v, draws[0], draws[1]])
