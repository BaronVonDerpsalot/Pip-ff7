class_name CartridgeTilt
extends Node
## The NES cartridge's tilt only counts in games built for it (docs/recipes/cartridge.md). The cartridge is an
## ordinary pad whose left stick is its tilt, so left alone it would walk Pip about. Instead the game gives it a
## joypad mapping of its own with the blow button and no sticks: nothing downstream (actions, menus, get_joy_axis)
## ever sees the tilt. A game that wants it adds `CartridgeTilt.new()` as a child; for as long as that node is in
## the tree and the game isn't paused, the sticks are mapped. Every other pad is left alone.
## The same node watches the board for that game: a warning sign in the corner while there is none, and if it drops
## out mid-game, a pause with a card until it comes back or the player carries on with something else.

## Seeed's USB vendor id (the XIAO board), as Input.get_joy_info gives it.
const SEEED := "10374"

## A button still held from the game must not dismiss the card the moment it appears.
const CARD_GRACE := 0.5

## For tests, which have no pads to unplug: 1 there is a cartridge, 0 there isn't, -1 ask the computer.
static var pretend := -1
static var _allowed := false
static var _watchers := 0
static var _pads := {}  # device ids that turned out to be cartridges; a gone pad can no longer say its name

var sign_box: Control
var card: Control
var _had := false
var _up := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_watchers += 1
	var layer := CanvasLayer.new()
	layer.layer = 105  # over the minigame and its own cards, under the touch controls
	add_child(layer)
	sign_box = _sign()
	layer.add_child(sign_box)
	card = _card()
	layer.add_child(card)
	_process(0.0)


func _process(delta: float) -> void:
	var here := present()
	if card.visible:
		_up += delta
		if here:
			carry_on()
		elif not MinigameAssist.is_open():
			get_tree().paused = true  # the pause menu, opened over the card, unpauses when it closes
	elif here:
		_had = true
	elif _had and not get_tree().paused:  # under another pause, wait until that one is closed
		_up = 0.0
		card.visible = true
		get_tree().paused = true
	sign_box.visible = not here and not card.visible
	allow(not get_tree().paused)  # so a card over the game isn't steered by a tipped cartridge


func _input(event: InputEvent) -> void:
	if not card.visible or MinigameAssist.is_open():
		return
	if not (event is InputEventJoypadButton or event is InputEventKey or event is InputEventMouseButton):
		return
	get_viewport().set_input_as_handled()
	if event.is_pressed() and not event.is_echo() and _up >= CARD_GRACE:
		carry_on()


## Closes the card and lets the game go on, with the cartridge or without it.
func carry_on() -> void:
	card.visible = false
	_had = false  # don't stop again until it has been back
	get_tree().paused = false


func _exit_tree() -> void:
	_watchers -= 1
	if card.visible:
		carry_on()
	allow(false)


static func present() -> bool:
	if pretend >= 0:
		return pretend == 1
	return board() or PhoneLink.here()


## The board itself, rather than the phone standing in for it (PhoneLink).
static func board() -> bool:
	for pad in Input.get_connected_joypads():
		if is_cartridge(Input.get_joy_name(pad), Input.get_joy_info(pad)):
			return true
	return false


## A game is watching for the board and there isn't one, so a phone will do.
static func wants_phone() -> bool:
	return _watchers > 0 and not board()


## True when the pad that just went was a cartridge and a game is watching for it, so nothing else need pause.
static func handles_loss(pad: int) -> bool:
	return _watchers > 0 and _pads.has(pad)


func _sign() -> Control:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var mark := Control.new()
	mark.custom_minimum_size = Vector2(30, 28)
	mark.draw.connect(func() -> void:
		mark.draw_colored_polygon(PackedVector2Array([Vector2(15, 0), Vector2(30, 27), Vector2(0, 27)]), Color("ffd23f"))
		mark.draw_rect(Rect2(13, 9, 4, 10), Color.BLACK)
		mark.draw_rect(Rect2(13, 21, 4, 4), Color.BLACK))
	box.add_child(mark)
	box.add_child(_words("No cartridge", 28))
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 20)
	box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return box


func _card() -> Control:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 18)
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(lines)
	lines.add_child(_words("The cartridge has gone", 44))
	lines.add_child(_words("Press the switch on the cartridge to wake it", 26))
	lines.add_child(_words("or press any button on a control pad to carry on without it", 26))
	dim.visible = false
	return dim


func _words(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	return label


static func allow(on: bool) -> void:
	if on == _allowed:
		return
	_allowed = on
	for pad in Input.get_connected_joypads():
		apply(pad)


static func allowed() -> bool:
	return _allowed


## Over Bluetooth it is "Pip Cartridge"; over USB it goes by the board's own name or maker.
static func is_cartridge(pad_name: String, info: Dictionary) -> bool:
	var names := (pad_name + " " + String(info.get("raw_name", ""))).to_lower()
	return names.contains("pip cartridge") or names.contains("xiao") or String(info.get("vendor_id", "")) == SEEED


## A mapping in Godot's (SDL's) format: blow is button A, and with `tilt` the two left stick axes too.
static func mapping(guid: String, pad_name: String, tilt: bool) -> String:
	var sticks := "leftx:a0,lefty:a1," if tilt else ""
	return "%s,%s,a:b0,%s" % [guid, pad_name.replace(",", " "), sticks]


## Called for every pad at boot and as each is plugged in (game_menu.gd).
static func apply(pad: int) -> void:
	var pad_name := Input.get_joy_name(pad)
	var info := Input.get_joy_info(pad)
	# The line to look for in the log if a cartridge ever walks Pip: what the computer called it.
	print("pad %d: '%s' %s cartridge=%s" % [pad, pad_name, info, is_cartridge(pad_name, info)])
	if not is_cartridge(pad_name, info):
		_pads.erase(pad)
		return
	_pads[pad] = true
	if not _allowed:
		# Let go of whatever it was holding, or the last tilt would stay held for good.
		for axis: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			var still := InputEventJoypadMotion.new()
			still.device = pad
			still.axis = axis
			still.axis_value = 0.0
			Input.parse_input_event(still)
	Input.add_joy_mapping(mapping(Input.get_joy_guid(pad), pad_name, _allowed), true)
