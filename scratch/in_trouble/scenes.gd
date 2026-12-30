extends "res://scripts/towns/the_divide.gd"
## People in trouble, the strip, the trail and the Quests page, with pictures.  xvfb-run -a godot --path . --rendering-method gl_compatibility --fixed-fps 60 res://scratch/in_trouble/scenes.tscn -- --out=<dir>
var _out := "/tmp/it"
func _ready() -> void:
	super()
	RenderingServer.render_loop_enabled = false
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_window().size = Vector2i(1120, 630)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): _out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(_out)
	while quest == null or tune == null or guide == null: await get_tree().process_frame
	GameState.reset(); GameState.pebbles = 260; GameState.set_flag("run_started")
	folk.hurry(); folk._arrived = true; folk.quick = false; folk.heard["dv_tolliver_bribe"] = 1; folk.heard["dv_arrive_after"] = 1
	quest.keep()
	await _take()
	quest.forget(); get_tree().quit()
func _take() -> void:
	await _at(Vector2(24, 223), 1.7, 60); await _shot("1_edge")
	await _at(Vector2(30.5, 222.5), 1.7 + PI, 30); await _shot("2_mark")
	folk.heard["posy_stuck"] = 1
	QuestLog.start("divide_posy"); QuestLog.start("divide_washing"); QuestLog.start("divide_sign")
	await _at(Vector2(60, 214), 0.6, 420); await _shot("3_strip")
	var log := QuestLogPanel.open(get_tree()); await _f(20); await _shot("4_page")
	log.close(); await _f(10)
	folk.heard["posy_out"] = 1; folk.heard["posy_picked"] = 1; folk.posy.stand()
	await _at(Vector2(32, 222.5), 1.7 + PI, 40)
	_held = true
	var p: Node3D = folk.who("posy")["body"]
	cam.global_position = p.global_position + Vector3(sin(p.rotation.y + 0.4) * 2.0, 1.1, cos(p.rotation.y + 0.4) * 2.0); cam.look_at(p.global_position + Vector3.UP * 0.8); await _f(2); await _shot("5_neck")
var _held := false
func _follow(delta: float, now := false) -> void:
	if not _held: super(delta, now)
func _at(to: Vector2, yaw: float, n: int) -> void:
	put_pip(to); pip.look.rotation.y = yaw - PI; _yaw = yaw; _follow(1.0, true); await _f(n)
func _f(n: int) -> void:
	for i in n: await get_tree().process_frame
func _shot(id: String) -> void:
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_jpg(_out + "/%s.jpg" % id, 0.88)
