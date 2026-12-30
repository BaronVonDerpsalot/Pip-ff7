class_name FartRing
extends Node2D
## The timed tap of a fart (THE-152, docs/plans/battle-design.md, section 7): a ring closes on Pip at the big moment of its show,
## and the player presses Talk as it meets the one round him. Before that comes the fart's own combo (`combo` in farts.json, THE-390):
## a row of buttons to press in order, against the clock, and the ring only starts to close when they are in. A wrong one costs
## time and the chance of a perfect. TurnFight adds one, passes every press on (`feed`), and waits for `done`.

signal done(grade: String)

const TIME := 1.05            ## seconds it closes for, all told
const MEETS := 0.75           ## and when it meets the still ring
const PERFECT := 0.075        ## seconds either side that are perfect
const GOOD := 0.19            ## and good
const WIDER := 1.7            ## with the Options setting on its roomier choice
const SMALL := 96.0           ## pixels, the still ring
const BIG := 330.0            ## where the other starts from
const GOLD := Color(1.0, 0.86, 0.35)
const PRESS := 0.42           ## seconds the clock allows for each button before the last,
const LOOK := 1.0             ## on top of these to see what they are,
const SLIP := 0.3             ## and what a wrong one takes off
const CAP := 78.0             ## pixels from one button in the row to the next
const ROW_AT := Vector2(960, 800)   ## the middle of the row, on the screen
const WAYS := {&"left": Vector2.LEFT, &"right": Vector2.RIGHT, &"up": Vector2.UP, &"down": Vector2.DOWN}
const PUSHED := 0.6           ## how far a stick goes to count as a press, and how far back it comes to be let go
const LET_GO := 0.35
const COLOURS := {"perfect": Color(1.0, 0.9, 0.4), "good": Color(0.75, 1.0, 0.45), "miss": Color(0.6, 0.6, 0.7)}

var wide := false
var auto := ""                ## the fight plays itself: the grade it will get
var grade := ""
var where: Callable            ## gives the spot it closes on
var steps: Array[StringName] = [&"talk"]   ## what to press, the timed one last
var at_step := 0
var slips := 0
var left := 0.0               ## of the clock, in seconds
var _clock := 0.0             ## all of it
var _t := 0.0
var _after := 0.0
var _row: Node2D
var _caps: Array[Step] = []
var _stick := &""             ## the way the stick is being held


## One button of the row: a face button or key as the menus draw it, or an arrow.
class Step extends Node2D:
	var what: StringName
	var done := false
	var now := false
	var wrong := 0.0
	var _cap: Control

	func _init(which: StringName) -> void:
		what = which
		if not WAYS.has(which):
			_cap = ButtonHints.Cap.new(String(which), false, TouchControls.word_for(which)) if TouchControls.in_use() \
					else ButtonHints.Cap.new(String(which), ButtonHints.using_pad(), GameSettings.binding_name(which, ButtonHints.using_pad()).get_slice(" / ", 0).replace("Escape", "Esc"))
			add_child(_cap)
			_cap.size = _cap.custom_minimum_size
			_cap.position = -_cap.size * 0.5

	func wide() -> float:
		return maxf(_cap.custom_minimum_size.x if _cap != null else 0.0, 50.0) * 1.25 + CAP - 62.0

	func _process(delta: float) -> void:
		wrong = maxf(wrong - Feel.real(delta) * 3.5, 0.0)
		offset_x(sin(wrong * 30.0) * 12.0 * wrong)
		scale = scale.lerp(Vector2.ONE * (1.6 if now else 1.05 if done else 1.25), minf(Feel.real(delta) * 18.0, 1.0))
		modulate = Color(1.0, 0.45, 0.4) if wrong > 0.0 else Color(0.55, 1.0, 0.5) if done else Color.WHITE if now else Color(0.75, 0.75, 0.8)
		queue_redraw()

	func offset_x(by: float) -> void:
		if _cap != null:
			_cap.position.x = by - _cap.size.x * 0.5
		else:
			_draw_at = by

	var _draw_at := 0.0

	func _draw() -> void:
		if _cap != null:
			return
		var way: Vector2 = WAYS[what]
		var mid := Vector2(_draw_at, 0.0)
		draw_circle(mid, 25.0, Color(0.08, 0.08, 0.15), true, -1.0, true)
		draw_circle(mid, 22.0, Color(0.95, 0.95, 0.98), true, -1.0, true)
		var side := way.orthogonal()
		draw_colored_polygon(PackedVector2Array([mid + way * 16.0, mid + side * 14.0, mid - side * 14.0]), Color(0.08, 0.08, 0.15))
		draw_line(mid - way * 13.0, mid + way * 2.0, Color(0.08, 0.08, 0.15), 10.0)


## The combo written in farts.json as what to press. The two round buttons that end the longest one read B, A on any pad: on one lettered
## the Nintendo way they are the other way about.
static func steps_of(combo: String) -> Array[StringName]:
	var out: Array[StringName] = []
	for word in combo.split(" ", false):
		out.append(StringName(word))
	var n := out.size()
	if n > 1 and out[n - 1] == &"talk" and out[n - 2] == &"cancel" and ButtonHints.using_pad() and not TouchControls.in_use() and GameSettings.nintendo_letters():
		out[n - 1] = &"cancel"
		out[n - 2] = &"talk"
	return out


func _ready() -> void:
	_clock = (LOOK + PRESS * (steps.size() - 1)) * (WIDER if wide else 1.0)
	left = _clock
	if steps.size() < 2:
		return
	_row = Node2D.new()
	_row.top_level = true   # the ring goes about with him, and this stays put to be read
	_row.position = ROW_AT
	_row.draw.connect(_draw_row)
	add_child(_row)
	_caps = _lay(_row, steps)
	_caps[0].now = true


## `these` as a row in the middle of `row`.
static func _lay(row: Node2D, these: Array[StringName]) -> Array[Step]:
	var caps: Array[Step] = []
	var all := 0.0
	for what in these:
		caps.append(Step.new(what))
		all += caps[-1].wide()
	var x := -all * 0.5
	for cap in caps:
		cap.position.x = x + cap.wide() * 0.5
		x += cap.wide()
		row.add_child(cap)
	return caps


## A combo to look at, for the list of farts.
static func picture_of(combo: String) -> Node2D:
	var row := Node2D.new()
	for cap in _lay(row, steps_of(combo)):
		cap.set_process(false)
		cap.scale = Vector2.ONE * 1.25
	return row


## Any press while it is up. A stick counts once for each way it is pushed, so it can go round in a circle without coming back.
func feed(event: InputEvent) -> void:
	if grade != "":
		return
	if event is InputEventJoypadMotion:
		_feed_stick()
		return
	if event.is_echo() or not event.is_pressed():
		return
	for way: StringName in WAYS:
		if event.is_action_pressed("move_" + way):
			press(way)
			return
	for what: StringName in [&"talk", &"cancel", &"fart"]:
		if event.is_action_pressed(what):
			press(what)
			return


func _feed_stick() -> void:
	var v := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	for pad in Input.get_connected_joypads():
		var other := Vector2(Input.get_joy_axis(pad, JOY_AXIS_LEFT_X), Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y))
		if other.length() > v.length():
			v = other
	stick(v)


## The stick is at `v`.
func stick(v: Vector2) -> void:
	if v.length() < LET_GO:
		_stick = &""
		return
	if v.length() < PUSHED:
		return
	var to := (&"left" if v.x < 0.0 else &"right") if absf(v.x) > absf(v.y) else (&"up" if v.y < 0.0 else &"down")
	if to == _stick or (_stick != &"" and maxf(absf(v.x), absf(v.y)) < 1.25 * minf(absf(v.x), absf(v.y))):
		return   # still that way, or on the slant between two
	_stick = to
	press(to)


## One button of the combo. The last is timed.
func press(what: StringName) -> void:
	if grade != "":
		return
	if closing():
		if what == steps[-1]:
			tap()
		return
	if what != steps[at_step]:
		slips += 1
		left -= SLIP
		_caps[at_step].wrong = 1.0
		MenuSound.play(MenuSound.Kind.BACK)
		return
	_caps[at_step].done = true
	_caps[at_step].now = false
	at_step += 1
	_caps[at_step].now = true
	MenuSound.play(MenuSound.Kind.MOVE)


## The combo is in, and the ring is on its way.
func closing() -> bool:
	return at_step >= steps.size() - 1


## Puts the combo in at once, for a fight that plays itself.
func skip() -> void:
	while not closing():
		press(steps[at_step])


## How a press at `t` seconds went.
static func graded_at(t: float, roomy := false) -> String:
	var off := absf(t - MEETS) / (WIDER if roomy else 1.0)
	return "perfect" if off <= PERFECT else "good" if off <= GOOD else "miss"


func tap() -> void:
	if grade != "":
		return
	var how := graded_at(_t, wide)
	_finish("good" if how == "perfect" and slips > 0 else how)


func _finish(how: String) -> void:
	grade = how
	if _row != null:
		if closing():
			_caps[-1].done = true
		var t := _row.create_tween().set_ignore_time_scale()
		t.tween_property(_row, "modulate:a", 0.0, 0.25)
	done.emit(how)


func _process(delta: float) -> void:
	delta = Feel.real(delta)   # the world is in slow motion meanwhile, but his thumb isn't
	queue_redraw()
	if where.is_valid():
		position = where.call()
	if grade != "":
		_after += delta
		if _after > 0.3:
			queue_free()
		return
	if _row != null:
		_row.queue_redraw()
	if not closing():
		left -= delta
		if left <= 0.0:   # too slow: out it comes as it is
			_finish("miss")
		return
	_t += delta
	if auto != "" and _t >= MEETS:
		_finish(auto)
	elif _t >= TIME:
		_finish("miss")


## What the buttons stand on, and how much of the clock there is.
func _draw_row() -> void:
	var wide_now := 0.0
	for cap in _caps:
		wide_now += cap.wide()
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.05, 0.03, 0.1, 0.72)
	plate.set_corner_radius_all(48)
	_row.draw_style_box(plate, Rect2(-wide_now * 0.5 - 22.0, -52.0, wide_now + 44.0, 104.0))
	if closing():
		return
	var k := clampf(left / _clock, 0.0, 1.0)
	_row.draw_line(Vector2(-wide_now * 0.5, 64.0), Vector2(wide_now * 0.5, 64.0), Color(0.05, 0.03, 0.1, 0.6), 12.0)
	_row.draw_line(Vector2(-wide_now * 0.5, 64.0), Vector2(wide_now * (k - 0.5), 64.0), GOLD if k > 0.3 else Color(1.0, 0.4, 0.3), 8.0)


func _draw() -> void:
	if grade != "":   # it goes off outwards, in the colour of how it went
		var k := _after / 0.3
		var colour: Color = COLOURS[grade]
		draw_arc(Vector2.ZERO, SMALL * (1.0 + k * (1.6 if grade == "perfect" else 0.7)), 0.0, TAU, 64, Color(colour, 1.0 - k), 16.0 * (1.0 - k) + 2.0, true)
		return
	var now := lerpf(BIG, SMALL, _t / MEETS)
	var near := graded_at(_t, wide)
	draw_arc(Vector2.ZERO, SMALL, 0.0, TAU, 64, Color(0.05, 0.03, 0.1, 0.65), 18.0, true)
	draw_arc(Vector2.ZERO, SMALL, 0.0, TAU, 64, Color.WHITE if near == "miss" else COLOURS[near], 9.0, true)
	draw_arc(Vector2.ZERO, maxf(now, 4.0), 0.0, TAU, 64, Color(0.05, 0.03, 0.1, 0.5), 15.0, true)
	draw_arc(Vector2.ZERO, maxf(now, 4.0), 0.0, TAU, 64, GOLD, 8.0, true)
