class_name QuestLogPanel
extends CanvasLayer
## The quest log over the game (a QuestLogView in one of the menu's blue windows). A pause menu opens it like SaveMenu:
##   var log := QuestLogPanel.open(get_tree())
##   await log.closed
## It pauses the game while it's open and puts the pause back as it found it, so it can open on top of a pause
## menu. Up and down pick a quest, talk follows it (or stops); ui_cancel or the debug key (J) close it. Until there's a pause menu,
## J opens it on any screen (QuestKeys).

signal closed

## The one open now, if any.
static var current: QuestLogPanel

const CARD := Vector2(1800, 890)

var view: QuestLogView
var _hints: ButtonHints
var _was_paused := false
var _ready_for_input := false


static func open(tree: SceneTree) -> QuestLogPanel:
	if current != null:
		return current
	var panel := QuestLogPanel.new()
	current = panel
	tree.root.add_child(panel)
	return panel


func _ready() -> void:
	layer = 90  # as SaveMenu: under ScreenChanger's fade, over the screen and any dialogue box
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	get_tree().paused = true
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.05, 0.45)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var card := UIWindow.new()
	card.theme = UIStyle.menu_theme()
	card.position = Vector2((Screen.VIEW.x - CARD.x) * 0.5, 60)
	card.size = CARD
	add_child(card)
	var inner := VBoxContainer.new()
	card.add_child(inner)
	view = QuestLogView.new()
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_child(view)
	_hints = ButtonHints.new()
	_hints.at_foot()
	_show_hints()
	add_child(_hints)
	# The key that opened it is still down this frame.
	await get_tree().process_frame
	_ready_for_input = true


func _unhandled_input(event: InputEvent) -> void:
	if not _ready_for_input:
		return
	var handled := true
	if event.is_action_pressed("move_up", true):
		view.move(-1)
		_show_hints()
	elif event.is_action_pressed("move_down", true):
		view.move(1)
		_show_hints()
	elif event.is_action_pressed("talk") and not event.is_echo():
		view.follow()
		_show_hints()
	elif (event.is_action_pressed("ui_cancel")
			or (InputMap.has_action(QuestKeys.OPEN_LOG) and event.is_action_pressed(QuestKeys.OPEN_LOG))) \
			and not event.is_echo():
		close()
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


func _show_hints() -> void:
	var hints: Array = [[ButtonHints.BACK, "Back"]]
	if view.can_follow():
		hints.push_front([ButtonHints.PICK, "Follow the story instead" if view.is_followed() else "Follow this one"])
	_hints.show_hints(hints)


func close() -> void:
	if current == self:
		current = null
	get_tree().paused = _was_paused
	closed.emit()
	queue_free()
