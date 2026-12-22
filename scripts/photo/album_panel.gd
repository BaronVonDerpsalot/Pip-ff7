class_name AlbumPanel
extends CanvasLayer
## Pip's album over the game: one photo at a time with his caption, newest first. move_left / move_right turn the
## page, `cancel` closes. A pause menu opens it like SaveMenu: `await AlbumPanel.open(get_tree()).closed`.

signal closed

var _photos: Array[Dictionary] = []
var _at := 0
var _picture: TextureRect
var _caption: Label
var _where: Label
var _nav: MenuNav
var _was_paused := false
var _ready_for_input := false


static func open(tree: SceneTree) -> AlbumPanel:
	var panel := AlbumPanel.new()
	tree.root.add_child(panel)
	return panel


func _ready() -> void:
	layer = 90  # as SaveMenu
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	get_tree().paused = true
	_photos = PhotoAlbum.photos()
	_photos.reverse()
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.05, 0.85)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var card := ColorRect.new()  # the white border of a print
	card.color = Color(0.95, 0.93, 0.88)
	card.position = Vector2(310, 50)
	card.size = Vector2(1300, 860)
	add_child(card)
	_picture = TextureRect.new()
	_picture.position = Vector2(350, 80)
	_picture.size = Vector2(1220, 686)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_picture)
	_caption = _line(46, Color(0.12, 0.12, 0.2), 785)
	_where = _line(28, Color(0.4, 0.38, 0.35), 855)
	var hints := ButtonHints.new()
	hints.at_foot()
	add_child(hints)
	hints.show_hints([[ButtonHints.SIDES, "Turn the page"], [ButtonHints.BACK, "Back"]] if _photos.size() > 1
			else [[ButtonHints.BACK, "Back"]])
	_nav = MenuNav.new()
	_nav.moved.connect(func(dir: Vector2i, _repeated: bool) -> void: turn(dir.x))
	add_child(_nav)
	_show()
	await get_tree().process_frame  # the press that opened this is still down
	_ready_for_input = true


func _line(size: int, ink: Color, y: float) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", ink)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = Vector2(350, y)
	l.size = Vector2(1220, 40)
	add_child(l)
	return l


func turn(step: int) -> void:
	if step == 0 or _photos.size() < 2:
		return
	_at = wrapi(_at + step, 0, _photos.size())
	MenuSound.play(MenuSound.Kind.MOVE)
	_show()


func _show() -> void:
	if _photos.is_empty():
		_picture.texture = null
		_caption.text = "No photos yet. I have been SEEING things though."
		_where.text = ""
		return
	var photo := _photos[_at]
	var image := Image.load_from_file(ProjectSettings.globalize_path(photo["file"]))
	_picture.texture = null if image == null else ImageTexture.create_from_image(image)
	_caption.text = photo["caption"]
	_where.text = "%s  ·  %d of %d" % [photo["place"], _photos.size() - _at, _photos.size()]


func _unhandled_input(event: InputEvent) -> void:
	if not _ready_for_input:
		return
	get_viewport().set_input_as_handled()
	if _nav.feed(event) or event.is_echo():
		return
	if MenuNav.is_back(event) or event.is_action_pressed("menu"):
		MenuSound.play(MenuSound.Kind.BACK)
		close()


func close() -> void:
	get_tree().paused = _was_paused
	closed.emit()
	queue_free()
