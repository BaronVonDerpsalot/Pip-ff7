class_name WorldMapPanel
extends CanvasLayer
## The full map over the game (THE-233): the whole region on inked paper, with the districts found so far named, and a
## page beside it for the one picked (what it is, where its gates lead, what quests point there). Opens like the quest
## log: `WorldMapPanel.open(tree, data, pip_pos, pip_dir)`. Pauses the game while it's open. Up and down pick a district,
## left and right zoom between the whole region and that district, talk, cancel or O close it, Start goes on to
## the pause menu.

signal closed

static var current: WorldMapPanel

const CARD := Vector2(1800, 960)
const MAP_SIZE := Vector2(1130, 890)

var data: WorldMapData
var view: WorldMapView
var _pip := Vector2.ZERO
var _dir := Vector2(0, 1)
var _trail := PackedVector2Array()   # the way to the quest to do now (QuestGuide)
var _sel := 0
var _zoomed := false
var _list: VBoxContainer
var _detail: RichTextLabel
var _was_paused := false
var _ready_for_input := false


static func open(tree: SceneTree, map: WorldMapData, pip_pos: Vector2, pip_dir: Vector2,
		trail := PackedVector2Array()) -> WorldMapPanel:
	if current != null:
		return current
	var panel := WorldMapPanel.new()
	panel.data = map
	panel._pip = pip_pos
	panel._dir = pip_dir
	panel._trail = trail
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
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.08, 0.07, 0.94)
	style.border_color = Color(0.85, 0.78, 0.62, 0.9)
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(30)
	card.add_theme_stylebox_override("panel", style)
	card.size = CARD
	card.position = (Vector2(1920, 1080) - CARD) * 0.5
	add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	card.add_child(row)
	var holder := Control.new()
	holder.custom_minimum_size = MAP_SIZE
	row.add_child(holder)
	view = WorldMapView.new()
	view.data = data
	view.full = true
	view.size = MAP_SIZE
	view.pip = _pip
	view.pip_dir = _dir
	view.markers = data.quest_markers()
	view.trail = _trail
	holder.add_child(view)
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(560, 0)
	side.add_theme_constant_override("separation", 14)
	row.add_child(side)
	var head := Label.new()
	head.text = "Map  ·  %s" % data.title.trim_suffix(" 3D")
	head.add_theme_font_size_override("font_size", 40)
	head.add_theme_color_override("font_color", Color("f1e3bf"))
	side.add_child(head)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	side.add_child(_list)
	_detail = RichTextLabel.new()
	_detail.bbcode_enabled = true
	_detail.fit_content = false
	_detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail.add_theme_font_size_override("normal_font_size", 26)
	_detail.add_theme_color_override("default_color", Color("e9dfc8"))
	side.add_child(_detail)
	var hint := Label.new()
	hint.text = "Up / down: district   ·   Left / right: zoom   ·   Back: close   ·   Start: menu"
	hint.add_theme_font_size_override("font_size", 22)
	hint.add_theme_color_override("font_color", Color("9c917a"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # unwrapped it pushed the card off the screen's right edge
	hint.custom_minimum_size.x = 560
	side.add_child(hint)
	# start on the district Pip is in
	var here := data.district_at(_pip)
	for i in data.districts.size():
		if data.districts[i]["short"] == here:
			_sel = i
	_refresh()
	await get_tree().process_frame
	_ready_for_input = true


func _refresh() -> void:
	for c in _list.get_children():
		c.queue_free()
	for i in data.districts.size():
		var d: Dictionary = data.districts[i]
		var seen := data.is_seen(String(d["short"]))
		var l := Label.new()
		l.text = ("%s  %s" % ["▶" if i == _sel else "  ", String(d["name"]) if seen else "?  (not found yet)"])
		l.add_theme_font_size_override("font_size", 30)
		l.add_theme_color_override("font_color", Color("ffd36a") if i == _sel else (Color("e9dfc8") if seen else Color("7d7462")))
		_list.add_child(l)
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
		text += "[color=#f1e3bf]%s[/color]\n" % String(d2["blurb"])
		var links: Array = d2["links"]
		if not links.is_empty():
			text += "\n[color=#e9b89a]Gates lead to:[/color] %s\n" % ", ".join(links)
		var q := ""
		for m: Dictionary in view.markers:
			if m["district"] == short:
				q += "\n  • %s" % String(m["text"])
		if q != "":
			text += "\n[color=#ffd36a]Quests here:[/color]%s\n" % q
		var shops := ""
		for p: Dictionary in data.places:
			if p["district"] == short and p["kind"] != "sign":
				shops += "\n  • %s" % String(p["name"])
		if shops != "":
			text += "\n[color=#cbb8f0]Doors and games:[/color]%s\n" % shops
	else:
		text = "[color=#9c917a]%s[/color]" % data.unknown_blurb
	_detail.text = text
	view.queue_redraw()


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
