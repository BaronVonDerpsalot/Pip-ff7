extends "res://scripts/wickwater_3d.gd"
## Washing Lane's washing (THE-321): is it up, does it leave the way clear, what does it do on Low, and what does it cost in draw calls?
##   godot --headless --path . res://tools/washing_probe/probe.tscn
##   xvfb-run -a godot --rendering-method gl_compatibility --resolution 960x540 --path . res://tools/washing_probe/probe.tscn -- --out=<dir>
## With --out it takes each view (`<view>.jpg`) and prints its draw calls with the washing hidden and shown. --views=street,inside picks some.

## [where Pip stands, what he looks at, light, picture quality]
const VIEWS := {
	"crossing": [Vector2(235.5, 222), Vector2(241.15, 175.34), "day", Quality.Tier.MAX],
	"street": [Vector2(237.6, 205), Vector2(241.15, 175.34), "day", Quality.Tier.MAX],
	"inside": [Vector2(240.6, 180.5), Vector2(241.15, 175.34), "day", Quality.Tier.MAX],
	"road": [Vector2(244.3, 151), Vector2(241.15, 175.34), "day", Quality.Tier.MAX],
	"corner": [Vector2(218, 182.4), Vector2(241.15, 175.34), "day", Quality.Tier.MAX],
	"street_night": [Vector2(237.6, 205), Vector2(241.15, 175.34), "night", Quality.Tier.MAX],
	"street_low": [Vector2(237.6, 205), Vector2(241.15, 175.34), "day", Quality.Tier.LOW],
}
const SQUARE := "RR.d1"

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
	var washing: Node = get_tree().get_first_node_in_group(&"washing_lane")
	_check(washing != null, "the washing is up")
	if washing != null:
		await _stand(squares[SQUARE]["c"])
		_ways_clear()
	print("WASHING PROBE %s" % ("PASS" if _fails.is_empty() else "FAIL"))
	get_tree().quit(0 if _fails.is_empty() else 1)


## The three ways in, and the two story people's spots, stay open.
func _ways_clear() -> void:
	var c: Vector2 = squares[SQUARE]["c"]
	for way: Array in [["the crossing", Vector2(235, 230)], ["the green", Vector2(243.3, 156.22)], ["the corner store", Vector2(204.58, 186.56)]]:
		var dir: Vector2 = ((way[1] as Vector2) - c).normalized()
		var open := true   # measured from what stands there, not _free: a villager strolling past is no fault of the washing
		for solid: Array in [[WashingLane.MASTS.values(), 0.45], [WashingLane.BUNDLES, 0.75], [WashingLane.TUBS, 0.8], [WashingLane.BASKETS, 0.5]]:
			for at: Vector2 in solid[0]:
				open = open and (at.dot(dir) < 0.0 or absf(at.cross(dir)) > float(solid[1]) + 1.5)
		_check(open, "the way in from %s is open, 3 m wide" % way[0])
	for id: String in ["post_runner_3", "bunting_3"]:
		var stand := npc_stand(id)
		_check(stand != Vector3.INF and _free(Vector2(stand.x, stand.z)), "%s can be reached" % id)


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
	await get_tree().create_timer(2.5).timeout
	if _out == "":
		return
	for layer: CanvasLayer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		layer.visible = layer is TiltShift3D or layer.name == "PaperOverlay"
	var washing := get_tree().get_first_node_in_group(&"washing_lane") as Node3D
	var draws := []
	for on: bool in [false, true]:
		if washing != null:
			washing.visible = on
		for i in 2:
			RenderingServer.force_draw(false)
		draws.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_out, v], 0.92)
	print("DRAWS %s: %d without, %d with" % [v, draws[0], draws[1]])
