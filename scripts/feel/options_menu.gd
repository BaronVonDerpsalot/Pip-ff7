class_name OptionsMenu
extends CanvasLayer
## The Options menu: text speed, the game-feel effects (screen shake, rumble, hit-stop, the juicy walk and
## run), reduce flashing, volumes and remapping the controls, plus the credits. Opened with `options` (Esc, the
## pad's View button) on any screen with Pip, from the pause menu (GameMenu), or from the title screen. It pauses the game while open, and every change
## takes effect and is saved at once (GameSettings).
##
## Up and down pick a row, left and right change it, `talk` opens Controls or presses a button, and
## `options` or Back closes it (or leaves Controls). Placeholder look and font, like DialogueBox: the font
## is still an open decision (BRIEF).

signal closed

const VIEW := Vector2(1920, 1080)

var _rows: Array[Dictionary] = []
var _choice := 0
var _page := "main"
var _labels: Array[Label] = []
var _values: Array[Label] = []
var _list: VBoxContainer
var _title: Label
var _hint: Label
var _capturing := &""
var _paused_it := false

static var _open: OptionsMenu


## Opens the menu on the current scene, unless it's already open. Returns it (or the one already open).
static func open(tree: SceneTree) -> OptionsMenu:
	if is_instance_valid(_open):
		return _open
	GameSettings.ensure()
	var menu := OptionsMenu.new()
	_open = menu
	tree.root.add_child(menu)
	return menu


static func is_open() -> bool:
	return is_instance_valid(_open)


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not get_tree().paused:
		get_tree().paused = true
		_paused_it = true
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.08, 0.07, 0.92)
	style.border_color = Color(0.85, 0.78, 0.62, 0.9)
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(36)
	panel.add_theme_stylebox_override("panel", style)
	panel.position = Vector2(VIEW.x * 0.2, VIEW.y * 0.08)
	panel.size = Vector2(VIEW.x * 0.6, VIEW.y * 0.84)
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	_title = _label(52, Color(0.95, 0.8, 0.5))
	column.add_child(_title)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_list)
	_hint = _label(30, Color(0.85, 0.82, 0.76))
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size = Vector2(0, 90)
	column.add_child(_hint)
	_show_page("main")


func _label(font_size: int, colour: Color) -> Label:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", colour)
	return l


# --- Pages ---

func _show_page(page: String) -> void:
	_page = page
	_choice = 0
	_rows = _main_rows() if page == "main" else _control_rows()
	_title.text = "Options" if page == "main" else "Controls"
	for child in _list.get_children():
		child.queue_free()
	_labels.clear()
	_values.clear()
	for row in _rows:
		var line := HBoxContainer.new()
		var name_label := _label(36, Color.WHITE)
		name_label.text = row.name
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(name_label)
		var value := _label(36, Color(0.96, 0.94, 0.9))
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(value)
		_list.add_child(line)
		_labels.append(name_label)
		_values.append(value)
	_refresh()


func _main_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = [
		_pick("Text speed", GameSettings.TEXT_SPEED_NAMES, "text_speed",
				"How fast lines type out in conversations. Pressing Talk finishes a line at once."),
		_pick("Screen shake", GameSettings.STRENGTH_NAMES, "shake",
				"How much the screen jolts on a fart or a hit."),
		_pick("Rumble", GameSettings.STRENGTH_NAMES, "rumble",
				"How hard the pad buzzes: farts, hits, and Pip's footfalls on a run."),
		_toggle("Hit-stop", "hit_stop", "A split-second freeze when a hit or a fart lands, so it reads."),
		_toggle("Juicy walk and run", "juicy_moves",
				"Pip squashes as he sets off, bounces in his stride and kicks up dust on a run."),
		_toggle("Reduce flashing", "reduce_flashing",
				"Bright flashes become soft tints, and blinking is held steady."),
		_volume("Master volume", "volume_master", "Everything."),
		_volume("Music volume", "volume_music", "The music."),
		_volume("Effects volume", "volume_effects", "Farts and other sounds."),
		{"name": "Simple graphics", "kind": "switch",
				"hint": "Turn this on if the game runs slowly on this computer. The colours change a little. It takes effect the next time the game starts.",
				"read": RendererRelaunch.simple_chosen,
				"write": RendererRelaunch.choose_simple},
		{"name": "Controls", "kind": "button", "hint": "Change which keys and pad buttons do what.",
				"press": func() -> void: _show_page("controls")},
		{"name": "Reset to defaults", "kind": "button", "hint": "Every option and control back as it was.",
				"press": func() -> void:
					GameSettings.reset_all()
					_refresh()},
	]
	rows.append({"name": "Credits", "kind": "button", "hint": "Roll the credits, then come back here.",
			"press": func() -> void:
				var tree := get_tree()
				var here := tree.current_scene.scene_file_path if tree.current_scene else ""
				Credits.return_to = "" if here.ends_with("title_screen.tscn") else here
				if Credits.return_to != "":
					SaveGame.hold_place(tree.current_scene)  # or he'd come back to where the place begins
				close()
				tree.change_scene_to_file("res://scenes/credits.tscn")})
	if DebugMenu.enabled():
		rows.append({"name": "Debug", "kind": "button",
				"hint": "3D places, 3D look, district, weather, Pip, battle, music, babble, saves, FPS (also F1, or Select on the pad).",
				"press": func() -> void:
					close()
					DebugMenu.open(get_tree())})
	rows.append({"name": "Back", "kind": "button", "hint": "Back to the game.", "press": close})
	return rows


func _control_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for entry: Array in GameSettings.REMAPPABLE:
		var action: StringName = entry[0]
		if not InputMap.has_action(action):
			continue
		rows.append({"name": entry[1], "kind": "bind", "action": action,
				"hint": "Press Talk, then a key or pad button: it replaces the first one listed."})
	rows.append({"name": "Reset controls", "kind": "button", "hint": "Every key and button back as it was.",
			"press": func() -> void:
				GameSettings.reset_controls()
				GameSettings.save()
				_refresh()})
	rows.append({"name": "Back", "kind": "button", "hint": "Back to Options.",
			"press": func() -> void: _show_page("main")})
	return rows


func _pick(label: String, names: Array[String], setting: String, hint: String) -> Dictionary:
	return {"name": label, "kind": "pick", "names": names, "setting": setting, "hint": hint}


func _toggle(label: String, setting: String, hint: String) -> Dictionary:
	return {"name": label, "kind": "toggle", "setting": setting, "hint": hint}


func _volume(label: String, setting: String, hint: String) -> Dictionary:
	return {"name": label, "kind": "volume", "setting": setting, "hint": hint}


func _value_text(row: Dictionary) -> String:
	match row.kind:
		"pick":
			return "‹  %s  ›" % row.names[GameSettings.value(row.setting)]
		"toggle":
			return "‹  %s  ›" % ("On" if GameSettings.value(row.setting) else "Off")
		"switch":   # kept somewhere other than GameSettings: the row brings its own get and set
			return "‹  %s  ›" % ("On" if row.read.call() else "Off")
		"volume":
			var v: float = GameSettings.value(row.setting)
			var bars := roundi(v * 10.0)
			return "‹  %s  %3d%%  ›" % ["■".repeat(bars) + "□".repeat(10 - bars), roundi(v * 100.0)]
		"bind":
			if _capturing == row.action:
				return "press a key or button…"
			var key := GameSettings.binding_name(row.action, false)
			if row.action == &"creep":
				return "Key: %s" % key
			return "Key: %s     Pad: %s" % [key, GameSettings.binding_name(row.action, true)]
	return ""


func _refresh() -> void:
	for i in _rows.size():
		var on := i == _choice
		_labels[i].text = ("›  " if on else "    ") + _rows[i].name
		_labels[i].modulate = Color.WHITE if on else Color(1, 1, 1, 0.62)
		_values[i].text = _value_text(_rows[i])
		_values[i].modulate = _labels[i].modulate
	if _capturing != &"":
		_hint.text = "Press the key or pad button for %s. Esc or the Menu button cancels." % _rows[_choice].name
	else:
		_hint.text = _rows[_choice].hint


# --- Input ---

func _input(event: InputEvent) -> void:
	if _capturing != &"":
		_capture(event)
		return
	if event.is_echo() or not event.is_pressed():
		return
	var handled := true
	if event.is_action_pressed(GameSettings.OPTIONS_ACTION) or event.is_action_pressed("ui_cancel"):
		if _page == "main":
			close()
		else:
			_show_page("main")
	elif event.is_action_pressed("move_up") or event.is_action_pressed("ui_up"):
		_choice = wrapi(_choice - 1, 0, _rows.size())
		_refresh()
	elif event.is_action_pressed("move_down") or event.is_action_pressed("ui_down"):
		_choice = wrapi(_choice + 1, 0, _rows.size())
		_refresh()
	elif event.is_action_pressed("move_left") or event.is_action_pressed("ui_left"):
		_change(-1)
	elif event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
		_change(1)
	elif event.is_action_pressed("talk") or event.is_action_pressed("ui_accept"):
		_press()
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


func _change(by: int) -> void:
	var row := _rows[_choice]
	match row.kind:
		"pick":
			var n: int = row.names.size()
			GameSettings.set_value(row.setting, clampi(GameSettings.value(row.setting) + by, 0, n - 1))
		"toggle":
			GameSettings.set_value(row.setting, not GameSettings.value(row.setting))
		"switch":
			row.write.call(not row.read.call())
		"volume":
			GameSettings.set_value(row.setting, clampf(snappedf(GameSettings.value(row.setting) + by * 0.1, 0.1), 0.0, 1.0))
			GameSettings.apply_volumes()
		_:
			return
	GameSettings.save()
	_refresh()
	# Let the player feel what they picked.
	match row.get("setting", ""):
		"shake":
			Feel.shake(0.7)
		"rumble":
			Feel.rumble(&"hit")
		_:
			Feel.rumble(&"tick")


func _press() -> void:
	var row := _rows[_choice]
	match row.kind:
		"button":
			(row.press as Callable).call()
		"bind":
			_capturing = row.action
			_refresh()
		"toggle", "switch", "pick", "volume":
			_change(1)


## While waiting for a new binding: the next key or pad button becomes it. Esc or Menu cancels.
func _capture(event: InputEvent) -> void:
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	if (key == null and pad == null) or not event.is_pressed() or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	var cancel := (key != null and (key.physical_keycode == KEY_ESCAPE or key.keycode == KEY_ESCAPE)) \
			or (pad != null and pad.button_index == JOY_BUTTON_START)
	var action := _capturing
	_capturing = &""
	if not cancel:
		var taken := GameSettings.rebind(action, event)
		GameSettings.save()
		_refresh()
		if not taken.is_empty():
			_hint.text = "That was on %s, which no longer has it." % ", ".join(taken.map(_action_name))
		return
	_refresh()


func _action_name(action: StringName) -> String:
	for entry: Array in GameSettings.REMAPPABLE:
		if entry[0] == action:
			return entry[1]
	return String(action)


func close() -> void:
	GameSettings.save()
	if _paused_it:
		get_tree().paused = false
	closed.emit()
	_open = null
	queue_free()
