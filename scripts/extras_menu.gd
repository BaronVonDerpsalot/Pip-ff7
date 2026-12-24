class_name ExtrasMenu
extends Control
## The title's Extras: the video present, the headbutting dev log, the glossary's untold shelf, the private film and the QR code (PrivateFilm). Up and down pick, `talk` takes,
## Esc or B goes back. Pip shows the film and the code himself (PipPresents).

const VIEW := Vector2(1920, 1080)
const ROW := 90.0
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
	_label("Extras", 120, 170.0, _page)
	for i in choices.size():
		var item := _label(choices[i], 54, 450.0 + i * ROW, _page)
		item.pivot_offset = item.size * 0.5
		_items.append(item)
	_highlight()
	_hints.at_foot()
	_hints.show_hints([[ButtonHints.PICK, "Choose"], [ButtonHints.BACK, "Back"]])
	add_child(_hints)
	_nav.moved.connect(_on_moved)
	add_child(_nav)


func _label(text: String, font_size: int, y: float, parent: Control) -> Label:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.text = text
	l.size = Vector2(VIEW.x, font_size * 1.4)
	l.position = Vector2(0, y)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color(1.0, 0.97, 0.9))
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.05, 0.9))
	l.add_theme_constant_override("outline_size", maxi(6, font_size / 10))
	parent.add_child(l)
	return l


func _highlight() -> void:
	for i in _items.size():
		var on := i == _choice
		_items[i].text = ("›  %s  ‹" if on else "%s") % choices[i]
		_items[i].modulate = Color(1.0, 0.86, 0.5) if on else Color(1, 1, 1, 0.85)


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
