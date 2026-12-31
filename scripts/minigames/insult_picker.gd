class_name InsultPicker
extends CanvasLayer
## What a stallholder has just said, and the comebacks Pip has for it: the insult game's own window, because the lines are too long for
## the dialogue box's choices. Up and down pick, talk says it. The last row is always "say something nice".

## The line picked, "" for something nice.
signal picked(id: String)

const THINK_MS := 450     ## the press that closed the last box mustn't answer this one
const WIDE := 1420.0

var who := ""
var says: Array = []                  ## what they say; two for the Haddows, one each
var speakers: Array[String] = []      ## who says each, for the voices
var ids: Array[String] = []
var texts: Array[String] = []
var nice := "(say something nice instead)"

var _rows: Array[Label] = []
var _at := 0
var _arm: LitArm
var _nav: MenuNav
var _up_at := 0
var _done := false


func _ready() -> void:
	layer = 50
	_up_at = Time.get_ticks_msec()
	var window := UIWindow.new()
	window.anchor_left = 0.5
	window.anchor_right = 0.5
	window.anchor_top = 0.975
	window.anchor_bottom = 0.975
	window.grow_horizontal = Control.GROW_DIRECTION_BOTH
	window.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(window)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	window.add_child(column)
	column.add_child(UIStyle.label(who, 40, "name"))
	for s: String in says:
		column.add_child(_wrapped("\"%s\"" % s, 40, "text", WIDE))
	var gap := Control.new()
	gap.custom_minimum_size.y = 4
	column.add_child(gap)
	var indent := MarginContainer.new()
	indent.add_theme_constant_override("margin_left", 70)
	column.add_child(indent)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 7)
	indent.add_child(list)
	for t in texts + ([nice] if nice != "" else []) as Array[String]:
		var l := _wrapped(t, 34, "text", WIDE - 90.0)
		list.add_child(l)
		_rows.append(l)
	_arm = LitArm.new()
	_arm.hand.clicks = true
	add_child(_arm)
	_nav = MenuNav.new()
	add_child(_nav)
	_nav.moved.connect(func(dir: Vector2i, _again: bool) -> void:
		if dir.y != 0:
			_at = wrapi(_at + dir.y, 0, _rows.size())
			_colour())
	_colour()
	_speak()


func _wrapped(text: String, size: int, colour: String, wide: float) -> Label:
	var l := UIStyle.label(text, size, colour)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = wide
	return l


func _speak() -> void:
	var voice := Babble.new()
	voice.rank = SoundMix.Rank.TALK
	add_child(voice)
	for i in says.size():
		var speaker: String = speakers[mini(i, speakers.size() - 1)]
		if Babble.has_voice(speaker):
			voice.say(speaker, says[i])
		await create_tween().tween_interval(0.5 + String(says[i]).length() * 0.045).finished


func _colour() -> void:
	for i in _rows.size():
		_rows[i].add_theme_color_override("font_color", UIStyle.colour("text" if i == _at else "dim"))


func _process(_delta: float) -> void:
	var r := _rows[_at].get_global_rect()   # every frame: the window settles a frame or two after its rows are in
	_arm.lay(Rect2(r.position - Vector2(48, 1), r.size + Vector2(62, 2)))


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if _nav.feed(event):
		get_viewport().set_input_as_handled()
	elif not event.is_echo() and event.is_action_pressed("talk"):
		get_viewport().set_input_as_handled()
		if Time.get_ticks_msec() - _up_at > THINK_MS:
			pick(_at)


func pick(row: int) -> void:
	_done = true
	picked.emit(ids[row] if row < ids.size() else "")
	queue_free()
