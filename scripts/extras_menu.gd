class_name ExtrasMenu
extends Control
## The title's Extras: the video present, the headbutting dev log, the glossary's untold shelf, the private film and the QR code (PrivateFilm). Up and down pick, `talk` takes,
## Esc or B goes back. Pip shows the film and the code himself (PipPresents).

const VIEW := Vector2(1920, 1080)
const WIDE := 860.0
const DEV_LOG := "The headbutting dev log"
const LORE := "Lore nobody told Pip"
const FILM := "A film for Christine"
const PRESENT := "A video Christmas present"
const CODE := "Pip's funny square"
const BACK := "Back"

@export var painting: Texture2D = preload("res://assets/screens/marsh/marsh_willow_bg.jpg")
@export_file("*.tscn") var title_scene := "res://scenes/title_screen.tscn"
@export_file("*.tscn") var dev_log_scene := "res://scenes/devlog_credits.tscn"

var choices: Array[String] = []

var _choice := 0
var _items: Array[Label] = []
var _nav := MenuNav.new()
var _hints := ButtonHints.new()
var _page := Control.new()
var _picker := MenuPicker.new()
var _screen: PipPresents


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var art := TextureRect.new()
	art.texture = painting
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.modulate = Color(1, 1, 1).darkened(0.45)
	add_child(art)
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_page)

	var open := PrivateFilm.ending_watched()
	choices.assign(([PRESENT] if PrivateFilm.present_offered() else []) + [DEV_LOG] + ([LORE] if open else []) \
			+ ([FILM] if open and PrivateFilm.offered() else []) + ([CODE] if PrivateFilm.code_offered() else []) + [BACK])
	var window := UIWindow.new()
	window.theme = UIStyle.menu_theme()
	window.position = Vector2((VIEW.x - WIDE) * 0.5, 150)
	window.custom_minimum_size.x = WIDE
	_page.add_child(window)
	window.hang()
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 18)
	window.add_child(rows)
	rows.add_child(UIStyle.label("Extras", 76, "name"))
	for words in choices:
		var item := UIStyle.label(words, 50)
		var indent := MarginContainer.new()
		indent.add_theme_constant_override("margin_left", int(MenuPicker.HAND_ROOM))
		indent.add_child(item)
		rows.add_child(indent)
		_items.append(item)
	_page.add_child(_picker)
	_highlight()
	_hints.at_foot()
	_hints.show_hints([[ButtonHints.PICK, "Choose"], [ButtonHints.BACK, "Back"]])
	add_child(_hints)
	_nav.moved.connect(_on_moved)
	add_child(_nav)


func _highlight() -> void:
	_picker.point_at(_items[_choice].get_parent())   # with the room for the hand


func _on_moved(dir: Vector2i, repeated: bool) -> void:
	if _screen != null or dir.y == 0 or (repeated and (_choice + dir.y < 0 or _choice + dir.y >= choices.size())):
		return
	_choice = wrapi(_choice + dir.y, 0, choices.size())
	_highlight()
	MenuSound.play(MenuSound.Kind.MOVE)


func _unhandled_input(event: InputEvent) -> void:
	if _screen != null:
		return
	if _nav.feed(event):
		get_viewport().set_input_as_handled()
	elif MenuNav.is_back(event):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file(title_scene)
	elif MenuNav.is_pick(event):
		get_viewport().set_input_as_handled()
		MenuSound.play(MenuSound.Kind.PICK)
		match choices[_choice]:
			DEV_LOG:
				get_tree().change_scene_to_file(dev_log_scene)
			LORE:
				_open_lore()
			PRESENT:
				play_present()
			FILM:
				play_film()
			CODE:
				show_code()
			BACK:
				get_tree().change_scene_to_file(title_scene)


## The glossary, open at the shelf of what the game never tells.
func _open_lore() -> void:
	_nav.rest()
	_page.visible = false
	_hints.visible = false
	await GlossaryPanel.open(get_tree(), Glossary.EXTRAS).closed
	_page.visible = true
	_hints.visible = true
	_nav.rest()


## Pip holds up the QR code, or puts the film on (PipPresents), over the menu until she comes back.
func show_code() -> void:
	_present(PipPresents.code())


func play_film() -> void:
	_present(PipPresents.film())


func play_present() -> void:
	_present(PipPresents.present())


func _present(what: PipPresents) -> void:
	_nav.rest()
	_page.visible = false
	_hints.visible = false
	_screen = what
	what.closed.connect(_put_away)
	add_child(what)


func _put_away() -> void:
	_screen = null
	_page.visible = true
	_hints.visible = true
	_nav.rest()


func is_showing_film() -> bool:
	return _screen != null
