class_name AlbumPanel
extends CanvasLayer
## Pip's album over the game, newest first: pages of small prints, and one big with his caption when it's picked. In both,
## `what_now` (Y) throws the photo away, after asking. The way back goes up a step, then closes.
## A pause menu opens it like SaveMenu: `await AlbumPanel.open(get_tree()).closed`.

signal closed

enum View { PAGE, BIG, ASK }

const COLUMNS := 4
const ROWS := 3
const EACH_PAGE := COLUMNS * ROWS
const PRINT := Vector2(376, 232)  ## a small print, white border and all
const BORDER := 10.0
const STEP := Vector2(418, 256)
const FIRST := Vector2(145, 118)
const PAPER := Color(0.95, 0.93, 0.88)
const NOTHING_YET := "No photos yet. I have been SEEING things though."


var view := View.PAGE

var _photos: Array[Dictionary] = []
var _at := 0
var _page := -1
var _thumbs := {}  # photo id -> its small Texture2D
var _prints: Array[Panel] = []
var _to_load: Array[int] = []  # which of the page's prints still have no picture
var _pages: Control
var _big: Control
var _ask: Control
var _asked_from := View.PAGE
var _title: Label
var _under: Label
var _picture: TextureRect
var _caption: Label
var _where: Label
var _hints: ButtonHints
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
	shade.color = Color(0.02, 0.02, 0.05, 0.88)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_build_pages()
	_build_big()
	_hints = ButtonHints.new()
	_hints.at_foot()
	add_child(_hints)
	_build_ask()
	_nav = MenuNav.new()
	_nav.moved.connect(func(dir: Vector2i, _repeated: bool) -> void: move(dir))
	add_child(_nav)
	_show()
	await get_tree().process_frame  # the press that opened this is still down
	_ready_for_input = true


# --- building --------------------------------------------------------------------------------------------------

func _build_pages() -> void:
	_pages = Control.new()
	add_child(_pages)
	_title = _line(_pages, 46, Color(1.0, 0.95, 0.78), 36)
	_under = _line(_pages, 38, Color.WHITE, 896)
	for i in EACH_PAGE:
		var paper := Panel.new()
		paper.position = FIRST + Vector2(i % COLUMNS, i / COLUMNS) * STEP
		paper.size = PRINT
		paper.pivot_offset = PRINT * 0.5
		paper.rotation = deg_to_rad([-0.9, 0.6, -0.3, 1.0, 0.4, -0.7][i % 6])  # stuck in by hand
		var small := TextureRect.new()
		small.name = "Picture"
		small.position = Vector2(BORDER, BORDER)
		small.size = PRINT - Vector2(BORDER, BORDER) * 2.0
		small.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		small.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		paper.add_child(small)
		_pages.add_child(paper)
		_prints.append(paper)


func _build_big() -> void:
	_big = Control.new()
	add_child(_big)
	var card := ColorRect.new()  # the white border of a print
	card.color = PAPER
	card.position = Vector2(310, 50)
	card.size = Vector2(1300, 860)
	_big.add_child(card)
	_picture = TextureRect.new()
	_picture.position = Vector2(350, 80)
	_picture.size = Vector2(1220, 686)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_big.add_child(_picture)
	_caption = _line(_big, 46, Color(0.12, 0.12, 0.2), 785)
	_where = _line(_big, 28, Color(0.4, 0.38, 0.35), 855)


func _build_ask() -> void:
	_ask = Control.new()
	add_child(_ask)
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", _paper(Color(0.13, 0.13, 0.24), Color(1.0, 0.95, 0.78), 5))
	box.position = Vector2(510, 420)
	box.size = Vector2(900, 210)
	_ask.add_child(box)
	_line(_ask, 46, Color.WHITE, 452).text = "Throw this photo away?"
	_line(_ask, 32, Color(0.85, 0.85, 0.92), 536).text = "It can't be got back."


func _line(into: Control, size: int, ink: Color, y: float) -> Label:
	var l := UIStyle.menu_font_on(UIStyle.label("", size)) if into != _big else Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", ink)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = Vector2(350, y)
	l.size = Vector2(1220, 40)
	into.add_child(l)
	return l


func _paper(fill: Color, edge: Color, wide: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(wide)
	box.set_corner_radius_all(4)
	return box


# --- showing ---------------------------------------------------------------------------------------------------

func _show() -> void:
	var from := _asked_from if view == View.ASK else view
	_pages.visible = from == View.PAGE
	_big.visible = from == View.BIG
	_ask.visible = view == View.ASK
	if from == View.BIG:
		_show_big()
	else:
		_show_page()
	var hints := []
	if view == View.ASK:
		hints = [[ButtonHints.PICK, "Throw it away"], [ButtonHints.BACK, "Keep it"]]
	else:
		if view == View.PAGE and not _photos.is_empty():
			hints.append([ButtonHints.PICK, "Look"])
		elif _photos.size() > 1:
			hints.append([ButtonHints.SIDES, "Turn the page"])
		if not _photos.is_empty():
			hints.append([ButtonHints.EXTRA, "Throw away"])
		hints.append([ButtonHints.BACK, "Back"])
	_hints.show_hints(hints)


func _show_page() -> void:
	var page := _at / EACH_PAGE
	var pages := maxi(1, ceili(float(_photos.size()) / EACH_PAGE))
	_title.text = "Pip's album" if pages == 1 else "Pip's album  ·  page %d of %d" % [page + 1, pages]
	_under.text = NOTHING_YET if _photos.is_empty() else String(_photos[_at]["caption"])
	if page != _page:
		_page = page
		_to_load.clear()
		for i in EACH_PAGE:
			var n := page * EACH_PAGE + i
			_prints[i].visible = n < _photos.size()
			if not _prints[i].visible:
				continue
			var known: Texture2D = _thumbs.get(_photos[n]["id"])
			(_prints[i].get_node(^"Picture") as TextureRect).texture = known
			if known == null:
				_to_load.append(i)
	for i in EACH_PAGE:
		var here := page * EACH_PAGE + i == _at
		_prints[i].scale = Vector2.ONE * (1.06 if here else 1.0)
		_prints[i].z_index = 1 if here else 0
		_prints[i].add_theme_stylebox_override("panel", _paper(PAPER, Color(1.0, 0.72, 0.2) if here else PAPER, 7))


func _show_big() -> void:
	var photo := _photos[_at]
	var image := Image.load_from_file(ProjectSettings.globalize_path(photo["file"]))
	_picture.texture = null if image == null else ImageTexture.create_from_image(image)
	_caption.text = photo["caption"]
	_where.text = "%s  ·  %d of %d" % [photo["place"], _photos.size() - _at, _photos.size()]


## One small print a frame, so opening a full page doesn't stop anything, even where they have to be made first.
func _process(_delta: float) -> void:
	if _to_load.is_empty():
		return
	var i: int = _to_load.pop_front()
	var photo := _photos[_page * EACH_PAGE + i]
	var image := PhotoAlbum.thumb(photo)
	if image != null:
		_thumbs[photo["id"]] = ImageTexture.create_from_image(image)
		(_prints[i].get_node(^"Picture") as TextureRect).texture = _thumbs[photo["id"]]


# --- the buttons -----------------------------------------------------------------------------------------------

func move(dir: Vector2i) -> void:
	if view == View.ASK or _photos.size() < 2:
		return
	var to := _at + dir.x
	if view == View.BIG:
		if dir.x == 0:
			return
		to = wrapi(to, 0, _photos.size())
	else:
		to += dir.y * COLUMNS
		if dir.y > 0 and to >= _photos.size() and _at / COLUMNS < (_photos.size() - 1) / COLUMNS:
			to = _photos.size() - 1  # the row below is short
		if to < 0 or to >= _photos.size():
			return
	_at = to
	MenuSound.play(MenuSound.Kind.MOVE)
	_show()


func _unhandled_input(event: InputEvent) -> void:
	if not _ready_for_input:
		return
	get_viewport().set_input_as_handled()
	if _nav.feed(event) or event.is_echo():
		return
	if MenuNav.is_back(event) or event.is_action_pressed("menu"):
		MenuSound.play(MenuSound.Kind.BACK)
		back()
	elif MenuNav.is_pick(event):
		pick()
	elif InputMap.has_action(&"what_now") and event.is_action_pressed(&"what_now"):
		ask()


func pick() -> void:
	if _photos.is_empty():
		return
	match view:
		View.PAGE:
			view = View.BIG
		View.ASK:
			_throw_away()
		View.BIG:
			return
	MenuSound.play(MenuSound.Kind.PICK)
	_show()


func ask() -> void:
	if _photos.is_empty() or view == View.ASK:
		return
	_asked_from = view
	view = View.ASK
	MenuSound.play(MenuSound.Kind.PICK)
	_show()


func _throw_away() -> void:
	view = _asked_from
	var id := String(_photos[_at]["id"])
	if not PhotoAlbum.remove(id):
		MenuSound.play(MenuSound.Kind.NO)
		return
	_thumbs.erase(id)
	_photos.remove_at(_at)
	_at = clampi(_at, 0, maxi(0, _photos.size() - 1))
	_page = -1  # everything after it moves up one
	if _photos.is_empty():
		view = View.PAGE


func back() -> void:
	match view:
		View.PAGE:
			close()
			return
		View.BIG:
			view = View.PAGE
		View.ASK:
			view = _asked_from
	_show()


func close() -> void:
	get_tree().paused = _was_paused
	closed.emit()
	queue_free()
