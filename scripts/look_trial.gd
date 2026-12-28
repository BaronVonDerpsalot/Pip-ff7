class_name LookTrial
extends RefCounted
## Look-and-polish trials (the board's "Later: Look and polish") are tried on a screen behind a switch: each
## is off when the screen loads, so the slice looks as it did, and has a debug key to turn it on and off for
## comparing. The keys are added as input actions here, at run time, because input actions are only changed
## in the editor; a trial that is kept gets its action added there instead.


## Debug keys (the trials' F keys, F for the walk area, F3 or the pad's Back for Pip's render modes) work in the
## editor and in debug exports. A release export (the builds the user plays, `docs/recipes/delivery.md`) leaves the
## actions in place but with no keys, so a stray press can't change the look; the "dev" feature tag brings
## them back in a release export.
const PROJECT_DEBUG_ACTIONS: Array[StringName] = [&"debug_walk_area", &"debug_live3d"]


static func keys_on() -> bool:
	return DebugMenu.enabled()


## In a release export, takes the keys off the project's own debug actions. ScreenChanger calls it at start.
static func strip_project_keys() -> void:
	if keys_on():
		return
	for action in PROJECT_DEBUG_ACTIONS:
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)


## Adds a keyboard-only debug action, unless the project already has one by that name. In a release export the
## action is added with no key (keys_on).
static func add_key(action: StringName, key: Key) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	if not keys_on():
		return
	var press := InputEventKey.new()
	press.physical_keycode = key
	InputMap.action_add_event(action, press)


## Shows a line such as "Footprints: on" in the top-left corner for a moment, and prints it.
## `middle` puts it in the top middle, for screens with something of their own in the corner.
static func announce(from: Node, text: String, middle := false) -> void:
	print(text)
	var layer := CanvasLayer.new()
	layer.layer = 120
	var label := Label.new()
	label.text = text
	label.position = Vector2(32, 28 + 52 * _shown)
	if middle:
		label.position.x = 0.0
		label.custom_minimum_size.x = from.get_viewport().get_visible_rect().size.x
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
