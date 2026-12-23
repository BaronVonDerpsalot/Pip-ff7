class_name QuestToast
extends CanvasLayer
## A small note that slides in at the top when a quest starts or finishes. On from the start (QuestKeys); N turns it off
## and on. Notes queue, one at a time, and wait until Pip is free: never over a talk, a scene, a menu or a minigame.
## `steps` adds a note for each step done and each swirl-eyed villager woken, which the strip under the map says already.

static var enabled := false:
	set(on):
		enabled = on
		_hook(on)

## Notes for steps and woken villagers too.
static var steps := false

const WIDTH := 640.0
const SHOW_TIME := 2.6
const INK := Color(1.0, 0.97, 0.9)
const GOLD := Color(0.95, 0.85, 0.55)

static var _queue: Array[PackedStringArray] = []
static var _showing: QuestToast
static var _last_woken := 0


## Queues a note: a small heading ("New quest") over a line ("The humming mole").
static func say(heading: String, text: String) -> void:
	_queue.append(PackedStringArray([heading, text]))
	if _showing == null:
		_next()


static func _next() -> void:
	if _queue.is_empty():
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		_queue.clear()
		return
	var toast := QuestToast.new()
	var words := _queue.pop_front() as PackedStringArray
	toast._heading = words[0]
	toast._text = words[1]
	_showing = toast
	tree.root.add_child(toast)


static func _hook(on: bool) -> void:
	var e := QuestLog.events
	_last_woken = VillagerTracker.woken_count()
	var pairs := [[e.started, _on_started], [e.step_done, _on_step], [e.finished, _on_finished],
			[e.changed, _on_changed]]
	for pair: Array in pairs:
		var sig: Signal = pair[0]
		var call: Callable = pair[1]
		if on and not sig.is_connected(call):
			sig.connect(call)
		elif not on and sig.is_connected(call):
			sig.disconnect(call)


static func _on_started(id: String) -> void:
	_on_changed()
	say("New quest", str(QuestLog.quest(id).get("title", id)))


static func _on_step(id: String, step: String) -> void:
	if steps:
		_say_step(id, step)


## A step that finishes its quest gets the "Quest done" note instead; waking steps get the villager note.
static func _say_step(id: String, step: String) -> void:
	_on_changed()  # a villager woken shows before the quest news it brings
	for s: Dictionary in QuestLog.quest(id).get("steps", []):
		if s["id"] == step and not str(s["check"]).begins_with("woken:") and not QuestLog.is_done(id) \
				and not QuestLog._all_needed_done(QuestLog.quest(id), {step: true}.merged(_done_steps(id))):
			say(str(QuestLog.quest(id).get("title", id)), "Done: " + str(s["text"]))


static func _done_steps(id: String) -> Dictionary:
	var out := {}
	for s: Dictionary in QuestLog.quest(id).get("steps", []):
		if QuestLog.is_step_done(id, s["id"]):
			out[s["id"]] = true
	return out


## Any change: a newly woken villager gets its own note, whether or not a quest asked for it.
static func _on_changed() -> void:
	var woken := VillagerTracker.woken_count()
	if steps and woken > _last_woken and not QuestLog.quiet_change:
		say("Villager woken", "%d of %d swirl-eyed villagers awake" % [woken, VillagerTracker.total()])
	_last_woken = woken


static func _on_finished(id: String) -> void:
	_on_changed()
	say("Quest done", str(QuestLog.quest(id).get("title", id)))


var _heading := ""
var _text := ""


func _ready() -> void:
	layer = 79  # under the pause menu (80), menus (90) and the fade (100), over the screen and dialogue (50)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.08, 0.07, 0.86)
	style.border_color = Color(0.85, 0.78, 0.62, 0.9)
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(20)
	card.add_theme_stylebox_override("panel", style)
	card.custom_minimum_size.x = WIDTH
	add_child(card)
	var column := VBoxContainer.new()
	card.add_child(column)
	column.add_child(_label(_heading, 26, GOLD))
	column.add_child(_label(_text, 34, INK))
	# Top middle: the race's clock has the left of the screen, the map and the quest strip the right.
	card.position = Vector2((Screen.VIEW.x - WIDTH) * 0.5, -160.0)
	card.modulate.a = 0.0
	while not _pip_is_free():
		if _on_the_title():
			_queue.clear()   # news from a run that is over
			_showing = null
			queue_free()
			return
		await get_tree().process_frame
		if not is_inside_tree():
			return
	var tween := create_tween()
	tween.tween_property(card, "position:y", 40.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(card, "modulate:a", 1.0, 0.2)
	tween.tween_interval(SHOW_TIME)
	tween.tween_property(card, "modulate:a", 0.0, 0.4)
	await tween.finished
	_showing = null
	queue_free()
	_next()


func _exit_tree() -> void:
	if _showing == self:
		_showing = null


func _pip_is_free() -> bool:
	return not MinigameLink.active() and QuestKeys.free_to_walk(get_tree())


func _on_the_title() -> bool:
	var here := get_tree().current_scene
	return here != null and here.scene_file_path == GameMenu.TITLE_SCENE


func _label(text: String, font_size: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = WIDTH - 40.0
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.05, 0.04, 0.9))
	l.add_theme_constant_override("outline_size", maxi(4, font_size / 8))
	return l
