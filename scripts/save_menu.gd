class_name SaveMenu
extends CanvasLayer
## The slot list for saving or loading (SaveGame). The save toad opens it to save, the title screen to load,
## and a pause menu can open either:
##   var menu := SaveMenu.open(get_tree(), SaveMenu.Mode.SAVE)
##   var slot: int = await menu.closed  # the slot saved to or loaded, or -1 when the player backed out
## It pauses the game while it's open and puts the pause back as it was. Up and down pick a slot, `talk` (or
## ui_accept) chooses, ui_cancel backs out. Saving over a slot asks once more. In SAVE mode the autosave row is
## shown but can't be picked. A load goes on to the saved screen through ScreenChanger after `closed`. It looks and
## handles like the pause menu: UIWindow, MenuNav, MenuPicker, ButtonHints and MenuSound.

enum Mode { SAVE, LOAD }

signal closed(slot: int)

const THUMB := Vector2(240, 135)
## How long "Saved." shows before the menu closes.
const SAVED_FOR := 0.6

var mode := Mode.SAVE
## True when a save was chosen but the file couldn't be written (`closed` then gives -1).
var failed := false
var _screen: Node
var _thumb: Image
var _slots: Array[Dictionary] = []
var _rows: Array[Control] = []
var _choice := 0
var _confirming := false
var _info: Label
var _hints: ButtonHints
var _picker: MenuPicker
var _nav: MenuNav
var _was_paused := false
var _ready_for_input := false


## Opens the menu over the current scene. In SAVE mode the current scene must be a Screen; otherwise it
## closes at once with -1 (await `closed` as usual).
static func open(tree: SceneTree, how: Mode) -> SaveMenu:
	var menu := SaveMenu.new()
	menu.mode = how
	tree.root.add_child(menu)
	return menu


func _ready() -> void:
	layer = 90  # under ScreenChanger's fade (100), over the screen and any dialogue box
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	get_tree().paused = true
	_screen = SaveGame.current_screen(get_tree())
	if mode == Mode.SAVE and _screen == null:
		_close.call_deferred(-1)  # after the caller has started awaiting `closed`
		return
	visible = false
	if mode == Mode.SAVE and DisplayServer.get_name() != "headless":  # nothing is ever drawn there, so it would wait for good
		# The slot's picture is the screen as it is now, before the menu (and a closing dialogue box) cover it.
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		_thumb = SaveGame.snapshot(get_viewport())
	_build()
	visible = true
	_ready_for_input = true


func _build() -> void:
	_slots = SaveGame.slots()
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.05, 0.5 if mode == Mode.SAVE else 0.7)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var title := UIStyle.label("Save" if mode == Mode.SAVE else "Load", 46, "name")
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_window(Rect2(264, 58, 252, 110)).add_child(title)
	_info = UIStyle.label("", 38)
	_info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_window(Rect2(562, 58, 1094, 110)).add_child(_info)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 20)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	_window(Rect2(264, 220, 1392, 715)).add_child(column)
	for info in _slots:
		var row := _row(info)
		column.add_child(row)
		_rows.append(row)
	_hints = ButtonHints.new()
	_hints.at_foot(1650.0)
	add_child(_hints)
	_picker = MenuPicker.new()
	add_child(_picker)
	_nav = MenuNav.new()
	_nav.moved.connect(_on_moved)
	add_child(_nav)
	_choice = _first_choice()
	_picker.point_at(_rows[_choice], true)
	_refresh()


func _window(rect: Rect2) -> UIWindow:
	var w := UIWindow.new()
	w.theme = UIStyle.menu_theme()
	w.position = rect.position
	w.custom_minimum_size = rect.size
	add_child(w)
	return w


## Starts on the slot last used, else the newest save (loading) or the first empty slot (saving).
func _first_choice() -> int:
	var want := SaveGame.last_slot
	if want < 0 and mode == Mode.LOAD:
		want = SaveGame.latest()
	if want < 0:
		for info in _slots:
			if info["empty"] and info["slot"] != SaveGame.AUTOSAVE:
				want = info["slot"]
				break
	for i in _slots.size():
		if _slots[i]["slot"] == want and _can_pick(i):
			return i
	for i in _slots.size():
		if _can_pick(i):
			return i
	return 0


func _can_pick(i: int) -> bool:
	var info := _slots[i]
	if mode == Mode.SAVE:
		return info["slot"] != SaveGame.AUTOSAVE
	return not info["empty"]


func _row(info: Dictionary) -> Control:
	var row := MarginContainer.new()
	row.add_theme_constant_override("margin_left", int(MenuPicker.HAND_ROOM))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 30)
	row.add_child(line)
	var frame := ColorRect.new()  # an empty slot shows as a dark gap
	frame.color = Color(0.0, 0.02, 0.12, 0.55)
	frame.custom_minimum_size = THUMB
	line.add_child(frame)
	var pic := TextureRect.new()
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.texture = info.get("thumb")
	frame.add_child(pic)
	row.set_meta("picture", frame)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(words)
	var slot: int = info["slot"]
	var name_text := "Autosave" if slot == SaveGame.AUTOSAVE else "Slot %d" % slot
	if info["empty"]:
		words.add_child(UIStyle.label("%s  ·  empty" % name_text, 42, "dim"))
	else:
		words.add_child(UIStyle.label("%s  ·  %s" % [name_text, info.get("place", "?")], 42))
		words.add_child(UIStyle.label("Played %s   ·   %s" % [SaveGame.format_time(info["play_seconds"]),
				_when(str(info.get("saved_at", "")))], 34, "dim"))
	return row


## "2026-12-09 16:40:12" -> "9 Dec, 16:40".
func _when(stamp: String) -> String:
	if stamp.length() < 16:
		return stamp
	var months := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	var month := clampi(stamp.substr(5, 2).to_int(), 1, 12)
	return "%d %s, %s" % [stamp.substr(8, 2).to_int(), months[month - 1], stamp.substr(11, 5)]


func _refresh() -> void:
	for i in _rows.size():
		_rows[i].modulate = Color.WHITE if _can_pick(i) else Color(1, 1, 1, 0.45)
	var pick := "Save here" if mode == Mode.SAVE else "Load"
	if _confirming:
		_info.text = "Save over slot %d? What's there is gone for good." % _slots[_choice]["slot"]
		_hints.show_hints([[ButtonHints.PICK, "Save over it"], [ButtonHints.BACK, "Leave it"]])
		return
	if not _can_pick(_choice):
		_info.text = "Nothing saved there yet."
		_hints.show_hints([[ButtonHints.BACK, "Back"]])
		return
	_info.text = "Remember where you are." if mode == Mode.SAVE else "Pick up where you were."
	_hints.show_hints([[ButtonHints.PICK, pick], [ButtonHints.BACK, "Never mind"]])


func _unhandled_input(event: InputEvent) -> void:
	if not _ready_for_input:
		return
	var handled := true
	if _nav.feed(event) or event.is_echo():
		pass
	elif MenuNav.is_pick(event):
		_choose()
	elif MenuNav.is_back(event):
		MenuSound.play(MenuSound.Kind.BACK)
		if _confirming:
			_confirming = false
			_refresh()
		else:
			_close(-1)
	else:
		handled = false
	if handled and is_inside_tree():
		get_viewport().set_input_as_handled()


func _on_moved(dir: Vector2i, _repeated: bool) -> void:
	if _ready_for_input and dir.y != 0:
		_step(dir.y)


## Moves to the next slot that can be picked, in `dir`.
func _step(dir: int) -> void:
	var i := _choice
	var was := _choice
	for n in _slots.size():
		i = wrapi(i + dir, 0, _slots.size())
		if _can_pick(i):
			_choice = i
			break
	if _choice == was:
		return
	_confirming = false
	MenuSound.play(MenuSound.Kind.MOVE)
	_picker.point_at(_rows[_choice])
	_refresh()


func _choose() -> void:
	if not _can_pick(_choice):
		MenuSound.play(MenuSound.Kind.NO)
		_picker.refuse()
		return
	_picker.flash()
	var slot: int = _slots[_choice]["slot"]
	if mode == Mode.LOAD:
		if ScreenChanger.busy:
			return
		MenuSound.play(MenuSound.Kind.PICK)
		_close(slot)
		SaveGame.load_slot(slot)
		return
	if not _slots[_choice]["empty"] and not _confirming:
		_confirming = true
		MenuSound.play(MenuSound.Kind.NO)
		_refresh()
		return
	failed = not SaveGame.save(slot, _screen, _thumb)
	MenuSound.play(MenuSound.Kind.NO if failed else MenuSound.Kind.PICK)
	_ready_for_input = false
	_info.text = "That didn't save. Try another slot." if failed else "Saved."
	_hints.show_hints([])
	await get_tree().create_timer(SAVED_FOR * (3.0 if failed else 1.0)).timeout  # it runs while the game is paused
	_close(-1 if failed else slot)


func _close(slot: int) -> void:
	_ready_for_input = false
	get_tree().paused = _was_paused
	closed.emit(slot)
	queue_free()
