class_name SaveMenu
extends CanvasLayer
## The slot list for saving or loading (SaveGame). The save toad opens it to save, the title screen to load,
## and a pause menu can open either:
##   var menu := SaveMenu.open(get_tree(), SaveMenu.Mode.SAVE)
##   var slot: int = await menu.closed  # the slot saved to or loaded, or -1 when the player backed out
## It pauses the game while it's open and puts the pause back as it was. Up and down pick a slot, `talk` (or
## ui_accept) chooses, ui_cancel backs out. Saving over a slot asks once more. In SAVE mode the autosave row is
## shown but can't be picked. A load goes on to the saved screen through ScreenChanger after `closed`.

enum Mode { SAVE, LOAD }

signal closed(slot: int)

const ROW_SIZE := Vector2(760, 128)
const THUMB := Vector2(192, 108)
const INK := Color(1.0, 0.97, 0.9)
const DIM := Color(1.0, 0.97, 0.9, 0.55)

var mode := Mode.SAVE
## True when a save was chosen but the file couldn't be written (`closed` then gives -1).
var failed := false
var _screen: Screen
var _thumb: Image
var _slots: Array[Dictionary] = []
var _rows: Array[PanelContainer] = []
var _choice := 0
var _confirming := false
var _hint: Label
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
	if mode == Mode.SAVE:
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
	shade.color = Color(0.03, 0.04, 0.03, 0.6 if mode == Mode.SAVE else 0.82)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.position = Vector2((Screen.VIEW.x - ROW_SIZE.x) * 0.5, 150)
	column.custom_minimum_size.x = ROW_SIZE.x
	add_child(column)
	column.add_child(_label("Remember where you are" if mode == Mode.SAVE else "Pick up where you were", 52, INK))
	for info in _slots:
		var row := _row(info)
		column.add_child(row)
		_rows.append(row)
	_hint = _label("", 28, DIM)
	column.add_child(_hint)
	_choice = _first_choice()
	_refresh()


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


func _row(info: Dictionary) -> PanelContainer:
	var row := PanelContainer.new()
	row.custom_minimum_size = ROW_SIZE
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 22)
	row.add_child(line)
	var pic := TextureRect.new()
	pic.custom_minimum_size = THUMB
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.texture = info.get("thumb")
	line.add_child(pic)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(words)
	var slot: int = info["slot"]
	var name_text := "Autosave" if slot == SaveGame.AUTOSAVE else "Slot %d" % slot
	if info["empty"]:
		words.add_child(_label("%s  ·  empty" % name_text, 36, INK, false))
	else:
		words.add_child(_label("%s  ·  %s" % [name_text, info.get("place", "?")], 36, INK, false))
		words.add_child(_label("Played %s   ·   %s" % [SaveGame.format_time(info["play_seconds"]),
				_when(str(info.get("saved_at", "")))], 26, DIM, false))
	return row


## "2026-12-09 16:40:12" -> "9 Dec, 16:40".
func _when(stamp: String) -> String:
	if stamp.length() < 16:
		return stamp
	var months := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	var month := clampi(stamp.substr(5, 2).to_int(), 1, 12)
	return "%d %s, %s" % [stamp.substr(8, 2).to_int(), months[month - 1], stamp.substr(11, 5)]


func _label(text: String, font_size: int, colour: Color, centred := true) -> Label:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.text = text
	if centred:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.05, 0.04, 0.9))
	l.add_theme_constant_override("outline_size", maxi(4, font_size / 8))
	return l


func _refresh() -> void:
	for i in _rows.size():
		var on := i == _choice
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.16, 0.2, 0.13, 0.92) if on else Color(0.08, 0.09, 0.07, 0.8)
		box.border_color = Color(0.95, 0.85, 0.55) if on else Color(0.3, 0.3, 0.25, 0.6)
		box.set_border_width_all(4 if on else 2)
		box.set_corner_radius_all(14)
		box.set_content_margin_all(10)
		_rows[i].add_theme_stylebox_override("panel", box)
		_rows[i].modulate = Color.WHITE if _can_pick(i) else Color(1, 1, 1, 0.45)
	var info := _slots[_choice]
	if _confirming:
		_hint.text = "Save over slot %d?  Talk again to be sure  ·  Back to leave it" % info["slot"]
	elif mode == Mode.SAVE:
		_hint.text = "Talk: save here   ·   Back: never mind"
	else:
		_hint.text = "Talk: load   ·   Back: never mind" if _can_pick(_choice) else "Nothing saved there yet"


func _unhandled_input(event: InputEvent) -> void:
	if not _ready_for_input:
		return
	var handled := true
	if event.is_action_pressed("move_up", true) or event.is_action_pressed("move_down", true):
		_step(1 if event.is_action_pressed("move_down", true) else -1)
	elif (event.is_action_pressed("talk") or event.is_action_pressed("ui_accept")) and not event.is_echo():
		_choose()
	elif event.is_action_pressed("ui_cancel") and not event.is_echo():
		if _confirming:
			_confirming = false
			_refresh()
		else:
			_close(-1)
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


## Moves to the next slot that can be picked, in `dir`.
func _step(dir: int) -> void:
	_confirming = false
	var i := _choice
	for n in _slots.size():
		i = wrapi(i + dir, 0, _slots.size())
		if _can_pick(i):
			_choice = i
			break
	_refresh()


func _choose() -> void:
	if not _can_pick(_choice):
		return
	var slot: int = _slots[_choice]["slot"]
	if mode == Mode.LOAD:
		if ScreenChanger.busy:
			return
		_close(slot)
		SaveGame.load_slot(slot)
		return
	if not _slots[_choice]["empty"] and not _confirming:
		_confirming = true
		_refresh()
		return
	failed = not SaveGame.save(slot, _screen, _thumb)
	_close(-1 if failed else slot)


func _close(slot: int) -> void:
	_ready_for_input = false
	get_tree().paused = _was_paused
	closed.emit(slot)
	queue_free()
