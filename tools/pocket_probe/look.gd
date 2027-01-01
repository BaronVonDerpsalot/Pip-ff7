extends Node
## Pictures of Pip on the phone, one after another on a sheet, into the folder named after `--`. docs/recipes/pip-phone.md.
## Run it with --no-phone after the folder, or the game half running beside it finds the phone half and asks to join in.
##   xvfb-run -a -s "-screen 0 1080x2340x24" godot --path . --rendering-method gl_compatibility --resolution 540x1170 res://tools/pocket_probe/look.tscn -- /tmp/out --no-phone

var app: Node
var out := ""


func _ready() -> void:
	out = OS.get_cmdline_user_args()[0]
	get_tree().root.content_scale_size = Vector2i(1080, 1920)
	get_tree().root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	_go.call_deferred()


func _go() -> void:
	app = (load("res://scenes/phone/pocket_pip.tscn") as PackedScene).instantiate()
	app.set("keep", false)
	app.set("hour", 11.0)
	add_child(app)
	var shots: Array[Image] = []
	await _wait(1.6)
	shots.append(_shot())
	# A real finger on the left half, where the game's stick would take it: on "Feed him"
	var full: float = app.get("tummy")
	var at := get_viewport().get_final_transform() * Vector2(200, get_viewport().get_visible_rect().size.y - 330.0)
	for down: bool in [true, false]:
		var finger := InputEventScreenTouch.new()
		finger.position = at
		finger.pressed = down
		Input.parse_input_event(finger)
		await _wait(0.1)
	print("PROBE no stick: ", "PASS" if get_tree().root.find_children("*", "TouchControls", true, false).is_empty() else "FAIL")
	print("PROBE a finger feeds him: ", "PASS" if float(app.get("tummy")) > full + 0.2 else "FAIL")
	await _wait(2.8)
	app.call("_on_given", ["duck_hat", "bow_tie", "frying_pan", "funky_hat", "magnificent_hat"])
	app.call("wear", "duck_hat")
	app.call("feed")
	await _wait(1.0)
	shots.append(_shot())
	await _wait(3.0)
	app.call("fart")
	await _wait(1.0)
	shots.append(_shot())
	app.call("_open_wardrobe", true)
	await _wait(1.0)
	shots.append(_shot())
	app.call("_open_wardrobe", false)
	app.set("hour", 22.0)
	app.call("_light")
	(app.get("link") as PocketLink).refused.clear()
	app.call("_on_asked", "x", "Desktop")
	await _wait(0.5)
	shots.append(_shot())
	app.call("_answer", false)
	(app.get("senses") as PocketSenses).pretend_gravity = Vector3(0.35, -0.6, -0.7)
	app.set_process(true)
	(app.get("link") as PocketLink).playing = true
	await _wait(1.5)
	shots.append(_shot())
	# Left alone he lies down under his leaf, and a finger on his tummy gets him up.
	(app.get("link") as PocketLink).playing = false
	(app.get("senses") as PocketSenses).pretend_gravity = Vector3(0, -0.7, -0.7)
	await _wait(1.0)
	var rester: PipRester = app.get("_rester")
	rester.alone = 60.0
	rester.pose.sit = 1.0
	rester.pose.lie = 1.0
	rester.pose.doze = 1.0
	app.set("hour", 19.0)
	app.call("_light")
	await _wait(1.5)
	shots.append(_shot())
	var tum := (app.get("_camera") as Camera3D).unproject_position(Vector3(0, 1.0, 0))
	app.call("poke", tum)
	await _wait(1.5)
	print("PROBE poked awake: ", "PASS" if app.call("_standing") else "FAIL")
	app.call("poke", tum)
	await _wait(0.3)
	shots.append(_shot())
	var sheet := Image.create(540 * 8, 1170, false, Image.FORMAT_RGB8)
	for i in shots.size():
		shots[i].convert(Image.FORMAT_RGB8)
		sheet.blit_rect(shots[i], Rect2i(0, 0, 540, 1170), Vector2i(540 * i, 0))
	sheet.resize(1760, 477, Image.INTERPOLATE_LANCZOS)
	sheet.save_png(out.path_join("sheet.png"))
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot() -> Image:
	return get_tree().root.get_texture().get_image()
