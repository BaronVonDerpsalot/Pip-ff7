class_name QuestLogView
extends Control
## The quest log as a page: quests under way and done down the left, the chosen one's story and steps on the
## right, and the wake-the-villagers tracker along the bottom. It draws whatever QuestLog and VillagerTracker
## hold and redraws when they change. It reads no input itself: whoever shows it calls `move(-1 / 1)` on up and
## down and `follow()` on Talk, so a pause menu can put it on one of its own pages. QuestLogPanel wraps it as an overlay.
## Sized for the 1920x1080 view; give it a rect of about 1500x840.

const INK := Color(1.0, 0.97, 0.9)
const DIM := Color(0.8, 0.86, 1.0, 0.72)
const GOLD := Color(0.95, 0.85, 0.55)
const LIST_WIDTH := 500.0

## The quest ids shown in the list, under-way ones first.
var shown: Array[String] = []
var chosen := 0

var _list: VBoxContainer
var _scroll: ScrollContainer
var _detail: VBoxContainer
var _tracker: VBoxContainer
var _woken_label: Label
var _now_label: Label


## A small drawn mark: an empty ring (to do), a ticked ring (done) or a dot (a villager awake or not).
class Mark extends Control:
	var done := false
	var dot := false
	var colour := INK

	func _init(is_done: bool, as_dot := false, size_px := 30.0, c := INK) -> void:
		done = is_done
		dot = as_dot
		colour = c
		custom_minimum_size = Vector2(size_px, size_px)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.4
		if dot:
			if done:
				draw_circle(c, r, GOLD)
			else:
				draw_arc(c, r, 0.0, TAU, 24, Color(colour, 0.6), 2.5, true)
			return
		draw_arc(c, r, 0.0, TAU, 28, colour, 2.5, true)
		if done:
			draw_polyline(PackedVector2Array([c + Vector2(-r * 0.5, 0.0), c + Vector2(-r * 0.1, r * 0.42),
					c + Vector2(r * 0.6, -r * 0.45)]), GOLD, 4.0, true)


func _ready() -> void:
	var page := VBoxContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 18)
	add_child(page)
	var head := HBoxContainer.new()
	page.add_child(head)
	var title := _label("Quests", 54, INK)
	title.add_theme_font_override("font", UIStyle.sign_font("place"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_woken_label = _label("", 30, GOLD)
	_woken_label.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(_woken_label)
	_now_label = _label("", 30, GOLD)  # the "what now" nudge (QuestNudge)
	_now_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(_now_label)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 34)
	page.add_child(body)
	_scroll = ScrollContainer.new()   # he can take on as many as he likes
	_scroll.custom_minimum_size.x = LIST_WIDTH
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	body.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	_scroll.add_child(_list)
	var rule := ColorRect.new()
	rule.color = Color(GOLD, 0.35)
	rule.custom_minimum_size.x = 2
	body.add_child(rule)
	_detail = VBoxContainer.new()
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.add_theme_constant_override("separation", 14)
	body.add_child(_detail)
	var bottom_rule := ColorRect.new()
	bottom_rule.color = Color(GOLD, 0.35)
	bottom_rule.custom_minimum_size.y = 2
	page.add_child(bottom_rule)
	_tracker = VBoxContainer.new()
	_tracker.add_theme_constant_override("separation", 6)
	page.add_child(_tracker)
	QuestLog.events.changed.connect(refresh)
	refresh()


func _exit_tree() -> void:
	if QuestLog.events.changed.is_connected(refresh):
		QuestLog.events.changed.disconnect(refresh)


## Moves the choice up (-1) or down (1) the list.
func move(dir: int) -> void:
	if shown.is_empty():
		return
	chosen = clampi(chosen + dir, 0, shown.size() - 1)
	refresh()


## Chooses a quest by id, if it's in the list.
func choose(id: String) -> void:
	var i := shown.find(id)
	if i >= 0:
		chosen = i
		refresh()


## Follows the chosen quest, or goes back to the story if he already is: the strip, the arrow and the trail go by it.
func follow() -> void:
	if can_follow():
		QuestNudge.choose(shown[chosen])
		refresh()


## Whether there is a quest under way to follow, chosen in the list.
func can_follow() -> bool:
	return chosen < shown.size() and QuestLog.is_active(shown[chosen])


## Whether the chosen quest is the one he picked to follow.
func is_followed() -> bool:
	return can_follow() and QuestNudge.chosen() == shown[chosen]


func refresh() -> void:
	if _list == null:
		return
	var was: String = shown[chosen] if chosen < shown.size() else ""
	shown = _active_main_first() + QuestLog.done_quests()
	if was != "" and shown.has(was):
		chosen = shown.find(was)
	chosen = clampi(chosen, 0, maxi(shown.size() - 1, 0))
	_fill_list()
	_fill_detail()
	_fill_tracker()
	var nudge := QuestNudge.log_line()
	_now_label.text = "What now? " + nudge if nudge != "" else ""


## Quests under way, the main story ones first (lines/story.txt), each group newest first.
func _active_main_first() -> Array[String]:
	var out: Array[String] = []
	for want in ["main", "side"]:
		for id in QuestLog.active_quests():
			if StorySpine.kind_of(QuestLog.quest(id)) == want:
				out.append(id)
	return out


func _fill_list() -> void:
	_clear(_list)
	var active := _active_main_first()
	var done := QuestLog.done_quests()
	var on: Control
	for part: Array in [["Main story", "main"], ["Helping out", "side"], ["Done", ""]]:
		var ids: Array = done if part[1] == "" else active.filter(func(id: String) -> bool: return StorySpine.kind_of(QuestLog.quest(id)) == part[1])
		if ids.is_empty() and part[1] == "":
			continue
		if _list.get_child_count() > 0:
			var gap := Control.new()
			gap.custom_minimum_size.y = 8
			_list.add_child(gap)
		_list.add_child(_label(part[0], 28, GOLD))
		if ids.is_empty():
			_list.add_child(_label("   Nothing just now" if part[1] == "main" else "   Nobody just now", 26, DIM))
		for id: String in ids:
			var row := _list_row(id)
			_list.add_child(row)
			if shown.find(id) == chosen:
				on = row
	if on != null:
		_keep_in_sight.call_deferred(on)


func _keep_in_sight(row: Control) -> void:
	await get_tree().process_frame
	if is_instance_valid(row) and row.is_inside_tree():
		_scroll.ensure_control_visible(row)


func _list_row(id: String) -> PanelContainer:
	var on := shown.find(id) == chosen
	var row := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1.0, 0.9, 0.5, 0.16) if on else Color(0, 0, 0, 0)
	box.border_color = GOLD if on else Color(0, 0, 0, 0)
	box.set_border_width_all(3 if on else 0)
	box.set_corner_radius_all(12)
	box.set_content_margin_all(10)
	row.add_theme_stylebox_override("panel", box)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	row.add_child(line)
	var finished := QuestLog.is_done(id)
	line.add_child(Mark.new(finished, false, 30.0, INK if not finished else DIM))
	var name_label := _label(str(QuestLog.quest(id).get("title", id)), 34, DIM if finished and not on else INK)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(name_label)
	if not finished and str(QuestNudge.now()["quest"]) == id:
		line.add_child(_label("Following", 24, GOLD))
	return row


func _fill_detail() -> void:
	_clear(_detail)
	if shown.is_empty():
		var empty := _label("No quests yet. Folk with trouble will find Pip soon enough.", 32, DIM)
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail.add_child(empty)
		return
	var id := shown[chosen]
	var q := QuestLog.quest(id)
	var finished := QuestLog.is_done(id)
	_detail.add_child(_label(str(q.get("title", id)), 46, INK))
	var from := str(q.get("from", ""))
	var sub: Array[String] = []
	if from != "":
		sub.append("From " + QuestNudge.giver_of(id))
	if str(q.get("area", "")) != "":
		sub.append(str(q["area"]))
	sub.append("Done" if finished else "Under way")
	_detail.add_child(_label("   ·   ".join(sub), 26, DIM))
	if str(q.get("about", "")) != "":
		var about := _label(str(q["about"]), 32, INK)
		about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail.add_child(about)
	var current: Dictionary = QuestLog.current_step(id)
	for step: Dictionary in q.get("steps", []):
		var step_done := QuestLog.is_step_done(id, step["id"])
		# An optional step left undone on a finished quest isn't worth showing.
		if finished and step["optional"] and not step_done:
			continue
		if q.get("later", "") == "hidden" and not step_done and step["id"] != current.get("id", ""):
			continue
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 14)
		line.add_child(Mark.new(step_done))
		var text := str(step["text"])
		var p := QuestLog.step_progress(id, step["id"])
		if p.y > 1:
			text += "   %d / %d" % [p.x, p.y]
		if step["optional"] and not step_done:
			text += "   (if you like)"
		var is_current: bool = not current.is_empty() and current["id"] == step["id"]
		var words := _label(text, 30, DIM if step_done else (GOLD if is_current else INK))
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(words)
		_detail.add_child(line)
	if finished and str(q.get("done", "")) != "":
		var end := _label(str(q["done"]), 32, GOLD)
		end.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail.add_child(end)


func _fill_tracker() -> void:
	_clear(_tracker)
	var total := VillagerTracker.total()
	_woken_label.text = "Swirl-eyed villagers woken: %d of %d" % [VillagerTracker.woken_count(), total] \
			if total > 0 else ""
	for area in VillagerTracker.areas():
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		var area_label := _label(area, 28, INK)
		area_label.custom_minimum_size.x = 220
		line.add_child(area_label)
		for e in VillagerTracker.entries(area):
			line.add_child(Mark.new(e["woken"], true, 26.0))
			line.add_child(_label(str(e["name"]) if e["seen"] else "???", 26, INK if e["woken"] else DIM))
			var gap := Control.new()
			gap.custom_minimum_size.x = 14
			line.add_child(gap)
		line.add_child(_label("%d of %d" % [VillagerTracker.woken_count(area), VillagerTracker.total(area)], 26,
				GOLD))
		_tracker.add_child(line)


func _clear(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _label(text: String, font_size: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.16, 0.9))
	l.add_theme_constant_override("outline_size", maxi(4, font_size / 8))
	return l
