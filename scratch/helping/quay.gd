extends "res://scripts/towns/quay.gd"
## The three in trouble on the Quay, played with pictures:  xvfb-run -a godot --path . --rendering-method gl_compatibility --fixed-fps 60 res://scratch/helping/quay.tscn -- --out=<dir> [--only=hobday,pugh,bat]
var _out := "/tmp/hq"
var _only := ""
var _n := 0
func _ready() -> void:
	super()
	RenderingServer.render_loop_enabled = false
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_window().size = Vector2i(960, 540)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): _out = a.trim_prefix("--out=")
		if a.begins_with("--only="): _only = a.trim_prefix("--only=")
	DirAccess.make_dir_recursive_absolute(_out)
	while quest == null or guide == null: await get_tree().process_frame
	GameState.reset(); GameState.set_flag("run_started")
	folk.hurry(); folk.quick = false
	for id: String in ["qy_arrive", "qy_foot"]: folk.heard[id] = 1
	quest.keep()
	if _wants("hobday"):
		await _at(Vector2(33.9, 127.6), PI, 40); await _shot("hobday_shout")
		folk.talk(folk.who("hobday")); await _talked(["house UP", "bottom button", "What?"])
		folk.let_fart(); await _talked(["nose twitches", "AHHH", "CHOO", "back pocket"])
		quest.done = true; straighten(0.0); await _at(Vector2(33.9, 127.6), PI, 30); await _shot("hobday_straight")
	if _wants("pugh"):
		await _at(Vector2(176.5, 153), -2.4, 50); await _shot("pugh_shout")
		folk.talk(folk.who("pugh")); await _talked(["sinking", "how far down"])
		quest.mat = true; folk.talk(folk.who("pugh")); await _talked(["puts the doormat", "He climbs out", "for some milk", "both ENDS", "which way"])
		await _at(Vector2(177, 154), -2.4, 30); await _shot("pugh_after")
	if _wants("bat"):
		await _at(Vector2(262.6, 116), PI, 50); await _shot("bat_shout")
		folk.talk(folk.who("little_bat")); await _talked(["up there?", "pegs"])
		pip.put(quest.helping._foot() + Vector3(0, 6.1, -0.7)); await _f(20)
		folk.talk(folk.who("little_bat")); await _talked(["Who's that", "I'M Pip", "I'll go first", "It's HERE", "Then she lets go", "along", "a BAT!", "I'm NOT", "have my bell", "suits you"])
		await _at(Vector2(265, 120), PI, 30); await _shot("bat_after")
	get_tree().quit()
func _wants(id: String) -> bool:
	return _only == "" or id in _only.split(",")
func _talked(want: Array) -> void:
	var last := ""
	var idle := 0
	for i in 6000:
		await get_tree().process_frame
		var box: DialogueBox = null
		for b in get_tree().root.find_children("*", "DialogueBox", true, false): box = b
		if box == null or box.is_queued_for_deletion():
			idle += 1
			if not folk.talking and idle > 110: return
			continue
		idle = 0
		var text := String(box._lines[box._at]["text"]) if box._at < box._lines.size() else ""
		if text != last:
			last = text
			var mine := want.any(func(w: String) -> bool: return text.contains(w))
			await _f(75 if mine else 12)
			if mine: await _shot("line")
		var e := InputEventAction.new(); e.action = "talk"; e.pressed = true; box._unhandled_input(e); await _f(3)
func _at(to: Vector2, yaw: float, n: int) -> void:
	put_pip(to); pip.look.rotation.y = yaw; _yaw = yaw - PI; _focus = Vector3.INF; _follow(1.0, true); await _f(n)
func _f(n: int) -> void:
	for i in n: await get_tree().process_frame
func _shot(id: String) -> void:
	_n += 1
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_jpg(_out + "/%02d_%s.jpg" % [_n, id], 0.88)
