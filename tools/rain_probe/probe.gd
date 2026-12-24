extends "res://scripts/wickwater_3d.gd"
## The one rain shower (RainShower): does it come by itself in the right chapter, once, say its two chats and put everything back?
##   godot --headless --fixed-fps 30 --path . res://tools/rain_probe/probe.tscn
##   xvfb-run -a godot --fixed-fps 10 --resolution 960x540 --path . res://tools/rain_probe/probe.tscn -- --out=<dir>    (pictures and draws)

var _out := ""


func _run_flags(_args: PackedStringArray) -> void:
	_go.call_deferred()


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _snap(name_: String) -> void:
	if _out != "":
		RenderingServer.force_draw(false)
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name_])
		print("DRAWS %s %d" % [name_, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


func _go() -> void:
	_out = _arg_value("--out=")
	if _out != "":
		RenderingServer.render_loop_enabled = false
		DirAccess.make_dir_recursive_absolute(_out)
	Quality.set_tier(Quality.Tier.MAX)
	_skip_story_triggers()
	GameState.set_flag("lm_welcomed")
	GameState.set_flag(FireflyFollower.FLAG)
	_apply_light("day")
	_pip.position = Vector3(5.5, _ground_y(5.5, 5.5), 5.5)
	_check(await _wait_ready(["A"] as Array[String], 100.0), "the Market Square is built")
	stream_frozen = true
	_check(not StorySpine.is_open("wk_festival_prep") and not rain._due(), "not before the village is getting ready")
	StorySpine.jump("wk_festival_prep")
	GameState.set_flag(FireflyFollower.FLAG)
	_skip_story_triggers()
	GameState.clear_flag(RainShower.SEEN)
	await _secs(1.0)
	var kids := rain.get_child_count()
	for i in 40:   # not while somebody is talking
		if rain._due():
			break
		await _secs(0.5)
	_check(rain._due(), "then it can")
	_snap("dry")
	rain._free = RainShower.WAIT - 0.5
	await _secs(1.5)
	_check(GameState.get_flag(RainShower.SEEN) == true and GameState.get_flag(RainShower.NOW) == true, "it comes by itself")
	await _secs(5.5)
	_snap("comes")
	_check(GameState.get_flag(RoadChat.HEARD + "rain_starts") == true or rain._said == "start", "Pip has something to say")
	await _secs(4.0)
	_snap("pours")
	rain.visible = false
	(rain._tint.get_parent() as CanvasLayer).visible = false
	_snap("pours_hidden")
	rain.visible = true
	(rain._tint.get_parent() as CanvasLayer).visible = true
	_check(rain.amount >= 1.0, "it pours")
	rain._t = RainShower.LASTS - 0.5
	await _secs(RainShower.COMES + 2.0)
	_check(rain.amount <= 0.0 and rain.get_child_count() == kids and not GameState.get_flag(RainShower.NOW), "it clears up and leaves nothing")
	_snap("after")
	await _secs(1.0)
	_check(not rain._due(), "and doesn't come again")
	GameState.clear_flag(RainShower.SEEN)   # a scene or a game breaks it off
	rain.start()
	await _secs(4.0)
	_apply_light("murk")
	await _secs(RainShower.COMES + 1.0)
	_check(rain._t < 0.0 and rain.get_child_count() == kids, "the murk breaks it off")
	Quality.set_tier(Quality.Tier.LOW)
	_apply_light("day")
	GameState.clear_flag(RainShower.SEEN)
	_check(not rain._due(), "never on Low")
	get_tree().quit()
