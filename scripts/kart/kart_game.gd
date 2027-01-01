class_name KartGame
extends Minigame3D
## The kart test drive (THE-336): three laps alone against the clock on one circuit. It is here to answer whether driving
## feels good and whether the frame rate holds, so the card at the end says how the laps went and how the frames did.
## The game's space is the world's. Driving is KartBody, the lap is KartCourse, what stands round it is KartSet.

enum State { COUNT, RACE, DONE }

const COUNT_SECONDS := 3.0
const CARD_GUARD := 1.2
## The chase camera: metres behind and above, how fast it swings round, and its field of view at rest, flat out and farting.
const BACK := 3.9
const UP := 2.0
const SWING := 5.5
const FOV := 60.0
const FOV_FAST := 74.0
const FOV_BOOST := 84.0
const WRONG_WAY_AFTER := 1.0

## Set before `enter`.
var course_id := "grey_lap"
var ground := Callable()
var autopilot := false
const TOOTS := 6             ## how many of the shortest takes the drift hop picks from
const MUG := 240.0          ## the side of his picture by the tank, and where it sits
const MUG_AT := Vector2(500.0, 800.0)
var drifts := true          ## off where nobody has taught him the hop and the drift yet
var farts := true           ## off where nobody has fitted the engine for them yet (The Divide, before Tad's seat)

var course: KartCourse
var body := KartBody.new()
var kart := KartModel.new()
var state := State.COUNT
var lap := 1
var time := 0.0
var lap_time := 0.0
var lap_times: Array[float] = []
var frames := PackedFloat32Array()    ## every frame of the race, in seconds
var draws := 0                        ## the most draw calls in one frame
var _gone := 0.0                      ## metres round since the lights, + the right way
var _count := COUNT_SECONDS + 0.6
var _done_for := 0.0
var _steer := 0.0
var _cam_yaw := 0.0
var _cam_at := Vector3.ZERO
var _cam_look := Vector3.ZERO
var _fov := FOV
var _shake := 0.0
var _wrong := 0.0
var _say_left := 0.0
var _go_after := 0
var _touch := false
var _touch_names := {}

var _stage: KartSet
var _hud: Control
var _hud_lap: Label
var _hud_time: Label
var _hud_speed: Label
var _hud_big: Label
var _hud_keys: Label
var _tank_fill: ColorRect
var _wind_fill: ColorRect
var _wind_word: Label
var _mug: TextureRect          ## his face while he holds one in: the camera only ever sees the back of his head
var _portrait: PipPortrait
var _card: Control
var _card_title: Label
var _card_body: Label
var _card_keys: Label
var _engine: AudioStreamPlayer
var _scrub: AudioStreamPlayer
var _cloud: CPUParticles3D
var _wisp: CPUParticles3D     ## the drift hop's own little one
var _toots: Array[AudioStream] = []
var _smoke: Array[CPUParticles3D] = []
var _dust: CPUParticles3D
static var best := {}                 ## course id -> the best lap this sitting, in seconds


func enter(p_host: Node, p_anchor: Transform3D) -> void:
	super(p_host, p_anchor)
	process_priority = -1   # moved before the host asks where the camera goes
	course = KartCourse.read(course_id)
	_lay()
	body.course = course
	body.ground = ground
	body.bumped.connect(_bumped)
	body.landed.connect(_landed)
	body.hopped.connect(_toot)
	body.blown.connect(_blow)
	var stage := KartSet.new()
	add_child(stage)
	stage.build(course, ground)
	_stage = stage
	add_child(kart)
	kart.rang.connect(func(hard: float) -> void: _sound(kart.bell, linear_to_db(clampf(hard, 0.2, 1.0)) - 7.0, randf_range(0.97, 1.03)))
	_build_puffs()
	_build_hud()
	_build_sounds()
	_touch = OS.has_feature("mobile") and Input.get_connected_joypads().is_empty()
	_name_touch(true)
	begin()


## For a race that takes its ground from the town before anything stands on it.
func _lay() -> void:
	pass


func drives_pip() -> bool:
	return true


func brings_pip() -> bool:
	return true


func camera_mark() -> Dictionary:
	return {"position": _cam_at, "look_at": _cam_look, "fov": _fov, "glide": 0.05}


func exit() -> Dictionary:
	if is_inside_tree():   # the arena calls it again as it goes
		_name_touch(false)
		FpsLogger.set_on(get_tree(), false)
	return {}


## Back behind the line with the lights to come.
func begin() -> void:
	body.place(course.start - 2.5)
	body.tank = 0.5
	body.bumps = 0
	state = State.COUNT
	lap = 1
	time = 0.0
	lap_time = 0.0
	lap_times.clear()
	frames.clear()
	draws = 0
	_gone = -2.5
	_count = COUNT_SECONDS + 0.6
	_go_after = ceili(COUNT_SECONDS) + 1
	_cam_yaw = body.heading
	_card.visible = false
	_hud.visible = true
	_keys()
	kart.follow(body, 0.0, body.y, 0.0, 0.0)
	_film(0.0)


func _process(delta: float) -> void:
	if course == null:
		return
	if state == State.RACE:
		frames.append(delta)
		draws = maxi(draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	# A long frame is driven in pieces, so a stutter never throws the kart through a bend.
	var left := minf(delta, 0.25)
	var hands := _hands()
	_steer = move_toward(_steer, hands["steer"], delta * 7.0)
	match state:
		State.COUNT:
			_countdown(delta)
		State.RACE:
			if hands["fart"]:
				_fart()
			while left > 0.0:
				var dt := minf(left, 1.0 / 60.0)
				_race(dt, hands)
				left -= dt
		State.DONE:
			_done_for += delta
			hands = body.bot()
			_steer = hands["steer"]
			hands["go"] = 0.55
			while left > 0.0:
				var dt := minf(left, 1.0 / 60.0)
				body.step(dt, hands["go"], hands["brake"], _steer, false)
				left -= dt
	var ahead := body.pos + body.forward() * 0.7
	var behind := body.pos - body.forward() * 0.7
	var tilt := atan2(_floor(ahead) - _floor(behind), 1.4) if not body.airborne else 0.12
	kart.follow(body, _steer, _floor(body.pos), tilt, delta)
	_film(delta)
	_dress(delta)


func _floor(at: Vector2) -> float:
	if body.course.laid:
		var here := body.course.locate(at, body.s)
		return body.course.surface(here.x, here.y)
	if ground.is_valid():
		return float(ground.call(at.x, at.y))
	return course.height(course.locate(at, body.s).x)


## What the player (or the bot) is asking for. Touch goes by itself, so a thumb is free for the fart.
func _hands() -> Dictionary:
	if autopilot:
		var b := body.bot()
		b["fart"] = body.boost <= 0.0 and body.tank > 0.6 and course.bend_ahead(body.s, 26.0) < 0.04
		b["hold"] = _bot_holds()
		return b
	var down := Input.get_action_strength("move_down")
	var go := maxf(float(Input.is_action_pressed("talk")), Input.get_action_strength("move_up"))
	if _touch and down < 0.5:
		go = 1.0
	return {
		"go": go,
		"brake": down if down > 0.5 else 0.0,
		"steer": Input.get_axis("move_left", "move_right"),
		"drift": Input.is_action_pressed("battle_feed") or Input.is_action_pressed("run_toggle"),
		"fart": Input.is_action_just_pressed("fart"),
		"hold": Input.is_action_pressed("fart"),
	}


## The autopilot's habit: "small" lets go at once and often, "big" saves up for the full one.
func _bot_boost() -> String:
	return "small"


func _bot_holds() -> bool:
	var big := _bot_boost() == "big"
	if body.winding:   # never longer than the tank allows: windup stops there
		var room := clampf((body.tank - KartBody.WIND_COST[0]) / (KartBody.WIND_COST[1] - KartBody.WIND_COST[0]), 0.0, 1.0)
		return body.windup < minf(0.95 if big else 0.08, room - 0.01)
	return body.boost <= 0.0 and body.tank > (0.85 if big else 0.35) and course.bend_ahead(body.s, 30.0 if big else 26.0) < 0.05


func _countdown(delta: float) -> void:
	_count -= delta
	var n := ceili(_count)
	if n < _go_after and n > 0:
		_go_after = n
		_say(str(n))
		_sound(_tone(440.0, 0.18), -8.0)
		Feel.rumble(&"tick")
	if _count <= 0.0:
		state = State.RACE
		_say("Go!")
		_sound(_tone(880.0, 0.5), -7.0)
		FpsLogger.set_on(get_tree(), true)


func _race(dt: float, hands: Dictionary) -> void:
	var before := body.course.round_at(body.s)
	body.wind(dt, hands.get("hold", false))
	body.step(dt, hands["go"], hands["brake"], _steer, hands["drift"])
	time += dt
	lap_time += dt
	_gone += wrapf(body.course.round_at(body.s) - before, -course.length * 0.5, course.length * 0.5)
	_say_left -= dt
	if _say_left <= 0.0 and _wrong <= WRONG_WAY_AFTER:
		_hud_big.text = ""
	var facing := body.forward().dot(body.course.tangent(body.s))
	_wrong = _wrong + dt if facing < -0.3 and body.speed > 1.0 and body.spinning <= 0.0 else 0.0
	if _wrong > WRONG_WAY_AFTER:
		_hud_big.text = "Wrong way"
	if _gone >= course.length * lap:
		lap_times.append(lap_time)
		if lap_time < float(best.get(course_id, INF)):
			best[course_id] = lap_time
		lap_time = 0.0
		if lap >= course.laps:
			_finish()
			return
		lap += 1
		_say("Last lap" if lap == course.laps else "Lap %d" % lap)
		_sound(_tone(660.0, 0.3), -9.0)


## Something big in the middle for a moment.
func _say(words: String) -> void:
	_hud_big.text = words
	_say_left = 1.3
	HudPop.pop(_hud_big)


func _fart() -> void:
	if not farts or body.builds:
		return
	if not body.fart():
		if body.boost <= 0.0:
			_sound(_tone(120.0, 0.12), -10.0)
		return
	_parp()


## The very small one a drift's hop gets. It is Pip's own, so it needs nothing of Tad's and pushes nothing: the
## shortest takes, pitched up, and a wisp.
func _toot() -> void:
	if _toots.is_empty():
		_toots = PipSounds.fart_takes().duplicate()
		_toots.sort_custom(func(a: AudioStream, b: AudioStream) -> bool: return a.get_length() < b.get_length())
		_toots.resize(mini(_toots.size(), TOOTS))
	if _toots.is_empty():
		return
	_sound(_toots.pick_random(), -13.0, randf_range(1.5, 2.0))
	_wisp.restart()
	_wisp.emitting = true


## A held one, let go: the bigger, the lower and louder.
func _blow(size: float) -> void:
	_parp(lerpf(1.3, 0.7, size), lerpf(-7.0, 0.0, size))
	_shake = maxf(_shake, size * 0.15)


## The sound, the shake and the green cloud of any boost.
func _parp(low := 1.0, loud := -3.0) -> void:
	var stream := PipSounds.fart_stream()
	if stream != null:
		_sound(stream, loud, randf_range(0.92, 1.1) * low * float(kart.voice["pitch"]))
	if kart.voice["wave"] != null:
		_sound(kart.voice["wave"], -9.0)
	Feel.rumble(&"fart")
	_cloud.restart()
	_cloud.emitting = true


func _bumped(hard: float) -> void:
	kart.thump(hard)
	_shake = maxf(_shake, hard * 0.22)
	_sound(_tone(95.0, 0.16), linear_to_db(clampf(hard, 0.1, 1.0)) - 3.0)
	Feel.rumble(&"hurt" if hard > 0.6 else &"hit", clampf(hard + 0.2, 0.3, 1.0))


func _landed(fall: float) -> void:
	kart.thump(clampf(fall / 8.0, 0.2, 1.0))
	_shake = maxf(_shake, 0.08)
	_sound(_tone(80.0, 0.14), -8.0)
	Feel.rumble(&"hit", 0.7)


func _finish() -> void:
	state = State.DONE
	_done_for = 0.0
	body.winding = false   # crossed the line with Fart held: left winding, it would hardly steer behind the card
	body.windup = 0.0
	FpsLogger.set_on(get_tree(), false)
	_hud.visible = false
	_card.visible = true
	var quick: float = lap_times.min()
	_card_title.text = "%s in %s" % [course.title, clock(time)]
	var laps := PackedStringArray()
	for l in lap_times:
		laps.append(clock(l))
	_card_body.text = "Laps: %s\nBest lap %s, best today %s\nBarriers hit: %d\n\n%s" % [", ".join(laps), clock(quick), clock(best[course_id]),
			body.bumps, frame_words(frames, draws)]
	WinFlourish.throw(self)


static func clock(seconds: float) -> String:
	return "%d:%05.2f" % [int(seconds / 60.0), fmod(seconds, 60.0)]


## How the frames did, for the card: the average, the slowest hundredth, the worst one, and how many ran long.
static func frame_words(all: PackedFloat32Array, most_draws: int) -> String:
	if all.is_empty():
		return ""
	var sorted := all.duplicate()
	sorted.sort()
	var sum := 0.0
	for f in sorted:
		sum += f
	var slow := maxi(sorted.size() / 100, 1)
	var tail := 0.0
	var long := 0
	for i in sorted.size():
		if i >= sorted.size() - slow:
			tail += sorted[i]
		if sorted[i] > 0.0334:
			long += 1
	return "Frame rate: %d on average, %d in the slowest moments\nWorst frame %d ms. Frames over 33 ms: %d of %d. Draw calls: %d" % [
			roundi(sorted.size() / sum), roundi(slow / tail), roundi(sorted[-1] * 1000.0), long, sorted.size(), most_draws]


func _unhandled_input(event: InputEvent) -> void:
	if state == State.DONE and _done_for > CARD_GUARD and MenuNav.is_pick(event):
		get_viewport().set_input_as_handled()
		begin()


## Behind the way it's going, swinging round late so a drift shows its side.
func _film(delta: float) -> void:
	var want := lerp_angle(body.slide, body.heading, 0.55)
	if body.speed < 1.0:
		want = body.heading
	_cam_yaw = lerp_angle(_cam_yaw, want, 1.0 - exp(-SWING * delta))
	var back := Vector3(sin(_cam_yaw), 0, cos(_cam_yaw))
	var at := Vector3(body.pos.x, body.y, body.pos.y)
	var quick := clampf(body.speed / KartBody.TOP, 0.0, 1.0)
	_fov = lerpf(_fov, FOV_BOOST if body.boost > 0.0 else lerpf(FOV, FOV_FAST, quick * quick), 1.0 - exp(-5.0 * delta)) if delta > 0.0 else FOV
	_shake = maxf(_shake - delta * 0.6, 0.0)
	var jolt := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake
	var y := at.y if delta <= 0.0 else lerpf(_cam_at.y - UP, at.y, 1.0 - exp(-9.0 * delta))
	_cam_at = Vector3(at.x, y + UP, at.z) - back * BACK + jolt
	_cam_look = Vector3(at.x, y + 0.75, at.z) + back * 3.2 + jolt


func _dress(delta: float) -> void:
	_hud_lap.text = "Lap %d of %d" % [lap, course.laps]
	_hud_time.text = clock(time) + ("\nBest lap " + clock(best[course_id]) if best.has(course_id) else "")
	_hud_speed.text = "%d mph" % roundi(absf(body.speed) * 2.237)
	_tank_fill.size.x = 396.0 * body.tank
	_tank_fill.color = Color(0.62, 0.85, 0.3) if body.tank >= KartBody.BOOST_COST else Color(0.55, 0.5, 0.4)
	_wind_fill.visible = body.winding
	_wind_word.visible = body.winding
	if body.winding:   # the end of the tank that this one would take, and what to call it
		_wind_fill.position.x = 762.0 + 396.0 * maxf(body.tank - body.wind_cost(), 0.0)
		_wind_fill.size.x = 396.0 * minf(body.wind_cost(), body.tank)
		_wind_word.text = "parp" if body.windup < 0.34 else "PARRRP" if body.windup < 0.8 else "OH NO"
		_wind_word.add_theme_font_size_override("font_size", int(lerpf(34.0, 84.0, body.windup)))
	if body.winding != _mug.visible:
		_mug.visible = body.winding
		_portrait.show_him(body.winding)
		_portrait.pull(&"strain" if body.winding else &"")
	if body.winding:   # he swells, shakes and crosses his eyes, more the bigger it is
		_portrait.pull(&"strain", KartPip.CROSS * body.windup)
		var shake := 3.0 + 14.0 * body.windup
		_mug.position = MUG_AT + Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
		_mug.scale = Vector2.ONE * (1.0 + 0.3 * body.windup)
		_mug.modulate = Color.WHITE.lerp(Color(1.0, 0.62, 0.55), body.windup)
	if state == State.RACE and time > 9.0:
		_hud_keys.modulate.a = move_toward(_hud_keys.modulate.a, 0.0, delta)
	var sliding := body.drift != 0 and state == State.RACE
	for p in _smoke:
		p.emitting = sliding
	var quick := absf(body.speed) / KartBody.TOP
	_engine.pitch_scale = 0.6 + quick * 1.1 + 0.06 * sin(Time.get_ticks_msec() * 0.013)
	_engine.volume_db = lerpf(-15.0, -9.0, clampf(quick, 0.0, 1.0))
	_dust.emitting = absf(body.speed) > 2.0 and not body.airborne
	_scrub.volume_db = move_toward(_scrub.volume_db, -15.0 if sliding else -60.0, delta * 180.0)


func _build_puffs() -> void:
	_cloud = _puff(Color(0.62, 0.78, 0.25, 0.7), 64, 1.0, 0.3)
	_cloud.one_shot = true
	_cloud.explosiveness = 0.2
	_cloud.position = Vector3(0, 0.45, -0.85)
	kart.add_child(_cloud)
	_wisp = _puff(Color(0.62, 0.78, 0.25, 0.55), 6, 0.45, 0.12)
	_wisp.one_shot = true
	_wisp.explosiveness = 0.9
	_wisp.position = _cloud.position
	kart.add_child(_wisp)
	for side: float in [-1.0, 1.0]:
		var p := _puff(Color(0.93, 0.9, 0.84, 0.6), 14, 0.45, 0.16)
		p.position = Vector3(side * 0.48, 0.1, -0.6)
		kart.add_child(p)
		_smoke.append(p)
	_dust = dust()
	kart.add_child(_dust)


## What a kart leaves behind it on the road: a little brown dust and exhaust.
static func dust() -> CPUParticles3D:
	var p := _puff(Color(0.55, 0.47, 0.37, 0.45), 18, 0.8, 0.13)
	p.position = Vector3(0, 0.22, -0.85)
	return p


static func _puff(colour: Color, amount: int, life: float, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var ball := SphereMesh.new()
	ball.radius = size
	ball.height = size * 2.0
	ball.radial_segments = 12
	ball.rings = 6
	var m := KartModel.paint(colour)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA   # the camera drives through it
	m.distance_fade_min_distance = 1.6
	m.distance_fade_max_distance = 3.2
	ball.material = m
	p.mesh = ball
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	p.local_coords = false
	p.direction = Vector3(0, 0.3, -1)
	p.spread = 28.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 2.2
	p.gravity = Vector3(0, 0.8, 0)
	var fade := Curve.new()
	fade.add_point(Vector2(0, 0.35))
	fade.add_point(Vector2(0.3, 1.0))
	fade.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = fade
	return p


## The phone's buttons say what they do here, and go back to their own words afterwards.
func _name_touch(on: bool) -> void:
	var words := {&"talk": "Go", &"fart": "Boost" if farts else "", &"run_toggle": "Drift" if drifts else ""}   # no words, no button drawn
	for t in get_tree().root.find_children("*", "TouchControls", true, false):
		for b: Dictionary in (t as TouchControls).buttons:
			if on and words.has(b["action"]):
				_touch_names[b["action"]] = b["label"]
				b["label"] = words[b["action"]]
			elif not on and _touch_names.has(b["action"]):
				b["label"] = _touch_names[b["action"]]
		(t as TouchControls)._canvas.queue_redraw()


func _keys() -> void:
	var pad := not Input.get_connected_joypads().is_empty()
	_hud_keys.modulate.a = 1.0
	if _touch:
		_hud_keys.text = "It goes by itself. Steer with the stick, pull back to brake." + ("\n" if drifts else "") + (("Hold Drift round a bend to fill the tank. Hold Boost to build one, let go to fire it.\nHolding it in, he can hardly steer." if body.builds else "Hold Drift round a bend to fill the tank, tap Boost to spend it.") if farts else "Hold Drift to get round the tight bends." if drifts else "")
		_card_keys.text = "Go: race again"
		return
	var fart := GameSettings.binding_name(&"fart", pad)
	var drift := GameSettings.pad_button_name(JOY_BUTTON_RIGHT_SHOULDER) if pad else "Shift"
	var go := GameSettings.pad_button_name(JOY_BUTTON_A) if pad else "Up or Space"
	_hud_keys.text = "%s to go, down to brake. Hold %s round a bend to drift and fill the tank.\n%s spends it." % [go, drift, fart]
	if body.builds:
		_hud_keys.text = "%s to go, down to brake. Hold %s round a bend to drift and fill the tank.\nHold %s to build a boost, let go to fire it. Holding it in, he can hardly steer." % [go, drift, fart]
	if not farts:
		_hud_keys.text = "%s to go, down to brake. Hold %s to drift round a bend." % [go, drift]
	if not drifts:
		_hud_keys.text = "%s to go, down to brake. Steer." % go
	_card_keys.text = "%s to race again      Hold %s to leave" % ["A" if pad else "Space", "B" if pad else "Esc"]


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_hud = Control.new()
	_hud.size = Vector2(1920, 1080)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_hud)
	_hud_lap = _label(_hud, 60, Rect2(80, 50, 600, 80), HORIZONTAL_ALIGNMENT_LEFT)
	_hud_time = _label(_hud, 48, Rect2(1240, 50, 600, 140), HORIZONTAL_ALIGNMENT_RIGHT)
	_hud_speed = _label(_hud, 54, Rect2(760, 890, 400, 70))
	_hud_big = _label(_hud, 150, Rect2(360, 290, 1200, 200))
	_hud_keys = _label(_hud, 36, Rect2(260, 150, 1400, 110))
	var back := ColorRect.new()
	back.color = Color(0, 0, 0, 0.45)
	back.position = Vector2(760, 970)
	back.size = Vector2(400, 34)
	_hud.add_child(back)
	back.visible = farts
	_tank_fill = ColorRect.new()
	_tank_fill.position = Vector2(762, 972)
	_tank_fill.size = Vector2(0, 30)
	_hud.add_child(_tank_fill)
	_tank_fill.visible = farts
	for i in [1, 2]:   # three sections
		var mark := ColorRect.new()
		mark.color = Color(0, 0, 0, 0.55)
		mark.position = Vector2(762 + 396.0 * i / 3.0, 972)
		mark.size = Vector2(4, 30)
		_hud.add_child(mark)
		mark.visible = farts
	_wind_fill = ColorRect.new()
	_wind_fill.position = Vector2(762, 972)
	_wind_fill.size = Vector2(0, 30)
	_wind_fill.color = Color(0.95, 0.45, 0.15)
	_wind_fill.visible = false
	_hud.add_child(_wind_fill)
	_wind_word = _label(_hud, 34, Rect2(1180, 900, 420, 110))
	_wind_word.visible = false
	_portrait = PipPortrait.new()
	add_child(_portrait)
	_mug = TextureRect.new()
	_mug.texture = _portrait.texture()
	_mug.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mug.size = Vector2(MUG, MUG)
	_mug.pivot_offset = Vector2(MUG, MUG) * 0.5
	_mug.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mug.visible = false
	_hud.add_child(_mug)
	_card = Control.new()
	_card.size = Vector2(1920, 1080)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_card)
	var plate := ColorRect.new()
	plate.color = Color(0.07, 0.06, 0.12, 0.78)
	plate.position = Vector2(360, 200)
	plate.size = Vector2(1200, 620)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(plate)
	_card_title = _label(_card, 66, Rect2(400, 240, 1120, 100))
	_card_body = _label(_card, 38, Rect2(400, 360, 1120, 360))
	_card_keys = _label(_card, 36, Rect2(400, 740, 1120, 60))


func _label(parent: Control, font_size: int, rect: Rect2, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.position = rect.position
	l.size = rect.size
	l.pivot_offset = rect.size * 0.5
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color(1.0, 0.97, 0.9))
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.05, 0.9))
	l.add_theme_constant_override("outline_size", maxi(10, font_size / 6))
	parent.add_child(l)
	return l


func _build_sounds() -> void:
	# A putter for the engine: a thump eight times a half second, whole cycles so it loops clean. The higher notes are what a
	# laptop's speakers can actually play.
	var beat := PackedFloat32Array()
	for i in 11025:
		var k := fmod(i / 11025.0 * 8.0, 1.0)
		var t := TAU * i / 22050.0
		beat.append(sin(t * 88.0) * exp(-k * 4.0) * 0.55 + sin(t * 176.0) * exp(-k * 5.0) * 0.3 + (sin(t * 352.0) * 0.18 + sin(t * 528.0) * 0.1) * exp(-k * 3.0))
	_engine = _loop(beat)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var rub := PackedFloat32Array()
	var last := 0.0
	for i in 11025:
		last = lerpf(last, rng.randf_range(-1.0, 1.0), 0.3)
		rub.append(last)
	_scrub = _loop(rub)
	_scrub.volume_db = -60.0


func _loop(wave: PackedFloat32Array) -> AudioStreamPlayer:
	var wav := _wav(wave)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = wave.size()
	var player := AudioStreamPlayer.new()
	player.stream = wav
	player.bus = GameSettings.bus("Effects")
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
	player.bus = GameSettings.bus("Effects")
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
