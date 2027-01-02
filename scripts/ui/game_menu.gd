class_name GameMenu
extends CanvasLayer
## Autoload (PauseMenu): the FF7-style pause menu. `menu` (Start, Tab) opens it on any screen Pip walks on,
## pausing the game; `cancel` (B, Escape) backs out a page and closes it from the top. move_up / move_down
## pick, `talk` takes. Pages:
## - the party: each member's portrait slot, level, hit points and wind (what farts cost), with the commands,
##   the time played, the pebbles and where Pip is beside it;
## - Items: what Pip carries (Inventory); a wind item refills his wind;
## - Gear: once he has any (Gear): what he bonks with, which clothes count and the odd thing, and what he is seen in, which may differ;
## - Farts: his fart abilities, what each costs and where it works. A field one (Toot) closes the menu and lets
##   it off, as the fart button does; the rest only work in a fight (combat is parked: Later, Combat);
## - Status: Pip's sheet;
## - Quests: the quest log (QuestLogPanel);
## - Map: the full map (WorldMapPanel), dim where there is none (painted screens);
## In the 3D world (a scene with `save_spot`) Tab, Esc and the pad's Start open it, and the pad's Select (View) opens the
## map (world_map_hud.gd); Save works anywhere there, because no save toad stands in the 3D districts.
## - Save: only beside a save point (a node in the group "save_point", the save toad), as in FF7; it opens
##   the save slots (SaveMenu). Away from one it says so;
## - Camera: photo mode (PhotoMode); Album: the photos Pip has taken (AlbumPanel); Stats: what he has really
##   done this run (PlayStats). These three are left out of the Christmas builds (Release.extras);
## - Title screen: saves Pip where he stands and goes to the title, where Quit is;
## - Options: the Options menu (OptionsMenu), which Esc or the pad's View button open too; Back comes back here.
## Directions come through MenuNav (one step a push, repeats while held), MenuPicker shows the picked row,
## ButtonHints names the buttons and MenuSound makes the noises: the same four in every menu.
## Words and numbers come from res://lines/menu.cfg; the look from the UI theme (UIStyle).

enum Page { PARTY, ITEMS, FARTS, STATUS, QUESTS, SAVE, OPTIONS, MAP, CAMERA, ALBUM, STATS, TITLE, GLOSSARY, GEAR }

const COMMANDS: Array[String] = ["Items", "Gear", "Farts", "Status", "Quests", "Glossary", "Map", "Camera", "Album", "Stats", "Save", "Options", "Title screen"]
const COMMAND_PAGES: Array[Page] = [Page.ITEMS, Page.GEAR, Page.FARTS, Page.STATUS, Page.QUESTS, Page.GLOSSARY, Page.MAP, Page.CAMERA,
		Page.ALBUM, Page.STATS, Page.SAVE, Page.OPTIONS, Page.TITLE]
const EXTRA_PAGES: Array[Page] = [Page.CAMERA, Page.ALBUM, Page.STATS]
## How near Pip must be to a save point for Save to work, in screen pixels.
const SAVE_REACH := 260.0
const TITLE_SCENE := "res://scenes/title_screen.tscn"
const SLOTS := 3  # party rows, as in FF7

var is_open := false
## The frame the menu last closed in, so the press that closed it isn't also a Talk in the 3D world.
var closed_frame := -1
var page := Page.PARTY

var _root: Control
var _pages: Control
var _picker: MenuPicker
var _nav: MenuNav
var _hints: ButtonHints
var _slide: Tween
var _rows: Array[Control] = []  # what the hand can point at on this page
var _enabled: Array[bool] = []
var _sel := 0
var _command := 0  # remembered when going into a page and back
var _info: Label  # the description line on the Items and Farts pages
var _pip: MenuPip  # on the party page
var _party_window: Control
var _busy := false  # the save slots are open over the menu


var _gear_pip: PipLive3D   ## the Gear page's picture of him
var _gear_time := 0.0


func _process(delta: float) -> void:
	if is_open and page == Page.GEAR and is_instance_valid(_gear_pip):
		_gear_time += delta
		var turn := sin(_gear_time * 0.8) * 1.3
		_gear_pip.step(Vector2(sin(turn), cos(turn)), "idle", 1.0, delta)


func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameSettings.ensure()  # volumes, window and remapped controls apply from the first screen on
	Inventory.ensure_started()
	if Release.extras():
		var stats := PlayStats.new()
		stats.name = "PlayStats"
		add_child(stats)
	_root = Control.new()
	_root.size = Vector2(1920, 1080)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.05, 0.45)
	dim.size = _root.size
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	_pages = Control.new()
	_pages.size = _root.size
	_pages.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_pages)
	_hints = ButtonHints.new()
	_hints.at_foot()
	_root.add_child(_hints)
	_picker = MenuPicker.new()
	_root.add_child(_picker)
	_nav = MenuNav.new()
	_nav.moved.connect(_on_moved)
	add_child(_nav)
	visible = false
	Input.joy_connection_changed.connect(_on_pad_changed)
	for pad in Input.get_connected_joypads():
		CartridgeTilt.apply(pad)  # the NES cartridge's tilt stays muted outside the games made for it


## The pad in use came unplugged (or its battery went): pause where Start would, so nothing goes on without the
## player, and name the keyboard's keys from here on. The engine already lets go of whatever the pad was holding.
func _on_pad_changed(device: int, connected: bool) -> void:
	if connected:
		CartridgeTilt.apply(device)
	elif CartridgeTilt.handles_loss(device):
		return  # the game that uses the board has its own card for this
	if connected or not Input.get_connected_joypads().is_empty() or not ButtonHints.using_pad():
		return
	ButtonHints.forget()
	if can_open():
		open()
	else:
		MinigameLink.pause()


## Alt-tab in the middle of something that can be lost (a minigame, the barrow race, the murk fight) pauses it, so nobody
## comes back to a failure. Walking about just goes on. Not for probes: their windows are never in front.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready() and _players_run():
		save_for_quit()
	if what != NOTIFICATION_APPLICATION_FOCUS_OUT or not is_node_ready():
		return
	if not _players_run():
		return
	var scene := get_tree().current_scene
	if MinigameLink.active():
		MinigameLink.pause.call_deferred()  # the tree takes no new nodes while it is passing this round
	elif scene != null and scene.has_method("against_the_clock") and scene.call("against_the_clock") and can_open():
		open.call_deferred()


## Not a probe or a screenshot run, which are started with arguments of their own.
func _players_run() -> bool:
	return RendererRelaunch.players_run()


## The window is being closed (the cross, Alt+F4): autosaves Pip where he stands, so quitting loses nothing. In the
## middle of a talk, a screen change or something against the clock the last autosave stands, as it does wherever
## there is nowhere to save (a minigame, the title). Returns whether it saved.
func save_for_quit() -> bool:
	var scene := get_tree().current_scene
	if scene == null or not SaveGame.autosave_enabled or ScreenChanger.busy or DialogueBox.is_open(get_tree()) or Cutscene.running:
		return false
	if scene.has_method("against_the_clock") and scene.call("against_the_clock"):
		return false
	var saved := SaveGame.save(SaveGame.AUTOSAVE, scene)
	SaveGame.finish_writing()  # the picture is written on another thread, and the game is about to go
	return saved


## Whether the menu may open now: on a screen with Pip, with no conversation or screen change going on.
func can_open() -> bool:
	return not is_open and (_on_a_screen() or _in_a_test()) and not get_tree().paused and not ScreenChanger.busy \
			and not DialogueBox.is_open(get_tree())


func open(at: Page = Page.PARTY) -> void:
	if is_open:
		return
	is_open = true
	visible = true
	Inventory.ensure_started()
	get_tree().paused = true
	_command = 0
	_nav.rest()
	MenuSound.play(MenuSound.Kind.PICK)
	_show(at)
	# the windows drop in on their ropes
	_root.position.y = -70.0
	create_tween().tween_property(_root, "position:y", 0.0, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.12)


func close() -> void:
	if not is_open:
		return
	is_open = false
	closed_frame = Engine.get_process_frames()
	_nav.rest()
	get_tree().paused = false
	var t := create_tween()
	t.tween_property(_root, "modulate:a", 0.0, 0.1)
	t.tween_callback(func() -> void: visible = is_open)


func _input(event: InputEvent) -> void:
	ButtonHints.note(event)


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		if event.is_echo():
			return
		GameSettings.ensure()  # makes the options action; Continue can land in the 3D world with no painted screen first
		# a painted screen's Pip opens Options on Esc and View; the 3D scenes have no such handler, so they open this
		var asked := event.is_action_pressed("menu") or (_in_3d() and event.is_action_pressed(GameSettings.OPTIONS_ACTION))
		var room := _room()
		if room != null and room.captive and event.is_action_pressed("cancel"):
			asked = false   # on the decks or in the bath, Esc is his way out
		if asked and can_open():
			get_viewport().set_input_as_handled()
			open()
		return
	if _busy:
		return
	get_viewport().set_input_as_handled()
	if _nav.feed(event) or event.is_echo():
		return
	if MenuNav.is_pick(event):
		_take()
	elif event.is_action_pressed("menu"):
		_back(true)
	elif MenuNav.is_back(event):
		_back(false)
	elif event.is_action_pressed("fart") and page == Page.PARTY and is_instance_valid(_pip):
		_pip.fart(_party_window)


func _on_moved(dir: Vector2i, repeated: bool) -> void:
	if is_open and not _busy and dir.y != 0:
		_move(dir.y, repeated)
	elif is_open and not _busy and dir.x != 0 and page == Page.GEAR and not repeated:
		_change_gear(dir.x)


## A press goes round from the last row to the first; a held direction stops at the end.
func _move(step: int, repeated := false) -> void:
	if _rows.size() < 2 or (repeated and (_sel + step < 0 or _sel + step >= _rows.size())):
		return
	_sel = wrapi(_sel + step, 0, _rows.size())
	MenuSound.play(MenuSound.Kind.MOVE)
	_point()
	_describe()


func _back(close_all: bool) -> void:
	MenuSound.play(MenuSound.Kind.BACK)
	if close_all or page == Page.PARTY:
		close()
	else:
		_show(Page.PARTY)


func _take() -> void:
	match page:
		Page.PARTY:
			_command = _sel
			_picked()
			var to := _page_of(_sel)
			if to == Page.OPTIONS:
				_open_options()
			elif to == Page.SAVE and _near_save_point():
				_open_slots()
			elif to == Page.QUESTS:
				_open_quests()
			elif to == Page.GLOSSARY:
				_open_glossary()
			elif to == Page.CAMERA:
				if _room() == null:
					_open_camera()
				else:
					_refused("Not in here. It's rude.")
			elif to == Page.ALBUM:
				_open_album()
			elif to == Page.MAP:
				_open_map()
			else:
				_show(to)
		Page.ITEMS:
			_use_item()
		Page.GEAR:
			_change_gear()
		Page.FARTS:
			_use_fart()
		Page.TITLE:
			if _sel == 0:
				_go_to_title()
			else:
				_back(false)
		Page.STATUS, Page.SAVE, Page.STATS:
			_back(false)


func _picked() -> void:
	MenuSound.play(MenuSound.Kind.PICK)
	_picker.flash()


func _refused(why: String) -> void:
	MenuSound.play(MenuSound.Kind.NO)
	_picker.refuse()
	_say(why)


# --- Pages -------------------------------------------------------------------------------------------------

func _show(to: Page) -> void:
	page = to
	for child in _pages.get_children():
		child.queue_free()
	_rows.clear()
	_enabled.clear()
	_info = null
	_sel = 0
	match to:
		Page.PARTY:
			_build_party()
			_sel = _command
		Page.ITEMS:
			_build_items()
		Page.GEAR:
			_build_gear()
		Page.FARTS:
			_build_farts()
		Page.STATUS:
			_build_status()
		Page.SAVE:
			_build_save()
		Page.STATS:
			_build_stats()
		Page.TITLE:
			_build_title()
	_name_buttons()
	_point.call_deferred(true)
	_describe.call_deferred()
	_pages.position.x = 26.0
	if _slide != null:
		_slide.kill()
	_slide = create_tween()
	_slide.tween_property(_pages, "position:x", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _name_buttons() -> void:
	var back := [ButtonHints.BACK, "Close" if page == Page.PARTY else "Back"]
	match page:
		Page.PARTY:
			_hints.show_hints([[ButtonHints.PICK, "Choose"], back])
		Page.TITLE:
			_hints.show_hints([[ButtonHints.PICK, "Choose"], back])
		Page.ITEMS, Page.FARTS:
			_hints.show_hints([[ButtonHints.PICK, "Use"], back] if not _rows.is_empty() else [back])
		Page.GEAR:
			_hints.show_hints([[ButtonHints.PICK, "Change"], back])
		_:
			_hints.show_hints([back])


func _build_party() -> void:
	var party := _window(Rect2(64, 62, 1384, 786))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 30)
	party.add_child(list)
	for i in SLOTS:
		if i < GameState.party.size():
			list.add_child(_member_row(GameState.party[i]))
		else:
			var empty := Control.new()
			empty.custom_minimum_size.y = 200
			list.add_child(empty)
	_party_window = party
	_pip = MenuPip.new()
	_pip.position = Vector2(1446 - MenuPip.PICTURE.x, 846 - MenuPip.PICTURE.y)
	_pages.add_child(_pip)
	_build_nudge()

	var commands := _window(Rect2(1494, 62, 362, 0))
	var column := _column(commands, 6)
	var savable := _near_save_point()
	var names := command_names()
	var long := names.size() > 7  # with the extras the list is squeezed to stay clear of the clock
	column.add_theme_constant_override("separation", 5 if long else 10)
	for i in names.size():
		var to := _page_of(i)
		var ok := (to != Page.SAVE or savable) and (to != Page.MAP or _map_hud() != null) and (to != Page.CAMERA or _room() == null)
		var l := UIStyle.label(names[i], 38 if long else 46, "text" if ok else "dim")
		l.custom_minimum_size.x = 200
		_indent(column, l)
		_rows.append(l)
		_enabled.append(true)  # a dim Save still opens, to say why it can't; a dim Map only buzzes

	var clock := _window(Rect2(1490, 742 if long else 640, 362, 0))
	var c := _column(clock, 4)
	c.add_child(_pair("Time", SaveGame.format_time(GameState.play_seconds()), 300))
	c.add_child(_pair("Pebbles", str(GameState.pebbles), 300))

	var place := UIStyle.label(_place_name(), 44)
	place.add_theme_font_override("font", UIStyle.sign_font("place"))
	place.add_theme_color_override("font_color", Rustic.CREAM)
	place.reset_size()
	var where := LanternBits.board(Vector2(maxf(place.get_minimum_size().x + 120.0, 420.0), 76.0))
	where.position = Vector2(1868.0 - where.size.x, 892.0)
	place.size = where.size
	place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	where.add_child(place)
	_pages.add_child(where)


## What to do next, in the room under the party: the quest log's own line, so nobody has to go looking for it.
func _build_nudge() -> void:
	var words := QuestNudge.log_line()
	if words == "" or GameState.party.size() >= SLOTS:
		return
	var lines := ceilf(UIStyle.theme().default_font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 35).x / 540.0)
	var box := LanternBits.note("What now?", words, Vector2(660, 134 + 44 * clampf(lines, 2.0, 4.0)))
	box.position = Vector2(112, 806 - box.size.y)
	_pages.add_child(box)


func _member_row(id: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	row.add_child(_portrait(id, 226))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	row.add_child(column)
	column.add_child(UIStyle.label(String(Inventory.member(id, "name", id)), 68, "name"))
	var s: Dictionary = Inventory.stats(id)
	if Inventory.fights():
		column.add_child(_pair("LV", str(Inventory.member(id, "level", 1)), 220))
		column.add_child(_gauge("HP", s.hp, int(Inventory.member(id, "hp_max", 1)), "hp"))
	else:
		column.add_child(UIStyle.label(String(Inventory.member(id, "title", "")), 36, "dim"))
	column.add_child(_gauge("Wind", s.wind, int(Inventory.member(id, "wind_max", 1)), "wind"))
	return row


func _build_items() -> void:
	_title_and_info("Items")
	var list := _window(Rect2(64, 242, 1792, 690))
	var column := _column(_scroll(list), 4)
	var held := Inventory.held_items()
	if held.is_empty():
		column.add_child(UIStyle.label("Nothing. Not even lint.", 0, "dim"))
		return
	for id in held:
		var usable := String(Inventory.item(id, "use", "")) != ""
		var row := _pair(String(Inventory.item(id, "name", id)), "×%d" % GameState.item_count(id), 1100, "text" if usable else "dim")
		_indent(column, row)
		_rows.append(row)
		_enabled.append(usable)
		row.set_meta("id", id)


## What he is seen with, a row each: [name, the place]. Numbers aren't chosen: the best he owns counts (Gear).
const GEAR_ROWS := [["Bonks with", "hand"], ["Seen on his head", "head"], ["Seen round his neck", "neck"], ["Seen on his back", "back"]]


func _build_gear() -> void:
	_title_and_info("Gear")
	var list := _window(Rect2(64, 242, 1312, 690))
	var column := _column(list, 14)
	for spec: Array in GEAR_ROWS:
		var have := _gear_choices(spec)
		if spec[1] == "back" and have.size() < 2:
			continue
		var id := PipWear.chosen(spec[1])
		var words := "Nothing" if id == "" else String(Inventory.item(id, "name", id))
		if id == "" and spec[1] == "head" and PipHat.worn():
			words = String(Inventory.item(PipHat.ITEM, "name", "His hat"))
		var things := have.size() - (0 if spec[1] == "hand" else 1)
		if things > 1 or (spec[1] != "hand" and things == 1):
			words = "%s  (%d/%d)" % [words, have.find(id) + (1 if spec[1] == "hand" else 0), things]
		var row := _pair(spec[0], words, 1100, "text")
		_indent(column, row)
		_rows.append(row)
		_enabled.append(true)
		row.set_meta("spec", spec)
		row.set_meta("id", id)
	var off := PackedStringArray()
	for odd in Gear.owned("odd"):
		off.append(String(Inventory.item(odd, "name", odd)))
	if not off.is_empty():
		column.add_child(UIStyle.label("Working for him: %s" % ", ".join(off), 30, "dim"))
	var pip := _window(Rect2(1426, 242, 430, 0))
	var c := _column(pip, 8)
	c.add_child(UIStyle.label("Pip", 40, "name"))
	# Him as he is in it all, turning from side to side (the user, 2027-01-01).
	_gear_pip = PipLive3D.new()
	PipWear.armed += 1   # what he bonks with is in his hand here too
	_gear_pip.tree_exited.connect(func() -> void: PipWear.armed -= 1, CONNECT_ONE_SHOT)
	c.add_child(_gear_pip)
	_gear_pip.viewport.msaa_3d = Viewport.MSAA_4X
	var picture := TextureRect.new()
	picture.texture = _gear_pip.viewport.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(360, 360)
	c.add_child(picture)
	c.add_child(_pair("Bonk", str(Gear.bonk_shown()), 360))
	c.add_child(_pair("Toughness", str(Gear.toughness()), 360))


## Nothing ("") and then everything he owns that goes there, in the file's order. Something in his hand is never nothing.
func _gear_choices(spec: Array) -> Array[String]:
	var choices: Array[String] = []
	if spec[1] != "hand":
		choices.append("")
	for id in Inventory.data().get_sections():
		var item := id.trim_prefix("item.")
		if id.begins_with("item.") and PipWear.place_of(item) == spec[1] and GameState.has_item(item):
			choices.append(item)
	return choices


## On to the next thing he owns for that row (or back, `step` -1). Only what is seen changes.
func _change_gear(step := 1) -> void:
	var spec: Array = _rows[_sel].get_meta("spec")
	var now := String(_rows[_sel].get_meta("id"))
	var choices := _gear_choices(spec)
	if choices.size() < 2:
		_refused("Nothing else for that yet.")
		return
	var next := choices[wrapi(maxi(choices.find(now), 0) + step, 0, choices.size())]
	if next == "":
		PipWear.take_off(spec[1])
	else:
		PipWear.put_on(next)
	var keep := _sel
	_show(Page.GEAR)
	_sel = keep
	_point.call_deferred(true)
	_describe.call_deferred()
	_picked()


func _build_farts() -> void:
	_title_and_info("Farts")
	var list := _window(Rect2(64, 242, 1312, 690))
	var column := _column(list, 4)
	var level := int(Inventory.member("pip", "level", 1))
	for id in Inventory.fart_ids():
		var known := level >= int(Inventory.fart(id, "level", 1))
		var where := String(Inventory.fart(id, "where", "battle"))
		var name := String(Inventory.fart(id, "name", id)) if known else "? ? ?"
		var right := ("%d wind" % int(Inventory.fart(id, "wind", 0))) if known else "LV %d" % int(Inventory.fart(id, "level", 1))
		var row := _pair(name, right, 900, "text" if known and where == "field" else "dim")
		_indent(column, row)
		_rows.append(row)
		_enabled.append(known)
		row.set_meta("id", id)
	var pip := _window(Rect2(1426, 242, 430, 0))
	var c := _column(pip, 4)
	c.add_child(UIStyle.label("Pip", 40, "name"))
	var s: Dictionary = Inventory.stats("pip")
	c.add_child(_gauge("Wind", s.wind, int(Inventory.member("pip", "wind_max", 1)), "wind", 140))


func _build_status() -> void:
	var sheet := _window(Rect2(64, 62, 1792, 868))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 60)
	sheet.add_child(row)
	row.add_child(_portrait("pip", 300))
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	row.add_child(left)
	left.add_child(UIStyle.label(String(Inventory.member("pip", "name", "Pip")), 60, "name"))
	left.add_child(UIStyle.label(String(Inventory.member("pip", "title", "")), 36, "dim"))
	var s: Dictionary = Inventory.stats("pip")
	if Inventory.fights():
		left.add_child(_pair("Level", str(Inventory.member("pip", "level", 1)), 520))
		left.add_child(_gauge("HP", s.hp, int(Inventory.member("pip", "hp_max", 1)), "hp"))
	left.add_child(_gauge("Wind", s.wind, int(Inventory.member("pip", "wind_max", 1)), "wind"))
	if Inventory.fights():
		left.add_child(_pair("To next level", str(Inventory.member("pip", "next_level", 0)), 520))
	var gap := Control.new()
	gap.custom_minimum_size.y = 24
	left.add_child(gap)
	if Inventory.fights():
		for key: String in ["strength", "nimbleness", "toot_power", "luck"]:
			left.add_child(_pair(key.capitalize(), str(Inventory.member("pip", key, 0)), 520))
	else:
		for fact: Array in Inventory.data().get_value("about.pip", "facts", []):
			left.add_child(_pair(String(fact[0]), String(fact[1]), 700))
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	row.add_child(right)
	right.add_child(UIStyle.label("Farts known", 40, "label"))
	var level := int(Inventory.member("pip", "level", 1))
	for id in Inventory.fart_ids():
		if level >= int(Inventory.fart(id, "level", 1)):
			right.add_child(UIStyle.label(String(Inventory.fart(id, "name", id))))


## The commands this build shows, in order.
func command_names() -> Array[String]:
	var extras := Release.extras()
	var out: Array[String] = []
	for i in COMMANDS.size():
		if (extras or not COMMAND_PAGES[i] in EXTRA_PAGES) and (COMMAND_PAGES[i] != Page.GEAR or Gear.any_owned() or PipWear.any_owned()):
			out.append(COMMANDS[i])
	return out


func _page_of(row: int) -> Page:
	return COMMAND_PAGES[COMMANDS.find(command_names()[row])]


## What Pip has really done this run (PlayStats), saved with it.
func _build_stats() -> void:
	var sheet := _window(Rect2(360, 90, 1200, 0))
	var c := _column(sheet, 14)
	c.add_child(UIStyle.label("Pip's Acheivments", 56, "name"))
	c.add_child(UIStyle.label("(all true)", 30, "dim"))
	var rows := [
		["Farts let off", PlayStats.count(PlayStats.FARTS)],
		["Villagers who are never getting up again", FartFolk.never_list().size()],
		["Hellos said", PlayStats.hellos()],
		["Ice creams eaten", PlayStats.count(PlayStats.ICE_CREAMS)],
		["Times walked into the pond on purpose", PlayStats.count(PlayStats.PONDS)],
		["Photos in the album", PhotoAlbum.photos().size()],
		["Pebbles", GameState.pebbles],
	]
	for row: Array in rows:
		c.add_child(_pair(String(row[0]), str(row[1]), 1100))
	c.add_child(_pair("Time being brave", SaveGame.format_time(GameState.play_seconds()), 1100))


## Photo mode: the menu goes right away, so it isn't in the picture, and stays shut afterwards.
func _open_camera() -> void:
	close()
	visible = false
	PhotoMode.open(get_tree())


func _open_album() -> void:
	_step_aside()
	await AlbumPanel.open(get_tree()).closed
	_come_back()


## Save away from a save point: says why not. Beside one, Save goes straight to the slot list (_open_slots).
func _build_save() -> void:
	var box := _window(Rect2(460, 300, 1000, 0))
	var c := _column(box, 10)
	c.add_child(UIStyle.label("Save", 46, "name"))
	# in 3D there is no toad to find: saving is off only while something has hold of him
	var why := UIStyle.label("Not just now. Pip's in the middle of something." if _in_3d()
			else "You can only save beside a save point.\n(The toad. He'll remember. Mostly.)")
	why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	why.custom_minimum_size.x = 880
	c.add_child(why)


## Leaving for the title: the game saves itself first, so there is nothing to lose and nothing to remember.
func _build_title() -> void:
	var box := _window(Rect2(460, 300, 1000, 0))
	var c := _column(box, 14)
	c.add_child(UIStyle.label("Back to the title screen?", 46, "name"))
	# the Strand road saves at its gate only: don't promise a save that won't happen
	var saves := SaveGame.autosave_enabled
	var what := UIStyle.label("Pip is saved where he stands, and Continue picks him up again." if saves
			else "No saving as you go here. Anything since the last save will be lost.")
	what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	what.custom_minimum_size.x = 880
	c.add_child(what)
	_info = what  # says so here if the save fails
	for words: String in ["Save and go" if saves else "Go anyway", "Stay here"]:
		var row := UIStyle.label(words)
		_indent(c, row)
		_rows.append(row)
		_enabled.append(true)


# --- What the commands do -------------------------------------------------------------------------------

func _use_item() -> void:
	if _rows.is_empty():
		return
	var id := String(_rows[_sel].get_meta("id"))
	var said := Inventory.use_item(id)
	if said == "":
		_refused("Can't use that here." if String(Inventory.item(id, "use", "")) == "" else "Pip's wind is already full.")
		return
	var keep := _sel
	_show(Page.ITEMS)
	_sel = mini(keep, maxi(0, _rows.size() - 1))
	_point.call_deferred(true)
	_say.call_deferred(said)
	_picked()


func _use_fart() -> void:
	if _rows.is_empty():
		return
	if not _enabled[_sel]:
		_refused("Pip hasn't learnt that one yet.")
		return
	var id := String(_rows[_sel].get_meta("id"))
	if String(Inventory.fart(id, "where", "battle")) != "field":
		_refused("Only in a fight.")
		return
	var pip: Node = get_tree().current_scene.get("pip") if _on_a_screen() and not _in_3d() else null
	close()
	Inventory.spend_wind_on(FartMoves.Level.TOOT)
	var room := _room()
	if pip != null and pip.has_method("fart"):
		pip.call_deferred("fart")
	elif room != null:
		room.press_fart.call_deferred()
	elif _in_3d() and get_tree().current_scene.has_method("let_fart"):
		get_tree().current_scene.call_deferred("let_fart")


## The menu goes first, so it isn't in the save's picture. If the save fails Pip stays put, and the menu says so.
func _go_to_title() -> void:
	_picked()
	var tree := get_tree()
	_busy = true
	_root.visible = false
	var saved := await SaveGame.autosave_now(tree)
	_busy = false
	_root.visible = true
	if not saved and SaveGame.autosave_enabled:
		_show(Page.TITLE)
		_refused("The save wouldn't take, so Pip is staying put. Is the disk full?")
		return
	close()
	visible = false
	ScreenChanger.go(TITLE_SCENE, &"")


## The quest log (QuestLogPanel) over the game, with this menu out of the way. Back to the party page after.
func _open_glossary() -> void:
	_step_aside()
	await GlossaryPanel.open(get_tree()).closed
	_come_back()


func _open_quests() -> void:
	_step_aside()
	await QuestLogPanel.open(get_tree()).closed
	_come_back()


## The full map over the game, with this menu out of the way. Back to the party page after.
func _open_map() -> void:
	var hud := _map_hud()
	if hud == null:
		MenuSound.play(MenuSound.Kind.NO)
		_picker.refuse()
		return
	_step_aside()
	await hud.open_full().closed
	_come_back()


func _map_hud() -> WorldMapHud:
	if _room() != null:
		return null   # it belongs to the town, which is off
	return get_tree().get_first_node_in_group(WorldMapHud.GROUP) as WorldMapHud


## The Options menu over the game, with this menu out of the way. Back to the party page after, unless something in
## it goes elsewhere (the credits, the debug menu), when this closes too.
func _open_options() -> void:
	_step_aside()
	var options := OptionsMenu.open(get_tree())
	await options.closed
	if options.went_elsewhere:
		_busy = false
		_root.visible = true
		visible = false
		close()
	else:
		_come_back()


func _step_aside() -> void:
	_busy = true
	_nav.rest()
	_root.visible = false


func _come_back() -> void:
	_busy = false
	_root.visible = true
	if is_open:
		_nav.rest()
		_show(Page.PARTY)


## The save slots (SaveMenu, from SaveGame) over the game, with this menu out of the way so the slot's
## picture shows the screen rather than the menu. Back to the party page after.
func _open_slots() -> void:
	_step_aside()
	var slots := SaveMenu.open(get_tree(), SaveMenu.Mode.SAVE)
	await slots.closed
	_come_back()


# --- Helpers ---------------------------------------------------------------------------------------------

func _title_and_info(title: String) -> void:
	var t := _window(Rect2(64, 60, 326, 124))
	t.add_child(UIStyle.label(title, 46, "name"))
	var info := _window(Rect2(436, 60, 1420, 124))
	_info = UIStyle.label("", 36)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	info.add_child(_info)


## Shows the description of the picked row on the Items and Farts pages.
func _describe() -> void:
	if _info == null or _rows.is_empty() or _sel >= _rows.size() or not _rows[_sel].has_meta("id"):
		return
	var id := String(_rows[_sel].get_meta("id"))
	if page == Page.GEAR:
		_info.text = String(Inventory.item(id, "description", "")) if id != "" else "Nothing there."
	elif page == Page.ITEMS:
		_info.text = String(Inventory.item(id, "description", ""))
	elif page == Page.FARTS:
		if not _enabled[_sel]:
			_info.text = "Learnt at level %d." % int(Inventory.fart(id, "level", 1))
		else:
			var where := "  Here and now." if String(Inventory.fart(id, "where", "")) == "field" else "  In a fight."
			_info.text = String(Inventory.fart(id, "description", "")) + (where if Inventory.fights() else "")


func _say(text: String) -> void:
	if _info != null:
		_info.text = text


## Shows the picked row, scrolling to it on a long page. `jump` on a page that has just been built.
func _point(jump := false) -> void:
	if _rows.is_empty() or not is_open:
		_picker.point_at(null)
		return
	_sel = clampi(_sel, 0, _rows.size() - 1)
	var holder := _rows[_sel].get_parent() as Control  # with the hand's room at its left
	var list := holder.get_parent().get_parent() as ScrollContainer
	if list != null:
		list.ensure_control_visible(holder)
	_picker.point_at(holder, jump)


func _window(rect: Rect2) -> UIWindow:
	var w := UIWindow.new()
	w.theme = UIStyle.menu_theme()  # the menus' own lettering; the dialogue box keeps Alegreya
	w.position = rect.position
	w.custom_minimum_size = rect.size
	_pages.add_child(w)
	if rect.position.y < 100.0:
		w.hang()   # the top row of windows hangs on ropes
	return w


func _column(parent: Control, gap: int) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", gap)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(c)
	return c


## A place in `parent` for a list that may grow longer than its window.
func _scroll(parent: Control) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(s)
	return s


## Adds `row` with room on its left for the pointing hand.
func _indent(parent: Control, row: Control) -> void:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", int(MenuPicker.HAND_ROOM))
	m.add_theme_constant_override("margin_right", 14)
	m.add_child(row)
	parent.add_child(m)


## A name on the left and its value on the right, `width` wide.
func _pair(left: String, right: String, width := 330, colour := "text") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.x = width
	var a := UIStyle.label(left, 0, "label" if colour == "text" and width <= 520 else colour)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(a)
	row.add_child(UIStyle.label(right, 0, colour))
	return row


## "HP   40 / 48" over a thin bar.
func _gauge(what: String, now: int, top: int, colour: String, width := 520) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.add_child(_pair(what, "%d / %d" % [now, top], width))
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(width, 16)
	bar.max_value = top
	bar.value = now
	LanternBits.gauge(bar, UIStyle.colour(colour))
	box.add_child(bar)
	return box


## A party member's portrait (res://assets/portraits/<id>.png when it exists), or an initial, in a barrel lid.
func _portrait(id: String, side: float) -> Control:
	var frame := LanternBits.portrait(side)
	var picture := DialogueBox.portrait_for(String(Inventory.member(id, "name", id)))
	if picture != null:
		(frame.get_node("Picture") as TextureRect).texture = picture
	else:
		var initial := UIStyle.label(String(Inventory.member(id, "name", id)).left(1), int(side * 0.6), "dim")
		initial.set_anchors_preset(Control.PRESET_FULL_RECT)
		initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		frame.add_child(initial)
	return frame


func _on_a_screen() -> bool:
	return not SaveGame.spot_of(get_tree().current_scene).is_empty()


## A place of the debug menu's or the review list's that has no save spot of its own, but may be paused and have its options changed.
func _in_a_test() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.has_method("opens_menu") and bool(scene.call("opens_menu"))


## Whether Pip is in the 3D world (a district, the Prologue's land) rather than on a painted screen.
func _in_3d() -> bool:
	var scene := get_tree().current_scene
	return scene != null and not scene is Screen and scene.has_method("save_spot")


## The walk-in room Pip is in (RoomHost), or null.
func _room() -> Room3D:
	var scene := get_tree().current_scene
	return scene.call("room_in") as Room3D if scene != null and scene.has_method("room_in") else null


func _near_save_point() -> bool:
	if not _on_a_screen():
		return false
	if _in_3d():
		var scene := get_tree().current_scene
		return not (scene.has_method("against_the_clock") and scene.call("against_the_clock"))
	var pip := (get_tree().current_scene as Screen).pip as Node2D
	for point in get_tree().get_nodes_in_group(&"save_point"):
		if point is Node2D and (point as Node2D).global_position.distance_to(pip.global_position) <= SAVE_REACH:
			return true
	return false


## The menu's name for a screen (res://lines/menu.cfg, [places]), from its scene path; the current one by default.
func _place_name(scene_path := "") -> String:
	if scene_path == "":
		scene_path = get_tree().current_scene.scene_file_path if get_tree().current_scene != null else ""
	var key := scene_path.get_file().get_basename()
	var places := Inventory.data()
	if not places.has_section_key("places", key) and get_tree().current_scene != null \
			and scene_path == get_tree().current_scene.scene_file_path:
		# A test scene built on a screen (save_toad_test, ui_demo) goes by the screen it's built on.
		var packed := load(scene_path) as PackedScene
		var base := packed.get_state().get_node_instance(0) if packed != null else null
		if base != null:
			key = base.resource_path.get_file().get_basename()
	return String(places.get_value("places", key, key.capitalize()))
