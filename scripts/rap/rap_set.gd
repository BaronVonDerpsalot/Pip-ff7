class_name RapSet
extends Node
## Pip's freestyle, at the microphone in the Backstage Tent (THE-305, docs/recipes/rap.md). She gives him three words, by
## saying them into the cartridge or picking them from cards, he plays for time while a rap is written round them, and then
## he does it, one word at a time. With no internet he does one of his own (RapBook).

const MIC := Vector3(0.95, 0, 0.42)
const STAND := Vector3(0.8, 0, 0.0)
const WORDS := 3
const CARDS := 3
const FIRST_VERSE := 45.0     # seconds he will play for time before he does one of his own
const STALLS := 2             # things he always says first, however quick it is
const DRY := 12.0             # seconds he'll wait mid-rap for the next line
const HURRY := 0.05           # the band gets this much quicker each verse

signal _woke(what: StringName, text: String)

var on := false
var ears: RapEars

var _tent: Room3D             # backstage_tent.gd
var _go := 0                  # counts goes; one that was walked away from stops at its next step
var _outfit: Array[Node3D] = []
var _show: RapWords
var _big: Label
var _small: Label
var _cards: HBoxContainer
var _ring: Control
var _babble := Babble.new()
var _choice := 0
var _picks: Array[String] = []
var _hearing := false
var _rapping := false
var _beat := 0.0
var _lines: Array[String] = []
var _written := false
var _broke := false


func _init(tent: Room3D) -> void:
	_tent = tent


func _ready() -> void:
	ears = RapEars.new()
	add_child(ears)
	ears.told.connect(_on_told)
	add_child(_babble)
	_make_mic()
	var skeleton := _tent.pip.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_outfit = ZorbOutfit.build(skeleton)
	_dress(false)
	_make_screen()
	_tent.spots.append({"at": MIC + Vector3(0, 0, 0.4), "r": 0.6, "words": "take the microphone", "call": start})


## A stand with a cartridge on the top of it, as hers is.
func _make_mic() -> void:
	var steel := KitForms.paint(Color("8f879c"), 0.012)
	KitForms.tube(_tent, 0.2, 0.24, 0.05, steel, MIC + Vector3(0, 0.03, 0))
	KitForms.tube(_tent, 0.02, 0.02, 0.46, steel, MIC + Vector3(0, 0.25, 0))
	var tilt := Vector3(deg_to_rad(-28), deg_to_rad(-14), 0)
	var cart := KitForms.add(_tent, _slab(Vector3(0.25, 0.27, 0.05)), KitForms.paint(Color("9a96a0"), 0.012), MIC + Vector3(0, 0.56, 0), tilt)
	KitForms.add(cart, _slab(Vector3(0.18, 0.17, 0.012)), KitForms.paint(Color("ffc24a"), 0.0), Vector3(0, 0.02, 0.026))
	_tent.blockers.append({"c": Vector2(MIC.x, MIC.z), "r": 0.12})


static func _slab(dims: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = dims
	return mesh


func _make_screen() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_show = RapWords.new()
	layer.add_child(_show)
	_show.landed.connect(_on_landed)
	_big = _label(layer, 66, 0.675)
	_small = _label(layer, 40, 0.83)
	_ring = Control.new()
	_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	layer.add_child(_ring)
	_cards = HBoxContainer.new()
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards.add_theme_constant_override("separation", 28)
	_cards.anchor_right = 1.0
	_cards.anchor_top = 0.785
	_cards.anchor_bottom = 0.785
	layer.add_child(_cards)


func _label(layer: CanvasLayer, px: int, down: float) -> Label:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", Color("fff1d0"))
	l.add_theme_color_override("font_outline_color", KitForms.INK)
	l.add_theme_constant_override("outline_size", px / 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.anchor_right = 1.0
	l.anchor_top = down
	l.anchor_bottom = down
	l.grow_vertical = Control.GROW_DIRECTION_BOTH
	layer.add_child(l)
	return l


## Rings that swell round the big words with her voice.
func _draw_ring() -> void:
	if not _hearing:
		return
	var mid := Vector2(_ring.size.x * 0.5, _ring.size.y * 0.755)
	for i in 3:
		var r := 26.0 + (ears.level * 46.0 + 5.0 * sin(_tent.clock * 5.0)) * (i + 1) * 0.5
		_ring.draw_arc(mid, r, 0, TAU, 48, Color(RapWords.COLOURS[i], 0.9 - i * 0.22), 7.0, true)
	_ring.draw_circle(mid, 18.0 + ears.level * 14.0, Color("fff1d0"))


func _dress(yes: bool) -> void:
	for part in _outfit:
		part.visible = yes


# --- The go itself ---

func start() -> void:
	on = true
	_go += 1
	var go := _go
	_tent.captive = true
	_tent.put(STAND, 0.0)
	_tent.clip("pip_idle")
	_tent.shot = {"at": Vector3(0.55, 1.7, 4.7), "look": Vector3(0.62, 0.5, -0.4), "fov": 34.0}
	_dress(true)
	_tent.burst(STAND + Vector3(0, 1.0, 0.2), Color("ff6fa8"), 30, 3.0)
	_tent.play("res://assets/audio/stack/level.ogg", -8.0)
	if not GameState.get_flag("room_rap_met"):
		GameState.set_flag("room_rap_met", true)
		await _tent.say("tent_rap_first")
	_tent.band([true, false, true, false])
	while go == _go:
		var given: Array[String] = []
		while given.size() < WORDS:
			var word: String = await _one_word(given, go)
			if go != _go:
				return
			given.append(word)
			_babble_line(_pick("rap_got").format({"word": word.capitalize() if word.length() < 14 else word}), 1.5)
			await _tent.wait(1.5)
			if go != _go:
				return
		await _perform(given, go)
		if go != _go:
			return
		_clear()
		if not GameState.get_flag("room_rap_done"):
			GameState.set_flag("room_rap_done", true)
			await _tent.say("tent_rap_after")
		_tent.hint("{talk}: go again     {cancel}: put it down")
		_tent.band([true, false, true, false])
		if await _press_of([&"talk"], go) == &"":
			return


func stop() -> void:
	on = false
	_go += 1
	_hearing = false
	_rapping = false
	ears.stop()
	_woke.emit(&"left", "")
	_clear()
	_babble.stop()
	_dress(false)
	_tent.pace(1.0)
	_tent.captive = false
	_tent.shot = {}
	_tent.put(MIC + Vector3(0, 0, 0.5), 0.0)


## Backstage_tent.gd hands over his presses while he's on.
func press(action: StringName) -> void:
	_woke.emit(action, "")


func _on_told(what: StringName, text: String) -> void:
	match what:
		&"line":
			if text != "":
				_lines.append(text)
		&"done":
			_written = true
		&"failed":
			_broke = true
		&"gone":
			_broke = _broke or not ears.live
	_woke.emit(what, text)


## Waits for one of `wanted`. "" when he has walked away.
func _press_of(wanted: Array[StringName], go: int) -> StringName:
	while go == _go:
		var got: Array = await _woke
		if go != _go:
			break
		if got[0] == &"cancel" and &"cancel" not in wanted:
			stop()
			break
		if got[0] in wanted:
			return got[0]
	return &""


func _one_word(given: Array[String], go: int) -> String:
	var asks := RapBook.lines("rap_ask")
	_babble_line(asks[mini(given.size(), asks.size() - 1)])
	await _tent.wait(0.9)
	var misses := 0
	while go == _go and ears.usable and misses < 2:
		_small.text = "Say it into the cartridge"
		_tent.hint("{talk}: pick one instead     {cancel}: put it down")
		_hearing = true
		ears.listen()
		var got: Array = []
		while go == _go:
			got = await _woke
			if got[0] == &"thinking":
				_hearing = false
				_small.text = "..."
			elif got[0] == &"cancel":
				stop()
				return ""
			elif got[0] in [&"heard", &"nothing", &"gone", &"talk"]:
				break
		_hearing = false
		if go != _go:
			return ""
		if got[0] == &"talk":
			ears.stop()
			break
		if got[0] != &"heard":
			misses += 1
			if misses < 2:
				_babble_line(_pick("rap_missed"))
				await _tent.wait(1.6)
			continue
		_big.text = String(got[1]).to_upper()
		_small.text = ""
		_tent.play("res://assets/audio/stack/keep.ogg", -8.0)
		_tent.hint("{talk}: that's it     {cancel}: say it again")
		match await _press_of([&"talk", &"cancel"], go):
			&"talk":
				_clear()
				return got[1]
			&"":
				return ""
	return await _card(given, go) if go == _go else ""


func _card(given: Array[String], go: int) -> String:
	_small.text = ""
	_picks = RapBook.words().filter(func(w: String) -> bool: return w not in given)
	_picks.shuffle()
	_picks.resize(CARDS)
	_choice = 1
	_draw_cards()
	while go == _go:
		_tent.hint("{move_left} {move_right}: choose     {talk}: that one     {cancel}: put it down")
		match await _press_of([&"talk", &"move_left", &"move_right"], go):
			&"talk":
				_tent.play("res://assets/audio/stack/keep.ogg", -8.0)
				_clear()
				return _picks[_choice]
			&"move_left":
				_choice = posmod(_choice - 1, CARDS)
			&"move_right":
				_choice = posmod(_choice + 1, CARDS)
			&"":
				return ""
		_tent.play("res://assets/audio/stack/move.ogg", -10.0)
		_draw_cards()
	return ""


func _draw_cards() -> void:
	for old in _cards.get_children():
		_cards.remove_child(old)
		old.queue_free()
	for i in _picks.size():
		var l := Label.new()
		UIStyle.menu_font_on(l)
		l.text = _picks[i]
		l.add_theme_font_size_override("font_size", 62 if i == _choice else 48)
		l.add_theme_color_override("font_color", KitForms.INK if i == _choice else Color("fff1d0"))
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var plate := StyleBoxFlat.new()
		plate.bg_color = RapWords.COLOURS[i] if i == _choice else Color(0.09, 0.06, 0.1, 0.82)
		plate.set_corner_radius_all(20)
		plate.set_content_margin_all(18)
		plate.content_margin_left = 38
		plate.content_margin_right = 38
		l.add_theme_stylebox_override("normal", plate)
		_cards.add_child(l)


func _clear() -> void:
	_big.text = ""
	_small.text = ""
	_show.blank()
	_tent.hint("")
	for old in _cards.get_children():
		_cards.remove_child(old)
		old.queue_free()


func _perform(given: Array[String], go: int) -> void:
	_lines.clear()
	_written = false
	_broke = not ears.live
	if ears.live:
		ears.rap(given)
	if not await _stall(go):
		return
	if _lines.size() < RapBook.VERSE:   # nobody wrote him one
		var his := RapBook.instead(given)
		for i in given.size():
			if RapBook.known(given[i]) != his[i]:
				_babble_line(_pick("rap_misheard").format({"word": given[i].capitalize(), "instead": his[i].to_upper()}), 2.4)
				await _tent.wait(2.4)
				if go != _go:
					return
		_lines = RapBook.rap(his)
		_written = true
	_clear()
	_tent.band([true, true, true, false])
	await _rap(go)
	if go != _go:
		return
	_tent.pace(1.0)
	_show.blank()
	await _tent._drop()
	await _tent.wait(1.2)


## He plays for time until there is a verse to be getting on with. False if he was walked away from.
func _stall(go: int) -> bool:
	var things := RapBook.lines("rap_stall").duplicate()
	things.shuffle()
	var from := _tent.clock
	var said := 0
	_tent.hint("{cancel}: put it down")
	while go == _go:
		if said >= STALLS and (_lines.size() >= RapBook.VERSE or _written or _broke or _tent.clock - from > FIRST_VERSE):
			return true
		var line: String = things[said % things.size()]
		said += 1
		if line.contains("fart"):
			_tent.let_fart()
			await _tent.wait(1.0)
			if go != _go:
				return false
		_babble_line(line, 1.9)
		await _wait_or_leave(2.1, go)
	return false


## One line to a bar, on the band's beat.
func _rap(go: int) -> void:
	_rapping = true
	_beat = fposmod(_tent._beat(), RapWords.BEATS) - RapWords.BEATS   # comes in at the top of the next bar
	_tent.hint("{cancel}: put it down")
	var n := 0
	while go == _go:
		if n >= _lines.size():
			if _written:
				break
			await _next_line(n, go)
			if go != _go or (_written and n >= _lines.size()):
				break
			if n >= _lines.size():
				_lines.append_array(RapBook.lines("lost"))   # the internet went
				_written = true
		if n % RapBook.VERSE == 0:
			_tent.pace(1.0 + HURRY * n / RapBook.VERSE)
		var line := _lines[n]
		n += 1
		while go == _go and _beat < 0.0:
			await get_tree().process_frame
			if not is_inside_tree():
				return  # the scene was left meanwhile
		if go != _go:
			break
		_show.start(line)
		_babble.say("Pip", line)
		PipFace.say_aloud(60.0 / _tent.BPM * 3.4, &"happy")
		while go == _go and _beat < RapWords.BEATS:
			await get_tree().process_frame
			if not is_inside_tree():
				return  # the scene was left meanwhile
		_beat -= RapWords.BEATS
	_rapping = false


## Holds the bar open until there is another line, or there isn't going to be one.
func _next_line(n: int, go: int) -> void:
	var from := _tent.clock
	while go == _go and _lines.size() <= n and not _written and not _broke and _tent.clock - from < DRY:
		await get_tree().process_frame
		if not is_inside_tree():
			return  # the scene was left meanwhile
	while _beat > 0.0:   # it comes in on a bar, as if he had meant the gap
		_beat -= RapWords.BEATS


func _process(delta: float) -> void:
	_ring.queue_redraw()
	if _rapping:
		_beat += delta * _tent.BPM / 60.0 * _tent._player.pitch_scale
		_show.follow(_beat, delta)


func _on_landed(_word: String) -> void:
	_tent.cheer_word(_show._colour)


## Something short from Pip, out loud and written across the screen.
func _babble_line(text: String, seconds := 1.4) -> void:
	_big.text = text
	_small.text = ""
	_babble.say("Pip", text)
	PipFace.say_aloud(seconds * 0.7)


func _wait_or_leave(seconds: float, go: int) -> void:
	var till := _tent.clock + seconds
	while go == _go and _tent.clock < till:
		await get_tree().process_frame
		if not is_inside_tree():
			return  # the scene was left meanwhile


static func _pick(part: String) -> String:
	return RapBook.lines(part).pick_random()
