extends Node
## Pipdoku on a phone-shaped screen, played with a real finger, with two pictures into the folder named after `--`:
## a wrong symbol that fits, and Pip's suggestion. docs/recipes/delivery.md, "Pipdoku as a phone app".
##   xvfb-run -a -s "-screen 0 1080x2340x24" godot --path . --rendering-method gl_compatibility --resolution 540x1170 res://tools/pipdoku_probe/look.tscn -- /tmp/out

var app: Node


func _ready() -> void:
	get_tree().root.content_scale_size = Vector2i(1080, 1920)
	get_tree().root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	_go.call_deferred()


func _go() -> void:
	var out := OS.get_cmdline_user_args()[0]
	app = (load("res://scenes/pipdoku/pipdoku_app.tscn") as PackedScene).instantiate()
	add_child(app)
	await _wait(1.0)
	app.call("_start", 2)
	while app.get("_state") != "playing":
		await _wait(0.1)
	var board: Array = app.get("_board")
	var solution: Array = app.get("_solution")
	var at := -1
	var wrong := 0
	for i in 81:
		for d in [1, 2, 6, 7]:   # the left of the palette, where the game's stick would take the finger
			if at < 0 and i % 9 < 4 and board[i] == 0 and d != solution[i] and app.call("_allowed", board, i, d):
				at = i
				wrong = d
	var cell: float = app.get("_cell")
	await _touch(app.get("_origin") + Vector2(at % 9 + 0.5, at / 9 + 0.5) * cell)
	await _touch((app.call("_pad_box", wrong) as Rect2).get_center())
	print("PROBE a finger places it: ", "PASS" if (app.get("_board") as Array)[at] == wrong else "FAIL")
	print("PROBE no stick: ", "PASS" if get_tree().root.find_children("*", "TouchControls", true, false).is_empty() else "FAIL")
	await _wait(0.6)
	get_viewport().get_texture().get_image().save_png(out + "/wrong.png")
	await _touch((app.call("_pad_box", 0) as Rect2).get_center())
	await _touch((app.call("_ask_box") as Rect2).get_center())
	await _wait(1.0)
	get_viewport().get_texture().get_image().save_png(out + "/hint.png")
	get_tree().quit()


func _touch(where: Vector2) -> void:
	for down: bool in [true, false]:
		var finger := InputEventScreenTouch.new()
		finger.position = get_viewport().get_final_transform() * where
		finger.pressed = down
		Input.parse_input_event(finger)
		await _wait(0.1)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
