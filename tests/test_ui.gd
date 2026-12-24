extends SmokeTest
## The menus and the dialogue box: choices parse and lead to conversations that exist, the menu's data file
## holds everything it promises, and the pause menu opens, pages and closes on a real screen.

const LINE_FILES := ["res://lines/", "res://tools/ui/"]


func test_choice_parsing() -> void:
	var c := DialogueBox.parse_choice("> Yes, sorry. -> mole_sorry")
	check(c.text == "Yes, sorry." and c.goto == "mole_sorry", "choice with a target parsed as %s" % c)
	c = DialogueBox.parse_choice(">(Say nothing.)")
	check(c.text == "(Say nothing.)" and c.goto == "", "choice without a target parsed as %s" % c)


## Every "-> conversation" in a lines file names a conversation in the same file. (In a cutscene "->" names a flag instead.)
func test_choice_targets_exist() -> void:
	var header := RegEx.create_from_string("^==\\s*(\\S+)")
	for dir: String in LINE_FILES:
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".txt") or dir + f == Cutscene.FILE:
				continue
			var path: String = dir + f
			for id in _conversations(path, header):
				for line: Dictionary in DialogueBox.load_conversation(id, path):
					for choice: Dictionary in line.choices:
						if choice.goto != "" and path == Cutscene.FILE:   # an answer in a cutscene sets a flag that the scene goes on to ask about
							check(FileAccess.get_file_as_string(path).contains("\nif %s\n" % choice.goto),
									"%s: choice '%s' in %s sets %s, which nothing asks about" % [path, choice.text, id, choice.goto])
						elif choice.goto != "":
							check(not DialogueBox.load_conversation(choice.goto, path).is_empty(),
									"%s: choice '%s' in %s goes to missing conversation %s" % [path, choice.text, id, choice.goto])


func test_menu_data() -> void:
	var d := Inventory.data()
	check(d.has_section("start"), "lines/menu.cfg has no [start]")
	for id: String in (d.get_value("start", "items", {}) as Dictionary):
		check(d.has_section("item." + id), "starting item %s has no [item.%s]" % [id, id])
	for id: String in d.get_value("start", "party", []):
		check(d.has_section("party." + id), "party member %s has no [party.%s]" % [id, id])
	check(not Inventory.fart_ids().is_empty(), "lines/menu.cfg has no fart abilities")
	check(UIStyle.theme().default_font != null, "the UI theme has no font")


func test_menu_opens_on_a_screen() -> void:
	var menu := get_node_or_null("/root/PauseMenu") as GameMenu
	check(menu != null, "no PauseMenu autoload")
	if menu == null:
		return
	var screen: Node = load("res://scenes/screens/marsh.tscn").instantiate()
	var old := get_tree().current_scene
	get_tree().root.add_child(screen)
	get_tree().current_scene = screen
	await frames(3)
	# The marsh may open its first-visit lines; the menu rightly stays shut while they're up.
	check(not DialogueBox.is_open(get_tree()) or not menu.can_open(), "the menu could open over a conversation")
	for box in get_tree().get_nodes_in_group(&"dialogue_box"):
		box.free()
	check(menu.can_open(), "the menu can't open on the marsh")
	menu.open()
	await frames(2)
	check(get_tree().paused, "the menu didn't pause the game")
	for page: int in [GameMenu.Page.ITEMS, GameMenu.Page.FARTS, GameMenu.Page.STATUS, GameMenu.Page.SAVE]:
		menu._show(page)
		await frames(2)
	menu.close()
	await frames(2)
	check(not get_tree().paused, "closing the menu didn't unpause")
	# A pad that comes unplugged while it is in use pauses; an idle one dropping off under a keyboard player doesn't.
	if Input.get_connected_joypads().is_empty():
		ButtonHints.on_pad = false
		ButtonHints._known = true
		Input.joy_connection_changed.emit(0, false)
		check(not menu.is_open, "unplugging an unused pad paused the game")
		ButtonHints.on_pad = true
		Input.joy_connection_changed.emit(0, false)
		await frames(2)
		check(menu.is_open and get_tree().paused, "unplugging the pad in use didn't pause")
		check(not ButtonHints.on_pad, "the pad's buttons are still named after it is gone")
		menu.close()
		await frames(2)
	get_tree().current_scene = old
	screen.queue_free()
	await frames(2)


func _conversations(path: String, header: RegEx) -> Array[String]:
	var out: Array[String] = []
	for line in FileAccess.get_file_as_string(path).split("\n"):
		var m := header.search(line.strip_edges())
		if m:
			out.append(m.get_string(1))
	return out


## Farts take wind (toot 1, blast 3, mega 5); with no wind left Pip can still toot, for free.
func test_farts_spend_wind() -> void:
	var before := GameState.to_dict()
	GameState.reset()
	Inventory.ensure_started()
	var s := Inventory.stats("pip")
	s.wind = 4
	check(Inventory.wind_allows(FartMoves.Level.MEGA) == FartMoves.Level.BLAST, "4 wind should allow a blast, not a mega")
	Inventory.spend_wind_on(FartMoves.Level.BLAST)
	check(s.wind == 1, "a blast should take 3 wind, left %d" % s.wind)
	Inventory.spend_wind_on(FartMoves.Level.TOOT)
	Inventory.spend_wind_on(FartMoves.Level.TOOT)
	check(s.wind == 0, "toots should stop at 0 wind, left %d" % s.wind)
	check(Inventory.wind_allows(FartMoves.Level.MEGA) == FartMoves.Level.TOOT, "with no wind only a toot is allowed")
	Inventory.refill_wind()
	check(s.wind == int(Inventory.member("pip", "wind_max", 0)), "refill should fill wind")
	GameState.from_dict(before)


## Every kind of file in lines/ is packed into exported builds: the presets list what to include, and a
## built game without lines/menu.cfg starts Pip with no wind, so farts seem not to touch it.
func test_lines_files_are_exported() -> void:
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	var filters := RegEx.create_from_string('include_filter="([^"]*)"').search_all(presets)
	check(not filters.is_empty(), "no include_filter in export_presets.cfg")
	var kinds := {}
	for f in DirAccess.get_files_at("res://lines/"):
		kinds[f.get_extension()] = true
	for m in filters:
		for ext: String in kinds:
			check(m.get_string(1).contains("lines/*." + ext), "an export preset leaves out lines/*.%s files" % ext)


## A stick sends many events for one push; the menus must take one step for it, and none until it has come back.
func test_one_push_is_one_step() -> void:
	var nav := MenuNav.new()
	add_child(nav)
	var steps: Array[Vector2i] = []
	nav.moved.connect(func(dir: Vector2i, _repeated: bool) -> void: steps.append(dir))
	for v: float in [0.3, 0.62, 0.8, 1.0, 0.7, 0.5, 0.65, 0.2, 0.0]:
		var push := InputEventJoypadMotion.new()
		push.axis = JOY_AXIS_LEFT_Y
		push.axis_value = v
		nav.feed(push)
	check(steps == [Vector2i.DOWN], "one push of the stick made these steps: %s" % [steps])
	nav.queue_free()


## The menu sounds that ship in the repo are there: a build without the private click plays them.
func test_menu_sounds_exist() -> void:
	for kind: int in MenuSound.OURS:
		var file := MenuSound.KENNEY + String(MenuSound.OURS[kind][0])
		check(ResourceLoader.exists(file), "no menu sound %s" % file)


## Nothing fights yet, so the menu has no levels, hit points or battle farts; and every item the story gives has its words.
func test_menu_has_nothing_from_another_game() -> void:
	check(not Inventory.fights(), "menu.cfg says something fights: does it?")
	for id in Inventory.fart_ids():
		check(String(Inventory.fart(id, "where")) == "field", "the menu lists a battle fart: %s" % id)
	check(not (Inventory.data().get_value("about.pip", "facts", []) as Array).is_empty(), "the Status page has nothing to say about Pip")
	var gives := RegEx.create_from_string("(?:give|item):([a-z_]+)")
	for file: String in ["res://lines/story_3d.txt", "res://lines/prologue_map.txt"]:
		for m in gives.search_all(FileAccess.get_file_as_string(file)):
			check(Inventory.data().has_section("item." + m.get_string(1)), "no words in menu.cfg for %s (%s)" % [m.get_string(1), file])


func test_the_menu_leads_to_the_title() -> void:
	var menu := get_node_or_null("/root/PauseMenu") as GameMenu
	check(menu.command_names().back() == "Title screen", "the last command isn't the way out")
	check(menu._page_of(menu.command_names().size() - 1) == GameMenu.Page.TITLE, "Title screen opens the wrong page")
	check(ResourceLoader.exists(GameMenu.TITLE_SCENE), "there is no title at %s" % GameMenu.TITLE_SCENE)


func test_lines_name_the_button_in_use() -> void:
	var pad := ButtonHints.on_pad
	var known := ButtonHints._known
	ButtonHints._known = true
	for on_pad: bool in [false, true]:
		ButtonHints.on_pad = on_pad
		var want := GameSettings.binding_name(&"run_toggle", on_pad).get_slice(" / ", 0)
		check(ButtonHints.fill("Press {run_toggle}!") == "Press %s!" % want, "the run button isn't named")
	check(ButtonHints.fill("a {nonsense}") == "a {nonsense}", "it filled in something that isn't an action")
	ButtonHints.on_pad = pad
	ButtonHints._known = known


func test_world_prompts_draw_the_button_in_use() -> void:
	var pad := ButtonHints.on_pad
	var known := ButtonHints._known
	ButtonHints._known = true
	ButtonHints.on_pad = true
	var prompt := WorldPrompt.new()
	add_child(prompt)
	check(prompt.text == "" and not prompt._plate.visible, "an empty prompt shows something")
	prompt.say("{talk} Fennick")
	for on_pad: bool in [true, false]:
		ButtonHints.on_pad = on_pad
		await frames(2)
		var caps := prompt._row.get_children().filter(func(c: Node) -> bool: return c is ButtonHints.Cap)
		var want := GameSettings.binding_name(&"talk", on_pad).get_slice(" / ", 0)
		check(caps.size() == 1 and (caps[0] as ButtonHints.Cap).word == want, "the prompt doesn't draw %s" % want)
		check(prompt.text == want + " Fennick", "the prompt's words are '%s'" % prompt.text)
	prompt.say("")
	check(not prompt._plate.visible, "the prompt is still there with nothing to say")
	prompt.queue_free()
	ButtonHints.on_pad = pad
	ButtonHints._known = known
