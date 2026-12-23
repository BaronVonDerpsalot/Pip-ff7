class_name GlossaryPanel
extends CanvasLayer
## The glossary over the game or the title (what is in it: Glossary). Shelves along the top, entries down the left, the one
## picked on the right with its still. Opened like QuestLogPanel:
##   await GlossaryPanel.open(get_tree()).closed
## Left and right change shelf, up and down pick an entry, Esc or B closes it. It pauses the game and puts the pause back.

signal closed

const CARD := Rect2(60, 50, 1800, 905)
const LIST_WIDTH := 630.0
const PICTURE := 260.0
const TEXT_WIDTH := 1040.0
## The room for an entry's words; tests/test_glossary.gd holds every entry to it.
const DETAIL_HEIGHT := 735.0
const UNKNOWN := "???"

var shelf := ""
## What the list shows: entries, and an empty dictionary for each "???".
var shown: Array[Dictionary] = []
var chosen := 0

var _tabs := HBoxContainer.new()
var _count: Label
var _scroller := ScrollContainer.new()
var _list := VBoxContainer.new()
var _detail := VBoxContainer.new()
var _rows: Array[Control] = []
var _nav := MenuNav.new()
var _picker := MenuPicker.new()
var _hints := ButtonHints.new()
var _was_paused := false
var _ready_for_input := false


## `at` is the shelf to open on; empty is the first.
static func open(tree: SceneTree, at := "") -> GlossaryPanel:
	var panel := GlossaryPanel.new()
	panel.shelf = at if at in Glossary.shelves() else Glossary.shelves()[0]
	tree.root.add_child(panel)
	return panel


func _ready() -> void:
	layer = 90  # as QuestLogPanel
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	get_tree().paused = true
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.05, 0.45)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var card := UIWindow.new()
	card.theme = UIStyle.menu_theme()
	card.position = CARD.position
	card.size = CARD.size
	add_child(card)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	card.add_child(page)
	var head := HBoxContainer.new()
	page.add_child(head)
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tabs.add_theme_constant_override("separation", 54)
	head.add_child(_tabs)
	_count = UIStyle.label("", 34, "dim")
	head.add_child(_count)
	var rule := ColorRect.new()
	rule.color = Color(UIStyle.colour("gold"), 0.35)
	rule.custom_minimum_size.y = 2
	page.add_child(rule)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 44)
	page.add_child(body)
	_scroller.custom_minimum_size.x = LIST_WIDTH
	_scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_scroller)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	_scroller.add_child(_list)
	_detail.custom_minimum_size.x = TEXT_WIDTH
	_detail.add_theme_constant_override("separation", 16)
	body.add_child(_detail)
	add_child(_picker)
	_hints.at_foot()
	_hints.show_hints([[ButtonHints.SIDES, "Shelf"], [ButtonHints.BACK, "Back"]])
	add_child(_hints)
	_nav.moved.connect(_on_moved)
	add_child(_nav)
	show_shelf(shelf)
	# The key that opened it is still down this frame.
	await get_tree().process_frame
	_ready_for_input = true


func _unhandled_input(event: InputEvent) -> void:
	if not _ready_for_input:
		return
	if _nav.feed(event):
		get_viewport().set_input_as_handled()
	elif MenuNav.is_back(event):
		get_viewport().set_input_as_handled()
		MenuSound.play(MenuSound.Kind.BACK)
		close()


func _on_moved(dir: Vector2i, repeated: bool) -> void:
	if not _ready_for_input:
		return
	if dir.x != 0:
		var all := Glossary.shelves()
		if repeated or all.size() < 2:
			return
		show_shelf(all[wrapi(all.find(shelf) + dir.x, 0, all.size())])
	elif shown.size() < 2 or (repeated and (chosen + dir.y < 0 or chosen + dir.y >= shown.size())):
		return
	else:
		choose(wrapi(chosen + dir.y, 0, shown.size()))
	MenuSound.play(MenuSound.Kind.MOVE)


func show_shelf(which: String) -> void:
	shelf = which
	_clear(_tabs)
	for s in Glossary.shelves():
		_tabs.add_child(UIStyle.label(Glossary.SHELVES[s], 46, "gold" if s == shelf else "dim"))
	var all := Glossary.on_shelf(shelf)
	shown = all.filter(Glossary.is_open)
	_count.text = "%d of %d" % [shown.size(), all.size()]
	for i in mini(all.size() - shown.size(), Glossary.UNKNOWNS):
		shown.append({})
	_clear(_list)
	_rows.clear()
	var group := ""
	for entry in shown:
		if not entry.is_empty() and entry["group"] != group:
			group = entry["group"]
			_list.add_child(UIStyle.label(group, 34, "label"))
		var row := MarginContainer.new()
		row.add_theme_constant_override("margin_left", int(MenuPicker.HAND_ROOM))
		row.add_child(UIStyle.label(UNKNOWN if entry.is_empty() else String(entry["name"]), 38, "dim" if entry.is_empty() else "text"))
		_list.add_child(row)
		_rows.append(row)
	choose(0, true)


func choose(i: int, jump := false) -> void:
	chosen = i
	_clear(_detail)
	if shown.is_empty():
		_picker.point_at(null)
		return
	fill(_detail, shown[i])
	_picker.point_at(_rows[i], jump)
	await get_tree().process_frame  # a new list has no sizes until it is laid out
	if chosen == i and i < _rows.size() and is_instance_valid(_rows[i]):
		if i == 0:
			_scroller.scroll_vertical = 0  # the heading over the first one too
		else:
			_scroller.ensure_control_visible(_rows[i])


## Writes one entry into `box`: the still beside the name, and the words under both.
static func fill(box: VBoxContainer, entry: Dictionary) -> void:
	if entry.is_empty():
		box.add_child(UIStyle.label(UNKNOWN, 54, "name"))
		box.add_child(_words("There is something here Pip hasn't come across yet."))
		return
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 36)
	box.add_child(head)
	var still := Glossary.picture_of(entry)
	if still != null:
		var picture := TextureRect.new()
		picture.texture = still
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2(PICTURE, PICTURE)
		head.add_child(picture)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(titles)
	var name_label := UIStyle.label(entry["name"], 54, "name")
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titles.add_child(name_label)
	if entry["who"] != "":
		var who := UIStyle.label(entry["who"], 34, "dim")
		who.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		titles.add_child(who)
	for paragraph in Glossary.text_of(entry):
		box.add_child(_words(paragraph))


static func _words(text: String) -> Label:
	var l := UIStyle.label(text, 34)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = TEXT_WIDTH
	return l


static func _clear(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func close() -> void:
	get_tree().paused = _was_paused
	closed.emit()
	queue_free()
