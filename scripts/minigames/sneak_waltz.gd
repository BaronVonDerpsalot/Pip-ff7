class_name SneakWaltz
extends RefCounted
## Pip, in a maid's cap, dances with Croaksworth and edges him toward the desk (SneakHeist, the study; THE-415).
##   - Three beats to the bar. On the first two he steps where the arrow says; on the third, the gold one, he may lead a tile any way.
##     Left alone on the gold one, Croaksworth leads, back toward the middle.
##   - A wrong step, a late one or walking him into the furniture treads on his toes: that fills the ring. Good steps empty it.
##   - They turn a quarter each bar. Beside the desk, with Croaksworth's back to it, Talk lifts the letters. Any other time he sees the hand.

const TUNE := preload("res://assets/music/mushroom/mushroom_waltz.ogg")
const SLOW := 0.78                 ## how fast the tune is played
const BEAT := 60.0 / 138.0 / SLOW
const WINDOW := 0.2                ## seconds either side of a beat
const LEAD_IN := 6                 ## beats before the first step
const LEARNING := 18               ## toes hurt half as much till then
const WAYS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const TURNS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]
const SAYS := ["You. You'll do. Arms up.", "One, two, three. I'm the one. You're the rest.", "I'm not nervous. My knees are.",
		"Tonight there'll be a band. Not MY band. Hers.", "She'll play it too fast. She always does.", "You're very short for a maid.",
		"I shall dance with nobody. It's more dignified.", "She used to count out loud. It was very annoying.", "It's very quiet, not being annoyed.",
		"Don't look at the desk. Nothing's in the desk.", "You're better at this than the hat stand."]
const TOES := ["Ow.", "My TOE.", "That's my good foot!", "OTHER left."]

var tile := SneakHeistRooms.DANCE_FROM
var turn := 0                      ## which of TURNS he faces
var toes := 0
var _game: SneakHeist
var _t := 0.0
var _calls := {}                   ## beat: way
var _done := {}                    ## beat: how it went ("good", "bad", "led")
var _said := 0
var _held: Array[Vector2i] = []    ## the ways being pushed, so each push counts once
var _shown := Vector3.ZERO
var _angle := 0.0
var _sway := Vector3.ZERO
var _music: AudioStreamPlayer
var _over := false


static func tile_at(t: Vector2i) -> Vector3:
	return Vector3(t.x * SneakHeistRooms.TILE, 0, t.y * SneakHeistRooms.TILE)


static func can_dance_on(t: Vector2i) -> bool:
	var half := SneakHeistRooms.DANCE_HALF
	return absi(t.x) <= half.x and absi(t.y) <= half.y and t != SneakHeistRooms.DESK and t not in SneakHeistRooms.FURNITURE


func _init(game: SneakHeist) -> void:
	_game = game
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


func stop() -> void:
	_over = true
	_music.queue_free()


func words() -> String:
	if _t < LEAD_IN * BEAT + 9.0:
		return "Step where the arrows say, on the beat. On the gold one, lead: any way you like."
	if by_desk():
		return "%s when he's got his back to the desk." % _game._button(&"talk")
	return "Lead him to the desk."


func step(delta: float) -> void:
	_t += delta
	_catch_up(delta)
	var beat := floori(_t / BEAT)
	for b in range(beat, beat + 7):
		if b % 3 != 2 and not _calls.has(b):
			_calls[b] = WAYS[_game._rng.randi() % WAYS.size()]
	if _game.autopilot:
		_bot()
	else:
		_read_pushes()
	if _over:
		return
	var gone := floori((_t - WINDOW) / BEAT)   # the last beat it's too late for
	if gone >= LEAD_IN and not _done.has(gone):
		if gone % 3 == 2:
			_done[gone] = "led"
			_he_leads()
		else:
			_toe(gone, 0.16)
	if _over:
		return
	var bar := beat / 3
	if beat % 3 == 0 and not _done.has("bar%d" % bar):
		_done["bar%d" % bar] = "turned"
		turn = (turn + 1) % TURNS.size()
		if bar % 2 == 0 and _said < SAYS.size():
			_game._popup_flat(SAYS[_said], Vector2(960, 330), Color.WHITE, 3.0)   # across the top: long, and he is often by a wall
			_game._voice.say("frog", SAYS[_said])
			_said += 1
	_move_them(delta)


## Keeps the beat with the tune: what is heard, not what has been counted.
func _catch_up(_delta: float) -> void:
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


## A push one way: judged against the nearest beat.
func press(way: Vector2i) -> void:
	var b := roundi(_t / BEAT)
	if b < LEAD_IN or _done.has(b):
		return
	if absf(_t - b * BEAT) > WINDOW:
		_toe(-1, 0.08)
		return
	if b % 3 == 2:
		_done[b] = "good"
		_lead(way)
	elif way == _calls[b]:
		_done[b] = "good"
		_sway = Vector3(way.x, 0, way.y) * 0.45
		_game.seen = maxf(0.0, _game.seen - 0.07)
		_game._play(preload("res://assets/audio/pokes/ting.ogg"), 1.0 + 0.12 * (b % 3), -14.0)
	else:
		_toe(b, 0.16)


func _lead(way: Vector2i) -> void:
	var to := tile + way
	if can_dance_on(to):
		tile = to
	elif to == SneakHeistRooms.DESK:   # a twirl on the spot keeps them there
		_sway = Vector3(way.x, 0, way.y) * 0.3
	else:
		_toe(-1, 0.12)


## Nobody led, so he does: a step back toward the middle.
func _he_leads() -> void:
	var best := tile
	for way in WAYS:
		if can_dance_on(tile + way) and (tile + way).length_squared() < best.length_squared():
			best = tile + way
	tile = best


func _toe(beat: int, hurt: float) -> void:
	if beat >= 0:
		_done[beat] = "bad"
	toes += 1
	var b := roundi(_t / BEAT)
	_game.seen = minf(1.0, _game.seen + hurt * (0.5 if b < LEARNING else 1.0))
	_game._popup(TOES[_game._rng.randi() % TOES.size()], _shown + Vector3(0, 2.0, 0), SneakTest.WATCH, 0.9)
	_game._play(preload("res://assets/audio/pokes/squeak.ogg"), 0.8, -8.0)
	if _game.seen >= 1.0:
		_game._caught()


func by_desk() -> bool:
	var d := SneakHeistRooms.DESK - tile
	return absi(d.x) + absi(d.y) == 1


## Croaksworth's back is to it.
func back_to_it() -> bool:
	return by_desk() and TURNS[turn] == tile - SneakHeistRooms.DESK


func grab() -> void:
	if _over:
		return
	if back_to_it():
		_game.got_letters()
	elif by_desk():
		_game._popup("What's that hand doing?", _shown + Vector3(0, 2.4, 0), SneakTest.WATCH, 1.4)
		_toe(-1, 0.3)
	else:
		_game._popup("too far", _game.over_pip(1.9), SneakTest.HID, 0.8)


# --- What is seen ---

func _yaw_of(way: Vector2i) -> float:
	return atan2(way.x, way.y)


## Pip is in front of him, so they turn about each other.
func _move_them(delta: float) -> void:
	_shown = _shown.lerp(tile_at(tile), 1.0 - exp(-7.0 * delta))
	_angle = lerp_angle(_angle, _yaw_of(TURNS[turn]), 1.0 - exp(-6.0 * delta))
	_sway = _sway.lerp(Vector3.ZERO, 1.0 - exp(-7.0 * delta))
	var ahead := Vector3(sin(_angle), 0, cos(_angle))
	var up := Vector3(0, 0.1 * absf(sin(PI * _t / BEAT)), 0)
	var g: Dictionary = _game.guards[0]
	g.at = _shown + _sway - ahead * 0.42 + up
	g.yaw = _angle
	_game.pip_at = _shown + _sway + ahead * 0.42 + up
	_game.pip_yaw = _angle + PI
	_game.pip_play("pip_walk", 0.9)


func draw(hud: Node2D) -> void:
	const AT := Vector2(620, 850)
	const GAP := 210.0
	_game._draw_plate(Rect2(AT.x - 120.0, AT.y - 85.0, 1000.0, 170.0))
	var pulse := 1.0 - fposmod(_t / BEAT, 1.0)
	hud.draw_arc(AT, 62.0 + 10.0 * pulse, 0.0, TAU, 40, Color.WHITE, 6.0)
	var now := _t / BEAT
	for b in range(floori(now) - 1, floori(now) + 6):
		if b < 0:
			continue
		var x := AT.x + (b - now) * GAP
		if x < AT.x - 110.0 or x > AT.x + 860.0:
			continue
		var at := Vector2(x, AT.y)
		if b < LEAD_IN:
			_game._draw_words(["one", "two", "three"][b % 3], at + Vector2(0, 14), 40, Color(1, 1, 1, 0.7))
			continue
		var how: String = _done.get(b, "")
		if how == "good":
			hud.draw_circle(at, 20.0 + 14.0 * pulse, Color(0.6, 1.0, 0.7, 0.8))
		elif b % 3 == 2:
			for way in WAYS:
				_arrow(hud, at + Vector2(way) * 27.0, way, 17.0, SneakTest.GOLD if how == "" else Color(0.6, 0.6, 0.6))
		else:
			_arrow(hud, at, _calls.get(b, Vector2i.UP), 42.0, SneakTest.WATCH if how == "bad" else Color.WHITE)
	if _game.seen > 0.0:
		var ring := _game.on_screen(_shown + Vector3(0, 2.3, 0))
		hud.draw_arc(ring, 30.0, 0.0, TAU, 32, SneakTest.INK, 16.0)
		hud.draw_arc(ring, 30.0, -PI / 2, -PI / 2 + TAU * _game.seen, 32, SneakTest.GOLD.lerp(SneakTest.WATCH, _game.seen), 10.0)
	var desk := _game.on_screen(tile_at(SneakHeistRooms.DESK) + Vector3(0, 1.9, 0))
	if back_to_it():
		_game._draw_words("NOW: %s" % _game._button(&"talk"), desk, 46, SneakTest.GOLD)
	else:
		_game._draw_words("the letters", desk, 30, Color(1.0, 0.75, 0.82, 0.8))


func _arrow(hud: Node2D, at: Vector2, way: Vector2i, size: float, colour: Color) -> void:
	var f := Vector2(way)
	var s := Vector2(-f.y, f.x)
	var points := PackedVector2Array([at + f * size, at - f * size * 0.6 + s * size * 0.85, at - f * size * 0.6 - s * size * 0.85])
	hud.draw_colored_polygon(points, colour)
	points.append(points[0])
	hud.draw_polyline(points, SneakTest.INK, 5.0)


# --- The autopilot ---

func _bot() -> void:
	var b := roundi(_t / BEAT)
	if back_to_it() and _t > LEAD_IN * BEAT:
		grab()
		return
	if b < LEAD_IN or _done.has(b) or absf(_t - b * BEAT) > 0.08:
		return
	press(_calls[b] if b % 3 != 2 else way_to_desk(tile))


## The first step of the shortest way to the desk; toward the desk itself once beside it.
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
