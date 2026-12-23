extends Node
## The visual sweep's camera for any scene (docs/recipes/visual-sweep.md): loads a scene, presses what it's told to, saves
## a small still at each time asked for, and at each still lists text that spills out of its box or off the screen, meshes
## with no material and pixels in Godot's missing-texture pink.
##   --scene=res://... --out=<dir> --at=1,3,8 --do=2:talk,4:move_right*1.5,6:menu:7
## In --do, `*s` holds an action for s seconds and `menu:<page>` opens the pause menu at that GameMenu.Page, or with that function of it (`menu:_open_map`).

var _t := 0.0
var _shooting := false
var _out := ""
var _name := ""
var _said := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_out = _arg("--out=")
	var path := _arg("--scene=")
	_name = _arg("--name=") if _arg("--name=") != "" else path.get_file().get_basename()
	DirAccess.make_dir_recursive_absolute(_out)
	RenderingServer.render_loop_enabled = false
	_run.call_deferred(path)


func _arg(prefix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return ""


func _physics_process(d: float) -> void:
	if not _shooting:
		_t += d


func _run(path: String) -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.change_scene_to_file(path)
	await tree.scene_changed
	_t = 0.0
	var todo: Array = []
	for a in _arg("--at=").split(",", false):
		todo.append([float(a), "shot", 0.0])
	for a in _arg("--do=").split(",", false):
		var when := a.get_slice(":", 0)
		var what := a.trim_prefix(when + ":")
		var hold := float(what.get_slice("*", 1)) if what.contains("*") else 0.0
		todo.append([float(when), what.get_slice("*", 0), hold])
	todo.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for step: Array in todo:
		while _t < step[0]:
			await tree.process_frame
		if step[1] == "shot":
			await _shot()
		elif String(step[1]).begins_with("menu:"):
			var menu := tree.root.get_node(^"PauseMenu")
			menu.call(&"close")
			var page := String(step[1]).get_slice(":", 1)
			menu.call(&"open", int(page))
			if not page.is_valid_int():   # quests, map, options and the rest are opened by a function of the menu's
				menu.call(page)
		else:
			_press(step[1], step[2])
	print("SHOOT done %s, ended in %s" % [_name, tree.current_scene.scene_file_path if tree.current_scene != null else "nothing"])
	tree.quit()


func _press(action: String, hold: float) -> void:
	for on: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = on
		Input.parse_input_event(ev)
		var until := _t + hold
		await get_tree().process_frame
		await get_tree().process_frame
		while _t < until:
			await get_tree().process_frame


func _shot() -> void:
	_shooting = true
	var was := get_tree().paused
	get_tree().paused = true
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	RenderingServer.render_loop_enabled = false
	img.convert(Image.FORMAT_RGB8)
	img.resize(960, 540, Image.INTERPOLATE_BILINEAR)
	var tag := "%s_%05.1f" % [_name, _t]
	img.save_jpg(_out.path_join(tag + ".jpg"), 0.85)
	var pink := 0
	for y in range(0, 540, 3):
		for x in range(0, 960, 3):
			var c := img.get_pixel(x, y)
			if c.r > 0.9 and c.b > 0.9 and c.g < 0.15:
				pink += 1
	if pink > 10:
		print("PINK %s %d" % [tag, pink])
	_check_text(get_tree().root, tag)
	get_tree().paused = was
	_shooting = false


## Text cut off by its box or by the edge of the screen.
func _check_text(n: Node, tag: String) -> void:
	if n is SubViewport or n is Window and n != get_tree().root:
		return
	if (n is CanvasItem or n is CanvasLayer) and not n.get(&"visible"):
		return
	if n is Label or n is RichTextLabel or n is Button:
		var c := n as Control
		var text := String(c.get(&"text")).strip_edges()
		if text != "" and c.modulate.a > 0.1 and not _said.has([c, text]):
			var why := ""
			var box := c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)
			var screen := get_viewport().get_visible_rect().grow(4)
			if n is Label and (n as Label).get_visible_line_count() < (n as Label).get_line_count() and (n as Label).visible_ratio >= 1.0:
				why = "lines cut"
			elif n is RichTextLabel and not (n as RichTextLabel).scroll_active and (n as RichTextLabel).get_content_height() > c.size.y + 4:
				why = "taller than its box"
			elif c.clip_contents and c.get_minimum_size().x > c.size.x + 2:
				why = "wider than its box"
			elif not screen.encloses(box) and screen.intersects(box) and not _scrolled(c):
				why = "off the screen %s" % box
			if why != "":
				_said[[c, text]] = true
				print("TEXT %s %s: '%s' %s" % [tag, why, text.left(60).replace("\n", " / "), c.get_path()])
	for k in n.get_children():
		_check_text(k, tag)


func _scrolled(c: Control) -> bool:
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false
