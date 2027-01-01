class_name InsultPicker
extends CanvasLayer
## The insult game's own window: what a stallholder has just said, the insult as far as it is built, and the bits to go on with. Up and
## down pick, talk takes it. One window stays up for the whole insult: `choose` swaps the rows and waits for the row taken.

signal picked(row: int)

const THINK_MS := 250     ## the press that took the last bit mustn't take the next one too
const WIDE := 1420.0

var who := ""
var says: Array = []                  ## what they say; two for the Haddows, one each
var speakers: Array[String] = []      ## who says each, for the voices
var built := ""                       ## the insult so far
var texts: Array[String] = []         ## the rows showing

var _column: VBoxContainer
var _list: VBoxContainer
var _so_far: Label
var _rows: Array[Label] = []
var _at := 0
var _arm: LitArm
var _nav: MenuNav
var _up_at := 0
var _asking := false


func _ready() -> void:
	layer = 50
	var window := UIWindow.new()
	window.anchor_left = 0.5
	window.anchor_right = 0.5
	window.anchor_top = 0.975
	window.anchor_bottom = 0.975
	window.grow_horizontal = Control.GROW_DIRECTION_BOTH
	window.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(window)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 7)
	window.add_child(_column)
	_column.add_child(UIStyle.label(who, 40, "name"))
	for s: String in says:
		_column.add_child(_wrapped("\"%s\"" % s, 40, "text", WIDE))
	_so_far = _wrapped("", 40, "text", WIDE)
	_so_far.add_theme_color_override("font_color", Color(1.0, 0.84, 0.45))
	_column.add_child(_so_far)
	var indent := MarginContainer.new()
	indent.add_theme_constant_override("margin_left", 70)
	_column.add_child(indent)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 7)
	indent.add_child(_list)
	_arm = LitArm.new()
	_arm.hand.clicks = true
	_arm.visible = false
	add_child(_arm)
	_nav = MenuNav.new()
	add_child(_nav)
	_nav.moved.connect(func(dir: Vector2i, _again: bool) -> void:
		if dir.y != 0 and _asking:
			_at = wrapi(_at + dir.y, 0, _rows.size())
			_colour())
	_speak()


## Puts up what he can go on with, and waits for one.
func choose(so_far: String, rows: Array[String]) -> int:
	built = so_far
	texts = rows
	_so_far.text = "Pip:  %s ..." % built if built != "" else ""
	_so_far.visible = built != ""
	for l in _rows:
		_list.remove_child(l)
		l.queue_free()
	_rows.clear()
	for t in rows:
		var l := _wrapped(t, 36, "text", WIDE - 90.0)
		_list.add_child(l)
		_rows.append(l)
	_at = 0
	_colour()
	_up_at = Time.get_ticks_msec()
	_asking = true
	_arm.visible = true
	return await picked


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
	if _rows.is_empty():
		return
	var r := _rows[_at].get_global_rect()   # every frame: the window settles a frame or two after its rows are in
	_arm.lay(Rect2(r.position - Vector2(48, 1), r.size + Vector2(62, 2)))


func _unhandled_input(event: InputEvent) -> void:
	if not _asking:
		return
	if _nav.feed(event):
		get_viewport().set_input_as_handled()
	elif not event.is_echo() and event.is_action_pressed("talk"):
		get_viewport().set_input_as_handled()
		if Time.get_ticks_msec() - _up_at > THINK_MS:
			pick(_at)


func pick(row: int) -> void:
	_asking = false
	picked.emit(row)
