class_name MinigameAssist
extends CanvasLayer
## Easy mode and skip for minigames (THE-271), in one place (docs/recipes/minigame-spots.md, "Easy mode and skip").
##
## Easy mode is one setting (GameSettings.easy_minigames: Options, or the card here). Most games need no code for
## it: EASY below multiplies their exported numbers while the game runs. A game whose difficulty is in constants
## asks `MinigameAssist.easy()` itself (the platformer, the rhythm games).
##
## The instance is the card: a title and a few rows over the paused game. MinigameLink opens it on `menu` (pad
## Start, Tab) in any minigame started from the world; the district offers it after two fails at a story set piece.

signal closed

## Script path -> {exported property: what easy mode multiplies it by}.
const EASY := {
	"res://scripts/minigames/frog_duet.gd": {"note_time": 1.35, "min_note_time": 1.5},
	"res://scripts/minigames/mushroom_snake.gd": {"step_time": 1.4, "min_step_time": 1.6, "speed_up": 0.5},
	"res://scripts/minigames/band_awake.gd": {"stamina": 1.35, "crowd_gain": 1.5, "crowd_loss": 0.5, "gas_refill": 1.6,
			"bean_gas": 1.3},
	"res://scripts/minigames/tune_choir.gd": {"stamina": 1.35, "crowd_gain": 1.5, "crowd_loss": 0.5, "gas_refill": 1.4},
	"res://scripts/minigames/fart_flight.gd": {"gap": 1.3, "min_gap": 1.3, "scroll_speed": 0.8,
			"max_scroll_speed": 0.8, "gravity": 0.85, "lift": 0.92},
	"res://scripts/minigames/stone_skimming_3d.gd": {"power_speed": 0.6, "angle_speed": 0.6},
	"res://scripts/rhythm/mushroom_stack.gd": {"fall_time": 1.6, "lock_delay": 1.6},
	"res://scripts/minigames/zorbing.gd": {"drag": 1.5, "bend_pull": 0.65},
	"res://scripts/minigames/hello_snap.gd": {"answer_time": 1.6},
}
## The node meta holding a game's own numbers, so easy mode can be turned off again.
const OWN := &"assist_own"

static var _open: MinigameAssist

var _title := ""
var _rows: Array[Dictionary] = []
var _choice := 0
var _labels: Array[Label] = []
var _holders: Array[Control] = []
var _picker: MenuPicker
var _nav: MenuNav
var _paused_it := false


static func easy() -> bool:
	GameSettings.ensure()
	return GameSettings.easy_minigames


static func set_easy(on: bool, tree: SceneTree) -> void:
	GameSettings.set_value("easy_minigames", on)
	GameSettings.save()
	apply_all(tree.root)


## Sets `node`'s numbers for the mode in force, if it is a game in EASY. Safe to call again.
static func apply(node: Node) -> void:
	var script := node.get_script() as Script
	if script == null or not EASY.has(script.resource_path):
		return
	var factors: Dictionary = EASY[script.resource_path]
	if not node.has_meta(OWN):
		var own := {}
		for property: String in factors:
			own[property] = node.get(property)
		node.set_meta(OWN, own)
	var numbers: Dictionary = node.get_meta(OWN)
	var on := easy()
	for property: String in factors:
		var value: Variant = numbers[property]
		var factor: float = factors[property] if on else 1.0
		if value is Array:
			var scaled: Array = (value as Array).duplicate()
			for i in scaled.size():
				scaled[i] = scaled[i] * factor
			node.set(property, scaled)
		else:
			node.set(property, value * factor)


static func apply_all(from: Node) -> void:
	apply(from)
	for child in from.get_children():
		apply_all(child)


static func is_open() -> bool:
	return is_instance_valid(_open)


static func dismiss() -> void:
	if is_open():
		_open.close()


## Opens the card. `rows`: "carry_on" is the word for the first row, which just closes it, and `skip` is what the
## skip row does (the card closes first). Returns the card, or the one already open.
static func open(tree: SceneTree, title: String, carry_on: String, skip_name: String, skip: Callable) -> MinigameAssist:
	if is_open():
		return _open
	var card := MinigameAssist.new()
	card._title = title
	card._rows = [
		{"name": carry_on, "press": card.close},
		{"name": "", "press": card._toggle_easy},
		{"name": skip_name, "press": func() -> void:
			card.close()
			skip.call()},
	]
	_open = card
	tree.root.add_child(card)
	return card


func _ready() -> void:
	layer = 101
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not get_tree().paused:
		get_tree().paused = true
		_paused_it = true
	var root := Control.new()
	root.size = Vector2(1920, 1080)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0.05, 0.55)
	dim.size = root.size
	root.add_child(dim)
	var window := UIWindow.new()
	window.theme = UIStyle.menu_theme()
	window.position = Vector2(560, 300)
	window.custom_minimum_size = Vector2(800, 420)
	root.add_child(window)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 22)
	window.add_child(list)
	var title := UIStyle.label(_title, 46, "name")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(title)
	for row in _rows:
		var holder := MarginContainer.new()
		holder.add_theme_constant_override("margin_left", int(MenuPicker.HAND_ROOM))
		var label := UIStyle.label(row.name, 42)
		holder.add_child(label)
		list.add_child(holder)
		_labels.append(label)
		_holders.append(holder)
	var hints := ButtonHints.new()
	hints.at_foot()
	root.add_child(hints)
	hints.show_hints([[ButtonHints.PICK, "Choose"], [ButtonHints.BACK, "Back"]])
	_picker = MenuPicker.new()
	root.add_child(_picker)
	_nav = MenuNav.new()
	_nav.moved.connect(_on_moved)
	add_child(_nav)
	_refresh()
	_picker.point_at.call_deferred(_holders[0], true)
	MenuSound.play(MenuSound.Kind.PICK)


func _refresh() -> void:
	_labels[1].text = "Easy mode: %s" % ("On" if easy() else "Off")


func _toggle_easy() -> void:
	set_easy(not easy(), get_tree())
	_refresh()


func _on_moved(dir: Vector2i, _repeated: bool) -> void:
	if dir.y == 0 or is_queued_for_deletion():
		return
	_choice = wrapi(_choice + dir.y, 0, _rows.size())
	MenuSound.play(MenuSound.Kind.MOVE)
	_picker.point_at(_holders[_choice])


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	if _nav.feed(event) or event.is_echo():
		pass
	elif MenuNav.is_pick(event):
		_picker.flash()
		MenuSound.play(MenuSound.Kind.PICK)
		(_rows[_choice].press as Callable).call()
	elif MenuNav.is_back(event) or event.is_action_pressed("menu"):
		MenuSound.play(MenuSound.Kind.BACK)
		close()
	else:
		return
	get_viewport().set_input_as_handled()


func close() -> void:
	if is_queued_for_deletion():
		return
	if _paused_it:
		get_tree().paused = false
	_open = null
	visible = false
	queue_free()
	closed.emit()
