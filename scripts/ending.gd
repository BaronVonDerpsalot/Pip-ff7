class_name Ending
extends Control
## The ending, for after Wickwater's finale (THE-254). It stands alone: change to scenes/ending.tscn and it plays through
## to the devlog and then the title. In order: the village at dusk; Pip and Firefly set off down the lamp-lit road ("To be continued"); the
## credits roll beside an album of what became of everybody; the dedication, with Pip back to say goodbye.
##
## The words are in lines/ending.txt and the credits in lines/credits.txt, both read when it runs. `talk` moves on, or
## speeds the credits up while held; `fart` works all the way through, because it would. It never needs a press: the
## dedication stays up a good while and then goes on by itself. The village and the road are live 3D sets (EndingPlace); the
## album's pictures come from tools/ending/make_art.py. How to hook it up: docs/recipes/ending.md.

signal part_started(part: StringName)

const VIEW := Vector2(1920, 1080)
const LINES := "res://lines/ending.txt"
const ART := "res://assets/ending/%s.jpg"
const PORTRAIT := "res://assets/portraits/%s.png"
const CREAM := Color(1.0, 0.97, 0.9)
const GOLD := Color(0.98, 0.82, 0.5)
const INK := Color(0.2, 0.15, 0.13)
const SHADOW := Color(0.05, 0.04, 0.07, 0.9)

## Set just before changing to this scene to come back somewhere other than the title. Used once, then cleared.
static var return_to := ""

@export var dedication := "for Christine"
@export_file("*.tscn") var after_scene := "res://scenes/title_screen.tscn"
## The credits lead on to this, and it goes to `after_scene` when it is done (the user, LPR-36). "" leaves it out.
@export_file("*.tscn") var devlog := "res://scenes/devlog_credits.tscn"
## Seconds a line of the opening stays up when nobody presses anything.
@export var line_seconds := 6.0
## The least time each photo gets, in seconds. Longer credits give each one longer.
@export var photo_seconds := 6.5
## The slowest and fastest the credits rise by themselves, in pixels a second.
@export var roll_speed := Vector2(36.0, 85.0)
## Which part to begin with (evening, road, credits or dedication): for looking at one part by itself.
@export var start_at: StringName = &"evening"
## Seconds the dedication stands alone before a press can end it.
@export var dedication_hold := 4.0
## And how long it stays up after that before it goes on by itself.
@export var dedication_seconds := 14.0

## Which part is playing: evening, road, credits, dedication or leaving (for tests).
var part: StringName = &""
var photos_shown := 0

var _babble: Babble
var _village: TextureRect
var _green: EndingPlace      # the set in it
var _murmur: AudioStreamPlayer
var _road: TextureRect
var _lane: EndingPlace
var _lamp_on: Array[float] = []
var _walker: Tween
var _walk := 0.0          # how far down the road Pip is: 0 at our feet, 1 nearly out of sight
var _shade: ColorRect
var _album: Control
var _roll: VBoxContainer
var _caption: Label
var _caption_name: Label
var _hint: Label
var _black: ColorRect
var _words: Control         # everything there is to read, over the sets' tilt-shift blur; the roll stays under it and sharpens as it rises
var _pressed := false
var _time := 0.0
var _fart_wait := 0.0
var _fart_player: AudioStreamPlayer
var _on_pad := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_on_pad = not Input.get_connected_joypads().is_empty()
	if return_to != "":
		after_scene = return_to
		return_to = ""
	# The credits track is private to the user's machine and the builds; anywhere else, the free one that is in the repo.
	ScreenMusic.play(self, "credits", "res://assets/music/gisa/track.json")
	_build()
	_play()


# --- The running order ------------------------------------------------------------------------------------------------

func _play() -> void:
	var parts: Dictionary[StringName, Callable] = {
		&"evening": _evening, &"road": _set_off, &"credits": _credits, &"dedication": _dedication}
	for which in parts:
		if parts.keys().find(which) >= parts.keys().find(start_at) and is_inside_tree():
			await parts[which].call()


## The road with its lamps lit: they caught while Pip watched, back in the game (road_lights in lines/cutscenes.txt).
func _show_lit_road(fade_seconds: float) -> void:
	_road.visible = true
	_lamp_on.fill(1.0)
	_lane.light_windows(1.0)
	_fade(_black, 0.0, fade_seconds)


func _start(which: StringName) -> void:
	part = which
	part_started.emit(which)


func _evening() -> void:
	_start(&"evening")
	_murmur = AudioStreamPlayer.new()
	_murmur.bus = GameSettings.bus("Effects")
	var hum := load("res://assets/audio/ambience/crowd_murmur.ogg") as AudioStreamOggVorbis
	hum.loop = true
	_murmur.stream = hum
	_murmur.volume_db = -14.0
	_murmur.autoplay = true
	add_child(_murmur)
	_village.visible = true
	_green.create_tween().tween_method(func(k: float) -> void: _green.set_light("golden", "dusk", k), 0.0, 1.0, 34.0)  # it gets late
	_fade(_black, 0.0, 2.5)
	await _wait(2.2, false)
	var story := DialogueBox.load_conversation("evening", LINES)
	for i in story.size():
		if i == story.size() - 1:
			_green.take_the_seat()
		var line := story[i]
		var l := _label(line.text, 58, CREAM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size = Vector2(1400, 200)
		l.position = Vector2(260, 770)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.modulate.a = 0.0
		_words.add_child(l)
		_fade(l, 1.0, 1.0)
		await _wait(line_seconds + (4.0 if i == story.size() - 1 else 0.0), true)
		if not is_inside_tree():
			return
		var out := _fade(l, 0.0, 0.6)
		out.tween_callback(l.queue_free)
		await _wait(0.7, false)
	_fade(_black, 1.0, 1.4)
	await _wait(1.5, false)
	_village.queue_free()  # one live set at a time
	if _murmur != null:
		_murmur.queue_free()


func _set_off() -> void:
	_start(&"road")
	_lane.face(true)
	_show_lit_road(2.0)
	await _wait(2.4, false)
	var said := DialogueBox.load_conversation("road", LINES)
	for line in said:
		if not is_inside_tree():
			return
		_say(line)
		await _wait(3.4, true)
		_hush()
	_lane.pip_does("pip_walk")
	_walker = create_tween()
	_walker.tween_property(self, "_walk", 1.0, 30.0)
	await _wait(5.0, true)
	if not is_inside_tree():
		return
	var words := DialogueBox.load_conversation("to_be_continued", LINES)
	var labels: Array[Label] = []
	for i in words.size():
		var l := _label(words[i].text, 128 if i == 0 else 46, CREAM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size = Vector2(1640, 0)
		l.position = Vector2(140, 70.0 if i == 0 else 940.0 + (i - 1) * 60.0)
		l.modulate.a = 0.0
		_words.add_child(l)
		labels.append(l)
		_fade(l, 1.0, 2.0 if i == 0 else 1.2)
		await _wait(4.0 if i == 0 else 6.5, true)
		if not is_inside_tree():
			return
	for l in labels:
		_fade(l, 0.0, 1.2).tween_callback(l.queue_free)
	await _wait(1.3, false)


func _credits() -> void:
	_start(&"credits")
	if start_at == &"credits":
		_show_lit_road(1.0)
		_walk = 1.0
	_fade(_shade, 0.62, 2.0)
	_fill_roll()
	var photos := _read_album()
	await get_tree().process_frame  # the roll's height is known once it has been laid out
	if not is_inside_tree():
		return
	_roll.position.y = VIEW.y
	_roll.visible = true
	var distance := VIEW.y + _roll.size.y
	var seconds := maxf(photos.size() * photo_seconds, distance / roll_speed.y)
	var speed := maxf(distance / seconds, roll_speed.x)
	seconds = distance / speed
	var each := seconds / maxi(photos.size(), 1)
	var gone := 0.0
	while gone < seconds:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		if get_tree().paused:
			continue
		gone += get_process_delta_time() * (5.0 if Input.is_action_pressed("talk") else 1.0)
		_roll.position.y = VIEW.y - gone * speed
		while photos_shown < photos.size() and gone >= photos_shown * each:
			_add_photo(photos[photos_shown])
			photos_shown += 1
	_roll.visible = false
	await _wait(3.0, true)
	_fade(_album, 0.0, 1.5)
	await _wait(1.6, false)


func _dedication() -> void:
	_start(&"dedication")
	if start_at == &"dedication":
		_show_lit_road(1.0)
	_album.visible = false
	_fade(_shade, 0.18, 3.0)
	# Pip comes back up the road to say goodbye.
	if _walker != null:
		_walker.kill()
	_walk = 0.32
	_lane.face(false)
	_lane.pip_does("pip_walk")
	_walker = create_tween()
	_walker.tween_property(self, "_walk", 0.0, 6.0)
	await _wait(2.0, false)
	if not is_inside_tree():
		return
	var words := _label(dedication, 150, CREAM)
	words.size = Vector2(VIEW.x, 200)
	words.position = Vector2(0, 90)
	words.modulate.a = 0.0
	_words.add_child(words)
	_fade(words, 1.0, 3.5)
	await _wait(4.1, false)
	if not is_inside_tree():
		return
	_lane.pip_does("pip_idle")
	await _wait(dedication_hold, false)
	if not is_inside_tree():
		return
	_hint.text = "%s to go on" % GameSettings.binding_name(&"talk", _on_pad).get_slice(" / ", 0)
	_fade(_hint, 0.75, 1.5)
	await _wait(dedication_seconds, true)
	if not is_inside_tree():
		return
	_start(&"leaving")
	PrivateFilm.ending_seen()  # the film is in Extras from now on
	_fade(_hint, 0.0, 0.3)
	_fart_wait = 0.0
	_let_one_off()
	await _wait(1.1, false)
	if not is_inside_tree():
		return
	if PrivateFilm.offered():
		await _give_the_reel()
		if not is_inside_tree():
			return
	if PrivateFilm.code_offered():
		await _hold_up_the_code()
		if not is_inside_tree():
			return
	for line in DialogueBox.load_conversation("goodbye", LINES):
		_say(line)
		await _wait(2.4, true)
		if not is_inside_tree():
			return
	if after_scene == "":
		return
	if devlog == "":
		ScreenChanger.go(after_scene, &"")
	else:
		DevlogCredits.return_to = after_scene
		ScreenChanger.go(devlog, &"")


## Pip holds up a sealed tin with a film in it, which he has no way of knowing.
func _give_the_reel() -> void:
	var said := DialogueBox.load_conversation("reel", LINES)
	if said.is_empty():
		return
	var tin := ReelTin.new()
	tin.position = Vector2(VIEW.x * 0.5 + 330.0, 640.0)
	tin.modulate.a = 0.0
	_words.add_child(tin)
	_fade(tin, 1.0, 0.6)
	for line in said:
		_say(line)
		await _wait(3.6, true)
		if not is_inside_tree():
			return
	_fade(tin, 0.0, 0.5).tween_callback(tin.queue_free)


## Pip holds the QR code up to the screen, and keeps holding it until a press: a phone takes a while to find.
func _hold_up_the_code() -> void:
	var card := CodeCard.new()
	card.position = Vector2((VIEW.x - card.size.x) * 0.5, 270.0)
	card.modulate.a = 0.0
	_words.add_child(card)
	_fade(card, 1.0, 0.6)
	var said := DialogueBox.load_conversation("code", LINES)
	if not said.is_empty():
		_say(said[0])
	await _wait(1.0, false)  # so a press meant for the line before doesn't put it away
	_pressed = false
	while not _pressed:
		if not is_inside_tree():
			return
		await get_tree().process_frame
		if not is_inside_tree():
			return
	_hush()
	_fade(card, 0.0, 0.5).tween_callback(card.queue_free)


# --- Every frame, and presses -----------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	_fart_wait = maxf(_fart_wait - delta, 0.0)
	if not _road.visible:
		return
	_lane.walk_to(_walk)
	for i in EndingPlace.POSTS:
		_lane.light_lamp(_lamp_on[i] * (1.0 + 0.05 * sin(_time * 5.3 + i * 2.1) + 0.03 * sin(_time * 11.7 + i)), i)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		_on_pad = true
	elif event is InputEventKey:
		_on_pad = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed("talk"):
		get_viewport().set_input_as_handled()
		_pressed = true
	elif event.is_action_pressed("fart"):
		get_viewport().set_input_as_handled()
		_let_one_off()


## Waits `seconds` of unpaused time, or until `talk` is pressed when `skippable`.
func _wait(seconds: float, skippable: bool) -> void:
	_pressed = false
	var gone := 0.0
	while gone < seconds and not (skippable and _pressed):
		if not is_inside_tree():
			return
		await get_tree().process_frame
		if not is_inside_tree():
			return
		if not get_tree().paused:
			gone += get_process_delta_time()


func _let_one_off() -> void:
	if _fart_wait > 0.0:
		return
	_fart_wait = 0.9
	_fart_player.stream = PipSounds.fart_stream()
	_fart_player.pitch_scale = randf_range(0.9, 1.15)
	_fart_player.play()
	if part == &"credits" and _album.get_child_count() > 0:
		# The whole album feels it.
		for photo: Control in _album.get_children():
			var rest: float = photo.get_meta(&"tilt")
			var swing := create_tween()
			swing.tween_property(photo, "rotation", rest + 0.09, 0.07)
			swing.tween_property(photo, "rotation", rest, 1.1).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		_puff(self, Vector2(500, 640), 1.0)
	elif _road.visible:
		var at := _lane.pip().global_position
		var behind := _lane.on_screen(at + Vector3(0.0, 0.3, 0.0))
		_puff(_road, behind, clampf((behind.y - _lane.on_screen(at + Vector3(0.0, 1.45, 0.0)).y) / 260.0, 0.08, 1.0))
	else:
		_puff(self, Vector2(VIEW.x * 0.5, VIEW.y - 60), 1.0)



# --- The album and the roll -------------------------------------------------------------------------------------------

## The photos to show, as {"who": [portraits], "where", "name", "caption", "parp"}. A photo with a check that hasn't
## passed is left out, except when the ending is run by itself, with no story behind it.
func _read_album() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var all: bool = GameState.get_flag("wickwater_done") != true
	for line in read_block("album"):
		var bits: Array[String] = []
		for bit in line.split("|"):
			bits.append(bit.strip_edges())
		if bits.size() < 4:
			push_warning("ending.txt: a photo needs who | where | name | caption: %s" % line)
			continue
		var needs := bits[4] if bits.size() > 4 else ""
		var passes := true
		for check in needs.split("+", false):
			passes = passes and QuestLog.passes(check.strip_edges())
		if passes or all:
			var who: Array[String] = []
			for name_ in bits[0].split(",", false):
				who.append(name_.strip_edges())
			out.append({"who": who, "where": bits[1], "name": bits[2], "caption": bits[3], "parp": bits.has("parp")})
	return out


## The lines of "== id" in lines/ending.txt as they are, without notes and blanks.
static func read_block(id: String) -> Array[String]:
	var out: Array[String] = []
	var inside := false
	for raw in FileAccess.get_file_as_string(LINES).split("\n"):
		var line := raw.strip_edges()
		if line.begins_with("=="):
			inside = line.trim_prefix("==").strip_edges() == id
		elif inside and line != "" and not line.begins_with("#"):
			out.append(line)
	return out


func _add_photo(entry: Dictionary) -> void:
	var card := Control.new()
	card.size = Vector2(616, 700)
	card.pivot_offset = Vector2(308, 60)
	var paper := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.965, 0.94, 0.88)
	style.set_corner_radius_all(5)
	style.shadow_color = Color(0, 0, 0, 0.4)
	style.shadow_size = 16
	style.shadow_offset = Vector2(5, 10)
	paper.add_theme_stylebox_override("panel", style)
	paper.size = card.size
	card.add_child(paper)

	var picture := TextureRect.new()
	picture.texture = load(ART % ("photo_" + str(entry.where))) as Texture2D
	picture.position = Vector2(28, 28)
	picture.size = Vector2(560, 440)
	picture.clip_contents = true
	card.add_child(picture)
	var who: Array[String] = entry.who
	for i in who.size():
		var p := TextureRect.new()
		p.texture = load(PORTRAIT % who[i]) as Texture2D
		p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var side := 390.0 if who.size() == 1 else 270.0
		p.size = Vector2(side, side)
		if who.size() == 1:
			p.position = Vector2((560.0 - side) * 0.5, 440.0 - side)
		else:  # a back row and a front row, all squashed in
			var row := i / 3
			p.position = Vector2(-20.0 + (i % 3) * 165.0 + row * 25.0, 440.0 - side - (0.0 if row == 1 else 145.0))
		picture.add_child(p)

	var hand := load("res://assets/fonts/patrickhand/PatrickHand-Regular.ttf") as Font
	var name_ := _label(entry.name, 46, INK, false)
	name_.add_theme_font_override("font", hand)
	name_.position = Vector2(28, 474)
	name_.size = Vector2(560, 56)
	card.add_child(name_)
	var caption := _label(entry.caption, 36, INK.lightened(0.12), false)
	caption.add_theme_font_override("font", hand)
	caption.add_theme_constant_override("line_spacing", -4)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.position = Vector2(34, 534)
	caption.size = Vector2(548, 150)
	card.add_child(caption)

	# It drops on to the pile, a little crooked. Photos deep in the pile go.
	var n := photos_shown
	var tilt := (0.022 + 0.014 * (n % 3)) * (1.0 if n % 2 == 0 else -1.0)
	card.set_meta(&"tilt", tilt)
	var rest := Vector2(192 + (n * 37) % 34, 176 + (n * 23) % 26)
	card.position = rest + Vector2(-60, -90)
	card.rotation = tilt * 4.0
	card.scale = Vector2.ONE * 1.15
	card.modulate.a = 0.0
	_album.add_child(card)
	var land := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	land.tween_property(card, "position", rest, 0.6)
	land.tween_property(card, "rotation", tilt, 0.6)
	land.tween_property(card, "scale", Vector2.ONE, 0.6)
	land.tween_property(card, "modulate:a", 1.0, 0.35)
	if _album.get_child_count() > 4:
		var old := _album.get_child(0)
		_fade(old, 0.0, 0.5).tween_callback(old.queue_free)
	if entry.parp:
		land.chain().tween_interval(1.6)
		land.chain().tween_callback(_let_one_off)


func _fill_roll() -> void:
	for line in Credits.read_lines():
		if line.begins_with("## "):
			_roll.add_child(_gap(46))
			_roll.add_child(_roll_label(line.trim_prefix("## "), 34, GOLD))
		elif line == "":
			_roll.add_child(_gap(16))
		else:
			_roll.add_child(_roll_label(line, 38, CREAM))


func _roll_label(text: String, font_size: int, colour: Color) -> Label:
	var l := _label(text, font_size, colour)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = _roll.size.x
	return l


func _gap(height: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = height
	return c


# --- Building blocks --------------------------------------------------------------------------------------------------

func _build() -> void:
	theme = UIStyle.theme()
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)

	_village = EndingPlace.view(&"village")
	_green = _village.get_meta(&"place")
	add_child(_village)
	_village.add_child(_lower_shade())
	_village.visible = false

	_road = EndingPlace.view(&"road")
	_lane = _road.get_meta(&"place")
	_road.visible = false
	add_child(_road)
	_lamp_on.resize(EndingPlace.POSTS)
	_lamp_on.fill(0.0)

	_shade = ColorRect.new()
	_shade.color = Color(0.03, 0.03, 0.08)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.modulate.a = 0.0
	add_child(_shade)

	var over := CanvasLayer.new()   # the sets bring a tilt-shift blur (TiltShift3D) that softens whatever is drawn under it
	over.layer = TiltShift3D.LAYER + 1
	add_child(over)
	_words = Control.new()
	_words.theme = theme   # a theme doesn't reach through a CanvasLayer
	_words.set_anchors_preset(Control.PRESET_FULL_RECT)
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(_words)

	_roll = VBoxContainer.new()
	_roll.add_theme_constant_override("separation", 10)
	_roll.position = Vector2(905, VIEW.y)
	_roll.size = Vector2(960, 0)
	_roll.visible = false
	add_child(_roll)
	_album = Control.new()
	_album.size = VIEW
	_words.add_child(_album)

	_caption_name = _label("", 38, GOLD)
	_caption_name.position = Vector2(0, 896)
	_caption_name.size = Vector2(VIEW.x, 50)
	_words.add_child(_caption_name)
	_caption = _label("", 54, CREAM)
	_caption.position = Vector2(0, 940)
	_caption.size = Vector2(VIEW.x, 80)
	_words.add_child(_caption)
	_hint = _label("", 34, CREAM)
	_hint.position = Vector2(0, VIEW.y - 78)
	_hint.size = Vector2(VIEW.x, 50)
	_hint.modulate.a = 0.0
	_words.add_child(_hint)

	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.z_index = 10
	add_child(_black)

	_babble = Babble.new()
	add_child(_babble)
	_fart_player = AudioStreamPlayer.new()
	_fart_player.bus = GameSettings.bus("Effects")
	_fart_player.stream = PipSounds.fart_stream()
	_fart_player.volume_db = -8.0
	add_child(_fart_player)
	for c in get_children() + _words.get_children():
		if c is Control:
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


## Darkens the bottom of a painting, so words read over it.
func _lower_shade() -> TextureRect:
	var grad := Gradient.new()
	grad.set_color(0, Color(0.05, 0.02, 0.08, 0.0))
	grad.set_color(1, Color(0.05, 0.02, 0.08, 0.8))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	var t := TextureRect.new()
	t.texture = gt
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.position = Vector2(0, 430)
	t.size = Vector2(VIEW.x, VIEW.y - 430)
	return t


## A soft round light, `size` times 200 pixels across, with a bright middle.
func _glow(colour: Color, size: float) -> Sprite2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.07, 0.16, 0.45, 1.0])
	grad.colors = PackedColorArray([Color(1, 0.98, 0.88, 1), Color(1, 0.95, 0.75, 1), Color(colour, 0.5), Color(colour, 0.14), Color(colour, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.width = 200
	gt.height = 200
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var s := Sprite2D.new()
	s.texture = gt
	s.scale = Vector2.ONE * size
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = add
	return s


func _puff(on: Node, at: Vector2, size: float) -> void:
	var p := CPUParticles2D.new()
	var blob := GradientTexture2D.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0.8))
	grad.set_color(1, Color(1, 1, 1, 0.0))
	blob.gradient = grad
	blob.fill = GradientTexture2D.FILL_RADIAL
	blob.fill_from = Vector2(0.5, 0.5)
	blob.fill_to = Vector2(1.0, 0.5)
	p.texture = blob
	p.position = at
	p.scale = Vector2.ONE * size
	p.amount = 22
	p.lifetime = 1.6
	p.one_shot = true
	p.explosiveness = 0.85
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.gravity = Vector2(0, -40)
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 150.0
	p.damping_min = 60.0
	p.damping_max = 90.0
	p.scale_amount_min = 0.8
	p.scale_amount_max = 2.2
	var fade := Gradient.new()
	fade.set_color(0, Color(0.68, 0.85, 0.32, 0.55))
	fade.set_color(1, Color(0.68, 0.85, 0.32, 0.0))
	p.color_ramp = fade
	on.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


func _say(line: Dictionary) -> void:
	_caption_name.text = line.speaker
	_caption.text = line.text
	_caption.modulate.a = 0.0
	_fade(_caption, 1.0, 0.3)
	if line.speaker != "":
		_babble.say(line.speaker, line.text)


func _hush() -> void:
	_babble.stop()
	_caption_name.text = ""
	_caption.text = ""


func _fade(what: CanvasItem, to: float, seconds: float) -> Tween:
	var t := create_tween()
	t.tween_property(what, "modulate:a", to, seconds).set_trans(Tween.TRANS_SINE)
	return t


func _label(text: String, font_size: int, colour: Color, outlined := true) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", colour)
	if outlined:
		l.add_theme_color_override("font_outline_color", SHADOW)
		l.add_theme_constant_override("outline_size", maxi(8, font_size / 8))
	return l
