class_name TouchControls
extends CanvasLayer
## On-screen controls for playing on a phone or tablet (the Web build in a mobile browser). A stick on the left
## half walks Pip (a light push creeps, as on the pad), and buttons on the right press Talk, Fart and Run. They
## drive the same input actions as the pad and keyboard, so game code never knows the difference.
## Hidden until the screen is first touched, or from the start on a phone's browser; the keyboard, pad and mouse
## work alongside them. ScreenChanger adds one at start.

## Where the stick rests when no thumb is on it, and how far the knob can travel, in screen pixels (1920x1080).
const STICK_HOME := Vector2(300, 790)
const STICK_RADIUS := 150.0
## A thumb anywhere left of this share of the width grabs the stick, centred where it lands.
const STICK_ZONE := 0.45
## Nudges smaller than this (as a share of the radius) count as no push.
const DEAD_ZONE := 0.12

const MOVES: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]

## Each button: action, label, centre, radius. "run_toggle" flips Pip between walking and running.
var buttons: Array[Dictionary] = [
	{"action": &"talk", "label": "Talk", "pos": Vector2(1690, 820), "r": 105.0},
	{"action": &"fart", "label": "Fart", "pos": Vector2(1450, 905), "r": 85.0},
	{"action": &"run_toggle", "label": "Run", "pos": Vector2(1730, 575), "r": 72.0},
]

var _stick_touch := -1
var _stick_centre := STICK_HOME
var _stick_vec := Vector2.ZERO
## Touch index -> button index, for buttons held down.
var _held := {}
var _canvas: Control


func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_controls)
	add_child(_canvas)
	visible = OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile")


## Touch positions reach _input already on the 1920x1080 canvas, letterbox taken off.
func _input(event: InputEvent) -> void:
	# Someone playing on a pad doesn't need the buttons over the picture. A touch brings them back.
	if visible and _is_pad(event):
		for index: int in _held.keys() + [_stick_touch]:
			_release(index)
		visible = false
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if not visible:
			visible = true
		var pos := touch.position
		if touch.pressed:
			_press(touch.index, pos)
		else:
			_release(touch.index)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _stick_touch:
			_move_stick(drag.position)
			get_viewport().set_input_as_handled()


## A pad button, or a stick pushed well past its rest.
func _is_pad(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		return event.pressed
	return event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5


func _press(index: int, pos: Vector2) -> void:
	for i in buttons.size():
		if pos.distance_to(buttons[i]["pos"]) <= buttons[i]["r"] * 1.25:
			_held[index] = i
			_send(buttons[i]["action"], true)
			_canvas.queue_redraw()
			return
	if _stick_touch == -1 and pos.x < _view_size().x * STICK_ZONE:
		_stick_touch = index
		_stick_centre = pos
		_move_stick(pos)


func _release(index: int) -> void:
	if _held.has(index):
		_send(buttons[_held[index]]["action"], false)
		_held.erase(index)
		_canvas.queue_redraw()
	elif index == _stick_touch:
		_stick_touch = -1
		_stick_centre = STICK_HOME
		_move_stick(STICK_HOME)


func _move_stick(pos: Vector2) -> void:
	var v := (pos - _stick_centre) / STICK_RADIUS
	if v.length() > 1.0:
		v = v.normalized()
	if v.length() < DEAD_ZONE:
		v = Vector2.ZERO
	_stick_vec = v
	var strengths := [maxf(-v.x, 0.0), maxf(v.x, 0.0), maxf(-v.y, 0.0), maxf(v.y, 0.0)]
	for i in MOVES.size():
		if strengths[i] > 0.0:
			Input.action_press(MOVES[i], strengths[i])
		else:
			Input.action_release(MOVES[i])
	_canvas.queue_redraw()


## A button press goes through the input pipeline as an action event, so _unhandled_input sees it like a pad press.
func _send(action: StringName, pressed: bool) -> void:
	if not InputMap.has_action(action):
		return
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	ev.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(ev)


func _view_size() -> Vector2:
	return get_viewport().get_visible_rect().size


func _draw_controls() -> void:
	var font := ThemeDB.fallback_font
	var ring := Color(1, 1, 1, 0.55)
	var fill := Color(0.08, 0.1, 0.08, 0.28)
	_canvas.draw_circle(_stick_centre, STICK_RADIUS, fill)
	_canvas.draw_arc(_stick_centre, STICK_RADIUS, 0.0, TAU, 64, ring, 4.0, true)
	_canvas.draw_circle(_stick_centre + _stick_vec * STICK_RADIUS, STICK_RADIUS * 0.42, Color(1, 1, 1, 0.5))
	var held_buttons := _held.values()
	for i in buttons.size():
		var b: Dictionary = buttons[i]
		var down := held_buttons.has(i)
		_canvas.draw_circle(b["pos"], b["r"], Color(1, 1, 1, 0.45) if down else fill)
		_canvas.draw_arc(b["pos"], b["r"], 0.0, TAU, 48, ring, 4.0, true)
		var size := 44 if b["r"] > 80.0 else 36
		var text: String = b["label"]
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		_canvas.draw_string_outline(font, b["pos"] + Vector2(-w * 0.5, size * 0.35), text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, Color(0, 0, 0, 0.6))
		_canvas.draw_string(font, b["pos"] + Vector2(-w * 0.5, size * 0.35), text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(1, 1, 1, 0.9))
