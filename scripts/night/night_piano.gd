class_name NightPiano
extends RhythmStage3D
## Pip's piano (THE-287), in two scenes of lines/cutscenes.txt, whose `piano ...` steps (Cinema3D) call the functions here in turn.
## `== night_piano`: after the finale, with everyone in bed, he finds a piano on the Green, makes sure nobody is looking, and
## plays the whole song, beautifully. There is nothing to press: it is a performance, filmed in SHOTS that cut on the beat, with
## a small Skip in the bottom corner.
## `== murk_push`, with its music on this machine, is the long one: the band gets together round him (MurkBand, `band` here).
## `== murk_push`: set down with `foe`, it is a game, and how the murk is beaten. Notes come out of the strings to their places
## at the foot of the picture. The murk stands over him while he plays, each note caught pushes it back and each one missed lets it
## creep in. If it is still standing when the song should end, the song goes on until it isn't: that can take longer, but it
## can't be lost. How-to and what the music may be: docs/recipes/night-piano.md.
## Controls: move_* for the arrows, piano_* (pad X A Y B, keys J K I L) for the buttons.

## The song: the first of these that is on this machine. The first is private (docs/recipes/music.md).
const SONGS: Array[Array] = [
	["res://local_music/choir/piano_low.ogg", "res://local_music/choir/piano_mid.ogg", "res://local_music/choir/piano_high.ogg"],
	["res://local_music/choir/low.ogg", "res://local_music/choir/mid.ogg", "res://local_music/choir/high.ogg"],
	["res://assets/music/nursery/brahms_lullaby.ogg"],
]
## The night's own song, all five minutes of it: private as well. When it is there the performance is the film cut to it (NightFilm).
const NIGHT_SONG := "res://local_music/choir/night_love.ogg"
## The buttons in lane order (left, bottom, top, right on a pad), under the right hand on J K I L. Made at run time, as PipMoves' are.
const BUTTONS: Array[Array] = [[&"piano_x", JOY_BUTTON_X, KEY_J], [&"piano_a", JOY_BUTTON_A, KEY_K], [&"piano_y", JOY_BUTTON_Y, KEY_I],
	[&"piano_b", JOY_BUTTON_B, KEY_L]]
const COLOURS: Array[Color] = [Color("f3a6c8"), Color("a9c8ff"), Color("b9b0ff"), Color("ffc9a0"), Color("6fb8ff"), Color("8fe39a"),
	Color("ffe07a"), Color("ff8f8f")]
## Where each lane's place is, laid out as on a pad: the arrows in the D-pad's cross on the left, the four buttons in
## their diamond on the right. Lane order in each: left, bottom, top, right.
const PADS: Array[Vector2] = [Vector2(560, 868), Vector2(1360, 868)]
const SPOTS: Array[Vector2] = [Vector2(-104, 0), Vector2(0, 96), Vector2(0, -96), Vector2(104, 0)]
## Seconds a note takes from the strings to the row.
const LEAD := 2.0
## How near the beat counts, in seconds: a lullaby's worth of room.
const NEAR := 0.17
const DEAD_ON := 0.065
## After this many missed in a row the player is listening, not playing: the tune comes back whole.
const LISTENING := 6
## Where he sits and stands and which way he faces (stage space, degrees).
const FACING := 94.0
const PIANO_AT := Vector3(-0.5, 0, -0.2)
const STAND_AT := Vector3(-0.98, 0, 0.06)
## His song against the murk: about how many seconds of it, and how much longer it may go on if the murk is still up.
const FIGHT := 66.0
const ENCORE := 40.0
## The share of the notes that beats it in time, and what a miss gives back, in notes.
const ENOUGH := 0.85
const GIVES_BACK := 0.35
## Where the murk stands at its strongest and once it is beaten: how high, and how many metres off its front is.
const MURK_STRONG := Vector2(0.98, 13.0)
const MURK_BEATEN := Vector2(0.42, 23.0)
## Notes caught running for a great push.
const RUN := 8
## Presses that all land early or all late are the screen or the speakers, not the player: up to this much is allowed for.
const LEAN := 0.09
const FIGHT_SECONDS := 9.0
const FIGHT_VIEWS: Array[Array] = [
	[Vector3(0.7, 1.3, 5.0), Vector3(-0.2, 1.5, 0.0), 52.0], [Vector3(0.2, 1.1, 4.6), Vector3(-0.2, 1.45, 0.0), 52.0],
	[Vector3(1.9, 1.0, 4.2), Vector3(-0.3, 1.5, 0.0), 54.0], [Vector3(-1.8, 1.6, 4.4), Vector3(-0.3, 1.35, 0.0), 52.0],
	[Vector3(0.5, 2.2, 6.0), Vector3(-0.2, 1.6, 0.0), 54.0]]
## Metres round the piano with nobody up.
const ASLEEP := 110.0
## The performance, shot by shot: where the camera goes from and to, what it looks at from and to, how wide (one or two numbers), and
## its share of the song. He sits at x -0.7 facing +x, his head 1.05 up, his hands at x -0.47; the lid opens this way (+z). A cut
## falls on the beat nearest its share. A short song takes fewer of them, spread through the list, always with the first and last.
## `eyes` and `head`: his eyes shut (1) or open (0), and his head down (degrees), when the picture is about his face.
const SHOTS: Array[Dictionary] = [
	{"id": "settle", "at": [Vector3(0.9, 1.15, 3.1), Vector3(0.5, 1.1, 2.7)], "on": [Vector3(-0.2, 0.75, 0.0), Vector3(-0.35, 0.8, -0.1)], "fov": [38.0, 36.0], "share": 1.2},
	{"id": "shoulder", "at": [Vector3(-1.25, 1.95, -1.1), Vector3(-1.1, 1.8, -1.2)], "on": [Vector3(-0.3, 0.68, -0.2)], "fov": [40.0]},
	{"id": "hands", "at": [Vector3(-0.55, 1.0, 0.8), Vector3(-0.3, 0.92, 0.7)], "on": [Vector3(-0.5, 0.62, -0.1), Vector3(-0.45, 0.62, -0.25)], "fov": [34.0]},
	{"id": "profile", "at": [Vector3(-0.6, 0.9, 2.6), Vector3(-0.3, 0.95, 2.6)], "on": [Vector3(-0.55, 0.95, -0.2)], "fov": [30.0]},
	{"id": "green", "at": [Vector3(4.6, 1.0, 6.5), Vector3(5.2, 1.7, 8.0)], "on": [Vector3(-1.0, 1.3, -1.0)], "fov": [36.0], "share": 1.1},
	{"id": "candle", "at": [Vector3(0.0, 1.0, -2.2), Vector3(-0.25, 1.05, -2.0)], "on": [Vector3(-0.55, 0.92, -0.2)], "fov": [38.0]},
	{"id": "feet", "at": [Vector3(-1.5, 0.25, 1.3), Vector3(-1.7, 0.35, 1.9)], "on": [Vector3(-0.65, 0.42, -0.2), Vector3(-0.6, 0.95, -0.2)], "fov": [42.0]},
	{"id": "strings", "at": [Vector3(1.3, 2.3, 1.2), Vector3(0.5, 1.5, 0.9)], "on": [Vector3(0.0, 0.75, -0.2), Vector3(-0.5, 0.85, -0.2)], "fov": [40.0]},
	{"id": "round", "at": [Vector3(-2.2, 1.3, -1.8), Vector3(-2.6, 1.2, 1.2)], "on": [Vector3(-0.4, 0.85, -0.2)], "fov": [38.0], "share": 1.2},
	{"id": "eyes", "at": [Vector3(-0.1, 1.1, 1.1), Vector3(-0.2, 1.1, 0.95)], "on": [Vector3(-0.68, 1.03, -0.19)], "fov": [30.0], "eyes": 1.0, "head": 6.0},
	{"id": "far", "at": [Vector3(-7.0, 2.2, -3.0), Vector3(-5.0, 1.8, -2.2)], "on": [Vector3(-0.3, 0.8, -0.2)], "fov": [30.0]},
	{"id": "above", "at": [Vector3(-0.3, 4.2, 0.1), Vector3(-0.3, 3.2, 0.1)], "on": [Vector3(-0.3, 0.0, -0.2)], "fov": [40.0]},
	{"id": "moon", "at": [Vector3(-0.45, 0.35, 2.4), Vector3(-0.55, 0.35, 2.1)], "on": [Vector3(-1.0, 1.15, -0.15)], "fov": [44.0], "eyes": 0.0, "head": -10.0},
	{"id": "face", "at": [Vector3(0.35, 1.3, 1.5), Vector3(0.2, 1.22, 1.35)], "on": [Vector3(-0.65, 1.0, -0.2)], "fov": [30.0], "eyes": 0.0},
	{"id": "low_hand", "at": [Vector3(-0.75, 1.0, -1.0), Vector3(-0.6, 0.95, -0.95)], "on": [Vector3(-0.45, 0.62, -0.2)], "fov": [36.0]},
	{"id": "sky", "at": [Vector3(0.6, 0.9, 3.0), Vector3(1.2, 3.6, 6.5)], "on": [Vector3(-0.4, 0.9, -0.2), Vector3(-1.2, 2.4, -6.0)], "fov": [40.0, 46.0], "share": 1.5},
	{"id": "last", "at": [Vector3(0.35, 1.1, 2.9), Vector3(0.0, 1.0, 2.75)], "on": [Vector3(-0.5, 0.85, -0.1)], "fov": [36.0], "share": 1.1},
]
## About how long a shot lasts.
const SHOT_SECONDS := 11.0
const MOTES := 90
const GLOW := preload("res://scripts/kit_glow.gdshader")

signal song_done

## Probes and films: how many seconds of the song to play (0 = all of it).
var only_seconds := 0.0
var world: Node3D
var piano: GrandPiano
var body: PipPianist
var chart: SongChart
## The murk, when it is what he is playing against.
var foe: MurkWall
var foe_left := 1.0             # 1 all of it, 0 beaten
## The band that gets together round him against the murk, when its music is on this machine. Null: the short fight, on the piano alone.
var band: MurkBand
var cinema: Cinema3D            # the scene it is played in, for its fireworks
## For probes and films of the band: how far into its song to start, in seconds, how many times as fast to go through it, and which
## notes to let go by (every so many, 0 = none).
var from_seconds := 0.0
var speed := 1.0
var fumble := 0
var _filmed := 0.0              # a probe's or a film's own seconds into it, which needn't be real ones

var _listener := -1             # the thread working out the chart
var _streams: Array[AudioStream] = []
var _together: AudioStreamSynchronized
var _notes: Array[Dictionary] = []   # the chart's, with "state": "" (waiting), "hit" or "miss", and "gone": seconds since
var _next_strike := 0
var _end := 0.0
var _row_shown := 0.0
var _row_to := 0.0
var _flash: Array[float] = [0, 0, 0, 0, 0, 0, 0, 0]
var _missed := 0                # in a row
var _thin := 0.0                # seconds the tune stays thinned
var _warm := 0.0                # 0..1: how much the night has woken to it
var _warm_to := 0.12
var _hands: Array[Dictionary] = [{"x": 0.2, "to": 0.2, "dip": 0.0, "free": 0.0}, {"x": -0.2, "to": -0.2, "dip": 0.0, "free": 0.0}]
var _hidden: Array[Node3D] = []
var _abed: Array[Node3D] = []   ## everybody there is, also those indoors already
var _light: OmniLight3D
var _fill: OmniLight3D
var _motes: MultiMesh
var _seeds: Array[Vector4] = []
var _view_t := -1.0
var _view_from := []
var _ground_at := 0.0           # the Green's height, which the film goes up from
var _was_running := false
var _per_note := 0.01           # how much of the murk a caught note is worth
var _encore := false
var _told: Array[String] = []
var _telling := 0.0
var _errs: Array[float] = []    # how late the last presses were
var _lean := 0.0
var _on_beat := 0.0             # 1 on each beat of the song, falling
var _beat_at := 0
var _shots: Array[Dictionary] = []   # the ones this song has room for
var _cuts := PackedFloat32Array()    # when each begins
var _shot := 0
var _film_song := false              # it is the song the film is cut to
var film: NightFilm
var _own_sky: Array[Node3D] = []    # its stars, halo and moon, which the film has better ones of
var _spark := 0.0               # seconds until a note may leave the strings again
var _skipped := false
var _waving: Tween
var _skip_button: Button


# --- Bringing it and taking it away -------------------------------------------------------------------------

## Stands the piano on the ground of `district` at `at`, and sends everyone to bed, unless it is to be played against `murk`.
## `turn` (degrees) is which way it is watched from: 0 from the south.
static func bring(district: Node3D, at: Vector3, seconds := 0.0, turn := 0.0, murk: MurkWall = null) -> NightPiano:
	var night := NightPiano.new()
	night.name = "NightPiano"
	night.world = district
	night.only_seconds = seconds
	night.place_pip = district.call("pip_node")
	district.add_child(night)
	night.foe = murk
	night.global_position = at
	night.global_rotation.y = deg_to_rad(turn)
	night.enter(night, night.global_transform)
	return night


func _enter_tree() -> void:
	add_to_group(TouchControls.PIANO_GROUP)


## For the phone's buttons (TouchControls): each lane's action and its place on the screen, while there is a game on.
func thumb_spots() -> Dictionary:
	var spots := {}
	if foe != null and _state == "playing":
		for lane in 8:
			spots[ARROWS[lane] if lane < 4 else BUTTONS[lane - 4][0]] = lane_at(lane)
	return spots


static func ensure_actions() -> void:
	for b: Array in BUTTONS:
		if InputMap.has_action(b[0]):
			continue
		InputMap.add_action(b[0], 0.5)
		var pad := InputEventJoypadButton.new()
		pad.device = -1
		pad.button_index = b[1]
		InputMap.action_add_event(b[0], pad)
		var key := InputEventKey.new()
		key.physical_keycode = b[2]
		InputMap.action_add_event(b[0], key)


func ground_y(x: float, z: float) -> float:
	return (world.call("stage_ground", x, z) if world != null else 0.0) + (film.aloft if film != null else 0.0)


func drives_pip() -> bool:
	return _pip_here


## He's walked to the piano by the scene; `sit` takes him from there.
func pip_arrived() -> void:
	pass


func _build() -> void:
	_state = "quiet"
	ensure_actions()
	_hud_layer.layer = 41   # over the black bars
	_murmur.stop()
	piano = GrandPiano.new()
	add_child(piano)
	piano.position = PIANO_AT
	piano.rotation.y = deg_to_rad(FACING)
	_shadow(piano, 1.0)
	_light = OmniLight3D.new()
	_light.light_color = Color("ffc27a")
	_light.omni_range = 5.5
	_light.light_energy = 0.0
	_light.shadow_enabled = false
	add_child(_light)
	_light.position = piano.transform * Vector3(0.3, 1.35, -0.1)
	_fill = OmniLight3D.new()   # his face, from where we are watching
	_fill.light_color = Color("ffd9ae")
	_fill.omni_range = 3.2
	_fill.light_energy = 0.0
	_fill.shadow_enabled = false
	add_child(_fill)
	_fill.position = PIANO_AT + Vector3(0.35, 1.15, 1.7)
	var skeleton := pip.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	body = PipPianist.new()
	body.shut_lids = PipLoops.lids()
	skeleton.add_child(body)
	_build_motes()
	if foe == null:
		_build_sky()
		_send_to_bed()
	_load_song()


func _exit_tree() -> void:
	if _listener >= 0:
		WorkerThreadPool.wait_for_task_completion(_listener)
		_listener = -1


## Everything back as it was, for the scene's end.
func gone() -> void:
	if film != null:
		film.queue_free()
		film = null
	exit()
	_pip_here = false
	if _pip_face != null:
		_pip_face.wander = true
	if body != null:
		body.queue_free()
		body = null
	for n in _hidden:
		if is_instance_valid(n):
			n.visible = true
	_hidden.clear()
	_abed.clear()
	queue_free()


## The villagers, the hosts of the games and Firefly are indoors tonight. The streets go on building for a while, so this
## looks again now and then until the song starts.
func _send_to_bed() -> void:
	if world == null or _state == "playing" or not is_inside_tree():
		return
	hide_everyone()
	get_tree().create_timer(1.5).timeout.connect(_send_to_bed)


func hide_everyone() -> void:
	var up: Array[Node3D] = world.call("stage_bodies", global_position, ASLEEP)
	var firefly := world.get_node_or_null(^"FireflyCompanion") as Node3D
	if firefly != null:
		up.append(firefly)
	_abed = up
	_keep_abed()


## Their day goes on regardless (NpcRoutines), so somebody comes out of a door every so often: back in with them.
func _keep_abed() -> void:
	for n in _abed:
		if is_instance_valid(n) and n.visible:
			n.visible = false
			if not _hidden.has(n):
				_hidden.append(n)


# --- The song -------------------------------------------------------------------------------------------------

func _load_song() -> void:
	if foe != null and MurkBand.ready_to_play():
		band = MurkBand.bring(self)
		_streams = band.streams()
		chart = band.chart()
		return
	var songs := SONGS.duplicate()
	if foe == null and not NightFilm.never:
		songs.push_front([NIGHT_SONG])
	for song: Array in songs:
		_streams.clear()
		for path: String in song:
			var part := recorded(path)
			if part != null:
				part.loop = false
				_streams.append(part)
		if _streams.size() == song.size():
			_film_song = song[0] == NIGHT_SONG
			break
	var gap := 1.6 if MinigameAssist.easy() else 1.0
	var span := FIGHT if foe != null else 0.0
	_listener = WorkerThreadPool.add_task(func() -> void: chart = SongChart.listen(_streams, gap, span))


func _put_on() -> void:
	if _listener >= 0:
		WorkerThreadPool.wait_for_task_completion(_listener)
		_listener = -1
	_together = AudioStreamSynchronized.new()
	_together.stream_count = _streams.size()
	for i in _streams.size():
		_together.set_sync_stream(i, _streams[i])
	# Beats of the clock are seconds here: the song keeps its own time and the chart follows it.
	clock.use_track(_together, 60.0, 0.0)
	clock.loop_beats = 0.0
	clock.lead_in = 1.6
	_end = chart.seconds
	if band != null:
		_end = band.seconds()
		clock.player.bus = MurkBand.BUS
		clock.first_beat = -from_seconds
		band.begin()
	elif foe != null:
		_end = minf(FIGHT, chart.seconds)
		for b in chart.beats:   # it stops on a beat
			if b >= FIGHT:
				_end = minf(b + 0.05, chart.seconds)
				break
	if only_seconds > 0.0:
		_end = minf(from_seconds + only_seconds, _end)
	_notes.clear()
	_next_strike = 0
	_beat_at = 0
	if foe == null:
		_plan_shots()
		if _film_song or NightFilm.always:
			film = NightFilm.make(self)
		return
	_add_notes(from_seconds)
	_per_note = 1.0 / maxf(_notes.size() * ENOUGH, 1.0)


## The chart's notes from `from` up to the end.
func _add_notes(from: float) -> void:
	for n in chart.notes:
		if n.t >= from and n.t < _end:
			_notes.append({"t": n.t, "lane": n.lane, "hard": n.hard, "state": "", "gone": 0.0})


## Seconds into the song.
func _now() -> float:
	return clock.time_now() if band == null or only_seconds <= 0.0 else _filmed


## How many beats of the song have gone by, for whoever dances to it; -1 when it isn't playing or keeps no beat.
func song_beat() -> float:
	if _state != "playing" or chart == null or _beat_at < 1 or _beat_at >= chart.beats.size():
		return -1.0
	var a := chart.beats[_beat_at - 1]
	return _beat_at - 1 + clampf((_now() - a) / maxf(chart.beats[_beat_at] - a, 0.01), 0.0, 1.0)


func _play_song(now: float) -> void:
	while _next_strike < chart.strikes.size() and chart.strikes[_next_strike].t <= now:
		_accompany(chart.strikes[_next_strike], now)
		_next_strike += 1
	while _beat_at < chart.beats.size() and chart.beats[_beat_at] <= now:
		_beat_at += 1
		_on_beat = 1.0
	for n in _notes:
		if n.t > now + LEAD:
			break
		if n.state != "":
			n.gone += get_process_delta_time()
			continue
		if autopilot and now >= n.t and (fumble == 0 or int(n.t / MurkBand.BEAT) % fumble != 0):
			_catch(n, true)
		elif now - _lean > n.t + _near():
			n.state = "miss"
			if band != null:
				band.missed(n.lane)
			_creep()
			_missed += 1
			_counts["miss"] += 1
			combo = 0
			_warm_to = maxf(_warm_to - 0.02, 0.1)
			_thin = 0.0 if _missed >= LISTENING else 0.5
	if foe != null and band == null and not _encore and foe_left > 0.0 and now >= _end - LEAD and only_seconds <= 0.0 and not chart.notes.is_empty():
		_play_on()
	if now >= _end or foe != null and band == null and foe_left <= 0.0 and _on_beat >= 1.0:   # beaten: it ends on the next beat
		_finish()


func _near() -> float:
	return (NEAR if band == null else MurkBand.NEAR) * BeatClock.window_scale()


## His hands go on playing whatever the player does: every strike in the song is a key, near enough where it would be.
func _accompany(strike: Dictionary, now: float) -> void:
	var along := clampf(log(maxf(strike.high, 40.0) / 65.0) / log(2.0) / 5.0, 0.03, 0.97)
	var right: bool = strike.part > 0 if _streams.size() > 1 else along > 0.5
	var hand := _hands[1 if right else 0]
	if foe == null:   # every key he plays goes down, and the clear ones leave the strings as a spark
		piano.strike(along)
		if film != null:
			film.note(along, strike.hard)
		if film == null and right and strike.hard > 0.5 and _spark <= 0.0:
			_spark = 0.8
			_let_go(COLOURS[clampi(int(along * 8.0), 0, 7)], strike.hard > 0.85)
	if now < float(hand.free) or right and _thin > 0.0:
		return
	hand.free = now + 0.13
	piano.strike(along)
	hand.dip = maxf(hand.dip, 0.35 + 0.3 * strike.hard)
	hand.to = lerpf(hand.to, _hand_x(along, right), 0.35)


static func _hand_x(along: float, right: bool) -> float:
	return clampf((0.5 - along) * 0.62, -0.27 if right else 0.02, -0.02 if right else 0.27)


func _press_lane(lane: int) -> void:
	if _state != "playing":
		return
	_flash[lane] = maxf(_flash[lane], 0.55)
	var now := _now() - _lean
	var best := {}
	for n in _notes:
		if n.t > now + _near():
			break
		if _answers(lane, n.lane) and n.state == "" and absf(n.t - now) <= _near() and (best.is_empty() or absf(n.t - now) < absf(best.t - now)):
			best = n
	if not best.is_empty():
		_catch(best, absf(best.t - now) <= (DEAD_ON if band == null else MurkBand.DEAD_ON) * BeatClock.window_scale())
		_learn(now + _lean - best.t)
	elif band != null:
		band.wrong(lane)


## Whether a press in `lane` will do for a note in `wanted`: with the band in easy mode, any of the same hand's will.
func _answers(lane: int, wanted: int) -> bool:
	return lane == wanted or band != null and MinigameAssist.easy() and lane / 4 == wanted / 4


## Moves the beat to where this player's presses fall, when a dozen of them agree. Only the judging moves, not the picture.
func _learn(late: float) -> void:
	_errs.append(late)
	if _errs.size() > 12:
		_errs.pop_front()
	if _errs.size() < 6:
		return
	var ranked := _errs.duplicate()
	ranked.sort()
	_lean = move_toward(_lean, clampf(ranked[ranked.size() / 2], -LEAN, LEAN), 0.012)


func _catch(n: Dictionary, dead_on: bool) -> void:
	n.state = "hit"
	n["dead_on"] = dead_on
	_count_judgement("perfect" if dead_on else "good")
	_missed = 0
	_thin = 0.0
	_flash[n.lane] = 1.0
	_warm_to = minf(_warm_to + 0.03, 1.0)
	var along: float = (n.lane + 0.5) / 8.0
	var right: bool = n.lane >= 4
	piano.strike(along, n.hard > 0.7)
	_hands[1 if right else 0].dip = 1.0
	_hands[1 if right else 0].to = _hand_x(along, right)
	_let_go(_lane_colour(n.lane), dead_on)
	Feel.rumble(&"tick")
	if band != null:
		band.caught(n.lane, dead_on)
	if foe != null:
		_strike_murk(n.lane, dead_on)


# --- Against the murk -----------------------------------------------------------------------------------------

## A caught note flies off the strings into the murk and knocks a piece out of it.
func _strike_murk(lane: int, dead_on: bool) -> void:
	if band == null:   # the band has its own say in where the murk is
		foe_left = maxf(0.0, foe_left - _per_note * (1.12 if dead_on else 1.0) * (1.6 if _encore else 1.0))
	var great := combo > 0 and combo % RUN == 0
	foe.jolt(maxf(foe.shove, 3.2 if great else 0.9))
	var from := to_local(piano.heart())
	var side := lerpf(-5.0, 5.0, lane / 7.0)
	var far := maxf(foe.lip - Vector2(global_position.x - foe.global_position.x, global_position.z - foe.global_position.z).length(), 2.0)
	var to := Vector3(side, 1.6 + 0.35 * (lane % 4), -far - 0.6)
	var ball := SphereMesh.new()
	ball.radius = 0.16 if great else 0.09
	ball.height = ball.radius * 2.0
	ball.radial_segments = 12
	ball.rings = 6
	var bolt := _part(self, ball, from, _glow(_lane_colour(lane).lightened(0.35)))
	var tw := bolt.create_tween()
	tw.tween_method(func(k: float) -> void: bolt.position = from.lerp(to, k) + Vector3(0, 1.1 * sin(k * PI), 0), 0.0, 1.0, 0.34)
	tw.tween_callback(func() -> void:
		_burst(to, _lane_colour(lane), 26 if great else 9, 5.0 if great else 2.6, 0.09)
		bolt.queue_free())
	if great:
		_shockwave(PIANO_AT + Vector3(0, 0.08, 0), _lane_colour(lane), 7.0, 0.6)
		if band == null:
			_popup_flat("%d in a row!" % combo, Vector2(960, 640), GOLD, 1.1)
		elif combo % 32 == 0:   # up under the band, clear of his face
			_popup_flat("%d in a row!" % combo, Vector2(960, 350), GOLD, 1.4)
		Feel.rumble(&"hit", 0.7)


## Words under the murk's bar for a while.
func _tell(lines: Array[String], secs: float) -> void:
	_told = lines
	_telling = secs


func _creep() -> void:
	if foe != null and band == null and not _encore:
		foe_left = minf(1.0, foe_left + _per_note * GIVES_BACK)


## The song should be over and the murk is still standing: on with it, and now each note counts for more.
func _play_on() -> void:
	_encore = true
	var from := _end
	_end = minf(_end + ENCORE, chart.seconds)
	_add_notes(from)
	_tell(["It's nearly gone. Keep playing!"], 3.5)


func _step_foe(delta: float) -> void:
	if foe == null or _state != "playing":
		return
	if foe._tw != null:
		foe._tw.kill()
		foe._tw = null
	var k := minf(1.0, delta * 1.6)
	foe.rise = lerpf(foe.rise, lerpf(MURK_BEATEN.x, MURK_STRONG.x, foe_left), k)
	foe.lip = lerpf(foe.lip, lerpf(MURK_BEATEN.y, MURK_STRONG.y, foe_left), k)


## A caught note leaves the strings as a spark that drifts up into the dark.
func _let_go(colour: Color, big: bool) -> void:
	var fade := Gradient.new()
	fade.set_color(0, Color(colour.lightened(0.4), 0.95))
	fade.set_color(1, Color(colour, 0.0))
	var sparks := _particles(5 if big else 3, 3.2, fade, 0.02)
	sparks.explosiveness = 0.8
	sparks.direction = Vector3(0, 1, 0.1)
	sparks.spread = 24.0
	sparks.initial_velocity_min = 0.35
	sparks.initial_velocity_max = 0.85
	sparks.gravity = Vector3(0.05, 0.08, 0)
	sparks.position = to_local(piano.heart())


func _finish() -> void:
	if _state != "playing":
		return
	_state = "quiet"
	_row_to = 0.0
	if foe != null and (band == null or foe_left > 0.0):
		_beaten()
	song_done.emit()


## One last great push, and the murk stays where it is put.
func _beaten() -> void:
	foe_left = 0.0
	foe.go(MURK_BEATEN.x, MURK_BEATEN.y, 1.1)
	foe.jolt(6.0)
	_warm_to = 1.0
	_shockwave(PIANO_AT + Vector3(0, 0.08, 0), GOLD, 14.0, 1.1)
	Feel.rumble(&"heavy")


## Straight to the end of the song: Skip in the performance, and the debug button in the game.
func _skip() -> void:
	_skipped = true
	_finish()


## The performance has a small one of its own.
func _add_skip_button() -> void:
	if foe != null:
		super()


## Skip, small, in the black bar at the bottom right: the button to press, and it can be clicked.
func _offer_skip() -> void:
	var hint := ButtonHints.new()
	hint.show_hints([[ButtonHints.BACK, "Skip"]])
	hint.scale = Vector2.ONE * 0.62
	_skip_button = Button.new()
	_skip_button.flat = true
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.size = Vector2(130, 44)
	_skip_button.position = SIZE - Vector2(170, 66)
	_skip_button.modulate.a = 0.0
	_skip_button.pressed.connect(_skip)
	_skip_button.add_child(hint)
	hint.position = Vector2(4, 6)
	_hud_layer.add_child(_skip_button)
	_skip_button.create_tween().tween_property(_skip_button, "modulate:a", 0.6, 1.5)


## Back from the pause menu, notes already on the row don't count.
func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED and _state == "playing":
		for n in _notes:
			if n.state == "" and n.t < _now() + 0.8:
				n.state = "miss"
				n.gone = 1.0


# --- What the scene asks for, in order ----------------------------------------------------------------------

## Left, right, and over his shoulder: is anyone up?
func look() -> void:
	_pip_run_off()
	_hold_pip()
	pip_yaw = deg_to_rad(24.0)
	await _wait(0.7)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(body, "head_turn", 62.0, 0.7)
	tw.tween_interval(0.9)
	tw.tween_property(body, "head_turn", -66.0, 1.1)
	tw.tween_interval(1.0)
	tw.tween_property(body, "head_turn", 12.0, 0.6)
	tw.tween_property(body, "head_down", 13.0, 0.5)   # and there it still is
	tw.tween_interval(0.5)
	await tw.finished


## Up on to the stool, and his hands over the keys.
func sit() -> void:
	_hold_pip()
	pip_yaw = deg_to_rad(FACING)
	var seat := piano.transform * Vector3(0, 0, -GrandPiano.SEAT_BACK)
	var from := pip_at
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		pip_at = from.lerp(seat, smoothstep(0.0, 1.0, k)) + Vector3(0, 0.2 * sin(k * PI), 0)
		pip_tall = 1.0 - 0.08 * sin(clampf(k * 1.4 - 0.4, 0.0, 1.0) * PI)
		body.sit = smoothstep(0.25, 0.95, k), 0.0, 1.0, 0.75)
	tw.tween_property(body, "head_turn", 0.0, 0.4)
	tw.tween_interval(0.5)
	tw.tween_property(body, "play", 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(body, "lean", 6.0, 0.9)
	await tw.finished


## The song, from the first note to the last: the performance, or against the murk the game.
func play() -> void:
	_put_on()
	_state = "playing"
	_errs.clear()
	_lean = 0.0
	if foe != null:
		_tell(["Press each one as it lands in its place.", "Every note you catch pushes the murk back." if band == null else "Keep it going and see who turns up."], 7.0)
		_row_to = 1.0
	else:
		_offer_skip()
	_view_t = 0.0
	_view_from = _camera_now()
	_ground_at = global_position.y
	clock.start()
	_filmed = from_seconds - clock.lead_in
	if film != null and NightFilm.stills_wanted():
		await film.stills()
	await song_done
	if _skip_button != null:
		_skip_button.queue_free()
		_skip_button = null
	if _now() < chart.seconds - 1.0:
		var fade := create_tween()
		fade.tween_property(clock.player, "volume_db", -60.0, 2.2 if foe != null else 1.0)
		await fade.finished
	clock.stop()
	# The last note hangs. His hands stay where they are, then go to his lap.
	await _wait(1.4)
	_view_t = -1.0
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(body, "play", 0.0, 1.5)
	tw.tween_property(body, "lean", 0.0, 1.5)
	tw.tween_property(body, "head_down", 4.0, 1.5)
	tw.tween_property(body, "head_turn", 0.0, 1.5)
	tw.tween_property(body, "eyes_shut", 0.0, 0.6)
	await tw.finished


## Very calmly, he looks straight at whoever is watching.
func gaze() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(body, "gaze", 1.0, 1.5)
	tw.parallel().tween_property(self, "pip_yaw", deg_to_rad(FACING - 66.0), 1.5)
	tw.tween_interval(1.1)   # he has known all along
	await tw.finished


## And gives them a small wave. He says hi over it, so whatever comes next waits for his arm to be down (`down`).
func wave() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_waving = tw
	tw.tween_property(body, "smile", 1.0, 0.7)
	tw.parallel().tween_property(body, "wave", 1.0, 0.8)
	for k in 3:
		tw.tween_property(body, "wave_tip", 1.0, 0.24)
		tw.tween_property(body, "wave_tip", -1.0, 0.3)
	tw.tween_property(body, "wave_tip", 0.0, 0.2)
	tw.tween_interval(0.25)
	tw.tween_property(body, "wave", 0.0, 0.8)
	tw.tween_property(body, "head_down", 12.0, 0.45)   # a little nod
	tw.tween_property(body, "head_down", 0.0, 0.5)
	tw.tween_interval(0.6)
	await tw.finished


## Down off the stool, and he is his own again.
func down() -> void:
	if _waving != null and _waving.is_running():
		await _waving.finished
	var from := pip_at
	pip_yaw = deg_to_rad(-20.0)
	var tw := create_tween()
	tw.tween_property(body, "gaze", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_method(func(k: float) -> void:
		pip_at = from.lerp(STAND_AT, smoothstep(0.0, 1.0, k)) + Vector3(0, 0.16 * sin(k * PI), 0)
		body.sit = 1.0 - smoothstep(0.05, 0.7, k), 0.0, 1.0, 0.7)
	tw.tween_property(body, "smile", 0.0, 0.8)
	await tw.finished
	_pip_here = false
	_pip_anim.speed_scale = 1.0


func _wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout


func _hold_pip() -> void:
	if _pip_here:
		return
	pip_at = to_local(pip.global_position)
	pip_at.y = 0.0
	_pip_turn = pip.global_rotation.y - global_rotation.y
	pip_yaw = _pip_turn
	_pip_clip = ""
	_pip_here = true


## He walks tonight, whatever the player's run toggle says.
func _pip_run_off() -> void:
	world.set("_run", false)


# --- Every frame ----------------------------------------------------------------------------------------------

func _step(delta: float) -> void:
	if body == null:
		return
	_filmed += delta * speed
	var now := _now() if _state == "playing" else 0.0
	if _state == "playing":
		_play_song(now)
	if band != null and _state == "playing":
		band.step(delta, now)
	_step_foe(delta)
	_on_beat = maxf(0.0, _on_beat - delta * 3.2)
	_telling = maxf(0.0, _telling - delta)
	_thin = maxf(0.0, _thin - delta)
	_spark = maxf(0.0, _spark - delta)
	if foe == null and _state == "playing":   # the night comes to listen, and lets go again at the very end
		var through := clampf(now / maxf(_end, 1.0), 0.0, 1.0)
		_warm_to = lerpf(0.12, 1.0, smoothstep(0.0, 0.7, through)) - 0.45 * smoothstep(0.92, 1.0, through)
	_row_shown = move_toward(_row_shown, _row_to, delta / 1.2)
	for i in 8:
		_flash[i] = maxf(0.0, _flash[i] - delta * 3.0)
	_warm = lerpf(_warm, _warm_to if _state == "playing" else maxf(_warm_to, 0.12), minf(1.0, delta * 0.5))
	_light.light_energy = (0.55 + (1.5 if foe != null else 0.7) * _warm) * (1.0 + 0.05 * sin(_clock * 11.0) + 0.04 * sin(_clock * 17.3))
	_fill.light_energy = 0.55 + 0.45 * body.gaze
	if _pip_face != null:
		_pip_face.wander = body.gaze < 0.1   # when he looks at us, he looks at us
		if not _pip_face.wander:
			_pip_face.gaze = Vector2.ZERO
	piano.flame.scale.y = 2.1 + 0.25 * sin(_clock * 13.0)
	_keep_abed()
	_thin_tune(delta)
	_step_body(delta, now)
	_step_motes()
	if _pip_here:
		pip_play("pip_idle")


func _process(delta: float) -> void:
	super(delta)
	if _view_t >= 0.0:
		_view_t += delta
		_drift()


## While notes are being missed, the tune on top goes quiet and what is under it carries on.
func _thin_tune(delta: float) -> void:
	if _together == null or band != null:
		return
	var top := _streams.size() - 1
	var want := (-13.0 if top > 0 else -6.0) if _thin > 0.0 else 0.0
	_together.set_sync_stream_volume(top, move_toward(_together.get_sync_stream_volume(top), want, delta * 50.0))


func _step_body(delta: float, now: float) -> void:
	if body == null:
		return
	var playing := _state == "playing"
	if playing:
		for i in 2:   # each hand is over its next note before it comes
			for n in _notes:
				if n.t > now + 0.55:
					break
				if n.state == "" and int(n.lane) / 4 == i:
					_hands[i].to = _hand_x((n.lane + 0.5) / 8.0, i == 1)
					break
		var shot: Dictionary = film.pose() if film != null else (_shots[_shot] if foe == null and not _shots.is_empty() else {})
		body.head_turn = lerpf(body.head_turn, float(shot.get("turn", -16.0)) - 8.0 * sin(now * 0.37), minf(1.0, delta * 1.5))   # a little our way
		if film != null:
			body.smile = lerpf(body.smile, float(shot.get("smile", 0.25)), minf(1.0, delta * 2.0))
		body.sway = lerpf(body.sway, 4.5 * sin(now * 0.85) + 14.0 * (_hands[0].x + _hands[1].x), minf(1.0, delta * 3.0))
		body.lean = lerpf(body.lean, 7.0 + 3.0 * sin(now * 0.43) + 3.0 * _warm, minf(1.0, delta * 2.0))
		body.head_down = lerpf(body.head_down, float(shot.get("head", 11.0)) + 7.0 * sin(now * 0.31), minf(1.0, delta * 2.0))
		var shut := 1.0 if sin(now * 0.31 + 0.9) > 0.55 and now > 12.0 else 0.0
		body.eyes_shut = move_toward(body.eyes_shut, float(shot.get("eyes", shut)), delta * 2.5)
		body.swing = lerpf(body.swing, sin(now * 1.7) * 0.7, minf(1.0, delta * 3.0))
	else:
		body.sway = lerpf(body.sway, 0.0, minf(1.0, delta * 1.5))
		body.swing = lerpf(body.swing, 0.25 * sin(_clock * 1.3), minf(1.0, delta * 1.5))
	for i in 2:
		var h := _hands[i]
		h.x = lerpf(h.x, h.to, minf(1.0, delta * 11.0))
		h.dip = maxf(0.0, h.dip - delta * 4.5)
		# From the piano's metres to his own size: the wrist is a hand's length back from the key, and a little over it.
		var wrist := Vector3(h.x / PIP_SCALE, 2.98 - 0.17 * h.dip, 0.7)
		if i == 0:
			body.left_at = wrist
		else:
			body.right_at = wrist
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		body.gaze_at = cam.global_position


# --- The camera while he plays --------------------------------------------------------------------------------

func _camera_now() -> Array:
	var cam: Camera3D = world.get("_cam")
	var focus: Vector3 = world.get("_cam_focus")
	return [to_local(cam.global_position), to_local(focus), cam.fov]


func _drift() -> void:
	if film != null:
		_roll()
	elif foe == null:
		_film()
	elif band != null:
		band.film(_view_t, _view_from)
	else:
		_circle()


## The shots this song has room for, and when each begins. A probe or a film of a few seconds shows them all.
func _plan_shots() -> void:
	var room := SHOTS.size() if only_seconds > 0.0 else clampi(roundi(_end / SHOT_SECONDS), 4, SHOTS.size())
	_shots.clear()
	_cuts.clear()
	_shot = 0
	var whole := 0.0
	for i in room:
		_shots.append(SHOTS[roundi(i * (SHOTS.size() - 1.0) / (room - 1.0))])
		whole += _shots[i].get("share", 1.0)
	var at := 0.0
	for shot in _shots:
		_cuts.append(at if at == 0.0 or _end / room < 4.0 else _beat_near(at))
		at += float(shot.get("share", 1.0)) / whole * _end


func _beat_near(at: float) -> float:
	var best := at
	var off := 1.0
	for b in chart.beats:
		if absf(b - at) < off:
			off = absf(b - at)
			best = b
	return best


## The night's film: it is told the time in the song, and says where the camera is. A film of a few seconds runs all of it, fast.
func _roll() -> void:
	var over := _state != "playing"
	var whole := NightFilm.BARS * NightFilm.BAR
	var now := whole + _view_t if over else (_now() * whole / _end if only_seconds > 0.0 else _now())
	film.show_at(maxf(now, 0.0), 0.0 if over else _on_beat)
	global_position.y = _ground_at + film.aloft
	var see := film.camera()
	if film.shot == 0:
		var out := smoothstep(0.0, 1.0, _view_t / 7.0)
		for i in 3:
			see[i] = lerp(_view_from[i], see[i], out)
	_look_from(see[0], see[1], see[2], see[3])
	film.follow(world.get("_cam"))


## The performance: each shot is one slow move, and the next is a cut. The first grows out of wherever the scene left the camera,
## and the last comes to rest with the song and stays there. Skipped, it goes straight to that rest.
func _film() -> void:
	var over := _state != "playing"
	var now := _now() if not over else _end
	if over:
		_shot = _shots.size() - 1
	while _shot + 1 < _shots.size() and now >= _cuts[_shot + 1]:
		_shot += 1
	var till := _cuts[_shot + 1] if _shot + 1 < _shots.size() else _end
	var k := clampf((now - _cuts[_shot]) / maxf(till - _cuts[_shot], 0.1), 0.0, 1.0)
	if _shot == _shots.size() - 1:
		k = 1.0 - (1.0 - k) * (1.0 - k)
	var shot := _shots[_shot]
	var at: Vector3 = (shot.at[0] as Vector3).lerp(shot.at[-1], k)
	var on: Vector3 = (shot.on[0] as Vector3).lerp(shot.on[-1], k)
	var wide := lerpf(shot.fov[0], shot.fov[-1], k)
	if _shot == 0 and not over:
		var out := smoothstep(0.0, 1.0, _view_t / minf(6.0, maxf(till, 0.5)))
		at = (_view_from[0] as Vector3).lerp(at, out)
		on = (_view_from[1] as Vector3).lerp(on, out)
		wide = lerpf(_view_from[2], wide, out)
	_look_from(at, on, wide)


func _look_from(at: Vector3, on: Vector3, wide: float, up := Vector3.UP) -> void:
	var cam: Camera3D = world.get("_cam")
	var focus := to_global(on)
	cam.global_position = to_global(at)
	cam.fov = wide
	cam.look_at(focus, up)
	world.set("_cam_focus", focus)


## Against the murk: from view to view without ever quite stopping.
func _circle() -> void:
	var leg := _view_t / (FIGHT_SECONDS if only_seconds <= 0.0 else maxf(only_seconds / FIGHT_VIEWS.size(), 3.0))   # a film sees them all
	var i := int(leg)
	var k := smoothstep(0.0, 1.0, leg - i)
	var from: Array = _view_from if i == 0 else FIGHT_VIEWS[i % FIGHT_VIEWS.size()]
	var to: Array = FIGHT_VIEWS[(i + 1) % FIGHT_VIEWS.size()]
	if i == 0:   # the first is quicker, so the row is over open ground when the first note comes
		k = smoothstep(0.0, 1.0, leg * 2.6) * 0.75 + 0.25 * leg
	_look_from((from[0] as Vector3).lerp(to[0], k), (from[1] as Vector3).lerp(to[1], k), lerpf(from[2], to[2], k))


# --- Fireflies, stars and a moon ----------------------------------------------------------------------------

func _build_motes() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_motes = MultiMesh.new()
	_motes.transform_format = MultiMesh.TRANSFORM_3D
	_motes.mesh = quad
	_motes.instance_count = MOTES
	var mat := ShaderMaterial.new()
	mat.shader = GLOW
	mat.set_shader_parameter("colour", Color("ffe08a"))
	mat.set_shader_parameter("strength", 1.0)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _motes
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-12, -2, -12), Vector3(24, 10, 24))
	add_child(mi)
	var rng := RandomNumberGenerator.new()
	rng.seed = 287
	for i in MOTES:
		_seeds.append(Vector4(rng.randf() * TAU, rng.randf_range(1.5, 6.5), rng.randf_range(0.25, 2.6), rng.randf_range(0.6, 1.4)))


## A few at first; the more of the tune is caught, the more come to hear it, and the nearer.
func _step_motes() -> void:
	var here := 8.0 + (MOTES - 8.0) * _warm
	for i in MOTES:
		var s := _seeds[i]
		var on := clampf(here - i, 0.0, 1.0)
		var a := s.x + _clock * 0.07 * s.w + 0.4 * sin(_clock * 0.31 * s.w + s.x)
		var r := s.y * (1.15 - 0.4 * _warm)
		var at := Vector3(sin(a) * r + 0.3, s.z + 0.25 * sin(_clock * 0.7 * s.w + s.x * 3.0), cos(a) * r)
		var twinkle := maxf(0.0, sin(_clock * 1.6 * s.w + s.x * 7.0))
		_motes.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (0.03 + 0.13 * twinkle) * maxf(on, 0.001)), at))


func _build_sky() -> void:
	var soft := GradientTexture2D.new()
	soft.gradient = Gradient.new()
	soft.gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	soft.gradient.colors = PackedColorArray([Color.WHITE, Color(0.6, 0.6, 0.6), Color.BLACK])
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	var stars := MultiMesh.new()
	stars.transform_format = MultiMesh.TRANSFORM_3D
	stars.use_colors = true
	stars.mesh = QuadMesh.new()
	stars.instance_count = 340
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in stars.instance_count:
		var a := rng.randf_range(-PI, PI)
		var up := asin(rng.randf_range(0.08, 0.95))
		var at := Vector3(sin(a) * cos(up), sin(up), cos(a) * cos(up)) * 240.0
		var size := rng.randf_range(0.7, 1.5) * (1.8 if i % 17 == 0 else 1.0)
		stars.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), at))
		stars.set_instance_color(i, [Color("ffffff"), Color("cfdcff"), Color("ffe9c9")][i % 3] * rng.randf_range(0.5, 1.0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = stars
	mi.material_override = _sky_light(soft)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -250.0, Vector3.ONE * 500.0)
	add_child(mi)
	_own_sky.append(mi)
	var toward := Vector3(-0.42, 0.36, -1.0).normalized() * 230.0
	var halo := QuadMesh.new()
	halo.size = Vector2.ONE * 95.0
	var halo_mat := _sky_light(soft)
	halo_mat.albedo_color = Color(0.16, 0.2, 0.36)
	halo_mat.vertex_color_use_as_albedo = false
	_own_sky.append(_part(self, halo, toward * 1.01, halo_mat))
	var moon := SphereMesh.new()
	moon.radius = 9.0
	moon.height = 18.0
	_own_sky.append(_part(self, moon, toward, _glow(Color("fff6dc"))))


func _sky_light(soft: Texture2D) -> StandardMaterial3D:
	var m := _glow(Color.WHITE, true)
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = soft
	m.vertex_color_use_as_albedo = true
	return m


# --- Input ----------------------------------------------------------------------------------------------------

## All of it here, before the world or the menus see it: against the murk B is a note, not a way out.
func _input(event: InputEvent) -> void:
	super(event)
	if _state != "playing" or event.is_echo():
		return
	if foe == null:
		if event.is_action_pressed("cancel"):
			get_viewport().set_input_as_handled()
			_skip()
		return
	if event is InputEventJoypadMotion:
		_push_stick(event)
		return
	for k in 4:
		if event.is_action_pressed(ARROWS[k]):
			_press_lane(k)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed(BUTTONS[k][0]):
			_press_lane(4 + k)
			get_viewport().set_input_as_handled()
		elif event.is_action(BUTTONS[k][0]):
			get_viewport().set_input_as_handled()


func _direction(lane: int) -> void:
	_press_lane(lane)


func _unhandled_input(_event: InputEvent) -> void:
	pass   # no cards to press through


# --- The row and the notes --------------------------------------------------------------------------------------

func _draw_hud() -> void:
	if _row_shown <= 0.0:
		return
	var shown := smoothstep(0.0, 1.0, _row_shown)
	var now := _now() if _state == "playing" else _end + 10.0
	if band != null:
		band.draw_dark(shown)
	# A soft dark under the row, so it reads over a lit path.
	_hud.draw_polygon(PackedVector2Array([Vector2(0, 700), Vector2(SIZE.x, 700), Vector2(SIZE.x, SIZE.y), Vector2(0, SIZE.y)]),
			PackedColorArray([Color(0.03, 0.03, 0.1, 0.0), Color(0.03, 0.03, 0.1, 0.0), Color(0.03, 0.03, 0.1, 0.75 * shown), Color(0.03, 0.03, 0.1, 0.75 * shown)]))
	for centre in PADS:   # a soft round bed under each cluster
		_hud.draw_circle(centre, 160.0, Color(0.03, 0.03, 0.1, 0.35 * shown))
	for lane in 8:
		var f: float = _flash[lane]
		var at := lane_at(lane)
		var tint := _lane_colour(lane).lerp(Color.WHITE, 0.5 * f)
		if band != null and band.hurt(lane) > 0.0:   # a miss shakes its place red
			at += band.shake_of(lane)
			tint = tint.lerp(Color("ff4d3d"), band.hurt(lane))
			_hud.draw_circle(at, 58.0, Color(Color("ff4d3d"), 0.4 * band.hurt(lane) * shown))
		if _on_beat > 0.0:   # the row breathes with the song, so the beat can be seen as well as heard
			_hud.draw_arc(at, 50.0 + 6.0 * _on_beat, 0, TAU, 40, Color(_lane_colour(lane), 0.3 * _on_beat * shown), 2.5, true)
		if f > 0.0:
			_hud.draw_circle(at, 50.0 + 18.0 * f, Color(_lane_colour(lane), 0.3 * f * shown))
		_draw_mark(lane, at, 40.0 + 5.0 * f, Color(tint, (0.5 + 0.5 * f) * shown), false)
	if band != null:
		band.draw_band(shown)
		for i in _told.size():
			_draw_words(_told[i], Vector2(960, 232 + 52 * i), 42, Color(Color.WHITE, minf(_telling, 1.0) * shown))
	elif foe != null:
		var bar := Rect2(660, 96, 600, 20)
		_hud.draw_rect(bar.grow(4.0), Color(INK, shown))
		_hud.draw_rect(Rect2(bar.position, Vector2(bar.size.x * foe_left, bar.size.y)), Color(Color("9fbf4a").lerp(Color("d6f06a"), clampf(foe.shove / 3.0, 0.0, 1.0)), shown))
		_draw_words("The murk", Vector2(960, 80), 34, Color(Color("e4efc0"), shown))
		for i in _told.size():
			_draw_words(_told[i], Vector2(960, 190 + 52 * i), 42, Color(Color.WHITE, minf(_telling, 1.0) * shown))
	var from := on_screen(to_local(piano.heart()))
	from = Vector2(clampf(from.x, 660.0, 1260.0), clampf(from.y, 220.0, 620.0))
	for i in range(_notes.size() - 1, -1, -1):
		var n := _notes[i]
		var k: float = 1.0 - (n.t - now) / LEAD
		if k < 0.0 or n.gone > 0.7:
			continue
		var goal := lane_at(n.lane)
		var colour := _lane_colour(n.lane)
		if n.state == "hit":   # a ring opens where it landed
			var a: float = 1.0 - clampf(n.gone / 0.5, 0.0, 1.0)
			_hud.draw_arc(goal, 44.0 + (90.0 if n.get("dead_on", false) else 50.0) * (1.0 - a * a), 0, TAU, 48, Color(colour.lightened(0.35), a * shown), 5.0 * a + 1.0, true)
			continue
		var ease_in := pow(k, 1.35)
		var at: Vector2 = from.lerp(goal, ease_in)
		var see := smoothstep(0.0, 0.18, k) * shown
		var size := lerpf(9.0, 40.0, minf(ease_in, 1.0))
		if n.state == "miss":
			see *= maxf(0.0, 0.5 - n.gone * 1.2)
			colour = colour.lerp(Color(0.5, 0.5, 0.6), 0.7)
		else:   # a tail of light back toward the strings
			for t in 5:
				var back := pow(maxf(k - 0.018 * (t + 1), 0.0), 1.35)
				_hud.draw_circle(from.lerp(goal, back), size * (0.62 - 0.1 * t), Color(colour, 0.13 * see))
		_draw_mark(n.lane, at, size, Color(colour, see), true)


static func lane_at(lane: int) -> Vector2:
	return PADS[lane / 4] + SPOTS[lane % 4]


## Whether this lane is drawn as a black button of a Nintendo-lettered pad.
func _black_button(lane: int) -> bool:
	return lane >= 4 and _pad and GameSettings.nintendo_letters()


## The lane's colour: on a black button, the colour of its letter.
func _lane_colour(lane: int) -> Color:
	if _black_button(lane):
		return ButtonHints.NINTENDO_LETTERS[GameSettings.pad_button_name(BUTTONS[lane - 4][1])]
	return COLOURS[lane]


## An arrow, or a round button with its letter. `solid` for a note on its way, an outline for its place in the row.
func _draw_mark(lane: int, at: Vector2, size: float, colour: Color, solid: bool) -> void:
	var ink := Color(0.07, 0.06, 0.16, colour.a)
	if lane < 4:
		var turn: float = [-PI / 2.0, PI, 0.0, PI / 2.0][lane]
		var pts := PackedVector2Array()
		for p: Vector2 in [Vector2(0, -1), Vector2(0.92, 0.02), Vector2(0.4, 0.02), Vector2(0.4, 0.88), Vector2(-0.4, 0.88), Vector2(-0.4, 0.02), Vector2(-0.92, 0.02)]:
			pts.append(at + p.rotated(turn) * size)
		if solid:
			_hud.draw_colored_polygon(pts, colour)
		pts.append(pts[0])
		pts.append(pts[1])
		_hud.draw_polyline(pts, ink if solid else colour, maxf(size * 0.1, 1.5), true)
		return
	var black := _black_button(lane)
	if solid or black:
		var fill := Color(ButtonHints.NINTENDO_BLACK, colour.a) if black else colour
		_hud.draw_circle(at, size * 0.95, fill, true, -1.0, true)
	_hud.draw_arc(at, size * 0.95, 0, TAU, 40, ink if solid and not black else colour, maxf(size * 0.1, 1.5), true)
	if size > 14.0:
		var letter := GameSettings.pad_button_name(BUTTONS[lane - 4][1]) if _pad else GameSettings.binding_name(BUTTONS[lane - 4][0], false).get_slice(" / ", 0)
		var points := int(size * 1.15)
		var wide := _font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
		_hud.draw_string(_font, at + Vector2(-wide * 0.5, points * 0.36), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, points, ink if solid and not black else colour)
