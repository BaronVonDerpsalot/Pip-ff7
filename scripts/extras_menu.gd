class_name ExtrasMenu
extends Control
## The title's Extras: the headbutting dev log, the glossary's untold shelf, the private film and the QR code (PrivateFilm). Up and down pick, `talk` takes,
## Esc or B goes back. While the film plays, `talk` pauses it and Esc or B stops it.

const VIEW := Vector2(1920, 1080)
const ROW := 90.0
const DEV_LOG := "The headbutting dev log"
const LORE := "Lore nobody told Pip"
const FILM := "A film for Christine"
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
var _screen: Control
var _video: VideoStreamPlayer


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

	choices.assign([DEV_LOG, LORE] + ([FILM] if PrivateFilm.offered() else []) \
			+ ([CODE] if PrivateFilm.code_offered() else []) + [BACK])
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
		if MenuNav.is_back(event):
			get_viewport().set_input_as_handled()
			close_film()
		elif MenuNav.is_pick(event):
			get_viewport().set_input_as_handled()
			if _video != null:
				_video.paused = not _video.paused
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


## The QR code on black, for a phone to read.
func show_code() -> void:
	_cover()
	var card := CodeCard.new()
	card.position = (VIEW - card.size) * 0.5
	_screen.add_child(card)
	_hints.show_hints([[ButtonHints.BACK, "Back"]])
	_hints.visible = true


## A black sheet over the menu, with the hints away.
func _cover() -> void:
	_nav.rest()
	_page.visible = false
	_screen = ColorRect.new()
	(_screen as ColorRect).color = Color.BLACK
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)
	move_child(_hints, -1)
	_hints.visible = false


## The film over everything, at its own shape; a blank card when there is no file yet.
func play_film() -> void:
	_cover()
	var file := PrivateFilm.path()
	if file == "":
		_label("The reel is blank so far.", 64, 430.0, _screen)
		_label("The film goes beside the game, as %s" % PrivateFilm.FILE, 36, 560.0, _screen)
		_hints.show_hints([[ButtonHints.BACK, "Back"]])
		_hints.visible = true
		return
	var stream := VideoStreamTheora.new()
	stream.file = file
	var frame := AspectRatioContainer.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(frame)
	_video = VideoStreamPlayer.new()
	_video.expand = true
	_video.stream = stream
	frame.add_child(_video)
	_video.finished.connect(close_film)
	_video.play()
	var shape := _video.get_video_texture().get_size() if _video.get_video_texture() != null else Vector2.ZERO
	if shape.x > 0.0 and shape.y > 0.0:
		frame.ratio = shape.x / shape.y
	else:
		frame.ratio = 16.0 / 9.0


## Puts away the film or the code.
func close_film() -> void:
	if _screen == null:
		return
	_video = null
	_screen.queue_free()
	_screen = null
	_page.visible = true
	_hints.show_hints([[ButtonHints.PICK, "Choose"], [ButtonHints.BACK, "Back"]])
	_hints.visible = true
	_nav.rest()


func is_showing_film() -> bool:
	return _screen != null
