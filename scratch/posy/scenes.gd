extends "res://scripts/towns/the_divide.gd"
## Posy's scenes for real, with pictures.  xvfb-run -a godot --path . --rendering-method gl_compatibility --fixed-fps 60 res://scratch/posy/scenes.tscn -- --out=<dir>
var _out := "/tmp/ps"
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
	folk.hurry(); folk._arrived = true; folk.heard["dv_tolliver_bribe"] = 1
	GameState.reset(); GameState.pebbles = 260; GameState.set_flag("run_started")
	await _f(20)
	if OS.get_cmdline_user_args().has("--shop"):
		folk.heard["posy_out"] = 1; folk.heard["posy_picked"] = 1; folk.posy.stand()
		put_pip(Vector2(30.5, 222.5)); await _f(20)
	else:
		put_pip(Vector2(23, 224)); pip.look.rotation.y = 1.9; _yaw = 1.9 + PI; _follow(1.0, true); await _f(40); await _shot("road")
		put_pip(Vector2(30.5, 222.5)); pip.look.rotation.y = 1.7; _yaw = 1.7 + PI; _follow(1.0, true); await _f(30); await _shot("near")
		folk.talk(folk.who("posy")); await _lines("stuck")
		folk.let_fart(); await _f(20); await _lines("out")
		for i in 40:
			if folk.posy.view != null: break
			await _f(5)
		await _f(80); await _shot("gift")
		folk.posy.view.look_at_next(1); await _f(80); await _shot("gift2")
		folk.posy.view.pick(); await _f(10); await _lines("picked")
	folk.talk(folk.who("posy")); await _f(100); await _shot("asks")
	var box := get_tree().root.find_children("*", "DialogueBox", true, false)[0] as DialogueBox
	box._take_choice()
	for i in 40:
		if folk.posy.view != null: break
		await _f(5)
	if OS.get_cmdline_user_args().has("--hat"):
		folk.posy.view.look_at_next(-1); await _f(80); await _shot("magnificent"); folk.posy.view.look_at_next(-5); await _f(80); await _shot("tea")
		quest.forget(); get_tree().quit(); return
	for i in 6:
		await _f(70); await _shot("shop%d" % i)
		folk.posy.view.look_at_next(1)
	folk.posy.view.look_at_next(-1)
	folk.posy.view.pick(); await _f(20); await _shot("sold")
	folk.posy.view.leave(); await _f(30); await _shot("after")
	put_pip(Vector2(27, 214)); _yaw = 0.6; pip.look.rotation.y = 0.9; _follow(1.0, true); await _f(30); await _shot("walk")
	quest.forget(); get_tree().quit()
func _f(n: int) -> void:
	for i in n: await get_tree().process_frame
func _shot(id: String) -> void:
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_jpg(_out + "/%02d_%s.jpg" % [_n, id], 0.85); _n += 1
func _lines(id: String) -> void:
	for i in 14:
		await _f(75)
		var b := get_tree().root.find_children("*", "DialogueBox", true, false)
		if b.is_empty(): return
		await _shot("%s_%d" % [id, i])
		for k in 2:
			for down: bool in [true, false]:
				var e := InputEventAction.new(); e.action = "talk"; e.pressed = down; Input.parse_input_event(e); await _f(3)
			if get_tree().root.find_children("*", "DialogueBox", true, false).is_empty(): return
			if not is_instance_valid(b[0]): break
