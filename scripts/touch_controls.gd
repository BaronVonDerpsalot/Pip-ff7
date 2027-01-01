class_name TouchControls
extends CanvasLayer
## On-screen controls for playing on a phone or tablet (the Web build in a mobile browser). A stick on the left
## half walks Pip (a light push creeps, as on the pad), buttons on the right press Talk, Fart, Run and Back (and Sprint,
## where he can), and small ones at the top open the menu (which is also a minigame's pause card), ask Firefly "what now?",
## and, where the debug things are, note a line that has just been said, open the review list and hide or show its card. A Debug button under Menu opens the debug menu (never in Christine's copy). At the piano's long push the arrows and letters on the screen are the
## buttons. They drive the same input actions as the pad and keyboard, so game code never knows the difference.
## Hidden until the screen is first touched, or from the start on a phone's browser; the keyboard, pad and mouse
## work alongside them. ScreenChanger adds one at start.

## Where the stick rests when no thumb is on it, and how far the knob can travel, in screen pixels (1920x1080).
const STICK_HOME := Vector2(300, 790)
const STICK_RADIUS := 150.0
## A thumb anywhere left of this share of the width grabs the stick, centred where it lands.
const STICK_ZONE := 0.45
## Nudges smaller than this (as a share of the radius) count as no push.
const DEAD_ZONE := 0.12
## How far the stick goes to count as one press of an arrow, for menus, and how far back it comes to count as let go.
const PUSH := 0.6
const LET_GO := 0.35
const ARROWS := {Vector2i.UP: KEY_UP, Vector2i.DOWN: KEY_DOWN, Vector2i.LEFT: KEY_LEFT, Vector2i.RIGHT: KEY_RIGHT}

const MOVES: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]

## The piano says where its arrows and letters are (NightPiano.thumb_spots), so nothing of it is loaded until it is there.
const PIANO_GROUP := &"touch_piano"
const PIANO_R := 58.0

## Each button: action, label, centre, radius. "run_toggle" flips Pip between walking and running. "show" is when it is
## there ("" always, but not at the piano): "menu" always, "note" while there is a line to note, "piano" at the piano,
## where the piano draws them itself, "review" where the review list is (a debug build), "card" while a review item is in hand, "sprint" where he can.
var buttons: Array[Dictionary] = [
	{"action": &"talk", "label": "Talk", "pos": Vector2(1690, 820), "r": 105.0},
	{"action": &"fart", "label": "Fart", "pos": Vector2(1450, 905), "r": 85.0},
	{"action": &"run_toggle", "label": "Run", "pos": Vector2(1730, 575), "r": 72.0},
	{"action": &"sprint", "label": "Sprint", "pos": Vector2(1315, 760), "r": 78.0, "show": "sprint"},
	{"action": &"cancel", "label": "Back", "pos": Vector2(1500, 670), "r": 66.0},
	{"action": &"menu", "label": "Menu", "pos": Vector2(120, 110), "r": 62.0, "show": "menu"},
	{"action": &"what_now", "label": "Hint", "pos": Vector2(270, 110), "r": 62.0},
	{"action": PlaytestHelper.KEY_ACTION_MARK, "label": "Note", "pos": Vector2(420, 110), "r": 62.0, "show": "note"},
	{"action": ReviewList.ACTION, "label": "Review", "pos": Vector2(570, 110), "r": 62.0, "show": "review"},
	{"action": ReviewList.HIDE_ACTION, "label": "Hide", "pos": Vector2(720, 110), "r": 62.0, "show": "card"},
	{"action": DebugMenu.ACTION, "label": "Debug", "pos": Vector2(120, 260), "r": 62.0, "show": "debug"},
]

static var _here: TouchControls
static var _put_away := false   ## an app that is all touch of its own has no use for them

var _stick_touch := -1
var _stick_centre := STICK_HOME
var _stick_vec := Vector2.ZERO
var _arrow := Vector2i.ZERO   ## the arrow the stick is holding down
var _entered := false         ## Talk went down as Enter
## Touch index -> button index, for buttons held down.
var _held := {}
var _canvas: Control
var _piano := false
var _note := false
var _paused := false
var _review := false
var _card := ""               ## "Hide" or "Show" while a review item is in hand
var _sprint := false
var _debug := false          ## the debug menu is up: only its own buttons stay


## Whether somebody is playing with these.
static func in_use() -> bool:
	return is_instance_valid(_here) and _here.visible


## For a phone app with buttons of its own (Pocket Pip): none of these, and no touch taken by them.
static func put_away() -> void:
	_put_away = true
	if is_instance_valid(_here):
		_here.queue_free()


## What is written on the button that does `action`.
static func word_for(action: StringName) -> String:
	for b in _here.buttons:
		if b["action"] == action:
			return b["label"]
	return String(action).capitalize()


func _ready() -> void:
	if _put_away:
		queue_free()
		return
	_here = self
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_controls)
	add_child(_canvas)
	visible = OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile")


## Buttons come and go with what is on the screen. One that goes while a thumb is on it is let go.
func _process(_delta: float) -> void:
	if not visible:
		return
	var spots := {}
	for node in get_tree().get_nodes_in_group(PIANO_GROUP):
		spots.merge(node.call("thumb_spots"))
	var piano := not spots.is_empty()
	if piano and not buttons.any(func(b: Dictionary) -> bool: return b.get("show", "") == "piano"):
		for action: StringName in spots:
			buttons.append({"action": action, "label": "", "pos": spots[action], "r": PIANO_R, "show": "piano"})
	var note := DialogueNotes.can_note()
	var paused := get_tree().paused
	var list := ReviewList.current()
	var review := list != null
	var card := list.card_button() if list != null else ""
	var sprint := get_tree().get_first_node_in_group(Sprint.GROUP) != null
	var debug := DebugMenu.is_showing()
	if piano == _piano and note == _note and paused == _paused and review == _review \
			and card == _card and sprint == _sprint and debug == _debug:
		return
	_review = review
	_card = card
	_sprint = sprint
	_debug = debug
	for b in buttons:
		if b.get("show", "") == "card":
			b["label"] = card
	_piano = piano
	_note = note
	_paused = paused
	for index: int in _held.keys():
		if not _shows(buttons[_held[index]]):
			_release(index)
	_canvas.queue_redraw()


func _shows(b: Dictionary) -> bool:
	# The debug menu is steered with the stick, Talk and Back; the rest would sit on its rows
	if _debug and not (b["action"] in [&"talk", &"cancel", DebugMenu.ACTION]):
		return false
	match String(b.get("show", "")):
		"menu":
			return true
		"debug":
			return DebugMenu.enabled() and (_debug or not _paused)
		"note":
			return _note
		"review":
			return _review
		"card":
			return _card != ""
		"sprint":
			return _sprint and not (_piano or _paused)
		"piano":
			return _piano
	# Nothing runs while the game is stopped, and the button sat on the pause menu's rows
	return not (_piano or (_paused and b["action"] == &"run_toggle"))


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
		if _shows(buttons[i]) and pos.distance_to(buttons[i]["pos"]) <= buttons[i]["r"] * 1.25:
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
	_hold_arrow(v)
	_canvas.queue_redraw()


## Walking reads the stick's strength, but a menu waits for a press. It goes straight to the window, so it never counts as walking.
func _hold_arrow(v: Vector2) -> void:
	var to := _arrow
	if _arrow == Vector2i.ZERO or v.dot(Vector2(_arrow)) < LET_GO:
		to = Vector2i.ZERO
		if maxf(absf(v.x), absf(v.y)) >= PUSH:
			to = Vector2i(0, signi(roundi(v.y * 10.0))) if absf(v.y) >= absf(v.x) else Vector2i(signi(roundi(v.x * 10.0)), 0)
	if to == _arrow:
		return
	var was := _arrow
	_arrow = to
	if was != Vector2i.ZERO:
		get_viewport().push_input(_key(ARROWS[was], false))
	if to != Vector2i.ZERO:
		get_viewport().push_input(_key(ARROWS[to], true))


static func _key(code: Key, pressed: bool) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	return ev


## A button press goes through the input pipeline as an action event, so _unhandled_input sees it like a pad press.
func _send(action: StringName, pressed: bool) -> void:
	if action == DebugMenu.ACTION:   # it opens from any scene, and the menu itself ignores made-up actions
		if pressed:
			_toggle_debug()
		return
	if action == &"cancel":   # some screens listen for `cancel` and some for `ui_cancel`, and Esc is both
		Input.parse_input_event(_key(KEY_ESCAPE, pressed))
		return
	if action == &"talk" and (_entered if not pressed else DebugMenu.is_showing() or get_viewport().gui_get_focus_owner() is BaseButton):
		_entered = pressed   # a picked button in a menu is pressed with Enter, which is Talk as well
		Input.parse_input_event(_key(KEY_ENTER, pressed))
		return
	if not InputMap.has_action(action):
		return
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	ev.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(ev)


func _toggle_debug() -> void:
	if DebugMenu.is_showing():
		(DebugMenu._open as DebugMenu).close()
	elif not ScreenChanger.busy and not OptionsMenu.is_open():
		if PauseMenu.is_open:
			PauseMenu.close()
		DebugMenu.open(get_tree())


func _view_size() -> Vector2:
	return get_viewport().get_visible_rect().size


func _draw_controls() -> void:
	var font := ThemeDB.fallback_font
	var ring := Color(1, 1, 1, 0.55)
	var fill := Color(0.08, 0.1, 0.08, 0.28)
	if not _piano:
		_canvas.draw_circle(_stick_centre, STICK_RADIUS, fill)
		_canvas.draw_arc(_stick_centre, STICK_RADIUS, 0.0, TAU, 64, ring, 4.0, true)
		_canvas.draw_circle(_stick_centre + _stick_vec * STICK_RADIUS, STICK_RADIUS * 0.42, Color(1, 1, 1, 0.5))
	var held_buttons := _held.values()
	for i in buttons.size():
		var b: Dictionary = buttons[i]
		var down := held_buttons.has(i)
		if not _shows(b) or (b["label"] == "" and not down):
			continue
		if b["label"] == "":   # the piano's own picture is the button: only the press is drawn
			_canvas.draw_circle(b["pos"], b["r"], Color(1, 1, 1, 0.3))
			continue
		_canvas.draw_circle(b["pos"], b["r"], Color(1, 1, 1, 0.45) if down else fill)
		_canvas.draw_arc(b["pos"], b["r"], 0.0, TAU, 48, ring, 4.0, true)
		var size := 44 if b["r"] > 80.0 else 36
		var text: String = b["label"]
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		_canvas.draw_string_outline(font, b["pos"] + Vector2(-w * 0.5, size * 0.35), text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, Color(0, 0, 0, 0.6))
		_canvas.draw_string(font, b["pos"] + Vector2(-w * 0.5, size * 0.35), text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(1, 1, 1, 0.9))
