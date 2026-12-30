extends Node
## Drives the title, pause, options and save menus with key presses, pad buttons and stick movements, and checks each
## does what it should (THE-253). It uses its own save folder and puts the settings back as they were.
##   godot --headless --path . res://tools/ui/menu_probe/probe.tscn [-- --shots=<folder>]
## With --shots it needs a display (`xvfb-run`, `--resolution 1920x1080`) and saves a picture of every page.

const TITLE := "res://scenes/title_screen.tscn"
const MARSH := "res://scenes/screens/marsh.tscn"

var _fails := 0
var _shots := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots = a.trim_prefix("--shots=").trim_suffix("/") + "/"
			DirAccess.make_dir_recursive_absolute(_shots)
	SaveGame.folder = "user://menu_probe/"
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("PASS  " if ok else "FAIL  ", what)
	_fails += 0 if ok else 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame


func _key(code: Key, down: bool) -> void:
	var k := InputEventKey.new()
	k.physical_keycode = code
	k.keycode = code
	k.pressed = down
	await _send(k)


func _tap(code: Key) -> void:
	await _key(code, true)
	await _key(code, false)


func _pad(button: JoyButton) -> void:
	for down in [true, false]:
		var b := InputEventJoypadButton.new()
		b.button_index = button
		b.pressed = down
		await _send(b)


## One push of the stick and its return, as the stream of events a real one sends.
func _stick(axis: JoyAxis, way: float) -> void:
	for v: float in [0.3, 0.45, 0.62, 0.8, 0.95, 1.0, 0.98, 0.7, 0.4, 0.2, 0.0]:
		var m := InputEventJoypadMotion.new()
		m.axis = axis
		m.axis_value = v * way
		Input.parse_input_event(m)
		await get_tree().process_frame


func _shot(what: String) -> void:
	if _shots == "":
		return
	await _wait(0.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shots + what + ".png")


func _title() -> Node:
	get_tree().change_scene_to_file(TITLE)
	await _wait(0.2)
	while get_tree().current_scene == null or get_tree().current_scene.get("_busy"):
		await _wait(0.1)
	return get_tree().current_scene


## The picked row is inside the window that TVs show (5% in from the edges).
func _on_tv(what: String, rect: Rect2) -> void:
	_check(Rect2(54, 40, 1812, 1000).encloses(rect), "%s is inside a TV's safe edge: %s" % [what, rect])


func _options() -> OptionsMenu:
	return OptionsMenu._open


func _run() -> void:
	var tree := get_tree()
	var settings := FileAccess.get_file_as_string(GameSettings.PATH)
	GameSettings.reset_all()
	SaveGame.clear_all()
	SaveGame.new_game()

	var title := await _title()
	await _shot("title_start")
	_check(title._choices[0] == "Start", "with no save the title offers Start first")
	await _stick(JOY_AXIS_LEFT_Y, 1.0)
	_check(title._choice == 1, "one push of the stick moves one row (now on %d)" % title._choice)
	await _stick(JOY_AXIS_LEFT_Y, -1.0)
	_check(title._choice == 0, "and one push back returns")
	_check(ButtonHints.using_pad(), "the buttons are named for the pad after a stick push")
	await _key(KEY_DOWN, true)
	await _wait(2.5)
	_check(title._choice == title._choices.size() - 1, "a held Down runs to the last row and stops there")
	await _key(KEY_DOWN, false)
	_check(not ButtonHints.using_pad(), "and for the keyboard after a key")
	await _tap(KEY_DOWN)
	_check(title._choice == 0, "a press goes round to the first")
	for item: Label in title._items:
		if item == title._items[-1]:
			_on_tv("the title's last choice", Rect2(900, item.position.y, 100, item.size.y))

	title._choice = title._choices.find("Options")
	title._highlight()
	await _pad(JOY_BUTTON_A)
	await _wait(0.4)
	_check(OptionsMenu.is_open() and tree.paused, "A opens the options from the title")
	await _shot("options_pad")
	await _options_checks()
	_check(not OptionsMenu.is_open() and not tree.paused and not title._busy, "Back returns to a working title")

	SaveGame.new_game()
	tree.change_scene_to_file(MARSH)
	await _wait(1.0)
	for i in 40:
		if DialogueBox.is_open(tree):
			await _tap(KEY_SPACE)
			await _wait(0.1)
	var pause := PauseMenu as GameMenu
	await _tap(KEY_TAB)
	await _wait(0.4)
	_check(pause.is_open, "Tab opens the pause menu")
	await _shot("pause_keys")
	var pip_at: Vector2 = tree.current_scene.pip.global_position
	await _key(KEY_S, true)
	await _wait(2.0)
	await _key(KEY_S, false)
	_check(pause._sel == pause.command_names().size() - 1, "a held S runs to the last command and stops")
	_check(tree.current_scene.pip.global_position == pip_at, "and Pip stands still behind it")
	await _tap(KEY_UP)
	await _wait(0.2)
	await _tap(KEY_ENTER)
	await _wait(0.3)
	_check(OptionsMenu.is_open() and pause.is_open, "Enter on Options opens it over the pause menu")
	await _pad(JOY_BUTTON_B)
	await _wait(0.3)
	_check(not OptionsMenu.is_open() and pause.is_open and tree.paused, "B comes back to the pause menu")
	_check(pause.command_names()[pause._sel] == "Options", "with Options still picked")

	for id in ["old_boot", "fish_bones", "soggy_ticket", "bent_spoon", "odd_glove", "mouldy_crust", "cracked_teacup",
			"tangled_string", "bottle_cap", "chewed_pencil", "teeterlows_spoon", "counted_scoop"]:
		GameState.add_item(id, 1)
	for name_: String in ["Items", "Farts", "Status", "Save", "Title screen"]:
		pause._sel = pause.command_names().find(name_)
		await _pad(JOY_BUTTON_A)
		await _wait(0.3)
		_check(pause.page != GameMenu.Page.PARTY, "A opens %s" % name_)
		await _shot("page_" + name_.to_lower())
		if name_ == "Items":
			await _tap(KEY_UP)
			await _wait(0.5)
			_check(pause._sel == pause._rows.size() - 1 and pause._rows.size() >= 14, "Up goes round to the last of %d items" % pause._rows.size())
			_on_tv("the last item", pause._rows[pause._sel].get_global_rect())
			await _shot("page_items_end")
		if name_ == "Farts":
			_check(pause._rows.size() == Inventory.fart_ids().size() and not Inventory.fights(), "only the farts that work here are listed")
		await _pad(JOY_BUTTON_B)
		await _wait(0.2)
		_check(pause.page == GameMenu.Page.PARTY, "B comes back from %s" % name_)
	pause._sel = pause.command_names().find("Glossary")
	await _pad(JOY_BUTTON_A)
	await _wait(0.3)
	var glossary := tree.root.find_children("*", "GlossaryPanel", false, false)
	_check(glossary.size() == 1 and tree.paused, "A opens the glossary")
	if glossary.size() == 1:
		var panel := glossary[0] as GlossaryPanel
		await _stick(JOY_AXIS_LEFT_Y, 1.0)
		_check(panel.chosen == 1, "one push of the stick goes down one entry")
		await _shot("glossary")
		await _stick(JOY_AXIS_LEFT_X, 1.0)
		_check(panel.shelf == "factions" and panel.chosen == 0, "and one to the right turns to the next shelf")
	await _pad(JOY_BUTTON_B)
	await _wait(0.3)
	_check(pause.is_open and tree.paused and pause.page == GameMenu.Page.PARTY, "B comes back from the glossary to the pause menu")
	await _pad(JOY_BUTTON_START)
	await _wait(0.3)
	_check(not pause.is_open and not tree.paused, "Start closes the pause menu and the game goes on")

	await _save_checks()

	title = await _title()
	await _shot("title_continue")
	_check(title._choices[0] == "Continue", "with a save the title offers Continue first")

	# Credits from the pause menu's options: the pause menu mustn't come back over them.
	tree.change_scene_to_file(MARSH)
	await _wait(1.0)
	pause.open()
	pause._sel = pause.command_names().find("Options")
	await _tap(KEY_ENTER)
	await _wait(0.3)
	await _pick_row("Credits")
	await _wait(0.5)
	_check(tree.current_scene is Credits and not pause.is_open and not tree.paused, "Credits rolls with the menus shut and the game running")

	SaveGame.clear_all()
	GameSettings.reset_all()
	if settings != "":
		var f := FileAccess.open(GameSettings.PATH, FileAccess.WRITE)
		f.store_string(settings)
	print("MENU PROBE ", "PASS" if _fails == 0 else "FAIL (%d)" % _fails)
	tree.quit(0 if _fails == 0 else 1)


func _pick_row(row: String) -> void:
	var o := _options()
	for i in o._rows.size():
		if o._rows[i].name == row:
			o._choice = i
			o._picker.point_at(o._holders[i])
			o._refresh()
	await _tap(KEY_ENTER)
	await _wait(0.2)


## Starts and ends on the Options menu's first page; leaves it closed.
func _options_checks() -> void:
	var o := _options()
	await _stick(JOY_AXIS_LEFT_X, 1.0)
	_check(GameSettings.text_speed == 2, "one push right changes the text speed by one")
	await _tap(KEY_RIGHT)
	await _tap(KEY_RIGHT)
	_check(GameSettings.text_speed == 3, "arrows stop at the last choice")
	await _tap(KEY_ENTER)
	_check(GameSettings.text_speed == 0, "a press goes round to the first")
	for page: Array in [["Sound", "sound"], ["Shake and feel", "feel"], ["Controls", "controls"]]:
		await _pick_row(page[0])
		_check(o._page == page[1], "%s opens its page" % page[0])
		await _shot("options_" + str(page[1]))
		if page[1] == "sound":
			await _key(KEY_LEFT, true)
			await _wait(2.5)
			await _key(KEY_LEFT, false)
			_check(is_zero_approx(GameSettings.volume_master), "a held Left runs the volume down to nothing")
		if page[1] == "controls":
			await _pick_row("Fart")
			_check(o._capturing == &"fart", "Fart waits for a new key")
			await _shot("options_capture")
			await _tap(KEY_G)
			_check(GameSettings.binding_name(&"fart", false).begins_with("G"), "and takes it")
			await _pick_row("Reset controls")
			_check(GameSettings.binding_name(&"fart", false).begins_with("G"), "one press on Reset controls only asks")
			await _tap(KEY_ENTER)
			_check(GameSettings.binding_name(&"fart", false) == "Q", "the second does it")
		_on_tv("the last row of %s" % page[0], o._holders[-1].get_global_rect())
		await _pad(JOY_BUTTON_B)
		await _wait(0.2)
		_check(o._page == "main" and o._rows[o._choice].name == page[0], "B comes back to %s" % page[0])
	_on_tv("the last option", o._holders[-1].get_global_rect())
	await _pick_row("Reset to defaults")
	_check(is_zero_approx(GameSettings.volume_master), "one press on Reset only asks")
	await _tap(KEY_ENTER)
	_check(is_equal_approx(GameSettings.volume_master, 1.0) and GameSettings.text_speed == 1, "the second resets")
	await _tap(KEY_ESCAPE)
	await _wait(0.3)


func _save_checks() -> void:
	var tree := get_tree()
	var got := [-9]
	for round_ in 2:
		var menu := SaveMenu.open(tree, SaveMenu.Mode.SAVE)
		menu.closed.connect(func(slot: int) -> void: got[0] = slot)
		await _wait(0.5)
		if menu._info == null:  # headless draws no frames, so the slot's picture never comes
			_check(DisplayServer.get_name() == "headless", "the save list opens")
			menu._close(-1)
			SaveGame.save(1, tree.current_scene)
			return
		await _shot("save_%d" % round_)
		await _tap(KEY_ENTER)
		if round_ == 1:
			_check(menu._confirming, "saving over a slot asks first")
			await _shot("save_over")
			await _pad(JOY_BUTTON_B)
			_check(not menu._confirming and is_instance_valid(menu), "B leaves it alone")
			await _tap(KEY_ENTER)
			await _tap(KEY_ENTER)
		await _wait(1.0)
		_check(got[0] == 1, "saving gives slot 1 (%d)" % got[0])
		got[0] = -9
	var load_menu := SaveMenu.open(tree, SaveMenu.Mode.LOAD)
	load_menu.closed.connect(func(slot: int) -> void: got[0] = slot)
	await _wait(0.4)
	await _shot("load")
	await _pad(JOY_BUTTON_B)
	await _wait(0.2)
	_check(got[0] == -1 and not tree.paused, "B backs out of the load list")
