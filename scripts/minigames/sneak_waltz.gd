class_name SneakWaltz
extends RefCounted
## Pip, in a maid's cap, dances with Croaksworth and edges him toward the desk (SneakHeist, the study; THE-415).
##   - Three beats to the bar, and Pip has one thing to do in each, on ONE. All of it is shown on the floor round their feet: a ring
##     closes on them, and when it gets there he steps.
##   - A white arrow is Croaksworth's step: go that way. Gold arrows are Pip's: any of them, and they both move a tile.
##     One white bar, then two gold ones. Left alone on gold, Croaksworth leads, back toward the middle, but stays by the desk.
##   - First a lesson (LESSON), which waits for him and hurts nobody.
##   - A wrong or missed white step, or walking him into the furniture, treads on his toes: that fills the ring over them. Good steps empty it.
##   - They turn a quarter each bar. His gaze is on the floor like everybody else's: with the desk outside it, Talk lifts the letters.

const TUNE := preload("res://assets/music/mushroom/mushroom_waltz.ogg")
const SLOW := 0.78                 ## how fast the tune is played
const BEAT := 60.0 / 138.0 / SLOW
const BAR := BEAT * 3.0
const WINDOW := 0.3                ## seconds either side of ONE
const LEAD_IN := 3                 ## bars before the first step
const TOE := 0.2                   ## how much of the ring a trodden toe is
const GOOD := 0.1                  ## and how much a good step takes off it
const GAZE := 1.75                 ## radians either side of where he faces that he would see a hand
const GAZE_LONG := 3.4
const WAYS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const TURNS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]
## The lesson: what he says, whose step it is, and how many good ones before he goes on.
const LESSON := [
	["Follow me. When the ring shuts, step where the white arrow goes.", "his", 3],
	["Now you take me somewhere. Gold arrows: pick one.", "pips", 2],
]
const SAYS := ["Good. One of mine, two of yours. Off we go.", "I'm not nervous. My knees are.",
		"Tonight there'll be a band. Not MY band. Hers.", "She'll play it too fast. She always does.", "You're very short for a maid.",
		"I shall dance with nobody. It's more dignified.", "She used to count out loud. It was very annoying.", "It's very quiet, not being annoyed.",
		"Don't look at the desk. Nothing's in the desk.", "You're better at this than the hat stand."]
const TOES := ["Ow.", "My TOE.", "That's my good foot!", "OTHER left."]

var tile := SneakHeistRooms.DANCE_FROM
var turn := 0                      ## which of TURNS he faces
var toes := 0
var lesson := 0                    ## which part of LESSON; past its end, they are really dancing
var _learnt := 0                   ## good ones in this part of it
var _from_bar := LEAD_IN           ## the bar the real dance began on
var _game: SneakHeist
var _t := 0.0
var _calls := {}                   ## bar: the way his step goes
var _done := {}                    ## bar: how it went ("good", "bad", "led")
var _turned := -1                  ## the last bar they turned on
var _said := 0
var _held: Array[Vector2i] = []    ## the ways being pushed, so each push counts once
var _shown := Vector3.ZERO
var _angle := 0.0
var _sway := Vector3.ZERO
var _music: AudioStreamPlayer
var _over := false
var _floor: Node3D                 ## the arrows, the ring and his gaze
var _arrows := {}                  ## way: MeshInstance3D
var _ring: MeshInstance3D
var _feet: MeshInstance3D
var _gaze: MeshInstance3D


static func tile_at(t: Vector2i) -> Vector3:
	return Vector3(t.x * SneakHeistRooms.TILE, 0, t.y * SneakHeistRooms.TILE)


static func can_dance_on(t: Vector2i) -> bool:
	var half := SneakHeistRooms.DANCE_HALF
	return absi(t.x) <= half.x and absi(t.y) <= half.y and t != SneakHeistRooms.DESK and t not in SneakHeistRooms.FURNITURE


func _init(game: SneakHeist, taught := false) -> void:
	_game = game
	if taught:
		lesson = LESSON.size()
	_shown = game.pip_at
	_angle = _yaw_of(TURNS[turn])
	_music = AudioStreamPlayer.new()
	var tune := TUNE.duplicate() as AudioStreamOggVorbis
	tune.loop = true
	_music.stream = tune
	_music.pitch_scale = SLOW
	_music.bus = GameSettings.bus("Music")
	_music.volume_db = -5.0
	game.add_child(_music)
	_music.play()
	_lay_floor()


func stop() -> void:
	_over = true
	_music.queue_free()
	_floor.queue_free()


func words() -> String:
	if learning():
		return LESSON[lesson][0]
	if by_desk():
		return "%s for the letters, when he can't see the desk." % _game._button(&"talk")
	return "White arrow: his step. Gold: yours. Take him over to the desk."


func learning() -> bool:
	return lesson < LESSON.size()


## Whose step bar `b` is: "his", "pips", or "" before they begin.
func whose(b: int) -> String:
	if b < LEAD_IN:
		return ""
	if learning():
		return LESSON[lesson][1]
	return "his" if (b - _from_bar) % 3 == 0 else "pips"


## The way his step goes in bar `b`.
func call_of(b: int) -> Vector2i:
	if not _calls.has(b):
		_calls[b] = WAYS[_game._rng.randi() % WAYS.size()]
	return _calls[b]


func step(delta: float) -> void:
	_t += delta
	_catch_up()
	if _game.autopilot:
		_bot()
	else:
		_read_pushes()
	if _over:
		return
	var gone := floori((_t - WINDOW) / BAR)   # the last bar it's too late for
	if whose(gone) != "" and not _done.has(gone):
		if learning():
			_done[gone] = "led"   # it comes round again
		elif whose(gone) == "pips":
			_done[gone] = "led"
			_he_leads()
		else:
			_toe(gone)
	if _over:
		return
	# They turn half way through a bar, when nobody is being asked to do anything.
	var half := floori(_t / BAR - 0.5)
	if half > _turned and half >= LEAD_IN:
		_turned = half
		turn = (turn + 1) % TURNS.size()
		if not learning() and (half - _from_bar) % 3 == 0 and _said < SAYS.size():
			_game._popup_flat(SAYS[_said], Vector2(960, 200), Color.WHITE, 3.4)
			_game._voice.say("frog", SAYS[_said])
			_said += 1
	_move_them(delta)
	_show_floor()


## Keeps the beat with the tune: what is heard, not what has been counted.
func _catch_up() -> void:
	if _game.autopilot or not _music.playing or Engine.time_scale != 1.0:
		return
	var long := _music.stream.get_length() / SLOW
	var heard := (_music.get_playback_position() + AudioServer.get_time_since_last_mix() * SLOW) / SLOW - AudioServer.get_output_latency()
	var off := wrapf(heard - _t, -long * 0.5, long * 0.5)
	if absf(off) < 0.3:
		_t += off * 0.1


## Every way newly pushed, whatever else is still down: rolling from one arrow to the next is two pushes, and letting go of
## the first afterwards is none. A stick between two ways counts as the one it leans to more.
func _read_pushes() -> void:
	var down: Array[Vector2i] = []
	var fresh := Vector2i.ZERO
	var most := 0.5
	for i in WAYS.size():
		var strength := Input.get_action_strength(["move_left", "move_right", "move_up", "move_down"][i])
		if strength > 0.5:
			down.append(WAYS[i])
			if not _held.has(WAYS[i]) and strength > most:
				fresh = WAYS[i]
				most = strength
	_held = down
	if fresh != Vector2i.ZERO:
		press(fresh)


## A push one way: judged against the nearest ONE. Between times it costs nothing, he is only told to wait.
func press(way: Vector2i) -> void:
	var b := roundi(_t / BAR)
	if whose(b) == "" or _done.has(b):
		return
	if absf(_t - b * BAR) > WINDOW:
		_game._popup("wait for it...", _shown + Vector3(0, 2.0, 0), SneakTest.HID, 0.6)
		return
	if whose(b) == "pips":
		if _lead(way):
			_well_done(b)
		else:
			_toe(b)
	elif way == call_of(b):
		_sway = Vector3(way.x, 0, way.y) * 0.6
		_well_done(b)
	else:
		_toe(b)


func _well_done(b: int) -> void:
	_done[b] = "good"
	_game.seen = maxf(0.0, _game.seen - GOOD)
	_game._play(preload("res://assets/audio/pokes/ting.ogg"), 1.0 if whose(b) == "his" else 1.25, -10.0)
	_game._shockwave(_shown + Vector3(0, 0.12, 0), Color(0.6, 1.0, 0.7), 1.3, 0.3)
	if not learning():
		return
	_learnt += 1
	if _learnt >= int(LESSON[lesson][2]):
		_learnt = 0
		lesson += 1
		if not learning():
			_from_bar = b + 1
			_game.taught = true


## Takes him a tile that way. False if there's something in it. Into the desk, they twirl on the spot.
func _lead(way: Vector2i) -> bool:
	if tile + way == SneakHeistRooms.DESK:
		return true
	if not can_dance_on(tile + way):
		return false
	tile += way
	return true


## Nobody led, so he does: a step back toward the middle. Beside the desk he is happy where he is, so Pip can wait for his moment.
func _he_leads() -> void:
	if by_desk():
		return
	var best := tile
	for way in WAYS:
		if can_dance_on(tile + way) and (tile + way).length_squared() < best.length_squared():
			best = tile + way
	tile = best


func _toe(bar: int) -> void:
	if bar >= 0:
		_done[bar] = "bad"
	_game._popup(TOES[_game._rng.randi() % TOES.size()], _shown + Vector3(0, 2.0, 0), SneakTest.WATCH, 0.9)
	_game._play(preload("res://assets/audio/pokes/squeak.ogg"), 0.8, -8.0)
	if learning():
		return
	toes += 1
	_game.seen = minf(1.0, _game.seen + TOE)
	if _game.seen >= 1.0:
		_game._caught()


func by_desk() -> bool:
	var d := SneakHeistRooms.DESK - tile
	return absi(d.x) + absi(d.y) == 1


## The desk is outside his gaze.
func back_to_it() -> bool:
	var d := Vector2(SneakHeistRooms.DESK - tile)
	return by_desk() and absf(Vector2(TURNS[turn]).angle_to(d)) > GAZE


func grab() -> void:
	if _over:
		return
	if back_to_it():
		_game.got_letters()
	elif by_desk():
		_game._popup("What's that hand doing?", _shown + Vector3(0, 2.4, 0), SneakTest.WATCH, 1.4)
		_toe(-1)
	else:
		_game._popup("too far", _game.over_pip(1.9), SneakTest.HID, 0.8)


# --- What is seen ---

func _yaw_of(way: Vector2i) -> float:
	return atan2(way.x, way.y)


## Pip is in front of him, so they turn about each other.
func _move_them(delta: float) -> void:
	_shown = _shown.lerp(tile_at(tile), 1.0 - exp(-7.0 * delta))
	_angle = lerp_angle(_angle, _yaw_of(TURNS[turn]), 1.0 - exp(-6.0 * delta))
	_sway = _sway.lerp(Vector3.ZERO, 1.0 - exp(-5.0 * delta))
	var ahead := Vector3(sin(_angle), 0, cos(_angle))
	var up := Vector3(0, 0.1 * absf(sin(PI * _t / BEAT)), 0)
	var g: Dictionary = _game.guards[0]
	g.at = _shown + _sway - ahead * 0.42 + up
	g.yaw = _angle
	_game.pip_at = _shown + _sway + ahead * 0.42 + up
	_game.pip_yaw = _angle + PI
	_game.pip_play("pip_walk", 0.9)


func _lay_floor() -> void:
	_floor = Node3D.new()
	_game.add_child(_floor)
	var arrow := ImmediateMesh.new()
	arrow.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector3 in [Vector3(0, 0, 0.5), Vector3(-0.5, 0, -0.05), Vector3(0.5, 0, -0.05), Vector3(-0.2, 0, -0.05), Vector3(-0.2, 0, -0.45), Vector3(0.2, 0, -0.05),
			Vector3(0.2, 0, -0.05), Vector3(-0.2, 0, -0.45), Vector3(0.2, 0, -0.45)]:
		arrow.surface_add_vertex(p)
	arrow.surface_end()
	for way in WAYS:
		var mat := _game._glow(Color.WHITE, true)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var mi := _game._part(_floor, arrow, Vector3(way.x, 0.14, way.y) * Vector3(SneakHeistRooms.TILE, 1, SneakHeistRooms.TILE), mat)
		mi.rotation.y = _yaw_of(way)
		_arrows[way] = mi
	_feet = _game._part(_floor, _game._ring_mesh(0.95, 0.1), Vector3(0, 0.12, 0), _game._glow(Color.WHITE, true))
	_ring = _game._part(_floor, _game._ring_mesh(1.0, 0.09), Vector3(0, 0.13, 0), _game._glow(Color.WHITE, true))
	var look := ImmediateMesh.new()
	look.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 20:
		for v: Array in [[0.0, k], [GAZE_LONG, k + 1], [GAZE_LONG, k]]:
			var a := lerpf(-GAZE, GAZE, float(v[1]) / 20.0)
			look.surface_set_color(Color(1, 1, 1, 0.34 if v[0] == 0.0 else 0.1))
			look.surface_add_vertex(Vector3(sin(a) * float(v[0]), 0.09, cos(a) * float(v[0])))
	look.surface_end()
	var red := _game._glow(SneakTest.WATCH, true)
	red.vertex_color_use_as_albedo = true
	red.cull_mode = BaseMaterial3D.CULL_DISABLED
	red.render_priority = -1   # under the arrows
	_gaze = _game._part(_floor, look, Vector3.ZERO, red)


## The bar whose step is being asked for now: this one until its time is past, then the next.
func asked() -> int:
	return floori((_t - WINDOW) / BAR) + 1


func _show_floor() -> void:
	_floor.position = Vector3(_shown.x, 0, _shown.z)
	var b := asked()
	var who := whose(b)
	var left := b * BAR - _t
	var near := clampf(left / (BAR - WINDOW), 0.0, 1.0)
	var colour := SneakTest.GOLD if who == "pips" else Color.WHITE
	var on := not _done.has(b) and who != ""
	for way: Vector2i in _arrows:
		var mi: MeshInstance3D = _arrows[way]
		mi.visible = on and (can_dance_on(tile + way) if who == "pips" else way == call_of(b))
		mi.scale = Vector3.ONE * (1.0 if who == "pips" else 1.35) * (1.0 + 0.25 * (1.0 - near))
		(mi.material_override as StandardMaterial3D).albedo_color = Color(colour, lerpf(1.0, 0.55, near))
	_ring.visible = on
	_ring.scale = Vector3(1, 0.5, 1) * lerpf(0.95, 3.0, near) + Vector3(0, 0.25, 0)
	(_ring.material_override as StandardMaterial3D).albedo_color = Color(colour, lerpf(1.0, 0.35, near))
	_feet.visible = on
	var now := absf(left) <= WINDOW
	(_feet.material_override as StandardMaterial3D).albedo_color = Color(0.6, 1.0, 0.7) if now else Color(colour, 0.6)
	_gaze.visible = not learning()
	_gaze.rotation.y = _angle


## Close on the two of them, with the desk in the picture.
func view() -> Dictionary:
	var desk := tile_at(SneakHeistRooms.DESK)
	var gap := _shown.distance_to(desk)
	var mid := _shown if learning() else _shown.lerp(desk, 0.36)
	var back := 0.72 if learning() else clampf(0.62 + gap * 0.028, 0.66, 1.0)
	return {"position": mid + Vector3(0, 11.5, 11.0) * back, "look_at": mid + Vector3(0, 0.6, 0), "fov": 40.0}


func draw(hud: Node2D) -> void:
	var over := _game.on_screen(_shown + Vector3(0, 2.3, 0))
	var b := asked()
	if b < LEAD_IN and _t > 0.0:   # he counts them in
		_game._draw_words(["One", "Two", "Three"][clampi(floori(fposmod(_t, BAR) / BEAT), 0, 2)], over, 54, Color.WHITE)
	elif _game.seen > 0.0:
		hud.draw_arc(over, 30.0, 0.0, TAU, 32, SneakTest.INK, 16.0)
		hud.draw_arc(over, 30.0, -PI / 2, -PI / 2 + TAU * _game.seen, 32, SneakTest.GOLD.lerp(SneakTest.WATCH, _game.seen), 10.0)
	if learning():
		_game._draw_words("%d of %d" % [_learnt, LESSON[lesson][2]], over + Vector2(0, -52), 34, SneakTest.GOLD)
		return
	var desk := _game.on_screen(tile_at(SneakHeistRooms.DESK) + Vector3(0, 1.9, 0))
	if back_to_it():
		_game._draw_words("NOW: %s" % _game._button(&"talk"), desk, 54, SneakTest.GOLD)
	else:
		_game._draw_words("wait till he can't see it" if by_desk() else "the letters", desk, 32, Color(1.0, 0.75, 0.82))


# --- The autopilot ---

func _bot() -> void:
	var b := roundi(_t / BAR)
	if back_to_it() and not learning():
		grab()
		return
	if whose(b) == "" or _done.has(b) or absf(_t - b * BAR) > 0.08:
		return
	if whose(b) == "his":
		press(call_of(b))
	elif learning():
		for way in WAYS:
			if can_dance_on(tile + way):
				press(way)
				return
	elif not by_desk():
		press(way_to_desk(tile))


## The first step of the shortest way to a tile beside the desk.
static func way_to_desk(from: Vector2i) -> Vector2i:
	var far := {SneakHeistRooms.DESK: 0}
	var next: Array[Vector2i] = [SneakHeistRooms.DESK]
	while not next.is_empty():
		var t: Vector2i = next.pop_front()
		for way in WAYS:
			if not far.has(t + way) and can_dance_on(t + way):
				far[t + way] = far[t] + 1
				next.append(t + way)
	for way in WAYS:
		if far.get(from + way, 99) < far.get(from, 99):
			return way
	return Vector2i.ZERO
