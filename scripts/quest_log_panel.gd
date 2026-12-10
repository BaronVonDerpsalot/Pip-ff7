class_name QuestLogPanel
extends CanvasLayer
## The quest log over the game (a QuestLogView on a shaded card). A pause menu opens it like SaveMenu:
##   var log := QuestLogPanel.open(get_tree())
##   await log.closed
## It pauses the game while it's open and puts the pause back as it found it, so it can open on top of a pause
## menu. Up and down pick a quest; ui_cancel, talk or the debug key (F7) close it. Until there's a pause menu,
## F7 opens it on any screen (QuestKeys).

signal closed

## The one open now, if any.
static var current: QuestLogPanel

const CARD := Vector2(1560, 880)

var view: QuestLogView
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
	shade.color = Color(0.03, 0.04, 0.03, 0.62)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.08, 0.07, 0.9)
	style.border_color = Color(0.85, 0.78, 0.62, 0.9)
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(34)
	card.add_theme_stylebox_override("panel", style)
	card.position = (Screen.VIEW - CARD) * 0.5
	card.size = CARD
	add_child(card)
	var inner := VBoxContainer.new()
	card.add_child(inner)
	view = QuestLogView.new()
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_child(view)
	var hint := Label.new()
	hint.text = "Up / down: pick a quest   ·   Back: close"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_font_size_override("font_size", 24)
	hint.add_theme_color_override("font_color", QuestLogView.DIM)
	inner.add_child(hint)
	# The key that opened it is still down this frame.
	await get_tree().process_frame
	_ready_for_input = true


func _unhandled_input(event: InputEvent) -> void:
	if not _ready_for_input:
		return
	var handled := true
	if event.is_action_pressed("move_up", true):
		view.move(-1)
	elif event.is_action_pressed("move_down", true):
		view.move(1)
	elif (event.is_action_pressed("ui_cancel") or event.is_action_pressed("talk")
			or (InputMap.has_action(QuestKeys.OPEN_LOG) and event.is_action_pressed(QuestKeys.OPEN_LOG))) \
			and not event.is_echo():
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
