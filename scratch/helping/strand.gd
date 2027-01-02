extends "res://scripts/towns/strand.gd"
## The three in trouble on the Strand, played with pictures:  xvfb-run -a godot --path . --rendering-method gl_compatibility --fixed-fps 60 res://scratch/helping/strand.tscn -- --out=<dir> [--only=bunting,wadley,dot]
var _out := "/tmp/hs"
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
	for id: String in ["st_arrive", "st_signs", "st_bell_first"]: folk.heard[id] = 1
	quest.keep()
	if _wants("bunting"):
		await _at(Vector2(214, 109), 0.3, 40); await _shot("bunting_shout")
		folk.talk(folk.who("bunting")); await _talked(["Your chair", "folded"])
		for i in 3:
			quest.use("chair"); await _talked(["own tail", "the shop!", "got ME", "leans back", "lies down", "EARS"])
		await _at(Vector2(214, 109), 0.3, 30); await _shot("bunting_after")
	if _wants("wadley"):
		set_tide("low", true); await _at(Vector2(229, 168), 0.0, 30)
		for i in 200: pip.walk(Vector2(0, 1), 3.45, 1.0 / 60.0)
		await _f(60); await _shot("wadley_shout")
		folk.talk(folk.who("wadley")); await _talked(["He's a goose", "bread"])
		await _at(Vector2(224.5, 144), 0.0, 30); await _shot("towel_hole")
		quest.towel = true; quest.dig.emptied("towel")
		await _at(Vector2(229, 168), 0.0, 10)
		for i in 200: pip.walk(Vector2(0, 1), 3.45, 1.0 / 60.0)
		await _f(10)
		folk.talk(folk.who("wadley")); await _talked(["I can't see", "Much. One", "CAPE", "BOTH"])
		await _at(Vector2(228, 112), 0.3, 30); await _shot("wadley_after")
	if _wants("dot"):
		await _at(Vector2(326.5, 95), 0.6, 50); await _shot("dot_shout")
		folk.talk(folk.who("dot")); await _talked(["The X", "holds up the map", "PAWS"])
		await _at(Vector2(327.5, 97), 0.6, 30); await _shot("dot_x")
		quest.dig.begin("x"); await _f(20)
		var h: BeachDig.Hole = quest.dig.spots["x"]["hole"]
		h.crusts.clear(); h.tugs.clear(); h.depth = 20.0; await _f(3); await _shot("dot_digging")
		quest.dig._finish("out"); await _talked(["It's a chest", "MY spade", "It was me", "Very much", "Sit down"])
		await _at(Vector2(328, 94), 0.4, 30); await _shot("dot_after")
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
