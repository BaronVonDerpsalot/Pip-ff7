class_name LookTrial
extends RefCounted
## Look-and-polish trials (the board's "Later: Look and polish") are tried on a screen behind a switch: each
## is off when the screen loads, so the slice looks as it did, and has a debug key to turn it on and off for
## comparing. The keys are added as input actions here, at run time, because input actions are only changed
## in the editor; a trial that is kept gets its action added there instead.


## Adds a keyboard-only debug action, unless the project already has one by that name.
static func add_key(action: StringName, key: Key) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var press := InputEventKey.new()
	press.physical_keycode = key
	InputMap.action_add_event(action, press)


## Shows a line such as "Footprints: on" in the top-left corner for a moment, and prints it.
static func announce(from: Node, text: String) -> void:
	print(text)
	var layer := CanvasLayer.new()
	layer.layer = 120
	var label := Label.new()
	label.text = text
	label.position = Vector2(32, 28 + 52 * _shown)
	label.add_theme_font_size_override("font_size", 38)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 10)
	layer.add_child(label)
	from.get_tree().root.add_child(layer)
	_shown += 1
	await from.get_tree().create_timer(1.6).timeout
	_shown -= 1
	layer.queue_free()


static var _shown := 0
