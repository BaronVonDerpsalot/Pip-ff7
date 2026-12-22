class_name MenuNav
extends Node
## Turns the arrows, D-pad and left stick into single steps through a menu, with a repeat while held. A menu adds
## one as a child, hands it every event and listens:
##   nav.moved.connect(func(dir: Vector2i, repeated: bool) -> void: ...)
##   if nav.feed(event): (handled)
## A stick sends a stream of events, and `is_action_pressed("move_up")` is true for each one past the deadzone, so
## reading it straight makes one push skip several rows. Here a push counts once, until the stick comes back.
## The built-in ui_ arrows count too, so a menu still works after the player remaps the movement keys.

signal moved(dir: Vector2i, repeated: bool)

## Seconds a direction is held before it repeats, and between repeats.
const WAIT := 0.38
const EVERY := 0.11
## How far the stick must go to count, and how far back it must come to count as let go.
const PUSH := 0.6
const LET_GO := 0.35

const ACTIONS := {
	Vector2i.UP: ["move_up", "ui_up"], Vector2i.DOWN: ["move_down", "ui_down"],
	Vector2i.LEFT: ["move_left", "ui_left"], Vector2i.RIGHT: ["move_right", "ui_right"],
}

var _held := Vector2i.ZERO
var _left := 0.0
var _stick := Vector2i.ZERO
var _axes := Vector2.ZERO


## Confirm and back, whatever the player has remapped: Enter, A and Esc, B always work in a menu.
static func is_pick(event: InputEvent) -> bool:
	return not event.is_echo() and (event.is_action_pressed("talk") or event.is_action_pressed("ui_accept"))


static func is_back(event: InputEvent) -> bool:
	return not event.is_echo() and (event.is_action_pressed("cancel") or event.is_action_pressed("ui_cancel"))


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.joy_connection_changed.connect(func(_pad: int, connected: bool) -> void:
		if not connected:
			_held = Vector2i.ZERO
			_stick = Vector2i.ZERO
			_axes = Vector2.ZERO)
	rest()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_held = Vector2i.ZERO  # the release would never reach us


## Forgets what's held: call it when the menu opens or gets the player back, so a stick still pushed over from
## walking doesn't move anything until it's let go.
func rest() -> void:
	_held = Vector2i.ZERO
	_axes = Vector2.ZERO
	for pad in Input.get_connected_joypads():
		var at := Vector2(Input.get_joy_axis(pad, JOY_AXIS_LEFT_X), Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y))
		if at.length() > _axes.length():
			_axes = at
	_stick = Vector2i.ZERO
	_stick = _stick_dir()


## Takes an event; true if it was a direction (so the menu needn't look at it further).
func feed(event: InputEvent) -> bool:
	var motion := event as InputEventJoypadMotion
	if motion != null:
		if motion.axis != JOY_AXIS_LEFT_X and motion.axis != JOY_AXIS_LEFT_Y:
			return false
		_axes[0 if motion.axis == JOY_AXIS_LEFT_X else 1] = motion.axis_value
		var dir := _stick_dir()
		if dir != _stick:
			_stick = dir
			_held = Vector2i.ZERO
			if dir != Vector2i.ZERO:
				_press(dir)
		return true
	for dir: Vector2i in ACTIONS:
		for action: String in ACTIONS[dir]:
			if event.is_action_pressed(action, true):
				if not event.is_echo():
					_press(dir)
				return true
			if event.is_action_released(action):
				if _held == dir:
					_held = Vector2i.ZERO
				return true
	return false


func _stick_dir() -> Vector2i:
	if _stick != Vector2i.ZERO and _axes.dot(Vector2(_stick)) > LET_GO:
		return _stick
	if maxf(absf(_axes.x), absf(_axes.y)) < PUSH:
		return Vector2i.ZERO
	if absf(_axes.y) >= absf(_axes.x):
		return Vector2i.DOWN if _axes.y > 0.0 else Vector2i.UP
	return Vector2i.RIGHT if _axes.x > 0.0 else Vector2i.LEFT


func _press(dir: Vector2i) -> void:
	_held = dir
	_left = WAIT
	moved.emit(dir, false)


func _process(delta: float) -> void:
	if _held == Vector2i.ZERO:
		return
	_left -= delta
	if _left <= 0.0:
		_left = EVERY
		moved.emit(_held, true)
