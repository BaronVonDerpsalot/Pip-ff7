extends "res://scripts/towns/the_divide.gd"
## The stalls, the shelves, the Gear page and a fight with his things on, in pictures.
##   xvfb-run -a godot --path . --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 res://scratch/gear/scenes.tscn -- --out=<dir>
var _out := "/tmp/gear"
var _n := 0
func _ready() -> void:
	super()
	RenderingServer.render_loop_enabled = false
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_window().size = Vector2i(960, 540)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): _out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(_out)
	while quest == null or tune == null: await get_tree().process_frame
	folk.hurry(); folk._arrived = true; folk.heard["dv_tolliver_bribe"] = 1; folk.heard["posy_out"] = 1; folk.heard["posy_picked"] = 1
	GameState.reset(); Inventory.ensure_started(); GameState.pebbles = 600
	folk.posy.stand()
	await _f(20)
	put_pip(Vector2(178, 152)); _yaw = PI; pip.look.rotation.y = 0.0; _follow(1.0, true); await _f(40); await _shot("street")
	for id: String in ["biff", "tuck"]:
		var stall: GearStall = folk.stalls[id]
		stall.browse()
		await _f(100); await _shot(id + "0")
		for i in range(1, stall.view.stock.size()):
			stall.view.look_at_next(1); await _f(80); await _shot("%s%d" % [id, i])
		while stall.view.at != (1 if id == "tuck" else 2):
			stall.view.look_at_next(1); await _f(5)
		stall.view.pick(); await _f(80); await _shot(id + "_sold")
		stall.view.leave(); await _f(40)
		for b: DialogueBox in get_tree().root.find_children("*", "DialogueBox", true, false):
			b.finished.emit(); b.queue_free()
		await _f(20)
	GameState.add_item("duck_hat"); GameState.add_item("nose_peg"); PipWear.put_on("duck_hat")
	PauseMenu.open(); await _f(30); await _shot("menu")
	PauseMenu._show(GameMenu.Page.GEAR); await _f(30); await _shot("gearpage")
	PauseMenu.close(); await _f(20)
	PipWear.take_off("head"); PipWear.put_on("colander")
	Combat.autopilot = false; Combat.lab = false
	GameState.set_flag(Combat.FIREFLY_FLAG, true)
	for id: String in BattleData.statuses().map(func(x: Dictionary) -> String: return x["id"]):
		Combat.first_time(id)
	var ran := func() -> void: await RoadFight.open(get_tree(), "road_lone_blob", "pip", RoadFight.here(get_tree().current_scene))
	ran.call()
	await _f(360); await _shot("fight")
	var t: TurnFight = RoadFight._current.battle
	t._pip_go(t._pip_bonk.bind(t.foes[0]))
	for i in 6:
		await _f(14); await _shot("bonk%d" % i)
	quest.forget(); get_tree().quit()
func _f(n: int) -> void:
	for i in n: await get_tree().process_frame
func _shot(id: String) -> void:
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_jpg(_out + "/%02d_%s.jpg" % [_n, id], 0.85); _n += 1
