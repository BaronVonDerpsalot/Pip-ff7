extends "res://scripts/wickwater_3d.gd"
## Steam and chimney smoke (THE-317): is each kind where it should be, off on Low, and what does it cost in draw calls?
##   godot --headless --path . res://tools/steam_probe/probe.tscn
##   xvfb-run -a godot --rendering-method forward_plus --resolution 960x540 --path . res://tools/steam_probe/probe.tscn -- --out=<dir>
## With --out it takes each view with the steam off and on (`<view>_off.jpg`, `<view>_on.jpg`). --views=far_road,forecourt picks some.

## [where Pip stands, what he looks at, light]
const VIEWS := {
	"far_road": [Vector2(-5.4, 252), Vector2(-20, 400), "day"],
	"road": [Vector2(-19, 325), Vector2(-20, 400), "day"],
	"forecourt": [Vector2(-20, 408), Vector2.INF, "day"],
	"landing": [Vector2(23, 448), Vector2(5, 425), "day"],
	"foot_bath": [Vector2(34, 409), Vector2(43.2, 403.6), "day"],
	"canal": [Vector2(189, 264), Vector2(189, 250), "day"],
	"market": [Vector2(0, 14), Vector2(0, -20), "day"],
	"forecourt_dusk": [Vector2(-20, 408), Vector2.INF, "dusk"],
	"forecourt_night": [Vector2(-20, 408), Vector2.INF, "night"],
	"far_murk": [Vector2(-5.4, 252), Vector2(-20, 400), "murk"],
}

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
	var was := Quality.tier
	var many := -1
	for i in 20:   # houses may still be going up, each with its own steam
		if steam._mm.instance_count == many:
			break
		many = steam._mm.instance_count
		await get_tree().create_timer(3.0).timeout
	Quality.tier = Quality.Tier.MEDIUM
	await get_tree().create_timer(1.2).timeout
	_check(steam.visible and steam._mm.instance_count <= many * 0.6, "Medium: about half the puffs (%d of %d)" % [steam._mm.instance_count, many])
	Quality.tier = Quality.Tier.LOW
	await get_tree().create_timer(1.2).timeout
	_check(not steam.visible, "Low: none")
	Quality.tier = was
	print("STEAM PROBE %s" % ("PASS" if _fails.is_empty() else "FAIL"))
	get_tree().quit(0 if _fails.is_empty() else 1)


func _look_from(v: String) -> void:
	var p: Vector2 = VIEWS[v][0]
	_pip.position = Vector3(p.x, _ground_y(p.x, p.y), p.y)
	_update_stream(true)
	await get_tree().process_frame
	await _wait_ready(_ids_near(p), 200.0)
	var to: Vector2 = VIEWS[v][1] if VIEWS[v][1] != Vector2.INF else landmark_at["SB.c"]
	_cam_yaw = atan2(p.x - to.x, p.y - to.y)
	_pip.rotation.y = _cam_yaw + PI
	_apply_light(VIEWS[v][2])
	await get_tree().create_timer(1.5).timeout
	var kinds := steam.sources
	print("STEAM %s: %s, %d puffs" % [v, kinds, steam._mm.instance_count])
	_check(kinds.get("bank", 0) == 6, "%s: the bank over all six squares stands" % v)
	if v == "forecourt":
		_check(kinds.get("eaves", 0) == TownSteam.EAVES.size() and kinds.get("vent", 0) >= 8 and kinds.get("roof", 0) >= 4, "the Steam Baths steam: eaves, vents, chimneys")
	elif v == "foot_bath" or v == "canal":
		_check(kinds.get("mist", 0) >= 1, "%s: mist" % v)
	elif v == "market":
		_check(kinds.get("smoke", 0) >= 3, "chimneys smoke round the market")
	if _out == "":
		return
	for layer: CanvasLayer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		layer.visible = layer is TiltShift3D or layer.name == "PaperOverlay"
	var draws := []
	for on in [false, true]:
		steam.get_child(0).visible = on
		for i in 2:
			RenderingServer.force_draw(false)
		draws.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [_out, v, "on" if on else "off"], 0.9)
	print("DRAWS %s: %d before, %d after" % [v, draws[0], draws[1]])
