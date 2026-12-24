extends Node2D
## Hello snap (the user's idea, 2026-12-22). Pip turns words over like a game of snap, and very nearly says hello
## a great many times. Answer only a whole, proper hello. Miss one and he bellows HELLO!?!.
## How-to and the voice clip names: docs/recipes/hello-snap.md. Open the scene and run it (F6). In the village a hedgehog
## at the bottom of Stair Alley wants the practice (data/minigames/spots.json).
## Controls: talk starts, answers and plays again; ui_cancel leaves from the first and last cards (MinigameLink).
## A microphone or the cartridge later only has to call `answer()`.

## Proper hellos, and the things that are nearly one. Every one of HELLOS and most NEARLY open alike, so the
## player has to wait for the end of the word.
const HELLOS: Array[String] = ["Hello!", "HELLO!", "Hellooooo!", "Hello?", "Hello hello!"]
const NEARLY: Array[String] = [
	"Helicopter!", "Hell of a day.", "Halloumi!", "Helmet!", "Hellofant!", "Help!", "Hell's bells!",
	"Hallelujah!", "Hedgehog!", "Yellow!", "Jelly!", "Hullabaloo!", "Helsinki!", "Held my lolly.",
]
## Only once he's warmed up: a whole hello with something stuck on the end.
const CRUEL: Array[String] = ["Hello-copter!", "Hellonking great!", "Hello-umi!"]
const CLIPS := "res://assets/minigames/hello_snap/"

## Proper hellos to answer for a win.
const WIN := 6
const LOLLIES := 3
const DONE_FLAG := "hello_snap_done"
const INK := Color(0.16, 0.1, 0.09)
const CARD := Color(0.99, 0.95, 0.85)
const CARD_AT := Vector2(1240, 500)
const CARD_SIZE := Vector2(940, 520)
const PIP_AT := Vector2(380, 640)
const PIP_SCALE := 1.0

## Seconds a letter takes to appear, the hang on "Hel...", the time to answer a hello, and how long a near miss
## stays up. Each shrinks a little with every hello answered.
@export var letter_time := 0.11
@export var hang_time := 0.55
@export var answer_time := 1.1
@export var rest_time := 0.9

var _rng := RandomNumberGenerator.new()
## The take last played for each word, so it isn't played twice running.
var _last_clip := {}
## idle, typing, open (a hello is up and may be answered), showing (a near miss is up), judging, won, over, leaving
var _state := "idle"
var _word := ""
var _real := false
var _score := 0
var _lollies := LOLLIES
var _fakes_running := 0
var _dealt := 0
var _time := 0.0
var _last := ""
var _turn := 0  # bumped whenever a card is cut short, so its waits give up
var _pad := false
var _pip: PipLive3D
var _pip_sprite: Sprite2D
var _pose: PipTalkPose
var _speaking := 0.0  # seconds of talking left in him
var _hanging := false  # stuck on "Hel..."
var _bellow := 0.0  # seconds of bellowing left
var _card: Node2D
var _word_label: Label
var _big: Label
var _hint: Label
var _count: Label
var _voice: AudioStreamPlayer
var _blips: Array[AudioStreamWAV] = []
var _shout: AudioStreamWAV


func _ready() -> void:
	_rng.randomize()
	_pad = not Input.get_connected_joypads().is_empty()
	_build()
	_voice = AudioStreamPlayer.new()
	_voice.bus = GameSettings.bus("Voice")
	add_child(_voice)
	for hz: float in [620.0, 700.0, 780.0]:
		_blips.append(_tone(PackedFloat32Array([hz, hz * 1.12]), 0.07, 0.25))
	_shout = _tone(PackedFloat32Array([520.0, 560.0, 900.0, 1040.0, 780.0]), 0.9, 0.7)
	_show_card("Hello snap")
	_say("Pip would like a word.")
	_pose.play(&"wave")


func _build() -> void:
	# The village green behind him, live 3D, a little darker than day so the words stand out.
	var place := LiveSet.new()
	add_child(place)
	place.build("village", Vector3(26.5, 2.6, 7.0), Vector3(26.5, 2.75, -12.0))
	var shade := ColorRect.new()
	shade.color = Color(0.06, 0.12, 0.16, 0.12)
	shade.size = Vector2(1920, 1080)
	shade.z_index = -10
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var under_him := Node2D.new()
	under_him.position = PIP_AT + Vector2(0, 226)
	under_him.scale = Vector2(1.0, 0.24)
	under_him.draw.connect(func() -> void: under_him.draw_circle(Vector2.ZERO, 150.0, Color(0.07, 0.13, 0.08, 0.45)))
	add_child(under_him)

	_pip = PipLive3D.new()
	add_child(_pip)
	_pip.viewport.size = Vector2i(640, 640)  # he is drawn big here: twice the dots, so he is sharp
	_pose = _pip.talk_pose()
	_pip_sprite = Sprite2D.new()
	_pip_sprite.texture = _pip.viewport.get_texture()
	_pip_sprite.position = PIP_AT
	_pip_sprite.scale = Vector2.ONE * PIP_SCALE
	add_child(_pip_sprite)

	# The pile under the card in play.
	for turn: float in [-0.09, 0.06, -0.02]:
		var under := _make_card()
		under.rotation = turn
		under.modulate = Color(0.82, 0.8, 0.76)
		add_child(under)
	_card = _make_card()
	add_child(_card)
	_word_label = _label(130, 0)
	_word_label.add_theme_color_override("font_color", INK)
	_word_label.position = -CARD_SIZE / 2.0 + Vector2(30, 0)
	_word_label.size = CARD_SIZE - Vector2(60, 0)
	_word_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card.add_child(_word_label)

	_big = _label(68, 16)
	_big.position = Vector2(0, 50)
	_big.size = Vector2(1920, 100)
	add_child(_big)
	_hint = _label(40, 12)
	_hint.position = Vector2(0, 880)
	_hint.size = Vector2(1920, 160)
	add_child(_hint)
	_count = _label(40, 12)
	_count.position = Vector2(190, 200)  # over Pip's head: the line along the top can be nearly as wide as the screen
	_count.size = Vector2(380, 110)
	add_child(_count)


func _make_card() -> Node2D:
	var card := Node2D.new()
	card.position = CARD_AT
	card.draw.connect(func() -> void:
		card.draw_rect(Rect2(-CARD_SIZE / 2.0 + Vector2(12, 18), CARD_SIZE).grow(12), Color(0.05, 0.08, 0.06, 0.3))
		card.draw_rect(Rect2(-CARD_SIZE / 2.0, CARD_SIZE).grow(10), INK)
		card.draw_rect(Rect2(-CARD_SIZE / 2.0, CARD_SIZE), CARD))
	return card


func _label(font_size: int, outline: int) -> Label:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", outline)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


## Prompts follow whatever the player last touched.
func _input(event: InputEvent) -> void:
	var pad := _pad
	if event is InputEventJoypadButton:
		pad = true
	elif event is InputEventKey:
		pad = false
	if pad != _pad:
		_pad = pad
		_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or ScreenChanger.busy:
		return
	if event.is_action_pressed("talk"):
		answer()
	elif event.is_action_pressed("ui_cancel") and _state in ["idle", "won", "over"] and MinigameLink.active():
		_state = "leaving"
		MinigameLink.leave()


## Says hello back. On the first and last cards it starts a game.
func answer() -> void:
	match _state:
		"idle", "won", "over":
			_start()
		"open":
			_right()
		"typing":
			_wrong("Too keen! He hadn't finished.")
		"showing":
			_wrong("That was never a hello.")


func _start() -> void:
	_score = 0
	_lollies = LOLLIES
	_dealt = 0
	_fakes_running = 0
	_deal()


## Picks the next word: a hello first, so the rule is learnt, and never more than three near misses in a row.
func _pick() -> void:
	_real = _dealt == 0 or _fakes_running >= 3 or _rng.randf() < 0.38
	var from: Array[String] = HELLOS
	if not _real:
		from = NEARLY.duplicate()
		if _score >= 3:
			from.append_array(CRUEL)
	var word := _last
	while word == _last:
		word = from[_rng.randi_range(0, from.size() - 1)]
	_word = word
	_last = word
	_fakes_running = 0 if _real else _fakes_running + 1
	_dealt += 1


func _deal() -> void:
	_turn += 1
	var turn := _turn
	_state = "typing"
	_hanging = false
	_pick()
	_show_card("")
	_card.scale = Vector2(0.05, 1.0)
	create_tween().tween_property(_card, "scale", Vector2.ONE, 0.14)
	_say("")
	await _wait(0.45)
	if turn != _turn:
		return
	var quick := 1.0 - 0.06 * _score
	var clip := _clip(_word)
	if clip:
		_play(clip)
	for n in range(1, _word.length() + 1):
		_word_label.text = _word.left(n)
		_speaking = 0.35
		if not clip and _word[n - 1] != " ":
			_play(_blips[n % _blips.size()])
		# The hang: "Hel..." and nobody knows yet.
		if n == 3 and _word.to_lower().begins_with("hel") and _word.length() > 4:
			_word_label.text = _word.left(n) + "..."
			var hang := hang_time * quick * _rng.randf_range(0.6, 1.5)
			_hanging = true
			_speaking = hang + 0.1
			await _wait(hang)
			_hanging = _hanging and turn != _turn
		else:
			await _wait(letter_time * quick)
		if turn != _turn:
			return
	# A recorded word can outlast its letters: he isn't done until he's said it.
	if clip and _voice.playing:
		await _wait(maxf(0.0, clip.get_length() - _voice.get_playback_position()))
		if turn != _turn:
			return
	_state = "open" if _real else "showing"
	await _wait(answer_time * quick if _real else rest_time * quick)
	if turn != _turn:
		return
	if _real:
		_missed()
	else:
		_deal()


func _right() -> void:
	_turn += 1
	_state = "judging"
	_score += 1
	Feel.vibrate(0.3, 0.3, 0.12)
	_say("Hello to you too!")
	_quiet(&"cheer" if _score % 2 == 0 else &"wave")
	await _wait(1.1)
	if _score >= WIN:
		_state = "won"
		GameState.set_flag(DONE_FLAG)
		MinigameLink.went("great" if _lollies == LOLLIES else "won", _score)
		_say("Pip has never felt so greeted.")
	else:
		_deal()


func _wrong(why: String) -> void:
	_turn += 1
	_state = "judging"
	_word_label.text = _word
	_quiet(&"shake")
	_lose_lolly(why)


## He stops mid-word and does something about it (PipTalkPose.BITS).
func _quiet(bit: StringName) -> void:
	_speaking = 0.0
	_hanging = false
	_pose.play(bit)


func _missed() -> void:
	_turn += 1
	_state = "judging"
	_bellow = 1.3
	_word_label.text = "HELLO!?!"
	_word_label.add_theme_color_override("font_color", Color(0.75, 0.12, 0.1))
	var clip := _clip("bellow")
	_play(clip if clip else _shout)
	Feel.rumble(&"heavy")
	_lose_lolly("You left him hanging.")


func _lose_lolly(why: String) -> void:
	_lollies -= 1
	_say(why)
	var turn := _turn
	await _wait(1.9)
	if turn != _turn:
		return
	if _lollies > 0:
		_deal()
		return
	_state = "over"
	MinigameLink.went_by(_score, WIN, WIN + 1)
	_say("Pip isn't speaking to you. For nearly a minute.")


func _show_card(text: String) -> void:
	_word_label.add_theme_color_override("font_color", INK)
	_word_label.text = text


## One of the user's own takes for a word, if any have been dropped in (CLIPS + the word's letters, then _2, _3 and
## so on), else null. Never the same one twice running.
func _clip(word: String) -> AudioStream:
	var slug := ""
	for c in word.to_lower():
		if c >= "a" and c <= "z":
			slug += c
	var takes := PipSounds._load_from(CLIPS, slug)
	if takes.is_empty():
		return null
	var i := randi() % takes.size()
	if takes.size() > 1 and i == int(_last_clip.get(slug, -1)):
		i = (i + 1) % takes.size()
	_last_clip[slug] = i
	return takes[i]


func _play(stream: AudioStream) -> void:
	_voice.stream = stream
	_voice.play()


## A squeak that slides through `notes`, standing in for Pip until his takes are recorded.
func _tone(notes: PackedFloat32Array, length: float, loud: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * length)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for n in count:
		var at := float(n) / count * (notes.size() - 1)
		var k := mini(int(at), notes.size() - 2)
		phase += lerpf(notes[k], notes[k + 1], at - k) / rate
		var t := float(n) / rate
		var env := minf(1.0, t * 60.0) * clampf((length - t) * 20.0, 0.0, 1.0)
		var v := sin(phase * TAU) + 0.35 * sin(phase * TAU * 2.0)
		data.encode_s16(n * 2, int(clampf(v * env * loud * 0.7, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


## Waits, stopping with the pause menu. If the scene goes, so does the wait.
func _wait(seconds: float) -> void:
	var t := create_tween()
	t.tween_interval(seconds)
	await t.finished


func _process(delta: float) -> void:
	_bellow = maxf(0.0, _bellow - delta)
	var loud := _bellow > 0.0
	_pip.step(Vector2(0, 1), "idle", 1.0, delta)
	_speaking = maxf(0.0, _speaking - delta)
	var saying := _speaking > 0.0 and not loud
	_pose.talk = move_toward(_pose.talk, 1.0 if saying and not _hanging else 0.0, delta * 6.0)
	_pose.tease = move_toward(_pose.tease, 1.0 if _hanging else 0.0, delta * 9.0)
	_pose.bellow = move_toward(_pose.bellow, 1.0 if loud else 0.0, delta * 9.0)
	var chewing := 0.35 if _hanging else 0.25 + 0.75 * absf(sin(_time * 17.0))
	_pose.mouth = move_toward(_pose.mouth, chewing if saying else 0.0, delta * 14.0)
	_time += delta
	_pose.step(delta, _state in ["idle", "won", "over"])
	_pip_sprite.scale = Vector2.ONE * PIP_SCALE * (1.35 if loud else 1.0)
	_pip_sprite.position = PIP_AT + (Vector2(_rng.randf_range(-9, 9), _rng.randf_range(-9, 9)) if loud else Vector2.ZERO)
	_card.position = CARD_AT + (Vector2(_rng.randf_range(-14, 14), _rng.randf_range(-14, 14)) if loud else Vector2.ZERO)


func _say(message: String) -> void:
	_big.text = message
	_refresh()


func _refresh() -> void:
	var names := GameSettings.binding_name(&"talk", _pad).split(" / ")
	var talk: String = "Space" if names.has("Space") else names[0]
	var leave := "     %s: leave" % (GameSettings.pad_button_name(JOY_BUTTON_B) if _pad else "Esc") if MinigameLink.active() else ""
	_count.text = "" if _state == "idle" else "Hellos %d of %d\nLollies %d" % [_score, WIN, _lollies]
	match _state:
		"idle":
			_hint.text = "Say hello back with %s, but only to a whole, proper hello.\n%s: start%s" % [talk, talk, leave]
		"won", "over":
			_hint.text = "%s: again%s" % [talk, leave]
		_:
			_hint.text = "%s: hello!" % talk
