class_name QuestStrip
extends PanelContainer
## The slip of paper under a town's minimap (THE-383): what to do now for the quest Pip is following and how far off it is, and a line each for up to two more.
## Whoever shows it calls `tell`. The one in Wickwater is QuestGuide's own.

const MORE := 2

var _text: Label
var _where: Label
var _rule := HSeparator.new()
var _others: Array[Label] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(QuestGuide.PAPER, 0.94)
	box.border_color = QuestGuide.INK
	box.set_border_width_all(2)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(12)
	add_theme_stylebox_override("panel", box)
	var col := VBoxContainer.new()
	add_child(col)
	_text = _label(col, 21, QuestGuide.INK)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_where = _label(col, 18, Color("8a5a10"))
	var line := StyleBoxLine.new()
	line.color = Color(QuestGuide.INK, 0.35)
	_rule.add_theme_stylebox_override("separator", line)
	col.add_child(_rule)
	for i in MORE:
		var l := _label(col, 18, Color(QuestGuide.INK, 0.85))
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_others.append(l)
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -QuestGuide.STRIP_W - 18.0
	offset_right = -18.0
	visible = false


func _label(col: VBoxContainer, font_size: int, tint: Color) -> Label:
	var l := Label.new()
	l.custom_minimum_size.x = QuestGuide.STRIP_W - 24.0
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", tint)
	col.add_child(l)
	return l


## `text`: what to do now, "" for nothing. `where`: how far, or how warm. `others`: the titles of the rest. `top`: where it starts, under the map.
func tell(text: String, where: String, others: Array[String], top: float) -> void:
	visible = text != "" or not others.is_empty()
	offset_top = top
	var was := _text.text
	if text == was and where == _where.text and _others.map(func(l: Label) -> String: return l.text) == _padded(others):
		return
	_text.text = text
	_where.text = where
	_text.visible = text != ""
	_where.visible = where != ""
	_rule.visible = text != "" and not others.is_empty()
	var said := _padded(others)
	for i in MORE:
		_others[i].text = said[i]
		_others[i].visible = said[i] != ""
	reset_size()
	if text != was and text != "" and is_inside_tree():
		modulate = Color(1.7, 1.5, 1.0)   # a flash of gold: the thing to do has changed
		create_tween().tween_property(self, "modulate", Color.WHITE, 1.2)


func _padded(others: Array[String]) -> Array:
	var out := []
	for i in MORE:
		out.append("+ " + others[i] if i < others.size() else "")
	return out
