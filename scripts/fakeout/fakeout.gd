class_name Fakeout
extends Control
## The game's opening (THE-88): a fourth-wall fakeout. A very bad 8-bit "last time on Pip", a boastful title,
## then Pip in a room that looks worse than it should, two doors with the controls rigged so every direction
## walks him to the wrong one, three rooms each crunchier than the last (16-bit, 8-bit, 4-bit mono with a modem
## voice), a cartridge to blow on (a held `talk`; the phone-mic cartridge comes later), a fart that fixes it, and a
## CRT power-on into the real game. Backgrounds are placeholders (assets/prologue/fakeout_room.jpg); the user
## brings the art. Lines: lines/fakeout.txt. Esc skips it. Probes drive it through `fast` and `autoplay`.
##
## The picture is drawn at 1920x1080 inside a SubViewport rendered at a low resolution and shown through
## retro.gdshader, so "fewer bits" is a smaller picture and fewer colours, not a filter on a sharp one.

const VIEW := Vector2(1920, 1080)
const LINES := "res://lines/fakeout.txt"
const FRAMES := preload("res://assets/pip/pip_frames.tres")
const ROOM := preload("res://assets/prologue/fakeout_room.jpg")
## What the reboot opens onto: the first marsh screen's own painting, so the hand-off has no visible cut.
const FIRST_LAND := preload("res://assets/screens/m1_arrival_morning_01/m1_arrival_morning_01_bg.jpg")
const FART := preload("res://assets/pip/fart.wav")
const SHADER := preload("res://scripts/fakeout/retro.gdshader")
const FLOOR_Y := 800.0
## Look of each stage: picture size, colour steps, mono, glitch, scanlines.
const STAGES := [
	{"size": Vector2i(160, 90), "levels": 3.0, "mono": 0.0, "glitch": 0.0, "scan": 0.0},   # 0 recap: awful 8-bit
	{"size": Vector2i(320, 180), "levels": 16.0, "mono": 0.0, "glitch": 0.0, "scan": 0.0},  # 1 "16-bit"
	{"size": Vector2i(160, 90), "levels": 5.0, "mono": 0.0, "glitch": 0.12, "scan": 0.3},  # 2 8-bit
	{"size": Vector2i(120, 68), "levels": 3.0, "mono": 1.0, "glitch": 0.5, "scan": 0.6},    # 3 4-bit mono
]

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
var _world: Node2D
var _pip: AnimatedSprite2D
var _caption: Label
var _speaker: Label
var _voice: AudioStreamPlayer
var _sfx: AudioStreamPlayer
var _hint: Label
var _meter: ProgressBar
var _doors: Array[Control] = []
var _advance := false
var _skipping := false
var _stage := 0
var _wrong_door_x := 0.0


func _ready() -> void:
	if Release.start_scene() != "":
		next_scene = Release.start_scene()  # the build's own first screen
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	_run()


func _build() -> void:
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(black)
	_vp = SubViewport.new()
	_vp.size_2d_override = Vector2i(VIEW)
	_vp.size_2d_override_stretch = true
	_vp.disable_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_world = Node2D.new()
	_vp.add_child(_world)
	_view = TextureRect.new()
	_view.texture = _vp.get_texture()
	_view.stretch_mode = TextureRect.STRETCH_SCALE
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_view.material = _mat
	add_child(_view)
	_set_stage(0)

	var box := PanelContainer.new()
	box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	box.offset_top = -230.0
	box.offset_left = 120.0
	box.offset_right = -120.0
	box.offset_bottom = -40.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.08, 0.82)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(22)
	box.add_theme_stylebox_override("panel", style)
	add_child(box)
	var col := VBoxContainer.new()
	box.add_child(col)
	_speaker = Label.new()
	_speaker.add_theme_font_size_override("font_size", 30)
	_speaker.add_theme_color_override("font_color", Color(0.95, 0.8, 0.5))
	col.add_child(_speaker)
	_caption = Label.new()
	_caption.add_theme_font_size_override("font_size", 44)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.custom_minimum_size = Vector2(VIEW.x - 320.0, 0)
	col.add_child(_caption)
	box.visible = false
	box.name = "CaptionBox"

	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 40)
	_hint.add_theme_color_override("font_color", Color(1, 1, 0.8))
	_hint.add_theme_color_override("font_outline_color", Color.BLACK)
	_hint.add_theme_constant_override("outline_size", 8)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_hint.offset_top = 40.0
	add_child(_hint)
	_meter = ProgressBar.new()
	_meter.custom_minimum_size = Vector2(720, 44)
	_meter.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_meter.offset_left = -360.0
	_meter.offset_right = 360.0
	_meter.offset_top = 110.0
	_meter.offset_bottom = 154.0
	_meter.max_value = 1.0
	_meter.show_percentage = false
	_meter.visible = false
	add_child(_meter)
	_voice = AudioStreamPlayer.new()
	add_child(_voice)
	_sfx = AudioStreamPlayer.new()
	add_child(_sfx)


func _set_stage(i: int) -> void:
	_stage = i
	var s: Dictionary = STAGES[i]
	_vp.size = s.size
	_mat.set_shader_parameter("levels", s.levels)
	_mat.set_shader_parameter("mono", s.mono)
	_mat.set_shader_parameter("glitch", s.glitch)
	_mat.set_shader_parameter("scan", s.scan)


func _clear_world() -> void:
	for c in _world.get_children():
		c.free()
	_doors.clear()
	_pip = null


func _rect(parent: Node, pos: Vector2, size: Vector2, colour: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = size
	r.color = colour
	parent.add_child(r)
	return r


func _text(parent: Node, text: String, pos: Vector2, size: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	parent.add_child(l)
	return l


func _add_pip(at: Vector2) -> void:
	_pip = AnimatedSprite2D.new()
	_pip.sprite_frames = FRAMES
	_pip.offset = Vector2(0, -150)
	_pip.position = at
	_pip.scale = Vector2(1.1, 1.1)
	_pip.play(&"idle_down")
	_world.add_child(_pip)


func _door(x: float, label: String, colour: Color) -> Control:
	var d := Control.new()
	d.position = Vector2(x - 130.0, FLOOR_Y - 430.0)
	_world.add_child(d)
	_rect(d, Vector2.ZERO, Vector2(260, 430), colour.darkened(0.45))
	_rect(d, Vector2(18, 18), Vector2(224, 394), colour)
	_rect(d, Vector2(190, 220), Vector2(22, 22), Color(0.95, 0.85, 0.3))
	_text(d, label, Vector2(24, 40), 54, Color.WHITE)
	_doors.append(d)
	return d


## A room: the placeholder painting, the floor, a wrong door on the left and the PIP 2 door on the right.
func _room(wrong_label: String) -> void:
	_clear_world()
	var bg := TextureRect.new()
	bg.texture = ROOM
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.size = VIEW
	_world.add_child(bg)
	_wrong_door_x = 330.0
	_door(_wrong_door_x, wrong_label, Color(0.75, 0.25, 0.25))
	_door(1590.0, "PIP 2", Color(0.3, 0.7, 0.4))
	_add_pip(Vector2(960, FLOOR_Y + 120.0))


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds * (0.05 if fast else 1.0)).timeout


## Says a conversation from lines/fakeout.txt: each line typed out with its blips, then a press of `talk`.
func _say(id: String) -> void:
	var box := get_node("CaptionBox") as Control
	box.visible = true
	for line: Dictionary in DialogueBox.load_conversation(id, LINES):
		if _skipping:
			break
		var text: String = line.text
		var narration: bool = line.speaker == ""
		_speaker.text = "" if narration else str(line.speaker)
		_caption.text = text
		_caption.visible_ratio = 0.0
		var seconds := 0.0
		if not narration:
			var voice := _make_voice(text)
			_voice.stream = voice
			_voice.play()
			seconds = RetroVoice.duration(voice)
		else:
			seconds = maxf(1.2, text.length() * 0.05)
		var t := 0.0
		while t < seconds and not _skipping:
			t += get_process_delta_time() * (20.0 if fast else 1.0)
			_caption.visible_ratio = clampf(t / maxf(seconds * 0.85, 0.1), 0.0, 1.0)
			await get_tree().process_frame
		_caption.visible_ratio = 1.0
		await _press_talk(1.2 if narration else 0.8)
	box.visible = false


func _make_voice(text: String) -> AudioStreamWAV:
	match _stage:
		0, 1:
			return RetroVoice.speak(text, 22050, 6, 330.0)
		2:
			return RetroVoice.speak(text, 11025, 4, 300.0, 0.25)
		_:
			return RetroVoice.speak(text, 4000, 3, 280.0, 0.9)


## Waits for `talk` (or, on autoplay, `auto` seconds).
func _press_talk(auto: float) -> void:
	_advance = false
	var waited := 0.0
	while not _advance and not _skipping:
		await get_tree().process_frame
		waited += get_process_delta_time()
		if autoplay and waited > auto * (0.05 if fast else 1.0):
			break


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("talk") and not event.is_echo():
		_advance = true
	elif event.is_action_pressed("ui_cancel"):
		_skipping = true
		_advance = true


func _fade_veil(to: float, seconds: float) -> void:
	var veil := get_node_or_null("Veil") as ColorRect
	if veil == null:
		veil = ColorRect.new()
		veil.name = "Veil"
		veil.color = Color(0, 0, 0, 0)
		veil.set_anchors_preset(Control.PRESET_FULL_RECT)
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(veil)
	var tw := create_tween()
	tw.tween_property(veil, "color:a", to, seconds * (0.05 if fast else 1.0))
	await tw.finished


func _run() -> void:
	await _recap()
	await _title()
	await _doors_room(1, "PIP 0.5", "fk_room1", "fk_room1_wrong")
	await _doors_room(2, "PIP 0.25", "fk_room2", "fk_room2_wrong")
	await _last_room()
	await _blow()
	await _reboot()


## The simulated terrible 8-bit game: a flat room, a blob of a Pip, a door that slams.
func _recap() -> void:
	_set_stage(0)
	_clear_world()
	_rect(_world, Vector2.ZERO, VIEW, Color(0.1, 0.1, 0.45))
	_rect(_world, Vector2(0, FLOOR_Y), Vector2(VIEW.x, VIEW.y - FLOOR_Y), Color(0.2, 0.55, 0.2))
	var door := _door(1500.0, "", Color(0.8, 0.5, 0.2))
	_add_pip(Vector2(300, FLOOR_Y + 120.0))
	_pip.play(&"run_right")
	_mat.set_shader_parameter("glitch", 0.25)
	var box := get_node("CaptionBox") as Control
	box.visible = true
	_speaker.text = ""
	_caption.text = "LAST TIME ON PIP..."
	_caption.visible_ratio = 1.0
	var tw := create_tween()
	tw.tween_property(_pip, "position:x", 1470.0, 3.0 * (0.05 if fast else 1.0))
	await tw.finished
	_pip.visible = false
	door.get_child(1).modulate = Color(0.2, 0.2, 0.2)  # the door slams
	_caption.text = "GAME 2."
	await _wait(1.0)
	box.visible = false


func _title() -> void:
	if _skipping:
		return
	_set_stage(1)
	_clear_world()
	_rect(_world, Vector2.ZERO, VIEW, Color(0.08, 0.1, 0.3))
	var big := _text(_world, "PIP 2", Vector2(560, 250), 360, Color(1.0, 0.9, 0.3))
	big.add_theme_color_override("font_outline_color", Color(0.8, 0.2, 0.1))
	big.add_theme_constant_override("outline_size", 24)
	_text(_world, "NOW IN MASSIVELY IMPROVED GRAPHICS", Vector2(260, 640), 68, Color.WHITE)
	await _wait(1.0)
	await _say("fk_title")


## One room: Pip talks, then walks (any direction) to the wrong door, complains, and goes through it.
func _doors_room(stage: int, wrong_label: String, before: String, wrong: String) -> void:
	if _skipping:
		return
	await _fade_veil(1.0, 0.4)
	_set_stage(stage)
	_room(wrong_label)
	await _fade_veil(0.0, 0.4)
	await _say(before)
	_hint.text = "Walk to the PIP 2 door  →"
	var complained := false
	var waited := 0.0
	while absf(_pip.position.x - _wrong_door_x) > 90.0 and not _skipping:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		waited += dt
		var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if autoplay and waited > 0.4 * (0.05 if fast else 1.0):
			v = Vector2.RIGHT  # the player "presses right" and goes left anyway
		if v.length() > 0.2:
			var dir := signf(_wrong_door_x - _pip.position.x)
			_pip.position.x += dir * 420.0 * dt * (8.0 if fast else 1.0)
			_pip.flip_h = dir < 0.0
			_pip.play(&"run_right")
			if not complained:
				complained = true
				_hint.text = ""
				await _say(wrong)
		else:
			_pip.play(&"idle_down")
	_hint.text = ""


func _last_room() -> void:
	if _skipping:
		return
	await _fade_veil(1.0, 0.4)
	_set_stage(3)
	_room("")
	for d in _doors:
		d.visible = false
	_sfx.stream = RetroVoice.modem(2.6)
	_sfx.play()
	await _fade_veil(0.0, 0.4)
	await _say("fk_room3")


## The cartridge and the blow: hold `talk`; it climbs to 70 per cent and stalls, Pip farts, it fills.
func _blow() -> void:
	if _skipping:
		return
	_clear_world()
	_rect(_world, Vector2.ZERO, VIEW, Color(0.02, 0.1, 0.05))
	var cart := Control.new()
	cart.position = Vector2(660, 240)
	_world.add_child(cart)
	_rect(cart, Vector2.ZERO, Vector2(600, 520), Color(0.45, 0.45, 0.5))
	_rect(cart, Vector2(60, 60), Vector2(480, 300), Color(0.75, 0.75, 0.8))
	_text(cart, "PIP 2", Vector2(150, 130), 150, Color(0.15, 0.15, 0.3))
	_rect(cart, Vector2(80, 440), Vector2(440, 50), Color(0.15, 0.15, 0.15))
	_hint.text = "BLOW  (hold talk)"
	_meter.value = 0.0
	_meter.visible = true
	var stalled := false
	while _meter.value < 1.0 and not _skipping:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		var blowing := Input.is_action_pressed("talk") or autoplay
		if not stalled:
			_meter.value += (0.35 if blowing else -0.2) * dt * (8.0 if fast else 1.0)
			_meter.value = maxf(_meter.value, 0.0)
			if _meter.value >= 0.7:
				stalled = true
				_hint.text = ""
				await _say("fk_blow_stall")
				_sfx.stream = FART
				_sfx.play()
				await _wait(0.8)
				_meter.value = 1.0
	_meter.visible = false
	_hint.text = ""
	await _say("fk_blow_fixed")


## The CRT comes on: the picture opens from a line and the crunch is lifted step by step to the full picture.
func _reboot() -> void:
	_sfx.stop()
	_voice.stop()
	var box := get_node("CaptionBox") as Control
	box.visible = false
	_mat.set_shader_parameter("open", 0.0)
	_mat.set_shader_parameter("glitch", 0.0)
	_mat.set_shader_parameter("mono", 0.0)
	_mat.set_shader_parameter("scan", 0.0)
	_mat.set_shader_parameter("levels", 256.0)
	_vp.size = Vector2i(1920, 1080)
	_clear_world()
	var bg := TextureRect.new()
	bg.texture = FIRST_LAND
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.size = VIEW
	_world.add_child(bg)
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: _mat.set_shader_parameter("open", v), 0.0, 1.0, 1.4 * (0.05 if fast else 1.0))
	await tw.finished
	await _wait(0.6)
	await _fade_veil(1.0, 0.6)
	finished.emit()
	if is_inside_tree() and not autoplay:
		ScreenChanger.go(next_scene, &"")
