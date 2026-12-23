class_name WorldMapPanel
extends CanvasLayer
## The full map over the game (THE-233, rustic since LPR-20): the whole region on torn paper nailed to a plank board, with the districts found so far named, and a
## signpost arm for each and a page beside it for the one picked (what it is, where its gates lead, what quests point there). Opens like the quest
## log: `WorldMapPanel.open(tree, data, pip_pos, pip_dir)`. Pauses the game while it's open. Up and down pick a district,
## left and right zoom between the whole region and that district, talk, cancel or O close it, Start goes on to
## the pause menu.

signal closed

static var current: WorldMapPanel

const CARD := Vector2(1800, 960)
const MAP_SIZE := Vector2(1110, 850)
const SIDE := 540.0
const ARM := Vector2(500, 47)

var data: WorldMapData
var view: WorldMapView
var _pip := Vector2.ZERO
var _dir := Vector2(0, 1)
var _trail := PackedVector2Array()   # the way to the quest to do now (QuestGuide)
var _sel := 0
var _zoomed := false
var _lakes: Array = []
var _arms: Array[Control] = []
var _detail: RichTextLabel
var _read_t := 0.0     # how long the page has been up
var _was_paused := false
var _ready_for_input := false


static func open(tree: SceneTree, map: WorldMapData, pip_pos: Vector2, pip_dir: Vector2,
		trail := PackedVector2Array(), lakes: Array = []) -> WorldMapPanel:
	if current != null:
		return current
	var panel := WorldMapPanel.new()
	panel.data = map
	panel._pip = pip_pos
	panel._dir = pip_dir
	panel._trail = trail
	panel._lakes = lakes
	current = panel
	tree.root.add_child(panel)
	return panel


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	get_tree().paused = true
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.04, 0.03, 0.66)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var board := Rustic.surface(Rustic.BOARD, CARD, 7.0, 2.0)
	board.position = (Vector2(1920, 1080) - CARD) * 0.5
	add_child(board)
	var map_at := Vector2(62, 55)
	var sheet := Rustic.surface(Rustic.SHEET, MAP_SIZE + Vector2.ONE * 48.0, 1.0, 5.0)   # past the deepest rip
	sheet.position = map_at - Vector2.ONE * 24.0
	board.add_child(sheet)
	view = WorldMapView.new()
	view.data = data
	view.full = true
	view.size = MAP_SIZE
	view.position = map_at
	view.pip = _pip
	view.pip_dir = _dir
	view.markers = data.quest_markers()
	view.trail = _trail
	view.lakes = _lakes
	board.add_child(view)
	var left := CARD.x - SIDE - 48.0
	var head := _words("%s" % data.title.trim_suffix(" 3D"), 60, Rustic.CREAM, Rustic.FONT)
	head.add_theme_color_override("font_outline_color", Rustic.INK)
	head.add_theme_constant_override("outline_size", 12)
	head.position = Vector2(left, 28)
	head.size = Vector2(SIDE, 70)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board.add_child(head)
	var top := 108.0
	var post := Rustic.surface(Rustic.PLATE, Vector2(34, ARM.y * data.districts.size() + 30.0), 1.0, 31.0)
	post.position = Vector2(left + SIDE - 92.0, top - 14.0)
	board.add_child(post)
	for i in data.districts.size():
		var arm := Rustic.surface(Rustic.ARM, ARM, 1.0, 11.0 + i * 3.0)
		arm.position = Vector2(left + 30.0, top + i * ARM.y)
		var name_ := _words("", 30, Rustic.CREAM, Rustic.FONT)
		name_.add_theme_color_override("font_outline_color", Rustic.INK)
		name_.add_theme_constant_override("outline_size", 8)
		name_.position = Vector2(44, 0)
		name_.size = ARM - Vector2(60, 2)
		name_.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		arm.add_child(name_)
		board.add_child(arm)
		_arms.append(arm)
	var page_top := top + ARM.y * data.districts.size() + 22.0
	var page := Rustic.surface(Rustic.SHEET, Vector2(SIDE, CARD.y - page_top - 92.0), 1.0, 14.0)
	page.position = Vector2(left, page_top)
	board.add_child(page)
	_detail = RichTextLabel.new()
	_detail.bbcode_enabled = true
	_detail.fit_content = false
	_detail.position = Vector2(36, 32)
	_detail.size = page.size - Vector2(66, 58)
	_detail.add_theme_font_size_override("normal_font_size", 25)
	_detail.add_theme_color_override("default_color", Rustic.INK)
	page.add_child(_detail)
	var hint := _words("Up / down: district  ·  Left / right: zoom\nBack: close  ·  Start: menu", 22, Rustic.CREAM)
	hint.add_theme_color_override("font_outline_color", Rustic.INK)
	hint.add_theme_constant_override("outline_size", 6)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.position = Vector2(left, CARD.y - 86.0)
	hint.size = Vector2(SIDE, 60)
	board.add_child(hint)
	var trim := Control.new()
	trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trim.draw.connect(_draw_trim.bind(trim, Rect2(sheet.position, sheet.size), Rect2(page.position, page.size), post.position.x + 17.0, top))
	board.add_child(trim)
	# start on the district Pip is in
	var here := data.district_at(_pip)
	for i in data.districts.size():
		if data.districts[i]["short"] == here:
			_sel = i
	_refresh()
	await get_tree().process_frame
	_ready_for_input = true


func _words(text: String, font_size: int, colour: Color, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", colour)
	if font != null:
		l.add_theme_font_override("font", font)
	return l


## What holds it all up: cord round the board's corners, nails in the papers and the signpost, and a sprig somebody left.
func _draw_trim(on: Control, sheet: Rect2, page: Rect2, post: float, top: float) -> void:
	Rustic.lashing(on, Vector2(34, 34), Vector2(1, -1))
	Rustic.lashing(on, Vector2(CARD.x - 34, 34), Vector2(1, 1))
	Rustic.lashing(on, Vector2(34, CARD.y - 34), Vector2(1, 1))
	Rustic.lashing(on, CARD - Vector2(34, 34), Vector2(1, -1))
	for paper: Rect2 in [sheet, page]:
		var inner := paper.grow(-30.0)
		for at: Vector2 in [inner.position, Vector2(inner.end.x, inner.position.y), Vector2(inner.position.x, inner.end.y), inner.end]:
			Rustic.nail(on, at, 7.0)
	for i in _arms.size():
		Rustic.nail(on, Vector2(post, top + (i + 0.5) * ARM.y), 5.0)
	Rustic.sprig(on, Vector2(sheet.end.x + 4.0, sheet.end.y - 60.0), 0.5, 1.7)


func _refresh() -> void:
	for i in data.districts.size():
		var d: Dictionary = data.districts[i]
		var seen := data.is_seen(String(d["short"]))
		var arm := _arms[i]
		(arm.get_child(0) as Label).text = String(d["name"]) if seen else "?  (not found yet)"
		(arm.get_child(0) as Label).modulate.a = 1.0 if seen or i == _sel else 0.7
		arm.position.x = CARD.x - 48.0 - SIDE + (0.0 if i == _sel else 34.0)   # the picked one is swung out to the map
		(arm.material as ShaderMaterial).set_shader_parameter("lit", 1.0 if i == _sel else 0.0)
		(arm.material as ShaderMaterial).set_shader_parameter("worn", 0.0 if seen else 1.0)
	var d2: Dictionary = data.districts[_sel]
	var short := String(d2["short"])
	var seen2 := data.is_seen(short)
	view.highlight = short
	var rect := Rect2(Vector2.ZERO, Vector2.ZERO)
	if _zoomed and seen2:
		rect = (d2["rect"] as Rect2).grow(18.0)
		view.fit(rect, 1.05)
	else:
		view.fit(data.bounds)
	var text := ""
	if seen2:
		text += "[color=#33200f]%s[/color]\n" % String(d2["blurb"])
		var links: Array = d2["links"]
		if not links.is_empty():
			text += "\n[color=#9a3a22]Gates lead to:[/color] %s\n" % ", ".join(links)
		var q := ""
		for m: Dictionary in view.markers:
			if m["district"] == short:
				q += "\n  • %s" % String(m["text"])
		if q != "":
			text += "\n[color=#8a5a00]Quests here:[/color]%s\n" % q
		var shops := ""
		for p: Dictionary in data.places:
			if p["district"] == short and p["kind"] != "sign":
				shops += "\n  • %s" % String(p["name"])
		if shops != "":
			text += "\n[color=#5a3a94]Doors and games:[/color]%s\n" % shops
	else:
		text = "[color=#6b5a42]%s[/color]" % data.unknown_blurb
	_detail.text = text
	for font_size in [25, 23, 21, 19]:   # a busy district's page is written smaller, so it all shows
		_detail.add_theme_font_size_override("normal_font_size", font_size)
		if _detail.get_content_height() <= _detail.size.y:
			break
	_detail.get_v_scroll_bar().modulate.a = 0.0
	_read_t = 0.0
	view.queue_redraw()


## A page too long for its paper rolls up by itself once there has been time to read the top, and then starts again.
func _process(delta: float) -> void:
	var over := _detail.get_content_height() - _detail.size.y
	if over <= 0.0:
		return
	_read_t = fmod(_read_t + delta, 7.0 + over / 24.0)
	_detail.get_v_scroll_bar().value = clampf((_read_t - 3.5) * 24.0, 0.0, over + 4.0)


func _unhandled_input(event: InputEvent) -> void:
	if not _ready_for_input:
		return
	var handled := true
	if event.is_action_pressed("move_up", true):
		_sel = wrapi(_sel - 1, 0, data.districts.size())
		_refresh()
	elif event.is_action_pressed("move_down", true):
		_sel = wrapi(_sel + 1, 0, data.districts.size())
		_refresh()
	elif event.is_action_pressed("move_left", true):
		_zoomed = false
		_refresh()
	elif event.is_action_pressed("move_right", true):
		_zoomed = true
		_refresh()
	elif not event.is_echo() and event is InputEventJoypadButton and event.is_action_pressed("menu"):
		close()
		PauseMenu.open()  # Start opened the map; Start again goes on to the pause menu (items, save, options)
	elif not event.is_echo() and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("talk")
			or event.is_action_pressed("cancel") or event.is_action_pressed(WorldMapHud.MAP_KEY)):
		close()
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


func close() -> void:
	if current == self:
		current = null
	get_tree().paused = _was_paused
	closed.emit()
	queue_free()
