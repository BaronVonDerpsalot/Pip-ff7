class_name OptionsMenu
extends CanvasLayer
## The Options menu: text speed, sound volumes, the game-feel effects (screen shake, rumble, hit-stop, the juicy walk
## and run), reduce flashing, the picture (full screen, quality, blur, simple graphics) and remapping the controls, plus the credits. Opened with
## `options` (Esc, the pad's View button) on any painted screen with Pip, from the pause menu (GameMenu), or from the
## title screen. It pauses the game while open, and every change takes effect and is saved at once (GameSettings).
##
## Up and down pick a row, left and right change it, `talk` goes round its choices, opens a page or presses a button,
## and Back leaves a page, then the menu. It looks and handles like the pause menu: UIWindow, MenuNav, MenuPicker,
## ButtonHints and MenuSound.

signal closed

const VIEW := Vector2(1920, 1080)
const ROW_FONT := 42
const VALUE_WIDTH := 460.0
const TITLES := {"main": "Options", "sound": "Sound", "picture": "Picture", "feel": "Shake and feel", "controls": "Controls"}

## Whether the row that closed the menu goes somewhere else (the credits, the debug menu), so that whoever opened it
## doesn't come back.
var went_elsewhere := false

var _rows: Array[Dictionary] = []
var _choice := 0
var _page := "main"
var _main_choice := 0  # the row to come back to from a page
var _names: Array[Label] = []
var _values: Array[OptionValue] = []
var _holders: Array[Control] = []
var _list: VBoxContainer
var _title: Label
var _info: Label
var _hints: ButtonHints
var _picker: MenuPicker
var _nav: MenuNav
var _capturing := &""
var _armed := ""  # the button that asked "sure?" and waits for a second press
var _paused_it := false

static var _open: OptionsMenu


## What a row is set to: words between two arrows, or a volume's blocks. An arrow with nowhere to go is faint.
class OptionValue extends Control:
	var text := ""
	var blocks := -1  # 0 to 10 for a volume, -1 for words
	var arrows := false
	var leads_on := false  # a row that opens a page: one arrow at the right
	var less := true
	var more := true

	func _init() -> void:
		custom_minimum_size = Vector2(VALUE_WIDTH, 56)

	func _draw() -> void:
		var font := UIStyle.menu_font()
		var ink := UIStyle.colour("text")
		var middle := size.y * 0.5
		var base := middle + (font.get_ascent(ROW_FONT) - font.get_descent(ROW_FONT)) * 0.5
		if arrows:
			for side: float in [-1.0, 1.0]:
				var tip := Vector2(6.0 if side < 0.0 else size.x - 6.0, middle)
				draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-side * 20.0, -13.0), tip + Vector2(-side * 20.0, 13.0)]),
						Color(UIStyle.colour("gold"), 1.0 if (less if side < 0.0 else more) else 0.22))
		if leads_on:
			var end := Vector2(size.x - 6.0, middle)
			draw_colored_polygon(PackedVector2Array([end, end + Vector2(-20.0, -13.0), end + Vector2(-20.0, 13.0)]), UIStyle.colour("gold"))
			return
		if blocks < 0:
			if arrows:
				draw_string(font, Vector2(0, base), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, ROW_FONT, ink)
			else:
				draw_string(font, Vector2(0, base), text, HORIZONTAL_ALIGNMENT_RIGHT, size.x, 38, ink)
			return
		for i in 10:
			draw_rect(Rect2(46.0 + i * 24.0, middle - 15.0, 18.0, 30.0),
					UIStyle.colour("gold") if i < blocks else Color(0, 0, 0, 0.45))
		draw_string(font, Vector2(290, base), text, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 290.0 - 44.0, 38, ink)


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
	var root := Control.new()
	root.size = VIEW
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0.05, 0.55)
	dim.size = VIEW
	root.add_child(dim)
	_title = UIStyle.label("", 46, "name")
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_window(root, Rect2(64, 58, 440, 124)).add_child(_title)
	_info = UIStyle.label("", 36)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_window(root, Rect2(550, 58, 1306, 124)).add_child(_info)
	_list = VBoxContainer.new()
	_window(root, Rect2(64, 236, 1792, 704)).add_child(_list)
	_hints = ButtonHints.new()
	_hints.at_foot()
	root.add_child(_hints)
	_picker = MenuPicker.new()
	root.add_child(_picker)
	_nav = MenuNav.new()
	_nav.moved.connect(_on_moved)
	add_child(_nav)
	_show_page("main")
	root.modulate.a = 0.0
	create_tween().tween_property(root, "modulate:a", 1.0, 0.12)


func _window(parent: Control, rect: Rect2) -> UIWindow:
	var w := UIWindow.new()
	w.theme = UIStyle.menu_theme()
	w.position = rect.position
	w.custom_minimum_size = rect.size
	parent.add_child(w)
	return w


# --- Pages ---

func _show_page(page: String) -> void:
	if _page == "main":
		_main_choice = _choice
	_page = page
	_armed = ""
	match page:
		"sound": _rows = _sound_rows()
		"picture": _rows = _picture_rows()
		"feel": _rows = _feel_rows()
		"controls": _rows = _control_rows()
		_: _rows = _main_rows()
	_choice = clampi(_main_choice, 0, _rows.size() - 1) if page == "main" else 0
	_title.text = TITLES[page]
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_names.clear()
	_values.clear()
	_holders.clear()
	var long := _rows.size() > 11   # squeezed, to stay above the buttons' names
	_list.add_theme_constant_override("separation", -7 if long else 4)
	for row in _rows:
		var holder := MarginContainer.new()
		holder.add_theme_constant_override("margin_left", int(MenuPicker.HAND_ROOM))
		holder.add_theme_constant_override("margin_right", 20)
		var line := HBoxContainer.new()
		holder.add_child(line)
		var name_label := UIStyle.label(row.name, ROW_FONT)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(name_label)
		var value := OptionValue.new()
		if row.kind == "bind":
			value.custom_minimum_size.x = 900.0
		line.add_child(value)
		_list.add_child(holder)
		_names.append(name_label)
		_values.append(value)
		_holders.append(holder)
	_picker.point_at(_holders[_choice], true)
	_refresh()


func _back_row(hint: String) -> Dictionary:
	return {"name": "Back", "kind": "button", "hint": hint, "press": _back}


func _page_row(label: String, page: String, hint: String) -> Dictionary:
	return {"name": label, "kind": "page", "hint": hint, "press": func() -> void: _show_page(page)}


func _sound_rows() -> Array[Dictionary]:
	return [
		_volume("Everything", "volume_master", "How loud the whole game is."),
		_volume("Music", "volume_music", "The music."),
		_volume("Effects", "volume_effects", "Farts and other sounds."),
		_volume("Voices", "volume_voice", "How loud everyone talks."),
		_toggle("Spoken voices", "spoken_voices", "Named characters say their lines out loud. Off leaves them babbling."),
		_back_row("Back to Options."),
	]


func _picture_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if GameSettings.has_window():
		rows.append(_toggle("Full screen", "full_screen", "Fill the whole screen, or play in a window."))
	rows.append({"name": "Picture quality", "kind": "pick", "names": Quality.NAMES, "hint": "",
			"say": func() -> String: return Quality.say(Quality.current()) + " Turn it down if the game runs slowly. Some of it shows at the next place.",
			"read": Quality.current,
			"write": Quality.set_tier})
	rows.append({"name": "Tilt-shift blur", "kind": "switch",
			"hint": "Softens the top and bottom of the 3D picture, like a model village. Turn it off if the game runs slowly.",
			"read": ViewPrefs.tilt_shift,
			"write": ViewPrefs.set_tilt_shift})
	if OS.has_feature("android") and DebugMenu.enabled():
		rows.append(_vulkan_row())
	rows.append({"name": "Simple graphics", "kind": "switch",
			"hint": "Turn this on if the game runs slowly even on Low. Colours change a little. It starts the next time the game does.",
			"read": RendererRelaunch.simple_chosen,
			"write": RendererRelaunch.choose_simple})
	rows.append(_back_row("Back to Options."))
	return rows


## The phone's try-out of the Vulkan renderer (RendererRelaunch).
func _vulkan_row() -> Dictionary:
	var on := RendererRelaunch.on_vulkan()
	var hint := "You're on Vulkan. This starts the game again on OpenGL, as does closing it and opening it from its icon." if on \
			else "Vulkan didn't start last time, so this is OpenGL. Your saves and reviews are fine." \
			if RendererRelaunch.phone_vulkan_failed() else \
			"An experiment: starts the game again on Vulkan, with the same saves and reviews. It may run slower and warmer."
	return {"name": "Back to OpenGL" if on else "Try Vulkan", "kind": "button", "hint": hint,
			"sure": "The game restarts, and anything since your last save is lost. Press again to go.",
			"press": RendererRelaunch.swap_phone_renderer}


func _feel_rows() -> Array[Dictionary]:
	return [
		_pick("Screen shake", GameSettings.STRENGTH_NAMES, "shake",
				"How much the screen jolts on a fart or a hit."),
		_pick("Rumble", GameSettings.STRENGTH_NAMES, "rumble",
				"How hard the pad buzzes: farts, hits, and Pip's footfalls on a run."),
		_toggle("Hit-stop", "hit_stop", "A split-second freeze when a hit or a fart lands, so it reads."),
		_toggle("Juicy walk and run", "juicy_moves",
				"Pip squashes as he sets off, bounces in his stride and kicks up dust on a run."),
		_toggle("Reduce flashing", "reduce_flashing",
				"Bright flashes become soft tints, and blinking is held steady."),
		_pick("Camera follows Pip", GameSettings.FOLLOW_NAMES, "camera_follow",
				"From The Divide on, how quickly the camera comes round behind Pip as he walks. Look elsewhere and it leaves you be a moment."),
		_back_row("Back to Options."),
	]


func _main_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = [
		_pick("Text speed", GameSettings.TEXT_SPEED_NAMES, "text_speed",
				"How fast lines type out in conversations. Pressing Talk finishes a line at once."),
		_page_row("Sound", "sound", "How loud the music, the effects and the voices are."),
		_page_row("Picture", "picture", "Full screen, and how much is drawn. Look here if the game runs slowly."),
		_page_row("Shake and feel", "feel", "Screen shake, rumble, flashing, and the bounce in Pip's step."),
		_page_row("Controls", "controls", "Change which keys and pad buttons do what."),
		_toggle("Easy minigames", "easy_minigames", "Slower, roomier, more forgiving minigames, race and tiptoe."),
		{"name": "In fights, foes", "kind": "pick", "names": GameSettings.PACE_NAMES, "setting": "battle_pace", "hint": "",
				"say": func() -> String: return GameSettings.PACE_HELP[GameSettings.value("battle_pace")]},
		{"name": "Timing a fart", "kind": "pick", "names": GameSettings.FART_TAP_NAMES, "setting": "fart_tap", "hint": "",
				"say": func() -> String: return GameSettings.FART_TAP_HELP[GameSettings.value("fart_tap")]},
		_toggle("Turning minimap", "minimap_turns", "The little map turns as you do, so the way ahead is up. Off keeps north at the top."),
	]
	rows.append({"name": "Reset to defaults", "kind": "button", "hint": "Every option and control back as it was.",
			"sure": "Every option and control goes back as it was. Press again to do it.",
			"press": func() -> void:
				GameSettings.reset_all()
				ViewPrefs.set_tilt_shift(true)
				Quality.set_tier(Quality.auto_pick())
				_refresh()
				_info.text = "Done. Everything is back as it was."})
	rows.append({"name": "Credits", "kind": "button", "hint": "Roll the credits, then come back here.",
			"press": func() -> void:
				var tree := get_tree()
				var here := tree.current_scene.scene_file_path if tree.current_scene else ""
				Credits.return_to = "" if here.ends_with("title_screen.tscn") else here
				if Credits.return_to != "":
					SaveGame.hold_place(tree.current_scene)  # or he'd come back to where the place begins
				went_elsewhere = true
				close()
				tree.change_scene_to_file("res://scenes/credits.tscn")})
	if DebugMenu.shown():
		rows.append({"name": "Debug", "kind": "button",
				"hint": "Places, look, weather, Pip, battle, music, saves, FPS (also F1, or Select on the pad). L3 + R3 hides it again.",
				"press": func() -> void:
					went_elsewhere = true
					close()
					DebugMenu.open(get_tree())})
	rows.append(_back_row("Leave the options."))
	return rows


func _control_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = [
		_pick("Pad buttons", GameSettings.PAD_LAYOUTS, "pad_layout",
				"The letters shown for your pad. Nintendo / SNES: X on top, Y left, A right, B bottom. Auto goes by the pad's name."),
	]
	for entry: Array in GameSettings.REMAPPABLE:
		var action: StringName = entry[0]
		if not InputMap.has_action(action):
			continue
		rows.append({"name": entry[1], "kind": "bind", "action": action,
				"hint": "Choose it, then press the new key or pad button. It takes the place of the first one listed."})
	rows.append({"name": "Reset controls", "kind": "button", "hint": "Every key and button back as it was.",
			"sure": "Every key and button goes back as it was. Press again to do it.",
			"press": func() -> void:
				GameSettings.reset_controls()
				GameSettings.save()
				_refresh()
				_info.text = "Done. The controls are back as they were."})
	rows.append(_back_row("Back to Options."))
	return rows


func _pick(label: String, names: Array[String], setting: String, hint: String) -> Dictionary:
	return {"name": label, "kind": "pick", "names": names, "setting": setting, "hint": hint}


func _toggle(label: String, setting: String, hint: String) -> Dictionary:
	return {"name": label, "kind": "toggle", "setting": setting, "hint": hint}


func _volume(label: String, setting: String, hint: String) -> Dictionary:
	return {"name": label, "kind": "volume", "setting": setting, "hint": hint}


func _refresh() -> void:
	for i in _rows.size():
		_fill(_values[i], _rows[i])
	var row := _rows[_choice]
	if _capturing != &"":
		_info.text = "Press the new key or pad button for %s. Esc or the Menu button cancels." % row.name
		_hints.show_hints([])
		return
	_info.text = (row.say as Callable).call() if row.has("say") else row.hint
	var pick := "Change" if row.kind in ["bind", "pick", "toggle", "switch", "volume"] else "Choose"
	var hints: Array = [[ButtonHints.PICK, pick]]
	if _values[_choice].arrows:
		hints = [[ButtonHints.SIDES, "Change"]]
	hints.append([ButtonHints.BACK, "Back"])
	_hints.show_hints(hints)


## Which of its names a "pick" row is on. Like a switch, one kept somewhere other than GameSettings brings its own get and set.
func _picked(row: Dictionary) -> int:
	return row.read.call() if row.has("read") else GameSettings.value(row.setting)


func _fill(v: OptionValue, row: Dictionary) -> void:
	v.arrows = row.kind in ["pick", "toggle", "switch", "volume"]
	v.leads_on = row.kind == "page"
	v.text = ""
	match row.kind:
		"pick":
			var at := _picked(row)
			v.text = row.names[at]
			v.less = at > 0
			v.more = at < row.names.size() - 1
		"toggle":
			v.text = "On" if GameSettings.value(row.setting) else "Off"
		"switch":   # kept somewhere other than GameSettings: the row brings its own get and set
			v.text = "On" if row.read.call() else "Off"
		"volume":
			var volume: float = GameSettings.value(row.setting)
			v.blocks = roundi(volume * 10.0)
			v.text = "%d%%" % roundi(volume * 100.0)
			v.less = v.blocks > 0
			v.more = v.blocks < 10
		"bind":
			if _capturing == row.action:
				v.text = "press a key or button..."
			else:
				v.text = _short(GameSettings.binding_name(row.action, false))
				if row.action != &"creep":
					v.text += "     Pad: " + _short(GameSettings.binding_name(row.action, true))
	v.queue_redraw()


## The first two of an action's keys: "E / Space", out of the five that talk has.
func _short(binding: String) -> String:
	return " / ".join(binding.split(" / ").slice(0, 2))


# --- Input ---

func _input(event: InputEvent) -> void:
	if _capturing != &"":
		_capture(event)
		return
	if is_queued_for_deletion():
		return
	var handled := true
	if _nav.feed(event) or event.is_echo():
		pass
	elif MenuNav.is_pick(event):
		_press()
	elif MenuNav.is_back(event) or event.is_action_pressed(GameSettings.OPTIONS_ACTION) or event.is_action_pressed("menu"):
		_back()
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


## Up and down go round on a press and stop at the ends while held. A held left or right only runs on for a volume.
func _on_moved(dir: Vector2i, repeated: bool) -> void:
	if _capturing != &"" or is_queued_for_deletion():
		return
	if dir.x != 0:
		if not repeated or _rows[_choice].kind == "volume":
			_change(dir.x)
		return
	if repeated and (_choice + dir.y < 0 or _choice + dir.y >= _rows.size()):
		return
	_choice = wrapi(_choice + dir.y, 0, _rows.size())
	_armed = ""
	MenuSound.play(MenuSound.Kind.MOVE)
	_picker.point_at(_holders[_choice])
	_refresh()


func _back() -> void:
	MenuSound.play(MenuSound.Kind.BACK)
	if _page == "main":
		close()
	else:
		_show_page("main")


## Changes the picked row. `round_again` (a press rather than an arrow) goes from the last choice back to the first.
func _change(by: int, round_again := false) -> void:
	var row := _rows[_choice]
	match row.kind:
		"pick":
			var n: int = row.names.size()
			var was := _picked(row)
			var now := wrapi(was + by, 0, n) if round_again else clampi(was + by, 0, n - 1)
			if now == was:
				return
			if row.has("write"):
				row.write.call(now)
			else:
				GameSettings.set_value(row.setting, now)
		"toggle":
			GameSettings.set_value(row.setting, not GameSettings.value(row.setting))
			if row.setting == "full_screen":
				GameSettings.apply_window()
		"switch":
			row.write.call(not row.read.call())
		"volume":
			var was: float = GameSettings.value(row.setting)
			var now := clampf(snappedf(was + by * 0.1, 0.1), 0.0, 1.0)
			if round_again and is_equal_approx(was, 1.0):
				now = 0.0
			if is_equal_approx(now, was):
				return
			GameSettings.set_value(row.setting, now)
			GameSettings.apply_volumes()
		_:
			return
	GameSettings.save()
	_refresh()
	MenuSound.play(MenuSound.Kind.MOVE)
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
	_picker.flash()
	match row.kind:
		"button", "page":
			if row.has("sure") and _armed != row.name:
				_armed = row.name
				MenuSound.play(MenuSound.Kind.NO)
				_info.text = row.sure
				return
			_armed = ""
			if row.name != "Back":  # Back has its own sound
				MenuSound.play(MenuSound.Kind.PICK)
			(row.press as Callable).call()
		"bind":
			_capturing = row.action
			_nav.rest()
			MenuSound.play(MenuSound.Kind.PICK)
			_refresh()
		_:
			_change(1, true)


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
		_picker.flash()
		MenuSound.play(MenuSound.Kind.PICK)
		if not taken.is_empty():
			_info.text = "That was on %s, which no longer has it." % ", ".join(taken.map(_action_name))
		return
	MenuSound.play(MenuSound.Kind.BACK)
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
	_open = null
	queue_free()
	closed.emit()
