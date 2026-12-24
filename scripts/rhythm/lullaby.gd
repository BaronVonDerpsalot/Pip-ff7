extends RhythmStage3D
## The lullaby tiptoe, round the pond in the Organ Courtyard. The Bog Organ sleeps in the water while the lullaby plays,
## and Pip creeps along the bank in front of it. Tap talk as a footprint reaches the gold ring and he takes one step. On
## a "Zz" the Organ snores, and between its own notes it hears everything: hold still. A tap off the beat, or on a snore,
## opens one of its eyes; enough of them (STRIKES) and it wakes with a roar and Pip scurries back to the last stepping
## stone. Open eyes drift shut again after a few good steps.
## Standing still is always safe, but the lullaby doesn't last for ever: Pip wins by reaching the far side before it
## ends, and loses if it runs out. Snores come thicker in each of the three stretches between the stones.
## The tune is Brahms' lullaby, three beats to the bar (tools/music/nursery_tunes.py).
## Started by the firefly at the pond (data/minigames/spots.json), or open the scene and run it (F6).
## Controls: talk steps, starts and plays again; ui_cancel leaves from the cards (held, it leaves at any time:
## MinigameLink).

const SNORE_SOUND := preload("res://assets/pip/snore.wav")
const TUNE := "res://assets/music/nursery/brahms_lullaby.ogg"
const TUNE_BPM := 76.0
const TUNE_BEATS := 108
const BAR := 3

## The crossing: three stretches of this many steps, with a stepping stone at the end of each.
const STRETCH := 12
const STRETCHES := 3
const STEPS_TO_CROSS := STRETCH * STRETCHES
## The way round the bank: how far from the pond's middle, and the angles it runs between (0 is straight in front of the
## Organ, nearest the camera).
const PATH_R := 9.7
const PATH_FROM := -1.05
const PATH_TO := 1.05
const POND_R := 8.0
const ORGAN_HEIGHT := 6.0
## Two bars per stretch, repeating, a character per beat: "s" is a beat to step on, "z" a snore to hold still on.
const PATTERNS := ["sssssz", "sszssz", "ssszsz"]
## Good steps needed for one opened eye to drift shut again.
const CALM_STEPS := 4
## Slips that wake the Organ, and in easy mode.
const STRIKES := 3
const EASY_STRIKES := 5
## Beats the lullaby lasts, and how much longer in easy mode. A clean crossing takes about 50.
const SONG_BEATS := 120
const EASY_SONG := 1.5
## Beats the Organ roars for, while Pip runs back and taps do nothing.
const ROAR_BEATS := 4.0
## Its eyes on the sleeping model at ORGAN_HEIGHT, over the ones shut on it, the near one first: where, which way they
## look, and how big.
const EYES := [{"at": Vector3(-1.35, 2.0, 1.66), "facing": Vector3(-0.2, 0.15, 1.0), "size": 0.42},
	{"at": Vector3(-0.27, 2.15, 1.24), "facing": Vector3(0.75, 0.15, 0.65), "size": 0.32}]
## The beat lane: where the ring is, how far apart beats are, and how many are shown ahead.
const LANE_Y := 985.0
const RING_X := 420.0
const BEAT_GAP := 150.0
const AHEAD := 8
const LANE_END := 1620.0

const DONE_FLAG := "lullaby_done"
## The most lullaby ever left over after a crossing, in whole seconds, kept in the save.
const BEST_FLAG := "lullaby_best"

var _strikes := 0
var _steps := 0
var _calm := 0
var _slips := 0            # in the whole crossing
var _wakings := 0
var _best := 0
var _left := 0             # seconds of lullaby left when he made it
var _chart := ""           # what each beat asks for, from `_origin` on; grows as it is needed
var _origin := 0           # the beat the crossing starts on
var _b := 0.0              # the beat now; never runs backwards
var _last := -1            # the last whole beat acted on
var _acted := -1           # the last beat stepped or slipped on
var _roar_until := -100.0
## Tests set this to play without the clock: the beat it is.
var _set_beat := -1.0
var _start_at := 0.0       # when the crossing began, by _clock
var _jolt := 0.0           # 1 as the Organ is disturbed, falling to 0
var _rear := 0.0           # 0 lying asleep, 1 swollen up awake
var _open: Array[float] = [0.0, 0.0]  # how far each eye is open
var _organ: KitCreature
var _organ_home := Vector3.ZERO
var _eyes: Array[Node3D] = []
var _slits: Array[Node3D] = []
var _stones: Array[StandardMaterial3D] = []
var _moon: OmniLight3D
var _way := 0.0            # how far along the bank Pip is, 0..1
var _way_to := 0.0
var _there := false        # he has walked up to the bank
var _look := 0.0           # the camera's angle round the pond
var _step_sound: AudioStreamWAV
var _slip_sound: AudioStreamWAV
var _done_sound: AudioStreamWAV


func _init() -> void:
	_done_flag = DONE_FLAG


## He goes to the near end of the bank himself: the stage's middle is in the pond.
func brings_pip() -> bool:
	return true


func _view() -> Dictionary:
	var out := Vector3(sin(_look), 0, cos(_look))
	return {"position": out * 19.0 + Vector3(0, 7.2, 0), "look_at": out * 4.4 + Vector3(0, 0.2, 0), "fov": 45.0, "glide": 1.6}


func _build() -> void:
	_best = int(GameState.get_flag(BEST_FLAG, 0))
	_arena_floor(Color(0.34, 0.42, 0.34))
	if place_pip == null:
		var pond := CylinderMesh.new()
		pond.top_radius = POND_R
		pond.bottom_radius = POND_R
		pond.height = 0.02
		pond.radial_segments = 64
		_part(self, pond, Vector3(0, 0.02, 0), _flat(Color(0.2, 0.36, 0.48)))
	# Only ever the sleeping model: the awake one is hypnotised, and that's for the finale to show.
	_organ_home = Vector3(0, ground(0, 0), 0)
	_organ = KitCreature.new()
	_organ.creature = "bog_organ_asleep"
	_organ.height = ORGAN_HEIGHT
	_organ.position = _organ_home
	add_child(_organ)
	for e: Dictionary in EYES:
		_build_eye(e)
	for k in STRETCHES + 1:
		var at := _bank(float(k) / STRETCHES)
		var mat := _glow(Color.WHITE)
		_stones.append(mat)
		# On top of the paving, which stands a little over the ground.
		for part: Array in [[0.62, 0.05, _glow(INK)], [0.54, 0.09, mat]]:
			var stone := CylinderMesh.new()
			stone.top_radius = part[0]
			stone.bottom_radius = part[0]
			stone.height = part[1]
			_part(self, stone, at + Vector3(0, 0.12 + float(part[1]) * 0.5, 0), part[2])
	# Moonlight on the bank, that goes with him, and a colder one on the Organ.
	_brighten_pip(2.3)
	_moon = _lamp(Color(0.8, 0.88, 1.0), 5.0, 9.0)
	var organ_light := _lamp(Color(0.62, 0.75, 1.0), 6.0, 16.0)
	organ_light.position = Vector3(-3.0, 8.0, 8.0)
	_step_sound = ChipSynth.one_shot("tri", 43, 0.09, 0.5)
	_slip_sound = ChipSynth.one_shot("saw", 34, 0.3, 0.3)
	_done_sound = ChipSynth.one_shot("tri", 72, 0.5, 0.4)
	var tune := load(TUNE) as AudioStreamOggVorbis
	tune.loop = true
	clock.use_track(tune, TUNE_BPM)
	clock.loop_beats = TUNE_BEATS
	clock.start()
	_look = lerpf(PATH_FROM, PATH_TO, 0.0) * 0.45
	_say("Tiptoe past the Bog Organ!")


## Pip's paint takes no light from a lamp, so at night he is brightened by hand, and put back on the way out.
func _brighten_pip(by: float) -> void:
	if place_pip == null or not is_instance_valid(pip):
		return
	for mi: MeshInstance3D in pip.find_children("*", "MeshInstance3D", true, false):
		for k in mi.mesh.get_surface_count():
			var mat := mi.get_surface_override_material(k) as ShaderMaterial
			if mat != null:
				mat.set_shader_parameter("tex_bright", by)


func exit() -> Dictionary:
	_brighten_pip(1.0)
	return super()


func _lamp(colour: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = colour
	l.light_energy = energy if place_pip != null else 0.0  # the arena is in daylight
	l.omni_range = reach
	add_child(l)
	return l


## An eye that opens over one shut on the model, looking along its facing.
func _build_eye(e: Dictionary) -> void:
	var eye := Node3D.new()
	_organ.add_child(eye)
	eye.position = e.at
	eye.basis = Basis.looking_at(-(e.facing as Vector3).normalized(), Vector3.UP)
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	var size: float = e.size
	for part: Array in [[1.16, 0.12, INK, 0.0], [1.0, 0.2, Color(1.0, 0.88, 0.4), 0.02], [0.24, 0.12, INK, 0.17]]:
		var bit := _part(eye, ball, Vector3(0, 0, part[3]) * size, _glow(part[2]))
		bit.scale = Vector3(part[0], 0.86 * (part[0] if part[0] > 0.5 else 0.88), part[1]) * size
		if part[0] < 0.5:
			_slits.append(bit)
	eye.visible = false
	_eyes.append(eye)


## A point of the bank, `way` 0..1 along it.
func _bank(way: float) -> Vector3:
	var a := lerpf(PATH_FROM, PATH_TO, way)
	var at := Vector3(sin(a), 0, cos(a)) * PATH_R
	return Vector3(at.x, ground(at.x, at.z), at.z)


func _begin() -> void:
	_state = "playing"
	_strikes = 0
	_steps = 0
	_calm = 0
	_slips = 0
	_wakings = 0
	_chart = ""
	_roar_until = -100.0
	_acted = -1
	_jolt = 0.0
	# In on the next bar of the tune that leaves time to read the first footprints.
	_origin = ceili((_b + 3.0) / BAR) * BAR
	_start_at = _clock
	_way = 0.0
	_way_to = 0.0
	_say("")


func _roaring() -> bool:
	return _state == "playing" and _b < _roar_until


func strikes_allowed() -> int:
	return EASY_STRIKES if MinigameAssist.easy() else STRIKES


func song_beats() -> float:
	return SONG_BEATS * (EASY_SONG if MinigameAssist.easy() else 1.0)


## How much of the lullaby is left, 1 to 0.
func lullaby_left() -> float:
	return clampf(1.0 - (_b - _origin) / song_beats(), 0.0, 1.0)


## What beat n asks for: "s" step, "z" snore (hold still), "" before the crossing starts. Written two bars at a time
## from the stretch Pip is on, so what is already showing in the lane never changes under the player.
func _kind(n: int) -> String:
	var i := n - _origin
	if i < 0:
		return ""
	while _chart.length() <= i:
		_chart += PATTERNS[mini(_steps / STRETCH, STRETCHES - 1)]
	return _chart[i]


func _tick_beat() -> void:
	if _set_beat >= 0.0:
		_b = _set_beat
	else:
		# Coming back from the pause menu the clock can read 0 for a frame.
		_b = maxf(_b, clock.beat_now())


func _step(delta: float) -> void:
	_tick_beat()
	while _last < floori(_b):
		_last += 1
		if _state == "playing" and _last >= _origin and _last >= floori(_b) - 1 and _kind(_last) == "z":
			_snore()
	if _state == "playing":
		if autopilot and not _roaring() and _b >= _origin:
			var n := floori(_b)
			if n > _acted and _kind(n) == "s":
				_step_on(n, 0.0)
		if _state == "playing" and lullaby_left() <= 0.0:
			_lose()
	_jolt = maxf(0.0, _jolt - delta * 2.0)
	if _pip_here:
		_move_pip(delta)
	_moon.position = pip_at + Vector3(sin(_look), 3.0, cos(_look)) * Vector3(1.8, 1.0, 1.8)
	_look = lerpf(_look, lerpf(PATH_FROM, PATH_TO, _way) * 0.45, 1.0 - exp(-2.0 * delta))
	_pose_organ(delta)
	for k in _stones.size():  # lit once he's safe on them
		_stones[k].albedo_color = GOLD if _steps >= k * STRETCH else Color(0.55, 0.6, 0.72)


func _move_pip(delta: float) -> void:
	var before := pip_at
	if not _there:
		var to := _bank(0.0)
		to.y = 0.0
		pip_at = pip_at.move_toward(to, 6.0 * delta)
		_there = pip_at.is_equal_approx(to)
	else:
		var pace := 0.75 if _way_to < _way else 0.055
		_way = move_toward(_way, _way_to, pace * delta)
		pip_at = _bank(_way)
		pip_at.y = 0.0
	var gone := pip_at - before
	if gone.length() > 0.001:
		pip_yaw = atan2(gone.x, gone.z)
		pip_play("pip_creep" if _there and _way_to >= _way else "pip_run", 1.2)
	elif _state == "playing":  # frozen mid-tiptoe while he crosses; at ease, facing us, on the cards
		pip_yaw = lerpf(PATH_FROM, PATH_TO, _way) + PI / 2.0
		_pip_anim.speed_scale = 0.0 if _pip_clip == "pip_creep" else 1.0
		if _pip_clip != "pip_creep":
			pip_play("pip_idle")
	else:
		pip_yaw = _look
		pip_play("pip_idle")


## The Organ breathes with the tune, twitches when disturbed, and swells up shaking for the roar.
func _pose_organ(delta: float) -> void:
	var up := _roaring() or _state == "over"
	_rear = move_toward(_rear, 1.0 if up else 0.0, delta * 5.0)
	var breathe := 0.025 * sin(_b * TAU / 6.0)
	var shaking := _roaring() or _clock - _start_at < 2.0 and _state == "over"
	var roar := 0.03 * sin(_clock * 30.0) if shaking else 0.0
	_organ.scale = Vector3(1.0 - breathe * 0.4 + 0.1 * _rear + roar, 1.0 + breathe + 0.24 * _rear + roar, 1.0 + 0.12 * _rear)
	_organ.rotation.z = sin(_clock * 38.0) * (0.03 if shaking else 0.035 * _jolt)
	# Its own eyes: the near one opens wider with each slip, and both glare when it's awake.
	for k in _eyes.size():
		var want := 1.0 if up else (0.3 + 0.35 * float(_strikes) / strikes_allowed() if k == 0 and _strikes > 0 else 0.0)
		_open[k] = move_toward(_open[k], want, delta * 5.0)
		_eyes[k].visible = _open[k] > 0.02
		_eyes[k].scale = Vector3(1.0 + 0.25 * _rear, maxf(_open[k], 0.02) * (1.0 + 0.25 * _rear), 1.0)
		# The slit follows Pip.
		var to := (_eyes[k].global_transform.affine_inverse() * to_global(pip_at + Vector3(0, 0.6, 0))).normalized()
		_slits[k].position.x = clampf(to.x, -0.55, 0.55) * float(EYES[k].size)


func _talk() -> void:
	if _state == "playing":
		_tap()
	elif _clock - _start_at > 0.6:  # a tap meant for the last step mustn't skip the card
		_begin()


func _tap() -> void:
	_tick_beat()
	var n := roundi(_b)
	if _roaring() or n < _origin:
		return
	var late := (_b - n) * clock.seconds_per_beat()
	if n == _acted and absf(late) <= BeatClock.good_window():
		return  # a bounced button, not a second step
	if absf(late) > BeatClock.good_window():
		_stir(n, "Too late!" if late > 0.0 else "Too soon!")
	elif _kind(n) == "z":
		_stir(n, "Not on a snore!")
	else:
		_step_on(n, late)


func _step_on(n: int, late: float) -> void:
	_acted = n
	var perfect := absf(late) <= BeatClock.PERFECT * BeatClock.window_scale()
	_popup("Perfect" if perfect else "Good", over_pip(), Color(1.0, 0.92, 0.35) if perfect else Color(0.6, 1.0, 0.6), 0.7)
	if perfect:
		_shockwave(_bank(_way) + Vector3(0, 0.08, 0), Color(0.75, 0.85, 1.0, 0.8), 0.8)
	_steps += 1
	_calm += 1
	_way_to = float(_steps) / STEPS_TO_CROSS
	_play(_step_sound, 1.0 + 0.12 * (_steps % 2), -8.0)
	if _calm >= CALM_STEPS and _strikes > 0:
		_strikes -= 1
		_calm = 0
	if _steps >= STEPS_TO_CROSS:
		_win()
	elif _steps % STRETCH == 0:
		_popup("Safe stone!", over_pip(1.9), GOLD)
		_burst(_bank(_way_to) + Vector3(0, 0.2, 0), GOLD, 16, 3.0)
		_play(_done_sound)


## An eye opens; enough of them and the Organ wakes.
func _stir(n: int, why: String) -> void:
	_acted = n
	_strikes += 1
	_slips += 1
	_calm = 0
	_jolt = 1.0
	_popup(why, over_pip(), Color(1.0, 0.66, 0.55))
	_play(_slip_sound)
	Feel.vibrate(0.3, 0.2, 0.12)
	if _strikes < strikes_allowed():
		shake(0.3)
		return
	_wakings += 1
	_strikes = 0
	_roar_until = _b + ROAR_BEATS
	_steps = _steps / STRETCH * STRETCH
	_way_to = float(_steps) / STEPS_TO_CROSS
	_popup("HOOOONK!", Vector3(0, ORGAN_HEIGHT * 0.8, 1.5), Color(1.0, 0.62, 0.5), 1.6)
	_roar()


func _roar() -> void:
	shake(1.5)
	_shockwave(Vector3(0, 0.15, 0), Color(0.75, 0.9, 1.0, 0.8), POND_R, 0.9)
	_play(SNORE_SOUND, 0.6, 4.0, 0.9)
	_play(ChipSynth.one_shot("saw", 31, 1.1, 0.6), 1.0, 0.0)
	Feel.vibrate(0.8, 0.9, 0.5)


func _snore() -> void:
	_popup("Zzz", Vector3(-1.2, 3.4, 1.6), Color(0.8, 0.85, 1.0))
	_play(SNORE_SOUND, 0.85, 0.0, 1.2, clock.seconds_per_beat() * 0.9)


func _win() -> void:
	_state = "won"
	_start_at = _clock
	_strikes = 0
	_left = int((song_beats() - (_b - _origin)) * clock.seconds_per_beat())
	GameState.set_flag(DONE_FLAG)
	MinigameLink.went("won")
	if _left > _best:
		_best = _left
		GameState.set_flag(BEST_FLAG, _best)
	_burst(_bank(1.0) + Vector3(0, 0.3, 0), GOLD, 40, 6.0, 0.07)
	_play(_done_sound)
	_play(_done_sound, 1.5, -3.0)
	Feel.rumble(&"heavy")
	_say("Not a peep! Pip's across!" if _slips == 0 else "Pip's across!")


func _lose() -> void:
	MinigameLink.went("close" if _way_to >= 0.6 else "low")
	_state = "over"
	_start_at = _clock
	_roar()
	_say("The lullaby's over, and it's awake!")


# --- Words and marks ---

func _draw_hud() -> void:
	if _state == "playing":
		_draw_lane()
	if _state in ["playing", "won"]:
		_draw_top()


## The beats to come, sliding left to the ring.
func _draw_lane() -> void:
	_hud.draw_rect(Rect2(RING_X - 110, LANE_Y - 52, LANE_END - RING_X + 110, 104), Color(0.05, 0.05, 0.14, 0.72))
	var ring := Vector2(RING_X, LANE_Y)
	_hud.draw_arc(ring, 43.0, 0.0, TAU, 40, INK, 16.0)
	_hud.draw_arc(ring, 43.0 + 5.0 * pulse, 0.0, TAU, 40, GOLD, 8.0)
	if _roaring():
		_draw_words("It's up! Back to the last stone...", Vector2(1040, LANE_Y + 14), 40, Color(1, 0.6, 0.5))
		return
	for i in range(0, AHEAD + 1):
		var n := floori(_b) + i
		var x := RING_X + (n - _b) * BEAT_GAP
		var k := _kind(n)
		if k == "" or x > LANE_END - 30.0 or n < ceili(_roar_until):
			continue
		var gone := clampf((RING_X - x) / 90.0, 0.0, 1.0)
		var fade := (1.0 - gone) * clampf((LANE_END - x) / 150.0, 0.0, 1.0)
		if k == "z":
			_draw_words("Zz", Vector2(x, LANE_Y + 16), 48, Color(0.55, 0.7, 1.0, fade))
		elif n != _acted:
			_draw_foot(Vector2(x, LANE_Y), (n - _origin) % 2 == 0, Color(1, 1, 1, fade))
	var wait := _origin - _b
	if wait > 0.0:
		_draw_words("Ready..." if wait > 1.0 else "Shhh!", Vector2(960, 470), 72, GOLD, 16)


## A little footprint, toes to the right, the way Pip is going.
func _draw_foot(at: Vector2, left: bool, colour: Color) -> void:
	var side := -8.0 if left else 8.0
	_oval(at + Vector2(-5, side), Vector2(23, 14), colour)
	for toe in 3:
		_hud.draw_circle(at + Vector2(23 - absf(toe - 1.0) * 4.0, side + (toe - 1.0) * 11.0), 5.5, colour)


## The Organ's mood and what's left of the lullaby, top centre.
func _draw_top() -> void:
	var line := Rect2(710, 56, 500, 22)
	var left := lullaby_left() if _state == "playing" else float(_left) / (song_beats() * clock.seconds_per_beat())
	_draw_words("Lullaby", Vector2(960, 42), 34)
	var low := left < 0.2 and fmod(_clock, 0.5) < 0.25
	_draw_bar(line, left, Color(1.0, 0.45, 0.36) if low else Color(0.75, 0.88, 1.0), INK)
	if _state != "playing":
		return
	# One eye for each slip it will stand.
	var eyes := strikes_allowed()
	for i in eyes:
		var at := Vector2(960 + (i - (eyes - 1) / 2.0) * 92.0, 122)
		if _roaring() or i < _strikes:
			_oval(at, Vector2(37, 28), INK)
			_oval(at, Vector2(31, 22), Color(1, 0.95, 0.6))
			_hud.draw_circle(at, 11.0, Color(0.7, 0.08, 0.08))
		else:
			_hud.draw_arc(at + Vector2(0, -8), 28.0, 0.35, PI - 0.35, 14, INK, 15.0)
			_hud.draw_arc(at + Vector2(0, -8), 28.0, 0.35, PI - 0.35, 14, Color(0.8, 0.86, 1.0), 6.0)


func _oval(at: Vector2, radii: Vector2, colour: Color) -> void:
	_hud.draw_set_transform(at, 0.0, Vector2(radii.x / radii.y, 1.0))
	_hud.draw_circle(Vector2.ZERO, radii.y, colour)
	_hud.draw_set_transform(Vector2.ZERO)


func _words() -> String:
	var talk := _button(&"talk")
	match _state:
		"idle":
			return "Press %s as each footprint reaches the gold ring, and Pip creeps one step.\nHold still on a Zz: that's a snore. Slip up too often and the Organ wakes.\nGet past before the lullaby ends.\n%s: start%s" % [talk, talk, _leave_words()]
		"won":
			return "%s of lullaby to spare%s.     Best: %s\n%s: tiptoe again%s" % [_count(_left, "second"),
					"" if _slips == 0 else ", with %s" % _count(_slips, "slip"), _count(_best, "second"), talk, _leave_words()]
		"over":
			return "Pip got %d steps of %d.\n%s: try again%s" % [_steps, STEPS_TO_CROSS, talk, _leave_words()]
	return ""
