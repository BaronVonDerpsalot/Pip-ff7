class_name Fakeout
extends Control
## The game's opening (THE-88, THE-241): a fourth-wall fakeout. A very bad 8-bit "last time on Pip", a boastful title,
## then six rooms, each worse than the last, where every trick going puts Pip through the wrong door. He falls apart as
## he goes, through all nine of his glitched and voxel models. In the last room he asks for the cartridge to be blown on
## (hold `talk`; the phone-mic cartridge comes later). It nearly works, Pip farts on it, and the pixels peel off the
## screen like old wallpaper with the real game behind them (FakeoutPeel).
## The stage is FakeoutSet, the sounds FakeoutSound and RetroVoice, the lines lines/fakeout.txt. Esc skips it. Probes
## drive it through `fast` and `autoplay`.
##
## The stage is drawn in a small SubViewport and shown through retro.gdshader, so "fewer bits" really is a smaller
## picture in fewer colours, not a filter on a sharp one.

signal _never

const LINES := "res://lines/fakeout.txt"
const SHADER := preload("res://scripts/fakeout/retro.gdshader")
const FONT := preload("res://assets/fonts/pressstart2p/PressStart2P.ttf")

const EGA := ["000000", "0000aa", "00aa00", "00aaaa", "aa0000", "aa00aa", "aa5500", "aaaaaa",
		"555555", "5555ff", "55ff55", "55ffff", "ff5555", "ff55ff", "ffff55", "ffffff"]
const GAME_BOY := ["0f380f", "306230", "8bac0f", "c4d43a"]
const CGA := ["000000", "55ffff", "ff55ff", "ffffff"]
const RED := ["000000", "550000", "aa0000", "ff2020"]
const PHOSPHOR := ["001204", "0a6a24", "2aff66"]
## Each picture: its size, palette (or colour steps), dither, glitch, scanlines, how bent the screen is, and Pip's
## voice (sample rate, bits, pitch, how much of a modem it has become).
const LOOKS := {
	"recap": {"size": Vector2i(160, 90), "palette": EGA, "dither": 0.3, "glitch": 0.1, "scan": 0.6, "curve": 1.0, "voice": [22050, 6, 330.0, 0.0]},
	"title": {"size": Vector2i(480, 270), "levels": 24.0, "dither": 1.0, "glitch": 0.0, "scan": 0.0, "curve": 0.0, "voice": [22050, 6, 330.0, 0.0]},
	"room1": {"size": Vector2i(320, 180), "levels": 12.0, "dither": 1.0, "glitch": 0.0, "scan": 0.0, "curve": 0.0, "voice": [22050, 6, 330.0, 0.0]},
	"room2": {"size": Vector2i(256, 144), "palette": EGA, "dither": 0.55, "glitch": 0.0, "scan": 0.3, "curve": 0.4, "voice": [11025, 5, 315.0, 0.05]},
	"room3": {"size": Vector2i(208, 117), "palette": GAME_BOY, "dither": 0.5, "glitch": 0.0, "scan": 0.25, "curve": 0.3, "voice": [11025, 4, 300.0, 0.2]},
	"room4": {"size": Vector2i(208, 117), "palette": CGA, "dither": 1.0, "glitch": 0.3, "scan": 0.4, "curve": 0.6, "voice": [8000, 4, 290.0, 0.4]},
	"room5": {"size": Vector2i(160, 90), "palette": RED, "dither": 1.0, "glitch": 0.5, "scan": 0.5, "curve": 0.8, "voice": [6000, 3, 285.0, 0.6]},
	"room6": {"size": Vector2i(128, 72), "palette": PHOSPHOR, "dither": 0.8, "glitch": 0.35, "scan": 0.7, "curve": 1.0, "voice": [4000, 3, 280.0, 0.9]},
	"cart": {"size": Vector2i(256, 144), "palette": PHOSPHOR, "dither": 0.8, "glitch": 0.1, "scan": 0.6, "curve": 1.0, "voice": [4000, 3, 280.0, 0.6]},
}
const RED_DOOR := Color("c8483c")
const GREEN_DOOR := Color("4cae5c")
const WALK := 3.4
## The blow: how fast it fills and drains, where it gives up, and how many blocks its bar has.
const BLOW_FILL := 0.32
const BLOW_DRAIN := 0.2
const CART_REST := Vector3(-0.35, -0.3, 0.05)  # how the cartridge hangs when the board is level
# The board's stick is full at about 30 degrees of real tilt, so the screen goes three times as far: flat and past,
# contacts up, the way you hold one to blow in it.
const CART_TIP := deg_to_rad(90.0)
const BLOW_STALL := 0.72
const BLOW_BLOCKS := 16

## Where Pip goes after the fakeout (set from release.json, else the slice's marsh).
@export_file("*.tscn") var next_scene := "res://scenes/screens/marsh.tscn"
## Skip waiting for the player: lines advance on their own and Pip walks by himself (probes, tests).
@export var autoplay := false
## Shorten every wait (probes).
@export var fast := false

signal finished

var _vp: SubViewport
var _view: TextureRect
var _mat: ShaderMaterial
var _set: FakeoutSet
var _box: PanelContainer
var _speaker: Label
var _caption: Label
var _hint: Label
var _bar: HBoxContainer
var _veil: ColorRect
var _voice: AudioStreamPlayer
var _music: AudioStreamPlayer
var _sfx: AudioStreamPlayer
var _breath: AudioStreamPlayer
var _sounds := {}
var _look := {}
var _advance := false
var _skipping := false
var _cart: Node3D  # the cartridge in _blow, tipped and rolled by the real one
var _cart_tip := Vector2.ZERO
var _cart_t := 0.0
var _cart_shiver := 0.0  # how hard it trembles while being blown on


func _ready() -> void:
	if Release.start_scene() != "":
		next_scene = Release.start_scene()  # the build's own first screen
	set_anchors_preset(Control.PRESET_FULL_RECT)
	GameSettings.ensure()
	_build()
	_run()


func _build() -> void:
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(black)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_set = FakeoutSet.new()
	_vp.add_child(_set)
	_view = TextureRect.new()
	_view.texture = _vp.get_texture()
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.stretch_mode = TextureRect.STRETCH_SCALE
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_view.material = _mat
	add_child(_view)
	_veil = ColorRect.new()
	_veil.color = Color.BLACK
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veil)

	_box = PanelContainer.new()
	_box.name = "CaptionBox"
	_box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_box.offset_left = 150.0
	_box.offset_right = -150.0
	_box.offset_top = -236.0
	_box.offset_bottom = -44.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.02, 0.05, 0.94)
	style.border_color = Color.WHITE
	style.set_border_width_all(8)
	style.anti_aliasing = false
	style.set_content_margin_all(30)
	_box.add_theme_stylebox_override("panel", style)
	add_child(_box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	_box.add_child(col)
	_speaker = _label(24, Color("ffd060"))
	col.add_child(_speaker)
	_caption = _label(32, Color.WHITE)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.add_theme_constant_override("line_spacing", 14)
	col.add_child(_caption)
	_box.visible = false

	_hint = _label(36, Color("ffff9a"))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_color_override("font_outline_color", Color.BLACK)
	_hint.add_theme_constant_override("outline_size", 14)
	_hint.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_hint.offset_top = 56.0
	add_child(_hint)
	_bar = HBoxContainer.new()
	_bar.add_theme_constant_override("separation", 8)
	_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_bar.offset_top = 124.0
	_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	for i in BLOW_BLOCKS:
		var block := ColorRect.new()
		block.custom_minimum_size = Vector2(40, 40)
		_bar.add_child(block)
	_bar.visible = false
	add_child(_bar)

	_voice = _player("Effects", 0.0)
	_music = _player("Music", -11.0)
	_sfx = _player("Effects", -2.0)
	_breath = _player("Effects", -60.0)


func _label(size_: int, colour: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_color_override("font_color", colour)
	return l


func _player(bus: String, volume: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = GameSettings.bus(bus)
	p.volume_db = volume
	add_child(p)
	return p


func _set_look(id: String) -> void:
	_look = LOOKS[id]
	_vp.size = _look.size
	var colours := PackedVector3Array()
	for hex: String in _look.get("palette", []):
		var c := Color(hex)
		colours.append(Vector3(c.r, c.g, c.b))
	_mat.set_shader_parameter("palette_size", colours.size())
	if not colours.is_empty():
		colours.resize(16)
		_mat.set_shader_parameter("palette", colours)
	_mat.set_shader_parameter("levels", _look.get("levels", 256.0))
	_mat.set_shader_parameter("heal", 0.0)
	for key in ["dither", "glitch", "scan", "curve"]:
		_mat.set_shader_parameter(key, _look[key])


func _sound(id: String, pitch := 1.0) -> void:
	_sfx.stream = _sounds[id]
	_sfx.pitch_scale = pitch
	_sfx.play()


func _tune(id: String, pitch := 1.0) -> void:
	if _music.stream != _sounds[id] or not _music.playing:
		_music.stream = _sounds[id]
		_music.play()
	_music.pitch_scale = pitch


# --- waiting, talking, skipping --------------------------------------------------------------------------------

func _pace() -> float:
	return 20.0 if fast else 1.0


## The next frame. If the scene has been left meanwhile (the debug menu can jump away mid-sequence), the sequence
## stops here for good instead of running on outside the tree; it is freed with the scene.
func _frame() -> void:
	if is_inside_tree():
		await get_tree().process_frame
	if not is_inside_tree():
		await _never


func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds and not _skipping:
		await _frame()
		t += get_process_delta_time() * _pace()


func _fade(to: float, seconds: float) -> void:
	var from := _veil.color.a
	var t := 0.0
	while t < seconds:
		await _frame()
		t += get_process_delta_time() * _pace()
		_veil.color.a = lerpf(from, to, floorf(clampf(t / seconds, 0.0, 1.0) * 5.0) / 5.0)  # in steps, like the hardware
	_veil.color.a = to


## Says a conversation from lines/fakeout.txt: each line typed out with its blips. A press of `talk` finishes the line,
## the next one moves on. `on_line` is called with each line's number as it starts.
func _say(id: String, on_line := Callable()) -> void:
	var n := 0
	for line: Dictionary in DialogueBox.load_conversation(id, LINES):
		if _skipping:
			break
		if on_line.is_valid():
			on_line.call(n)
		n += 1
		var text: String = line.text
		var quiet: bool = line.speaker == ""
		if quiet:
			text = text.trim_prefix("(").trim_suffix(")")
		_box.visible = true
		_speaker.visible = not quiet
		_speaker.text = str(line.speaker).to_upper()
		_caption.text = text
		_caption.visible_ratio = 0.0
		var seconds := maxf(0.8, text.length() * 0.05)
		if not quiet:
			var v: Array = _look.voice
			var voice := RetroVoice.speak(text, v[0], v[1], v[2], v[3])
			_voice.stream = voice
			_voice.play()
			seconds = RetroVoice.duration(voice)
		_advance = false
		var t := 0.0
		while t < seconds and not _skipping and not _advance:
			await _frame()
			t += get_process_delta_time() * _pace()
			_caption.visible_ratio = clampf(t / (seconds * 0.9), 0.0, 1.0)
		if _advance:
			_voice.stop()
		_caption.visible_ratio = 1.0
		await _press_talk(1.2 if quiet else 0.8)
	_box.visible = false


## Waits for `talk` (or, on autoplay, `auto` seconds).
func _press_talk(auto: float) -> void:
	_advance = false
	var waited := 0.0
	while not _advance and not _skipping:
		await _frame()
		waited += get_process_delta_time() * _pace()
		if autoplay and waited > auto:
			break


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("talk") and not event.is_echo():
		_advance = true
	elif event is InputEventKey and event.is_action_pressed("ui_cancel"):  # Esc only: a stray B mustn't lose the joke
		_skipping = true
		_advance = true


# --- the show --------------------------------------------------------------------------------------------------

func _run() -> void:
	# The nine Pips and the sounds take a second or two to make, so they are made one a frame, behind the black. Not on a
	# thread: closing the scene or the game while it ran crashed or hung.
	for level: String in FakeoutSet.LEVELS.LEVELS:
		_set.build_level(level)
		await _frame()
	var makers := FakeoutSound.makers()
	for sound: String in makers:
		_sounds[sound] = (makers[sound] as Callable).call()
		await _frame()
	for part: Callable in [_recap, _title, _room1, _room2, _room3, _room4, _room5, _room6, _blow]:
		if not _skipping:
			await part.call()
	await _reboot()


## "Last time on Pip": a bad copy of the end of the first game. Pip runs for the door and it slams behind him.
func _recap() -> void:
	_set_look("recap")
	_set.room("ega")
	_set.wear("X3", 1.3)
	var d := _set.door(3.0, "GAME 2", Color("aa5500"))
	_set.pip.position = Vector3(-6.5, 0.0, 0.6)
	_set.pip.rotation.y = PI * 0.5
	_set.play("pip_run", 1.2)
	_tune("tune_mid", 1.15)
	_box.visible = true
	_speaker.visible = false
	_caption.text = "LAST TIME ON PIP..."
	_caption.visible_ratio = 1.0
	await _fade(0.0, 0.4)
	await _go_through(d, 5.2)
	_set.shut_door(d)
	_sound("slam")
	_set.shake(0.6)
	_music.stop()
	_box.visible = false
	await _wait(0.8)
	await _fade(1.0, 0.3)


## The boast. "Lighting! Backgrounds! ACTUAL SHADOWS!" each fall onto the stage as he says them.
func _title() -> void:
	_set_look("title")
	_set.title_stage()
	_set.wear("ORIG")
	_set.play("pip_idle")
	_tune("tune_good")
	await _fade(0.0, 0.4)
	_hint.text = "NOW IN MASSIVELY IMPROVED GRAPHICS"
	await _wait(1.0)
	await _say("fk_title", func(n: int) -> void:
		match n:
			1: _set.add_light()
			2: _set.add_backdrop()
			3: _set.add_shadow()
		if n in [1, 2, 3]:
			_sound("thud", 1.3 - n * 0.15)
			_set.shake(0.35))
	_hint.text = ""
	_sound("ding")
	await _fade(1.0, 0.3)


func _enter(look: String, room: String, level: String, tune: String, pitch: float) -> void:
	_set_look(look)
	_set.room(room)
	_set.wear(level, 1.0 if look == "room1" else 1.35)
	_set.play("pip_idle")
	_set.env.background_color = Color.BLACK
	_tune(tune, pitch)


## Room 1, "16-bit": every direction is left.
func _room1() -> void:
	_enter("room1", "lounge", "G1", "tune_mid", 0.95)
	var bad := _set.door(-_set.DOOR_X, "PIP 0.5", RED_DOOR)
	_set.door(_set.DOOR_X, "PIP 2", GREEN_DOOR)
	_music.stop()  # the tune gives up for a moment while he looks at himself
	await _fade(0.0, 0.3)
	await _say("fk_room1")
	_tune("tune_mid", 0.95)
	await _walk_wrong(bad, "fk_room1_wrong", "WALK TO THE PIP 2 DOOR")


## Room 2, EGA: the doors have swapped, and so has the only way he can walk.
func _room2() -> void:
	_enter("room2", "ega", "G2", "tune_mid", 0.85)
	_set.door(-_set.DOOR_X, "PIP 2", GREEN_DOOR)
	var bad := _set.door(_set.DOOR_X, "PIP 0.25", RED_DOOR)
	await _fade(0.0, 0.3)
	await _say("fk_room2")
	await _walk_wrong(bad, "fk_room2_wrong", "WALK TO THE PIP 2 DOOR")


## Room 3, handheld green: two right doors, until he gets to one.
func _room3() -> void:
	_enter("room3", "brick", "X1", "tune_mid", 0.72)
	var left := _set.door(-_set.DOOR_X, "PIP 2", GREEN_DOOR)
	var right := _set.door(_set.DOOR_X, "PIP 2", GREEN_DOOR)
	await _fade(0.0, 0.3)
	await _say("fk_room3")
	_hint.text = "PICK A DOOR. ANY DOOR."
	var way := await _first_push()
	var picked := left if way.x < 0.0 else right
	_hint.text = ""
	await _walk_to(picked.position.x * 0.55, 1.0)
	_set.play("pip_idle")
	_set.relabel(picked, "PIP 0.1")
	_sound("buzz", 1.4)
	await _wait(0.5)
	await _say("fk_room3_wrong")
	await _go_through(picked)
	await _fade(1.0, 0.2)


## Room 4, four colours and no textures: he won't move, so the door does.
func _room4() -> void:
	_enter("room4", "missing", "G3", "tune_bad", 1.0)
	var bad := _set.door(5.4, "PIP 0.01", Color("ff55ff"))
	await _fade(0.0, 0.2)
	await _say("fk_room4")
	await _wait(0.6)
	var hop := 0
	while bad.position.x > 0.2 and not _skipping:
		var to := maxf(bad.position.x - 1.35, 0.0)
		var tw := create_tween()
		tw.tween_property(bad, "position:x", to, 0.16 / _pace())
		await tw.finished
		_sound("thud", 1.0 + hop * 0.12)
		_set.shake(0.4)
		hop += 1
		_set.face(PI * 0.5 if bad.position.x > 0.5 else 0.0, 1.0)
		await _wait(0.34)
	await _say("fk_room4_wrong")
	_set.open_door(bad, 0.15)
	_sound("door")
	await _wait(0.25)
	# The door walks through him, for a change.
	var gulp := create_tween()
	gulp.tween_property(bad, "position:z", 1.6, 0.25 / _pace())
	await gulp.finished
	_set.pip.visible = false
	_set.shut_door(bad)
	_sound("slam")
	_set.shake(0.8)
	await _wait(0.5)
	await _fade(1.0, 0.15)


## Room 5, red and coming to bits: there isn't a door. There isn't a floor.
func _room5() -> void:
	_enter("room5", "void", "G4", "tune_bad", 0.7)
	await _fade(0.0, 0.15)
	await _say("fk_room5")
	_music.stop()
	await _wait(0.5)
	_sound("fall")
	_set.smudge.visible = false
	var drop := create_tween().set_parallel()
	drop.tween_property(_set.pip, "position:y", -7.0, 1.0 / _pace()).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	drop.tween_property(_set.pip, "rotation:y", 9.0, 1.0 / _pace())
	await _say("fk_room5_wrong")
	await _fade(1.0, 0.1)


## Room 6, one colour: fifteen blocks tall and talking like a modem. He goes from bad to worst as he lands.
func _room6() -> void:
	_enter("room6", "dead", "X2", "tune_bad", 0.4)
	_music.stop()
	_sound("modem")
	_set.pip.position.y = 6.0
	await _fade(0.0, 0.1)
	var land := create_tween()
	land.tween_property(_set.pip, "position:y", 0.0, 0.35 / _pace()).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await land.finished
	_set.wear("X4", 1.8)
	_set.shake(1.0)
	Feel.rumble(&"heavy")
	await _wait(1.4)
	await _say("fk_room6")
	await _fade(1.0, 0.3)


## Walks Pip to `bad` whichever way the player pushes, letting him complain once on the way.
func _walk_wrong(bad: Node3D, complaint: String, hint: String) -> void:
	_hint.text = hint
	await _first_push()
	_hint.text = ""
	var x := bad.position.x
	await _walk_to(x * 0.35, 1.0)
	_set.play("pip_idle")
	_set.face(0.0, 1.0)
	_sound("buzz", 1.6)
	await _say(complaint)
	# He leans the other way with everything he has. It doesn't help.
	while absf(_set.pip.position.x - x) > 0.15 and not _skipping:
		var pushing := autoplay or _push().length() > 0.2
		await _frame()
		var dt := get_process_delta_time() * _pace()
		if pushing:
			_set.pip.position.x = move_toward(_set.pip.position.x, x, WALK * dt)
			_set.face(-signf(x) * PI * 0.5, dt)  # facing where he wants to go, sliding where he doesn't
			_set.play("pip_run", 1.6)
		else:
			_set.play("pip_idle")
	await _go_through(bad)
	await _fade(1.0, 0.25)


func _push() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


## Waits until the player pushes any way at all, and says which.
func _first_push() -> Vector2:
	var waited := 0.0
	while not _skipping:
		var v := _push()
		if v.length() > 0.2:
			return v
		await _frame()
		waited += get_process_delta_time() * _pace()
		if autoplay and waited > 0.4:
			break
	return Vector2.RIGHT


func _walk_to(x: float, pace: float) -> void:
	var steps := 0.0
	while absf(_set.pip.position.x - x) > 0.05 and not _skipping:
		await _frame()
		var dt := get_process_delta_time() * _pace()
		var way := signf(x - _set.pip.position.x)
		_set.pip.position.x = move_toward(_set.pip.position.x, x, WALK * pace * dt)
		_set.face(way * PI * 0.5, dt)
		_set.play("pip_walk", 1.3 * pace)
		steps += dt
		if steps > 0.24:
			steps = 0.0
			_sound("step")


## Pip runs to `d` and in through it, the door swinging open as he comes.
func _go_through(d: Node3D, speed := WALK) -> void:
	var opened := false
	var from_z := _set.pip.position.z
	var reach := maxf(absf(d.position.x - _set.pip.position.x), 0.5)
	while _set.pip.position.z > d.position.z - 0.4 and not _skipping:
		await _frame()
		var dt := get_process_delta_time() * _pace()
		var gap := d.position.x - _set.pip.position.x
		_set.pip.position.x = move_toward(_set.pip.position.x, d.position.x, speed * dt)
		if absf(gap) < minf(1.2, reach):
			_set.pip.position.z = move_toward(_set.pip.position.z, d.position.z - 0.5, speed * 0.8 * dt)
			if not opened:
				opened = true
				_set.open_door(d)
				_sound("door")
		_set.face(PI if absf(gap) < 0.4 or from_z - _set.pip.position.z > 0.6 else signf(gap) * PI * 0.5, dt)
		_set.play("pip_run", 1.3)
	_set.pip.visible = false
	_set.smudge.visible = false


## The cartridge: hold `talk` to blow. Colour bleeds back into the picture as it fills; at BLOW_STALL it gives up and
## snaps back, and Pip has to help.
func _blow() -> void:
	_set_look("cart")
	_cart = _set.cartridge()
	_cart.add_child(CartridgeTilt.new())  # hears the board's tilt for as long as the cartridge is on screen
	_cart_tip = Vector2.ZERO
	_cart_t = 0.0
	_cart_shiver = 0.0
	_pose_cart(0.0)
	await _fade(0.0, 0.3)
	var pad := not Input.get_connected_joypads().is_empty()
	_hint.text = "HOLD %s AND BLOW" % GameSettings.binding_name(&"talk", pad).get_slice(" / ", 0).to_upper()
	_bar.visible = true
	_breath.stream = _sounds["breath"]
	_breath.play()
	var full := 0.0
	var puff := 0.0
	while full < BLOW_STALL and not _skipping:
		await _frame()
		var dt := get_process_delta_time() * _pace()
		var blowing := Input.is_action_pressed("talk") or autoplay
		full = clampf(full + (BLOW_FILL if blowing else -BLOW_DRAIN) * dt, 0.0, 1.0)
		_breath.volume_db = lerpf(_breath.volume_db, -4.0 if blowing else -60.0, minf(1.0, dt * (9.0 if blowing else 4.0)))
		_breath.pitch_scale = 0.8 + full * 0.7
		if blowing:
			puff -= dt
			if puff <= 0.0:
				puff = 0.09
				_set.dust(3)
			Feel.vibrate(0.15 + full * 0.3, 0.0, 0.1)
		_cart_shiver = full if blowing else 0.0
		_show_blow(full)
	_breath.stop()
	_cart_shiver = 0.0
	if _skipping:
		return
	# Nearly. The real colours hold for a breath, then it all goes green again.
	_sound("ding", 1.3)
	_hint.text = "!!!"
	await _wait(0.7)
	_sound("buzz", 0.8)
	_set.shake(0.7)
	_hint.text = ""
	for i in 6:
		_show_blow(BLOW_STALL * (1.0 - (i + 1) / 6.0))
		await _wait(0.06)
	_bar.visible = false
	await _say("fk_blow_stall")
	# Pip climbs up in front of it, turns his back, and helps.
	_set.pip.visible = true
	_set.pip.scale = Vector3.ONE * 0.8
	_set.pip.position = Vector3(-4.6, -1.75, 1.0)
	await _walk_to(-1.9, 1.1)
	_set.play("pip_idle")
	_set.pip.rotation.y = -PI * 0.5
	await _wait(0.6)


func _process(delta: float) -> void:
	if is_instance_valid(_cart):
		_pose_cart(delta * _pace())


## The on-screen cartridge follows the one in her hand: the board's tilt arrives as the left stick, so an ordinary
## stick or the arrow keys move it too. It can't spin, since the board only sends two directions of tilt.
func _pose_cart(dt: float) -> void:
	_cart_t += dt
	var lean := Input.get_vector("move_left", "move_right", "move_up", "move_down", 0.05)
	_cart_tip = _cart_tip.lerp(lean, minf(1.0, dt * 12.0))  # smooths the sensor's jitter
	_cart.rotation = CART_REST + Vector3(
			_cart_tip.y * CART_TIP + 0.08 * sin(_cart_t * 31.0) * _cart_shiver,
			sin(_cart_t * 1.3) * 0.12,
			-_cart_tip.x * CART_TIP)


func _show_blow(full: float) -> void:
	var lit := roundi(full * BLOW_BLOCKS)
	for i in BLOW_BLOCKS:
		(_bar.get_child(i) as ColorRect).color = Color("9aff6a") if i < lit else Color(0.1, 0.14, 0.12)
	_mat.set_shader_parameter("heal", full)


## The fart, the first smooth thing in the game: a proper soft cloud over all those pixels. Then the picture is frozen
## and peeled off with the real game behind it.
func _reboot() -> void:
	_box.visible = false
	_hint.text = ""
	_bar.visible = false
	_music.stop()
	_voice.stop()
	_breath.stop()
	if _skipping:
		_veil.color.a = 1.0
		finished.emit()
		if is_inside_tree() and not autoplay:
			ScreenChanger.go(next_scene, &"")
		return
	_set.anim.play("pip_fart")
	_set.anim.speed_scale = 1.0
	await _wait(0.35)
	_voice.stream = PipSounds.fart_stream()
	_voice.play()
	Feel.rumble(&"fart")
	_set.shake(1.0)
	var at := Vector2(0.42, 0.62)
	var cloud := _cloud(at * size)
	add_child(cloud)
	var heal := create_tween()
	heal.tween_method(func(v: float) -> void: _mat.set_shader_parameter("heal", v), 0.0, 1.0, 1.1 / _pace())
	_mat.set_shader_parameter("glitch", 0.0)
	await _wait(0.5)
	_set.wear("ORIG")  # it fixes him too
	_sound("ding", 1.5)
	_set.play("pip_idle")
	await _wait(0.9)
	_set.pip.rotation.y = 0.35
	await _say("fk_blow_fixed")
	finished.emit()
	if autoplay or not is_inside_tree():
		return
	await RenderingServer.frame_post_draw
	var still := ImageTexture.create_from_image(get_viewport().get_texture().get_image())
	var peel := FakeoutPeel.cover(get_tree(), still, at)
	peel.follow_on(next_scene)


## Soft green puffs from `at`, growing as they drift.
func _cloud(at: Vector2) -> CPUParticles2D:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.28), Color(1, 1, 1, 0)])
	grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	var dot := GradientTexture2D.new()
	dot.gradient = grad
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	dot.width = 256
	dot.height = 256
	var p := CPUParticles2D.new()
	p.texture = dot
	p.position = at
	p.amount = 60
	p.lifetime = 2.6
	p.one_shot = true
	p.explosiveness = 0.75
	p.direction = Vector2(1.0, -0.25)
	p.spread = 70.0
	p.gravity = Vector2(0.0, -40.0)
	p.initial_velocity_min = 90.0
	p.initial_velocity_max = 520.0
	p.damping_min = 120.0
	p.damping_max = 260.0
	p.scale_amount_min = 1.2
	p.scale_amount_max = 3.0
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.25))
	grow.add_point(Vector2(0.4, 1.0))
	grow.add_point(Vector2(1.0, 1.3))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(0.72, 0.95, 0.3, 0.9), Color(0.5, 0.8, 0.3, 0.7), Color(0.5, 0.75, 0.35, 0.0)])
	fade.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	p.color_ramp = fade
	return p
