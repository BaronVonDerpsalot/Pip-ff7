extends Node3D
## A test, not the game (THE-339): Pip's kart from the game's test drive (THE-336), shrunk to a toy and raced round the
## splat room's furniture. Everything to do with driving is in the kart's own metres, under one node scaled by `toy`.
##   -- --shots=<folder>   the bot drives a lap, with a picture every so often, then stops
##   -- --touch            shows the phone's buttons
##   -- --bot              the bot drives in place of the player
##   -- --laps             the bot drives the whole race with no pictures, as fast as it can, and prints how it went

enum State { COUNT, RACE, DONE }

const BACK := 3.7
const UP := 1.75
const SWING := 5.5
const FOV := 60.0
const FOV_FAST := 74.0
const FOV_BOOST := 84.0
const LINES := 1080

var course := KartCourse.new()
var body := KartBody.new()
var kart := KartModel.new()
var _toy := Node3D.new()
var _set := RaceSet.new()
var _k := 0.08                        ## one of the kart's metres, in the room's
var _splats := Splats.new()
var _camera := Camera3D.new()
var _state := State.COUNT
var _lap := 1
var _time := 0.0
var _lap_time := 0.0
var _laps: Array[float] = []
var _frames := PackedFloat32Array()
var _gone := 0.0
var _count := 3.6
var _said := 4
var _done_for := 0.0
var _steer := 0.0
var _cam_yaw := 0.0
var _cam_y := 0.0
var _fov := FOV
var _shake := 0.0
var _wrong := 0.0
var _say_left := 0.0
var _bot := false
var _held := false                    ## pictures are being taken: they move the clock
var _share := 1.0
var _sharp := 1.0
static var best := INF

var _touch := false
var _wheel_finger := -1
var _wheel_from := Vector2.ZERO
var _wheel := Vector2.ZERO
var _drift_finger := -1
var _tapped_boost := false

var _hud_lap: Label
var _hud_time: Label
var _hud_big: Label
var _hud_keys: Label
var _hud_rate: Label
var _tank: ColorRect
var _card: Label
var _buttons := {}
var _engine: AudioStreamPlayer
var _scrub: AudioStreamPlayer
var _cloud: CPUParticles3D
var _smoke: Array[CPUParticles3D] = []


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_touch = OS.has_feature("mobile") and Input.get_connected_joypads().is_empty() or OS.get_cmdline_user_args().has("--touch")
	_sharp = 0.5 if OS.has_feature("mobile") else 0.7
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color.BLACK
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.86, 0.9, 1.0)
	world.environment.ambient_light_energy = 0.55
	if RenderingServer.get_rendering_device() != null:
		world.compositor = GammaBlend.pair()
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-1.05, 0.7, 0)
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 0.8
	add_child(sun)
	add_child(_splats)
	_splats.open("smooth")
	_splats.near = 0.06
	add_child(_camera)
	_camera.near = 0.02
	_camera.far = 60.0
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://room/course.json"))
	_k = raw["toy"]
	course._build(raw)
	body.course = course              # and no `ground`: the lap's own heights, so the kart flies off the sill
	body.bumped.connect(_bumped)
	body.landed.connect(_landed)
	add_child(_toy)
	_toy.scale = Vector3.ONE * _k
	_toy.add_child(_set)
	_set.build(course, _floor)
	_toy.add_child(kart)
	_build_puffs()
	_build_hud()
	_build_sounds()
	get_viewport().size_changed.connect(_sharpen)
	_sharpen()
	begin()
	for arg in OS.get_cmdline_user_args():
		if arg == "--bot":
			_bot = true
		elif arg == "--laps":
			_dry_run()
		elif arg.begins_with("--shots="):
			_shots.call_deferred(arg.trim_prefix("--shots="))


## The room's floor, in the kart's metres.
func _floor(at: Vector2) -> float:
	return _splats.floor_at(at.x * _k, at.y * _k) / _k


func begin() -> void:
	body.place(course.start - 2.5)
	body.tank = 0.5
	body.bumps = 0
	_state = State.COUNT
	_lap = 1
	_time = 0.0
	_lap_time = 0.0
	_laps.clear()
	_frames.clear()
	_gone = -2.5
	_count = 3.6
	_said = 4
	_wrong = 0.0
	_steer = 0.0
	_cam_yaw = body.heading
	_cam_y = body.y
	_card.visible = false
	_hud_keys.modulate.a = 1.0
	kart.follow(body, 0.0, body.y, 0.0, 0.0)
	_film(0.0)


func _process(delta: float) -> void:
	if not _held:
		_tick(delta)
	_splats.follow(_camera)
	_dress(delta)


func _tick(delta: float) -> void:
	var hands := _hands()
	_steer = move_toward(_steer, hands["steer"], delta * 7.0)
	var left := minf(delta, 0.25)     # a long frame is driven in pieces
	match _state:
		State.COUNT:
			_countdown(delta)
		State.RACE:
			_frames.append(delta)
			if hands["fart"]:
				_fart()
			while left > 0.0 and _state == State.RACE:
				_drive(minf(left, 1.0 / 60.0), hands)
				left -= 1.0 / 60.0
		State.DONE:
			_done_for += delta
			hands = body.bot()
			_steer = hands["steer"]
			while left > 0.0:
				body.step(minf(left, 1.0 / 60.0), 0.55, hands["brake"], _steer, false)
				left -= 1.0 / 60.0
			if _done_for > 1.0 and Input.is_action_just_pressed(&"talk"):
				begin()
	var tilt := 0.12
	if not body.airborne:
		tilt = atan2(course.height(body.s + 0.7) - course.height(body.s - 0.7), 1.4)
		if tilt < -0.6:
			tilt = 0.12               # its nose is already over the edge
		if body.forward().dot(course.tangent(body.s)) < 0.0:
			tilt = -tilt
	kart.follow(body, _steer, course.height(body.s), tilt, delta)
	_film(delta)


## Touch goes by itself, so a thumb is free.
func _hands() -> Dictionary:
	if _bot:
		var b := body.bot()
		b["fart"] = body.boost <= 0.0 and body.tank > 0.6 and course.bend_ahead(body.s, 24.0) < 0.05
		return b
	var down := maxf(Input.get_action_strength(&"move_down"), _wheel.y)
	var go := maxf(float(Input.is_action_pressed(&"talk")), Input.get_action_strength(&"move_up"))
	if _touch and down < 0.6:
		go = 1.0
	var fart := Input.is_action_just_pressed(&"fart") or _tapped_boost
	_tapped_boost = false
	return {
		"go": go,
		"brake": down if down > 0.6 else 0.0,
		"steer": clampf(Input.get_axis(&"move_left", &"move_right") + _wheel.x, -1.0, 1.0),
		"drift": Input.is_action_pressed(&"battle_feed") or Input.is_action_pressed(&"run_toggle") or _drift_finger >= 0,
		"fart": fart,
	}


func _countdown(delta: float) -> void:
	_count -= delta
	var n := ceili(_count)
	if n < _said and n > 0:
		_said = n
		_say(str(n))
		_sound(_tone(440.0, 0.18), -8.0)
	if _count <= 0.0:
		_state = State.RACE
		_say("Go!")
		_sound(_tone(880.0, 0.5), -7.0)


func _drive(dt: float, hands: Dictionary) -> void:
	var before := body.s
	body.step(dt, hands["go"], hands["brake"], _steer, hands["drift"])
	_time += dt
	_lap_time += dt
	_gone += wrapf(body.s - before, -course.length * 0.5, course.length * 0.5)
	_say_left -= dt
	if _say_left <= 0.0:
		_hud_big.text = ""
	_wrong = _wrong + dt if body.forward().dot(course.tangent(body.s)) < -0.3 and body.speed > 1.0 else 0.0
	if _wrong > 1.0:
		_hud_big.text = "Wrong way"
	if _gone < course.length * _lap:
		return
	_laps.append(_lap_time)
	best = minf(best, _lap_time)
	_lap_time = 0.0
	if _lap >= course.laps:
		_finish()
		return
	_lap += 1
	_say("Last lap" if _lap == course.laps else "Lap %d" % _lap)
	_sound(_tone(660.0, 0.3), -9.0)


func _finish() -> void:
	_state = State.DONE
	_done_for = 0.0
	_hud_big.text = ""
	_card.visible = true
	_card.text = "%s in %s\n\n%s\n%s" % [course.title, clock(_time), _report(), "Tap the picture to race again" if _touch else "Space or A to race again"]
	print(_card.text)


func _report() -> String:
	var words := PackedStringArray()
	for l in _laps:
		words.append(clock(l))
	var text := "Laps: %s\nBest lap today: %s\nEdges hit: %d\n" % [", ".join(words), clock(best), body.bumps]
	if _frames.size() > 10:
		var sorted := _frames.duplicate()
		sorted.sort()
		var sum := 0.0
		for f in sorted:
			sum += f
		text += "Frames a second: %d on average, %d at its slowest (%d%% sharp)\n" % [roundi(sorted.size() / sum),
			roundi(1.0 / sorted[int(sorted.size() * 0.99)]), roundi(_sharp * 100.0)]
	return text


static func clock(seconds: float) -> String:
	return "%d:%05.2f" % [int(seconds / 60.0), fmod(seconds, 60.0)] if seconds < 3600.0 else "none"


func _say(words: String) -> void:
	_hud_big.text = words
	_say_left = 1.3


func _fart() -> void:
	if not body.fart():
		if body.boost <= 0.0:
			_sound(_tone(120.0, 0.12), -10.0)
		return
	_sound(load("res://pip/fart_%d.ogg" % randi_range(1, 5)), -3.0, randf_range(0.92, 1.1))
	_cloud.restart()
	_cloud.emitting = true


func _bumped(hard: float) -> void:
	kart.thump(hard)
	_shake = maxf(_shake, hard * 0.2)
	_sound(_tone(95.0, 0.16), linear_to_db(clampf(hard, 0.1, 1.0)) - 3.0)
	if _touch:
		Input.vibrate_handheld(int(20 + 40 * hard))


func _landed(fall: float) -> void:
	kart.thump(clampf(fall / 8.0, 0.2, 1.0))
	_shake = maxf(_shake, 0.1)
	_sound(_tone(80.0, 0.14), -6.0)
	if _touch:
		Input.vibrate_handheld(35)


## Behind the way it's going, swinging round late so a drift shows its side, and never outside the lap's edges, so it
## can't end up in a chair leg.
func _film(delta: float) -> void:
	var want := lerp_angle(body.slide, body.heading, 0.55) if body.speed > 1.0 else body.heading
	_cam_yaw = lerp_angle(_cam_yaw, want, 1.0 - exp(-SWING * delta))
	var back := Vector2(sin(_cam_yaw), cos(_cam_yaw))
	var quick := clampf(body.speed / KartBody.TOP, 0.0, 1.0)
	_fov = lerpf(_fov, FOV_BOOST if body.boost > 0.0 else lerpf(FOV, FOV_FAST, quick * quick), 1.0 - exp(-5.0 * delta)) if delta > 0.0 else FOV
	_shake = maxf(_shake - delta * 0.6, 0.0)
	var jolt := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake
	_cam_y = lerpf(_cam_y, body.y, 1.0 - exp(-9.0 * delta))
	var at := body.pos - back * BACK
	var on := course.locate(at, body.s)
	var room := maxf(course.half_width(on.x) - 0.15, 0.0)
	at -= course.right(on.x) * (on.y - clampf(on.y, -room, room))
	var high := maxf(_cam_y + UP, course.height(on.x) + 0.7)
	var look := body.pos + back * 3.2
	_camera.fov = _fov
	_camera.look_at_from_position((Vector3(at.x, high, at.y) + jolt) * _k, (Vector3(look.x, _cam_y + 0.7, look.y) + jolt) * _k)


func _dress(delta: float) -> void:
	var under := course.height(body.s)
	var boards := _set.boarded(course, body.s)
	kart._shadow.visible = boards     # the splats draw their own shadow, but not on a board
	_splats.shadow(Vector3(body.pos.x, under, body.pos.y) * _k, 1.05 * _k, 0.0 if boards else 0.55 * clampf(1.0 - (body.y - under) * 0.3, 0.0, 1.0))
	_hud_lap.text = "Lap %d of %d" % [_lap, course.laps]
	_hud_time.text = clock(_time) + ("\nBest lap " + clock(best) if best < INF else "")
	_hud_rate.text = "%d frames a second" % roundi(Engine.get_frames_per_second())
	_tank.size.x = 396.0 * body.tank
	_tank.color = Color(0.62, 0.85, 0.3) if body.tank >= KartBody.BOOST_COST else Color(0.55, 0.5, 0.4)
	if _state == State.RACE and _time > 9.0:
		_hud_keys.modulate.a = move_toward(_hud_keys.modulate.a, 0.0, delta)
	var sliding := body.drift != 0 and _state == State.RACE
	for p in _smoke:
		p.emitting = sliding
	var quick := absf(body.speed) / KartBody.TOP
	_engine.pitch_scale = 0.9 + quick * 1.5 + 0.06 * sin(Time.get_ticks_msec() * 0.013)   # a small engine
	_engine.volume_db = lerpf(-22.0, -14.0, clampf(quick, 0.0, 1.0))
	_scrub.volume_db = move_toward(_scrub.volume_db, -15.0 if sliding else -60.0, delta * 180.0)


func _build_puffs() -> void:
	_cloud = _puff(Color(0.62, 0.78, 0.25, 0.7), 48, 0.9, 0.26)
	_cloud.one_shot = true
	_cloud.explosiveness = 0.2
	_cloud.position = Vector3(0, 0.45, -0.85)
	kart.add_child(_cloud)
	for side: float in [-1.0, 1.0]:
		var p := _puff(Color(0.93, 0.9, 0.84, 0.6), 14, 0.45, 0.16)
		p.position = Vector3(side * 0.48, 0.1, -0.6)
		kart.add_child(p)
		_smoke.append(p)


func _puff(colour: Color, amount: int, life: float, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var ball := SphereMesh.new()
	ball.radius = size * _k          # loose particles don't take the toy node's scale
	ball.height = size * 2.0 * _k
	ball.radial_segments = 12
	ball.rings = 6
	var m := KartModel.paint(colour)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.render_priority = 5             # over the splats
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA   # the camera drives through it
	m.distance_fade_min_distance = 1.6 * _k
	m.distance_fade_max_distance = 3.2 * _k
	ball.material = m
	p.mesh = ball
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	p.local_coords = false
	p.direction = Vector3(0, 0.3, -1)
	p.spread = 28.0
	p.initial_velocity_min = 0.6 * _k
	p.initial_velocity_max = 2.2 * _k
	p.gravity = Vector3(0, 0.8 * _k, 0)
	var fade := Curve.new()
	fade.add_point(Vector2(0, 0.35))
	fade.add_point(Vector2(0.3, 1.0))
	fade.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = fade
	return p


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var hud := Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)
	_hud_lap = _label(hud, 54, Control.PRESET_TOP_LEFT, Rect2(60, 36, 500, 70), HORIZONTAL_ALIGNMENT_LEFT)
	_hud_time = _label(hud, 40, Control.PRESET_TOP_LEFT, Rect2(60, 104, 500, 120), HORIZONTAL_ALIGNMENT_LEFT)
	_hud_rate = _label(hud, 26, Control.PRESET_TOP_LEFT, Rect2(60, 214, 500, 40), HORIZONTAL_ALIGNMENT_LEFT)
	_hud_big = _label(hud, 140, Control.PRESET_CENTER, Rect2(-600, -250, 1200, 200))
	_hud_keys = _label(hud, 34, Control.PRESET_CENTER_BOTTOM, Rect2(-600, -230, 1200, 110))
	_hud_keys.text = "It goes by itself. Slide your left thumb to steer, pull it back to brake.\nHold Drift round a bend to fill the tank, tap Boost to spend it." if _touch \
			else "Up to go, left and right to steer, down to brake.\nHold Shift round a bend to drift and fill the tank. %s spends it." % _key(&"fart")
	_card = _label(hud, 36, Control.PRESET_CENTER, Rect2(-520, -290, 1040, 560))
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.07, 0.06, 0.12, 0.8)
	plate.set_content_margin_all(36)
	_card.add_theme_stylebox_override("normal", plate)
	var back := ColorRect.new()
	back.color = Color(0, 0, 0, 0.45)
	_put(hud, back, Control.PRESET_CENTER_BOTTOM, Rect2(-200, -96, 400, 34))
	_tank = ColorRect.new()
	_tank.position = Vector2(2, 2)
	_tank.size = Vector2(0, 30)
	back.add_child(_tank)
	if _touch:
		for zone: Array in [["Boost", Rect2(-330, -560, 270, 230), Color(0.62, 0.85, 0.3, 0.3)], ["Drift", Rect2(-330, -300, 270, 240), Color(1, 1, 1, 0.2)]]:
			var pad := _label(hud, 40, Control.PRESET_BOTTOM_RIGHT, zone[1])
			pad.text = zone[0]
			pad.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			var box := StyleBoxFlat.new()
			box.bg_color = zone[2]
			box.set_corner_radius_all(40)
			pad.add_theme_stylebox_override("normal", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_put(hud, row, Control.PRESET_TOP_RIGHT, Rect2(-1010, 30, 960, 62))
	row.alignment = BoxContainer.ALIGNMENT_END
	for b: Array in [["share", _next_share], ["sharp", _next_sharp], ["again", begin], ["walk", _walk]]:
		var button := Button.new()
		button.custom_minimum_size = Vector2(200, 62)
		button.add_theme_font_size_override("font_size", 24)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(b[1])
		row.add_child(button)
		_buttons[b[0]] = button
	_name_buttons()
	var credit := _label(hud, 16, Control.PRESET_BOTTOM_LEFT, Rect2(48, -34, 900, 24), HORIZONTAL_ALIGNMENT_LEFT)
	credit.text = "Room: SA3D_R&D_XP47 by Stephane Agullo (sa3d.fr), CC BY 4.0"
	credit.modulate.a = 0.6


func _key(action: StringName) -> String:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			return OS.get_keycode_string((e as InputEventKey).physical_keycode)
	return "B"


func _put(parent: Control, c: Control, preset: Control.LayoutPreset, rect: Rect2) -> void:
	parent.add_child(c)
	c.set_anchors_preset(preset)
	c.offset_left = rect.position.x
	c.offset_top = rect.position.y
	c.offset_right = rect.end.x
	c.offset_bottom = rect.end.y


func _label(parent: Control, size: int, preset: Control.LayoutPreset, rect: Rect2, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(1.0, 0.97, 0.9))
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.05, 0.9))
	l.add_theme_constant_override("outline_size", maxi(6, size / 6))
	_put(parent, l, preset, rect)
	return l


func _name_buttons() -> void:
	(_buttons["share"] as Button).text = "Splats: %s" % {1.0: "all", 0.5: "half", 0.25: "a quarter"}[_share]
	(_buttons["sharp"] as Button).text = "Sharpness: %d%%" % roundi(_sharp * 100.0)
	(_buttons["again"] as Button).text = "Start again"
	(_buttons["walk"] as Button).text = "Walk instead"


func _next_share() -> void:
	_share = {1.0: 0.5, 0.5: 0.25, 0.25: 1.0}[_share]
	_splats.share = _share
	_name_buttons()


func _next_sharp() -> void:
	_sharp = {1.0: 0.7, 0.7: 0.5, 0.5: 0.35, 0.35: 1.0}[_sharp]
	_sharpen()
	_name_buttons()


func _sharpen() -> void:
	get_viewport().scaling_3d_scale = clampf(minf(1.0, LINES / float(get_window().size.y)) * _sharp, 0.25, 1.0)


func _walk() -> void:
	get_tree().change_scene_to_file("res://room.tscn")


## Left half: a wheel wherever the thumb lands. Right side: Boost above, Drift below.
func _unhandled_input(event: InputEvent) -> void:
	if not _touch:
		return
	var all := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if not touch.pressed:
			if touch.index == _wheel_finger:
				_wheel_finger = -1
				_wheel = Vector2.ZERO
			if touch.index == _drift_finger:
				_drift_finger = -1
		elif _state == State.DONE:
			if _done_for > 1.2:
				begin()
		elif touch.position.x < all.x * 0.5:
			if _wheel_finger < 0:
				_wheel_finger = touch.index
				_wheel_from = touch.position
		elif touch.position.x > all.x - 480.0:
			if touch.position.y > all.y - 315.0:
				_drift_finger = touch.index
			elif touch.position.y > all.y - 640.0:
				_tapped_boost = true
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == _wheel_finger:
		_wheel = (((event as InputEventScreenDrag).position - _wheel_from) / 120.0).clamp(-Vector2.ONE, Vector2.ONE)


func _build_sounds() -> void:
	# as the test drive's: a soft thump sixteen times a second for the engine, whole cycles so it loops clean
	var beat := PackedFloat32Array()
	for i in 11025:
		var k := fmod(i / 11025.0 * 8.0, 1.0)
		beat.append(sin(TAU * 88.0 * i / 22050.0) * exp(-k * 4.0) * 0.8 + sin(TAU * 176.0 * i / 22050.0) * exp(-k * 7.0) * 0.3)
	_engine = _loop(beat)
	var rub := PackedFloat32Array()
	var last := 0.0
	for i in 11025:
		last = lerpf(last, randf_range(-1.0, 1.0), 0.3)
		rub.append(last)
	_scrub = _loop(rub)
	_scrub.volume_db = -60.0


func _loop(wave: PackedFloat32Array) -> AudioStreamPlayer:
	var wav := _wav(wave)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = wave.size()
	var player := AudioStreamPlayer.new()
	player.stream = wav
	add_child(player)
	player.play()
	return player


func _tone(hz: float, seconds: float) -> AudioStreamWAV:
	var wave := PackedFloat32Array()
	var n := int(22050 * seconds)
	for i in n:
		var k := 1.0 - float(i) / n
		wave.append(sin(TAU * hz * i / 22050.0) * k * k * 0.5)
	return _wav(wave)


func _wav(wave: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(wave.size() * 2)
	for i in wave.size():
		data.encode_s16(i * 2, int(clampf(wave[i], -1.0, 1.0) * 28000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	wav.data = data
	return wav


func _sound(stream: AudioStream, volume_db: float, pitch := 1.0) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


## The bot's whole race with the clock run by hand.
func _dry_run() -> void:
	_bot = true
	_held = true
	var air := 0
	var where := {}
	body.bumped.connect(func(_h: float) -> void: where[roundi(body.s)] = true)
	while _state != State.DONE:
		_tick(1.0 / 60.0)
		air += int(body.airborne)
		if _time > 200.0:
			print("stuck at ", body.s)
			break
	_frames.clear()
	print("in the air for %.1f s, hit the edges at %s of %d" % [air / 60.0, where.keys(), roundi(course.length)])
	get_tree().quit()


## One picture each time the kart reaches a place on the lap.
func _shots(folder: String) -> void:
	_bot = true
	_held = true
	_count = 0.0
	_sharp = 1.0
	_sharpen()
	var from := 0
	var to := 99
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--from="):
			from = int(arg.trim_prefix("--from="))
			to = from + (1 if OS.get_cmdline_user_args().has("--one") else 5)
	for shot in range(0, mini(to, 15)):
		while _gone < course.length * shot / 15.0:
			_tick(1.0 / 60.0)
		if shot < from:
			continue
		for i in 5:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(folder.path_join("%02d.jpg" % shot), 0.9)
	get_tree().quit()
