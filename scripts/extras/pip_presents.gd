class_name PipPresents
extends Control
## Pip shows her something from Extras. The film: a bedsheet out on the marsh, Firefly for a projector bulb, a countdown,
## and the camera goes in until the film has the whole screen; `talk` pauses it, and we are back on the grass with Pip.
## The QR code: he lugs in a card nearly his own size and holds it still for a phone. Esc or B leaves either at any time.
## The place is PipShowPlace, the words are lines/extras.txt. How-to: docs/recipes/extras.md.

signal closed

## Which part is playing, for tests: opening, film, paused, over, missing, carrying or holding.
signal part_started(part: StringName)

const LINES := "res://lines/extras.txt"
const VIEW := Vector2(1920, 1080)
const CREAM := Color(1.0, 0.97, 0.88)
const INK := Color(0.2, 0.15, 0.13)
const COUNT_SECONDS := 0.85
const LINE_EVERY := 8.0
const CRICKETS_DB := -16.0

var part: StringName = &""

var _is_film := true
var _is_present := false     # the video present: a film with its own file and its own last words
var _picture: TextureRect
var _place: PipShowPlace
var _over: Control           # the film, the words and the buttons, over the marsh's tilt-shift blur
var _black: ColorRect
var _screen: Control          # the film itself, over the whole screen
var _video: VideoStreamPlayer
var _shape := 16.0 / 9.0
var _bubble: PanelContainer
var _tail: Polygon2D
var _who: Label
var _words: Label
var _babble := Babble.new()
var _hints := ButtonHints.new()
var _whirr: AudioStreamPlayer
var _crickets: AudioStreamPlayer
var _cricket_fade: Tween
var _run := 0                 # goes up whenever something new takes over, so what was waiting gives up
var _skip := false
var _nth := {}


static func film() -> PipPresents:
	return PipPresents.new()


static func present() -> PipPresents:
	var show_ := PipPresents.new()
	show_._is_present = true
	return show_


static func code() -> PipPresents:
	var show_ := PipPresents.new()
	show_._is_film = false
	return show_


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var layer := CanvasLayer.new()
	layer.layer = TiltShift3D.LAYER + 1
	add_child(layer)
	_over = Control.new()
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_over)
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.add_child(_black)
	_build_bubble()
	add_child(_babble)
	_hints.at_foot()
	_over.add_child(_hints)
	_hint([[ButtonHints.BACK, "Back"]])
	_play()


func _play() -> void:
	var run := _run
	await get_tree().process_frame   # the black goes up before the marsh is built, which takes a moment
	if not is_inside_tree() or run != _run:
		return
	_picture = PipShowPlace.picture(_is_film)
	_place = _picture.get_meta(&"place")
	add_child(_picture)
	move_child(_picture, 0)
	_crickets = Sfx.loop(self, "night_crickets", CRICKETS_DB)
	await get_tree().process_frame
	if not is_inside_tree() or run != _run:
		return
	_fade(_black, 0.0, 0.6)
	if _is_film:
		_open_the_show()
	else:
		_bring_the_code()


# --- The film -----------------------------------------------------------------------------------------------------

func _open_the_show() -> void:
	_start(&"opening")
	_hint([[ButtonHints.PICK, "Skip"], [ButtonHints.BACK, "Back"]])
	_say(_line(&"film_start"))
	_whirr = Sfx.loop(self, "projector", -9.0)
	_place.run_projector(true, 0.8)
	if not await _wait(2.6, true):
		return
	_hush()
	_place.sit_down(1.7)
	_place.look_from(&"seated", 1.7)
	if not await _wait(1.7, true):
		return
	if not _load_film():
		_nothing_on_it()
		return
	_place.look_into_film(_shape, COUNT_SECONDS * 3.0)
	for n in 3:
		var gone := 0.0
		while gone < COUNT_SECONDS and not _skip:
			_place.count(str(3 - n), gone / COUNT_SECONDS)
			var run := _run
			await get_tree().process_frame
			if not is_inside_tree() or run != _run:
				return
			gone += get_process_delta_time()
	_place.count("")
	_roll()


func _load_film() -> bool:
	var file := PrivateFilm.present_path() if _is_present else PrivateFilm.path()
	if file == "":
		return false
	var stream := VideoStreamTheora.new()
	stream.file = file
	_screen = ColorRect.new()
	(_screen as ColorRect).color = Color.BLACK
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.modulate.a = 0.0
	_over.add_child(_screen)
	_over.move_child(_screen, 0)
	var frame := AspectRatioContainer.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(frame)
	_video = VideoStreamPlayer.new()
	_video.expand = true
	_video.stream = stream
	_video.finished.connect(_film_over)
	frame.add_child(_video)
	_video.play()   # only to learn its shape; it starts for real in _roll
	_video.paused = true
	var picture := _video.get_video_texture()
	var size_ := picture.get_size() if picture != null else Vector2.ZERO
	if size_.x > 0.0 and size_.y > 0.0:
		_shape = size_.x / size_.y
	frame.ratio = _shape
	return true


## The film starts, or goes on, with the camera all the way in.
func _roll() -> void:
	_run += 1
	_start(&"film")
	_hush()
	_place.be_seated()
	_place.show_film(_video.get_video_texture(), _shape)
	_place.look_into_film(_shape, 0.0)
	_hints.visible = false
	if _whirr != null:
		_whirr.stop()
	_video.paused = false
	_chirp(false)
	_fade(_screen, 1.0, 0.35).tween_callback(_hide_the_marsh)


func _hide_the_marsh() -> void:
	if part == &"film":
		_picture.visible = false   # nobody sees it, so nothing draws it


## Back out to the grass, with the film stopped on its bedsheet and Pip looking round.
func _pause() -> void:
	_run += 1
	_start(&"paused")
	_video.paused = true
	_chirp(true)
	_back_to_the_grass()
	_hint([[ButtonHints.PICK, "Carry on"], [ButtonHints.BACK, "Back"]])
	if await _wait(0.9, false):
		_say(_line(&"any_film_paused"))


func _carry_on() -> void:
	_run += 1
	_start(&"opening")
	_hush()
	_place.turn_round(false)
	_place.look_into_film(_shape, 0.9)
	if await _wait(0.9, true):
		_roll()


func _film_over() -> void:
	_run += 1
	_start(&"over")
	_place.show_film(null)
	_chirp(true)
	_back_to_the_grass()
	if _whirr != null:
		_whirr.play()
	_hint([[ButtonHints.PICK, "Watch it again"], [ButtonHints.BACK, "Back"]])
	if not await _wait(1.0, false):
		return
	for line in DialogueBox.load_conversation("present_over" if _is_present else "film_over", LINES):
		_say(line)
		if not await _wait(4.5, false):
			return
	_hush()


func _again() -> void:
	_run += 1
	_screen.queue_free()
	_screen = null
	_video = null
	if not _load_film():
		_nothing_on_it()
		return
	_carry_on()


## The crickets stop while the film has the screen: under its sound they are heard as a whine (the user, 25 Dec).
func _chirp(on: bool) -> void:
	if _crickets == null:
		return
	if _cricket_fade != null:
		_cricket_fade.kill()
	if on:
		_crickets.stream_paused = false
	_cricket_fade = create_tween()
	_cricket_fade.tween_property(_crickets, "volume_db", CRICKETS_DB if on else -60.0, 0.8 if on else 0.35)
	if not on:
		_cricket_fade.tween_callback(_crickets.set_stream_paused.bind(true))


func _back_to_the_grass() -> void:
	_picture.visible = true
	_place.look_from(&"round", 1.1)
	_place.turn_round(true)
	_fade(_screen, 0.0, 0.3)


## A test build with no film yet: a lit bedsheet, and Pip pleased with it all the same.
func _nothing_on_it() -> void:
	_run += 1
	_start(&"missing")
	_place.be_seated()
	_place.look_from(&"round", 0.8)
	_place.turn_round(true)
	_hint([[ButtonHints.BACK, "Back"]])
	_say(_line(&"film_missing"))
	var note := UIStyle.menu_font_on(Label.new())
	note.text = "The film goes beside the game, as %s" % (PrivateFilm.PRESENT if _is_present else PrivateFilm.FILE)
	note.add_theme_font_size_override("font_size", 32)
	note.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.07, 0.9))
	note.add_theme_constant_override("outline_size", 10)
	note.position = Vector2(60, 40)
	_over.add_child(note)


# --- The QR code --------------------------------------------------------------------------------------------------

func _bring_the_code() -> void:
	_start(&"carrying")
	_place.lug_in(3.0)
	if not await _wait(3.0, false):
		return
	_place.plonk()
	if not await _wait(0.13, false):
		return
	_thud()
	_start(&"holding")
	if not await _wait(0.35, false):
		return
	_say(_line(&"code_start"))
	var side := 1.0
	while await _wait(LINE_EVERY, true):
		_say(_line(&"any_code_wait"))
		_place.peep(side)
		if not await _wait(2.4, false):
			return
		_place.peep(0.0)
		side = -side


func _thud() -> void:
	var p := AudioStreamPlayer.new()
	p.stream = preload("res://assets/audio/stack/land.ogg")
	p.bus = GameSettings.bus("Effects")
	p.pitch_scale = 0.75
	add_child(p)
	p.play()


# --- Words, buttons and waiting -----------------------------------------------------------------------------------

## The next line of a block in lines/extras.txt, going round.
func _line(block: StringName) -> Dictionary:
	var all := DialogueBox.load_conversation(block, LINES)
	if all.is_empty():
		return {}
	var n := int(_nth.get(block, 0))
	_nth[block] = n + 1
	return all[n % all.size()]


func _build_bubble() -> void:
	_tail = Polygon2D.new()
	_tail.color = CREAM
	_over.add_child(_tail)
	_bubble = PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = CREAM
	box.set_corner_radius_all(26)
	box.content_margin_left = 34
	box.content_margin_right = 34
	box.content_margin_top = 18
	box.content_margin_bottom = 24
	_bubble.add_theme_stylebox_override("panel", box)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 0)
	_bubble.add_child(rows)
	_who = UIStyle.menu_font_on(Label.new())
	_who.add_theme_font_size_override("font_size", 28)
	_who.add_theme_color_override("font_color", Color(0.72, 0.38, 0.16))
	rows.add_child(_who)
	_words = Label.new()
	_words.theme = UIStyle.theme()
	_words.add_theme_font_size_override("font_size", 42)
	_words.add_theme_color_override("font_color", INK)
	_words.custom_minimum_size.x = 470.0
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(_words)
	_over.add_child(_bubble)
	_hush()


func _say(line: Dictionary) -> void:
	if line.is_empty():
		return
	var how := StringName(line.get("expression", "neutral"))
	var his: bool = line["speaker"] == "Pip"
	_who.text = line["speaker"]
	_words.text = line["text"]
	_babble.say(line["speaker"], line["text"], "")
	if his:
		PipFace.say_aloud(clampf(String(line["text"]).length() * 0.055, 1.0, 3.5), how)
		_place.mood(how)
	_bubble.visible = true
	_tail.visible = true
	_bubble.reset_size()
	_put_bubble()
	_bubble.pivot_offset = _bubble.size * 0.5
	_bubble.scale = Vector2.ONE * 0.85
	create_tween().tween_property(_bubble, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _hush() -> void:
	_babble.stop()
	_bubble.visible = false
	_tail.visible = false


## Beside whoever is talking, clear of the card and the sheet's middle.
func _put_bubble() -> void:
	var head := _place.head_of(_who.text)
	var right := head.x < VIEW.x * 0.62
	var room := _place.head_room()
	var at := head + Vector2(room if right else -room - _bubble.size.x, -_bubble.size.y * 0.5 - 60.0)
	_bubble.position = at.clamp(Vector2(50, 50), VIEW - _bubble.size - Vector2(50, 150))
	var edge := Vector2(_bubble.position.x + (6.0 if right else _bubble.size.x - 6.0), _bubble.position.y + _bubble.size.y * 0.6)
	_tail.polygon = PackedVector2Array([edge + Vector2(0, -20), edge + Vector2(0, 20), edge.move_toward(head, 70.0)])


func _process(_delta: float) -> void:
	if _bubble.visible and _place != null:
		_put_bubble()


func _hint(what: Array) -> void:
	_hints.show_hints(what)
	_hints.visible = true


func _start(which: StringName) -> void:
	part = which
	_skip = false
	part_started.emit(which)


func _fade(what: CanvasItem, to: float, seconds: float) -> Tween:
	var t := create_tween()
	t.tween_property(what, "modulate:a", to, seconds).set_trans(Tween.TRANS_SINE)
	return t


## Waits, and says whether whoever is waiting may go on: not once she has left, or something else has taken over.
func _wait(seconds: float, skippable: bool) -> bool:
	var run := _run
	var gone := 0.0
	while gone < seconds and not (skippable and _skip):
		await get_tree().process_frame
		if not is_inside_tree() or run != _run:
			return false
		gone += get_process_delta_time()
	return true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if MenuNav.is_back(event):
		get_viewport().set_input_as_handled()
		close()
	elif MenuNav.is_pick(event):
		get_viewport().set_input_as_handled()
		press()


## `talk`: pause, carry on, again, or hurry him up.
func press() -> void:
	match part:
		&"film":
			_pause()
		&"paused":
			_carry_on()
		&"over":
			_again()
		&"opening":
			_skip = true


func close() -> void:
	_run += 1
	_babble.stop()
	for blur in get_tree().get_nodes_in_group(TiltShift3D.GROUP):
		blur.queue_free()   # it hangs on the menu's scene, not on the marsh, and would blur the menu
	closed.emit()
	queue_free()
