extends "res://scripts/wickwater_3d.gd"
## The silly things to poke (THE-334): is each one there, can Pip stand at it, is Talk for it, does every press say something, does it
## notice a fart, and is it back as it was after?
##   godot --headless --fixed-fps 30 --path . res://tools/poke_probe/probe.tscn [-- --only=drum,frog]
##   xvfb-run -a godot --fixed-fps 10 --resolution 960x540 --path . res://tools/poke_probe/probe.tscn -- --out=<dir> --only=drum   (a sheet each)

const PRESSES := {"frog": 6, "drum": 3, "desk": 12, "striker": 3, "steamer": 5, "choir": 15, "unseen": 7, "doors": 5, "signpost": 6, "gong": 7,
		"turnip": 5, "hay": 6, "balloon": 4, "post_box": 3}

var _out := ""
var _sheet: Array[Image] = []
var _heard := {}
var _eye: Camera3D


func _run_flags(_args: PackedStringArray) -> void:
	_go.call_deferred()


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _snap() -> void:
	if _out == "":
		return
	RenderingServer.force_draw(false)
	var img := get_viewport().get_texture().get_image()
	img.resize(480, 270, Image.INTERPOLATE_LANCZOS)
	_sheet.append(img)


func _save(name_: String) -> void:
	if _sheet.is_empty():
		return
	var all := Image.create(480 * 4, 270 * ceili(_sheet.size() / 4.0), false, Image.FORMAT_RGB8)
	for i in _sheet.size():
		_sheet[i].convert(Image.FORMAT_RGB8)
		all.blit_rect(_sheet[i], Rect2i(0, 0, 480, 270), Vector2i(i % 4 * 480, i / 4 * 270))
	all.save_jpg("%s/%s.jpg" % [_out, name_], 0.9)
	_sheet.clear()


func _note(p: Poke) -> void:
	if p.speaking() and not _heard.has(p._label.text):
		_heard[p._label.text] = true


## Lets time go by, noting what is said, with a picture after `shot` seconds.
func _watch(p: Poke, s: float, shot := -1.0) -> void:
	var t := 0.0
	while t < s:
		await _secs(0.1)
		if shot >= 0.0 and t <= shot and t + 0.1 > shot:
			_snap()
		t += 0.1
		_note(p)


func _settle(p: Poke) -> void:
	for i in 500:
		if not p._busy and not p.speaking():
			return
		await _secs(0.1)
		_note(p)
	_check(false, "%s never settles" % p.id)


func _poke_it(p: Poke) -> void:
	for i in 40:
		if _story.can_talk():
			break
		await _secs(0.05)
	_story.talk(p.id)


func _go() -> void:
	_out = _arg_value("--out=")
	if _out != "":
		RenderingServer.render_loop_enabled = false
		DirAccess.make_dir_recursive_absolute(_out)
	_skip_story_triggers()
	GameState.set_flag("lm_welcomed")
	GameState.set_flag("firefly_joined")
	if _arg_value("--portrait=") != "":
		await _portrait(_arg_value("--portrait="))
		return
	var only := _arg_value("--only=").split(",", false)
	var where: Array = []
	for square: String in Pokes.PLACES:
		for e: Array in Pokes.PLACES[square]:
			where.append([square, e[0]])
	for square: String in NewModels.EXTRAS:
		for e: Array in NewModels.EXTRAS[square]:
			if Pokes.ON_MODEL.has(e[0]):
				where.append([square, Pokes.ON_MODEL[e[0]]])
	var done := {}
	for w: Array in where:
		if only.is_empty() or w[1] in only:
			await _one(w[0], w[1], done.has(w[1]))
			done[w[1]] = true
	print("PROBE RESULT: done, %d places" % where.size())
	get_tree().quit()


func _one(square: String, kind: String, again: bool) -> void:
	var c: Vector2 = squares[square]["c"]
	_pip.position = Vector3(c.x, _ground_y(c.x, c.y), c.y)
	_check(await _wait_ready([square] as Array[String], 100.0), "%s is built" % square)
	var id := Pokes.PREFIX + kind + ":" + square
	var at := npc_stand(id)
	_check(at != Vector3.INF, "%s has its %s" % [square, kind])
	if at == Vector3.INF:
		return
	var p := npc_entry(id)["talker"] as Poke
	_pip.position = Vector3(at.x, _ground_y(at.x, at.z), at.z)
	_pip.rotation.y = p.rotation.y + PI
	_cam_focus = Vector3.INF
	await _secs(0.5)
	_check(_fixed_in_way(Vector2(at.x, at.z)) == "" and _story_npc_near() == id, "%s: Pip can stand there and Talk is for it (%s)" % [id, _story_npc_near()])
	_check(p.prompt() != "", "it has a prompt: %s" % p.prompt())
	if again:
		return
	if _out != "":
		_snap()
		_eye = Camera3D.new()
		add_child(_eye)
		_eye.fov = 45.0
		var high := 2.4 if kind == "striker" else (1.6 if kind in ["frog", "balloon", "signpost"] else 1.1)
		_eye.look_at_from_position(p.to_global(Vector3(2.2, high + 0.5, 6.4 if kind == "striker" else 5.4)), p.to_global(Vector3(0.0, high, 0.6)))
		_eye.make_current()
	_heard.clear()
	if kind == "post_box":
		for i in 3:
			await _post(p, i)
		await _watch(p, 11.0, 9.8)
	else:
		for i in int(PRESSES[kind]):
			await _poke_it(p)
			_check(not _story.busy, "Pip is let go at once") if i == 0 else null
			if kind == "drum":
				await _watch(p, 2.6 if i == 0 else 2.0, 1.5 if i != 1 else -1.0)
			elif kind == "choir":
				await _watch(p, 0.3 if i < 14 else 7.0, 0.2 if i == 4 else (2.5 if i == 14 else -1.0))
			else:
				await _watch(p, 1.4, 0.9)
				if kind == "frog" and i == 5:
					await _watch(p, 5.0, 2.0)
				await _settle(p)
	await _settle(p)
	_check(_heard.size() >= 2 or kind in ["signpost", "gong"], "it said %d things" % _heard.size())
	print("SAID ", kind, ": ", " / ".join(PackedStringArray(_heard.keys())))
	_heard.clear()
	for i in (4 if kind == "balloon" else (3 if kind == "striker" else 2)):
		if kind == "drum" and i == 0:
			await _poke_it(p)
			await _watch(p, 3.0)
		let_fart(1.0)
		await _watch(p, 3.6, 1.9)
		if kind != "striker":
			await _settle(p)
	await _watch(p, 1.0)
	await _settle(p)
	_check(not _heard.is_empty() or kind in ["signpost", "gong"], "and it noticed a fart: %s" % " / ".join(PackedStringArray(_heard.keys())))
	_snap()
	_check(_story.can_talk() and free_to_chat(), "and Pip is free after")
	if _eye != null:
		_cam.make_current()
		_eye.queue_free()
	_save(kind)


func _post(p: Poke, pick: int) -> void:
	await _poke_it(p)
	var n := 0
	while _story.busy and n < 40:
		await _secs(0.4)
		var found := get_tree().root.find_children("*", "DialogueBox", true, false)
		if found.is_empty():
			continue
		var box := found[0] as DialogueBox
		_heard[box.text_at(box.at_line())] = true
		if n % 3 == 1:
			await _secs(1.0)
			_snap()
		n += 1
		box._shown = 9999.0
		box._text.visible_characters = -1
		if box._choices.is_empty():
			box._next()
		else:
			box._choice = pick
			box._take_choice()
	_check(not _story.busy, "the window closes")


## `--portrait=<png>`: the post box's picture for the dialogue window, on nothing.
func _portrait(to: String) -> void:
	var port := SubViewport.new()
	port.size = Vector2i(800, 800)
	port.own_world_3d = true
	port.transparent_bg = true
	port.msaa_3d = Viewport.MSAA_4X
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(port)
	var p := Pokes.attach(self, "post_box", "B", Vector3.ZERO, 0.0)
	p.reparent(port, false)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.5, 0.0)
	port.add_child(sun)
	var cam := Camera3D.new()
	port.add_child(cam)
	cam.fov = 30.0
	cam.look_at_from_position(Vector3(0.75, 1.55, 3.0), Vector3(0.0, 1.27, 0.0))
	cam.make_current()
	p.set("_want", 0.55)
	await _secs(1.5)
	RenderingServer.force_draw(false)
	var img := port.get_texture().get_image()
	img.resize(400, 400, Image.INTERPOLATE_LANCZOS)
	img.save_png(to)
	get_tree().quit()
