class_name Music
extends Node
## The game's music: a layered, adaptive engine. One track (MusicTrack: a folder of stems plus track.json
## with its tempo) plays as layers of one AudioStreamSynchronized, so the stems stay sample-locked, and its
## moods (explore, tension, battle...) are mixes of those stems on an intensity ladder.
##
## Three ways to steer it:
##   set_mood("battle")       crossfade to a mood, starting on the next bar (or beat, or now), over a few
##                            beats of the music's own clock, so the change lands musically. It stays there.
##   drive(level)             call every frame to hold the music at a point on the ladder (0 = first mood),
##                            blending neighbouring moods; stop calling and it eases back to the set mood.
##                            This is how MoleMusic tightens the marsh as Pip nears the mole.
##   play_stinger("danger")   a one-shot timed to the music: its hit lands on the next beat or bar (its
##                            pickup, if any, starts that much earlier), and the music ducks under it.
##   shape("talk", {"beat": 0.1})   call every frame while something holds true: it turns some of the layers down (and
##                            can muffle them) from the next beat, by job and not by file name. Any number of these
##                            multiply together, and each lets go by itself once it stops being called.
##   hurry(1.1)               call every frame to play it faster (and as much higher); stop calling and it settles back.
##   stop_band()              everybody stops dead, then comes back one at a time, on the beat.
##
## Time comes from BeatClock (the rhythm games' clock) following the music's own player, so scheduling is
## against the audio actually being mixed, not the frame clock. One Music lives under the tree's root, so it
## keeps playing through screen changes (Music.ensure, from Screen). How to add a track: recipes/music.md.
##
## On the Web the stems are plain players started together instead: a single-threaded web build plays a plain
## OGG through the browser's own audio ("Sample" playback), but has to mix an AudioStreamSynchronized itself,
## frame by frame, and on a phone that stuttered (`recipes/delivery.md`). There a track change cuts rather than
## crossfades.

## Emitted when a scheduled mood change starts its crossfade (on its beat or bar).
signal mood_changed(mood: String)
## Emitted when a stinger starts playing; `hit_beat` is the music beat its hit lands on.
signal stinger_played(stinger: String, hit_beat: float)
## Emitted as each beat and bar is heard (counted from the track's start, on through loops).
signal beat(n: int)
signal bar(n: int)

const DEFAULT_TRACK := "res://assets/music/olympus/track.json"
## Quieter than this, a layer counts as off.
const SILENT_DB := -80.0
## Scheduling never picks a boundary closer than this, so a frame's lag can't make it miss one.
const LEAD := 0.06
## A pool's track is left once it has played this long, at the end of a whole time through.
const POOL_MIN_S := 90.0
## Between two of a pool's tracks the music rests: this many seconds of only the place itself, after the old one has faded.
const POOL_REST_S := Vector2(18.0, 32.0)
## How fast hush() takes the music down and lets it back, in dB per second.
const HUSH_SPEED := 14.0
## How fast the music ducks under a stinger and comes back, in dB per second.
const DUCK_SPEED := 60.0

## A muffle opens and shuts between its own cutoff and this, which is as good as open.
const OPEN_HZ := 20000.0
## How long the band takes to stop, and a player to come back in: short, but no click.
const STOP_S := 0.05

## Print what the engine schedules and when it fires, with the music time (for checking by ear or log).
static var log_events := true

## The whole track's volume.
@export var volume_db := -4.0
## How fast drive() climbs towards a higher level, and eases back to a lower one, in levels per second.
@export var rise_speed := 0.8
@export var fall_speed := 0.25

var track: MusicTrack
var clock: BeatClock
## Where drive() is heading this frame, and where the music is now, on the mood ladder.
var target := 0.0
var level := 0.0
## Set for one change to jump faster than rise_speed (the mole waking): levels per second.
var urgent_speed := 0.0

var _stream: AudioStreamSynchronized
var _player: AudioStreamPlayer
var _requested: MusicTrack
## Web only: one player per stem, in the track's stem order (the first is _player, which the clock follows).
var _layers: Array[AudioStreamPlayer] = []
## Web only: each stem's share in dB, from _apply.
var _layer_db: Array[float] = []
var _requested_fade := 0.0
var _parted := false          ## the next change goes out, then in, with no overlap
var _driven := false
var _easing_home := false
## The set mood's crossfade, in music time.
var _mood_from := 0.0
var _mood_to := 0.0
var _mood_start := 0.0
var _mood_len := 0.0
var _pending_mood := {}
var _pending_stingers: Array[Dictionary] = []
var _playing_stingers: Array[Dictionary] = []
var _duck_db := 0.0
## The new track's fade-in, tweened from SILENT_DB to 0.
var _fade_db := 0.0
## A mood asked for before the music was ready: it starts in it.
var _requested_mood := ""
var _last_beat := -1
## The track.json now playing (see play_track_once), "none" while silenced.
var track_path := ""
var _silencing: Tween
## The pool now playing from (play_pool): track.json paths, plus its odd one out ("" for none).
var _pool: Array[String] = []
var _pool_odd := ""
var _pool_left := 0.0
## The last of the pool itself to play, so it isn't the next again after the odd track.
var _pool_last := ""
var _pool_fade := 5.0
## Where each pool was when swap_pool() took over from it: {path, at (seconds), left}, by its tracks.
var _left_at := {}
## What borrow() took over: {path, pool, odd, in_order, fade}, empty when nothing is borrowed.
var _lent := {}
## The pool is a playlist (play_list): its tracks in order, each once through, with no rest between.
var _in_order := false
## A pool is between two tracks. The place's own sounds come up a little (PlaceSounds).
var resting := false
var _hush_to := 0.0
var _hush_db := 0.0
var _hush_frame := -10
## The shapes holding now (see shape()): name -> {gains, muffle, to, now, speed, hz, hz_to, hz_speed, at, fade, frame}.
var _shapes := {}
## stop_band(): the music time each stem comes back in at, in the track's stem order. Empty: nobody has stopped.
var _back_at := PackedFloat64Array()
var _stopped_at := 0.0
var _low_pass: AudioEffectLowPassFilter
## How fast the track plays, 1 as it was made. The clock counts the track's own seconds, so beats and bars still hold.
var tempo := 1.0
var _hurry_to := 1.0
var _hurry_speed := 0.3
var _hurry_frame := -10
var _reading := -1                 ## a song being read on another thread, for _play_soon
var _read_for: MusicTrack
var _read := []                    ## its stems, as they come
var _seek_to := -1.0               ## and where in it to start

static var _instance: Music


## The one Music, made and started the first time something asks.
static func ensure(from: Node) -> Music:
	if is_instance_valid(_instance):
		return _instance
	var music := Music.new()
	music.name = "Music"
	from.get_tree().root.add_child.call_deferred(music)
	_instance = music
	return music


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	clock = BeatClock.new()
	clock.name = "Clock"
	add_child(clock)
	if _requested == null:
		_requested = MusicTrack.load_json(DEFAULT_TRACK)
		if track_path == "":
			track_path = DEFAULT_TRACK
	_start(_requested, _requested_fade)
	_requested = null


## The one Music if something has started it, else null.
static func current() -> Music:
	return _instance if is_instance_valid(_instance) else null


## Switches to another track, fading the old one out over `fade` seconds. The new one starts in the mood of
## the same name as the old one's, if it has one, else its first mood. Takes a MusicTrack or a track.json path.
func play_track(what: Variant, fade := 1.0) -> void:
	_pool.clear()
	_play(what, fade)


func _play(what: Variant, fade: float) -> void:
	var next: MusicTrack = what if what is MusicTrack else MusicTrack.load_json(str(what))
	track_path = "" if what is MusicTrack else str(what)
	_seek_to = -1.0
	if not is_node_ready():
		_requested = next
		_requested_fade = fade
		return
	_requested = null
	_start(next, fade)


## The same for a place's own songs, which nobody is counting beats to: what is on plays on until the new one has been read, on another
## thread. Read on the spot, a song held the game still for a tenth of a second on a fast machine, and for nearly half of one on a laptop.
func _play_soon(path: String, fade: float) -> void:
	if not is_node_ready() or OS.has_feature("web"):   # a web page has no other threads
		_play(path, fade)
		return
	track_path = path
	_seek_to = -1.0
	_requested = MusicTrack.load_json(path)
	_requested_fade = fade
	_fetch()


## Has the song that was asked for last read. One thread at a time: another asked for meanwhile is read after it.
func _fetch() -> void:
	if _reading >= 0:
		return
	_read_for = _requested
	_read = []
	_reading = WorkerThreadPool.add_task(_read_stems.bind(_read_for.stem_files.duplicate(), _read), false, "a song")


static func _read_stems(files: Array, into: Array) -> void:
	for file: String in files:
		into.append(_open_stem(file))


func _step_fetch() -> void:
	if _reading < 0 or not WorkerThreadPool.is_task_completed(_reading):
		return
	WorkerThreadPool.wait_for_task_completion(_reading)
	_reading = -1
	if _requested == null:   # something else has started since
		_read = []
	elif _requested != _read_for:
		_fetch()
	else:
		var next := _requested
		var at := _seek_to
		_requested = null
		_seek_to = -1.0
		_start(next, _requested_fade)
		_read = []
		if at >= 0.0:
			_seek(at)


func _seek(at: float) -> void:
	_player.seek(at)
	for p in _layers.slice(1):
		p.seek(at)


## Like play_track, but does nothing when that track is already playing: so every screen of a district can ask for
## the district's track and only the first one starts it. A missing track.json is ignored (the music carries on).
func play_track_once(path: String, fade := 1.5) -> void:
	if not FileAccess.file_exists(path):
		return
	_pool.clear()
	if path != track_path or resting:
		_play(path, fade)


## Plays from a pool of tracks, so no place loops one. If a pool track is already playing it carries on;
## otherwise one is picked at random. `odd` (a district's own track) comes in at once when asked for, and then
## takes every other turn with the pool. A turn is POOL_MIN_S or more, ending on a time through, with a rest
## before the next. A rest isn't broken. Tracks not on this machine are left out.
func play_pool(paths: Array, odd := "", fade := 5.0) -> void:
	var here: Array[String] = []
	for path: String in paths:
		if FileAccess.file_exists(path):
			here.append(path)
	if here.is_empty():
		return
	_in_order = false
	_pool = here
	_pool_odd = odd if FileAccess.file_exists(odd) else ""
	_pool_fade = fade
	if resting:
		return
	var carry_on := track_path == _pool_odd if _pool_odd != "" else track_path in _pool
	if carry_on:
		if _pool_left <= 0.0:
			_pool_left = _turn_length(fade)
		return
	_pool_play(_pool_odd if _pool_odd != "" else _pool.pick_random(), fade)


## Goes over to another pool, for places Pip walks to and fro between (The Divide's banks). Each picks its song up where it
## left off, or going back would always be the same few bars. It ends a rest: the change is there to be heard. False when none is here.
## `parted` lets the old song fade right out before the new one comes in: two different songs crossfaded are a mess.
func swap_pool(paths: Array, fade := 3.0, parted := false) -> bool:
	var here: Array[String] = []
	for path: String in paths:
		if FileAccess.file_exists(path):
			here.append(path)
	if here.is_empty():
		return false
	if here == _pool and not resting:
		return true
	if track_path in _pool and track != null and _requested == null and not resting and not _in_order:
		_left_at[str(_pool)] = {"path": track_path, "at": fposmod(music_time() + track.first_beat, track.loop_seconds()), "left": _pool_left}
	_in_order = false
	_pool = here
	_pool_odd = ""
	_pool_fade = float(ScreenMusic.data().get("fade_seconds", 5.0))
	_parted = parted
	var was: Dictionary = _left_at.get(str(here), {})
	if was.is_empty() or not is_node_ready():
		_pool_play(here.pick_random(), fade)
		return true
	_pool_play(was["path"], fade)
	_pool_left = maxf(was["left"], fade)
	if _requested != null:
		_seek_to = was["at"]
	else:
		_seek(was["at"])
	return true


## Something is about to happen that needs the music there: a pool's rest ends now, and the turn starts over.
func wake_pool(fade := 0.4) -> void:
	if _pool.is_empty() or _in_order:
		return
	if resting:
		var slow := _pool_fade
		_pool_fade = fade
		_next_in_pool()
		_pool_fade = slow
	_pool_left = _turn_length(0.0)


## Plays `paths` in the order given, each once through, the next crossfading in over the end of the last, and
## round again. If one of them is already playing it carries on from there. Tracks not on this machine are left
## out; false when none of them is here.
func play_list(paths: Array, fade := 3.0) -> bool:
	var here: Array[String] = []
	for path: String in paths:
		if FileAccess.file_exists(path):
			here.append(path)
	if here.is_empty():
		return false
	_pool = here
	_pool_odd = ""
	_pool_fade = fade
	_in_order = true
	if resting or track_path not in here:
		_play_soon(here[0], fade)
	return true


## Something short takes over the music (a fight): `path` plays, and what was on is remembered for give_back().
func borrow(path: String, fade := 0.6) -> void:
	if _lent.is_empty():
		_lent = {"path": track_path, "pool": _pool.duplicate(), "odd": _pool_odd, "in_order": _in_order, "fade": _pool_fade}
	play_track(path, fade)


## Puts back what borrow() took over, from its start. A place that has changed the music since has already won.
func give_back(fade := 1.5) -> void:
	if _lent.is_empty():
		return
	var was := _lent
	_lent = {}
	if String(was["path"]) in ["", "none"]:
		silence(fade)
		return
	_play_soon(was["path"], fade)
	_pool.assign(was["pool"])
	_pool_odd = was["odd"]
	_in_order = was["in_order"]
	_pool_fade = was["fade"]
	_pool_left = _turn_length(fade)


## Moves a playlist on once its track is within the fade of its end. A list of one just loops.
func _step_list() -> void:
	if _requested != null or _pool.size() < 2 or music_time() < track.loop_seconds() - _pool_fade:
		return
	_play_soon(_pool[(_pool.find(track_path) + 1) % _pool.size()], _pool_fade)


## Fades the track that has had its turn right out and leaves the pool quiet for a while.
func _rest() -> void:
	_requested = null
	resting = true
	_pool_left = _pool_fade + randf_range(POOL_REST_S.x, POOL_REST_S.y)
	_fade_out(_pool_fade)
	_log("resting for %.0f s" % _pool_left)


func _next_in_pool() -> void:
	var next := _pool_odd if track_path != _pool_odd else ""
	if next == "":
		var others := _pool.filter(func(p: String) -> bool: return p != track_path and p != _pool_last)
		if others.is_empty():
			others = _pool
		next = others.pick_random()
	_pool_play(next, _pool_fade)


func _pool_play(path: String, fade: float) -> void:
	if path in _pool:
		_pool_last = path
	_play_soon(path, fade)
	_pool_left = _turn_length(fade)


## How long the track playing stays: whole times through, at least POOL_MIN_S, less the fade into the next.
func _turn_length(fade: float) -> float:
	var next: MusicTrack = track if _requested == null else _requested
	if next == null:
		return POOL_MIN_S
	var once := maxf(next.loop_seconds(), 1.0)
	return ceilf(POOL_MIN_S / once) * once - fade


## Holds the music `db` down (a hum Pip is following). Call every frame; stop calling and it comes back.
func hush(db: float) -> void:
	var now := Engine.get_process_frames()
	_hush_to = minf(db, _hush_to if _hush_frame == now else 0.0)   # two asking at once: the lower one
	_hush_frame = now


## Holds a named shape on the band. Call it every frame while whatever it stands for is true; stop calling and it lets
## go. `gains` says how much of each part to keep, by stem or by the jobs the track gives its stems (`parts` in
## track.json), "*" for everybody; what it leaves out is left alone, and several shapes multiply. A change starts on
## the next `on` and takes `fade_beats`. `muffle` is a low-pass in Hz (0 for none): the lowest one asked for wins.
func shape(called: String, gains: Dictionary, on := "beat", fade_beats := 1.0, muffle := 0.0) -> void:
	if track == null:
		return
	var s: Dictionary = _shapes.get(called, {})
	if s.is_empty():
		var open := PackedFloat32Array()
		open.resize(track.stems.size())
		open.fill(1.0)
		s = {"gains": {}, "muffle": 0.0, "to": open, "now": open.duplicate(), "speed": open.duplicate(), "hz": OPEN_HZ, "hz_to": OPEN_HZ, "hz_speed": 0.0, "at": -1.0}
		_shapes[called] = s
	s["frame"] = Engine.get_process_frames()
	s["fade"] = maxf(fade_beats * track.seconds_per_beat(), STOP_S)
	if s["gains"] != gains or s["muffle"] != muffle:
		_reshape(s, gains, muffle, on)


func _reshape(s: Dictionary, gains: Dictionary, muffle: float, on: String) -> void:
	s["gains"] = gains.duplicate()
	s["muffle"] = muffle
	if float(s["at"]) < 0.0:   # one already waiting for its beat only changes what it will do there
		s["at"] = music_time() if on == "now" else track.next_boundary(music_time(), on, LEAD)


func _step_shapes(now: float, delta: float) -> void:
	for called: String in _shapes.keys():
		var s: Dictionary = _shapes[called]
		var held := get_tree().paused or Engine.get_process_frames() - int(s["frame"]) <= 2   # a paused game can't ask
		if not held and (not (s["gains"] as Dictionary).is_empty() or s["muffle"] > 0.0):
			_reshape(s, {}, 0.0, "now" if float(s["fade"]) <= STOP_S else "beat")
		if float(s["at"]) >= 0.0 and now >= float(s["at"]):
			s["at"] = -1.0
			s["to"] = track.shares(s["gains"])
			s["hz_to"] = s["muffle"] if s["muffle"] > 0.0 else OPEN_HZ
			for i in track.stems.size():
				s["speed"][i] = absf(s["to"][i] - s["now"][i]) / float(s["fade"])
			s["hz_speed"] = absf(log(float(s["hz_to"]) / float(s["hz"]))) / float(s["fade"])
		var there: bool = s["hz"] == s["hz_to"]
		for i in track.stems.size():
			s["now"][i] = move_toward(s["now"][i], s["to"][i], s["speed"][i] * delta)
			there = there and s["now"][i] == s["to"][i]
		if s["hz"] != s["hz_to"]:
			var left := move_toward(log(float(s["hz"])), log(float(s["hz_to"])), float(s["hz_speed"]) * delta)
			s["hz"] = s["hz_to"] if is_equal_approx(left, log(float(s["hz_to"]))) else exp(left)
		if there and not held and float(s["at"]) < 0.0:
			_shapes.erase(called)
	_muffle()


func _muffle() -> void:
	var hz := OPEN_HZ
	for s: Dictionary in _shapes.values():
		hz = minf(hz, s["hz"])
	if _low_pass == null and hz >= OPEN_HZ:
		return
	var at := AudioServer.get_bus_index(GameSettings.bus("Music"))
	if _low_pass == null:
		_low_pass = AudioEffectLowPassFilter.new()
		_low_pass.db = AudioEffectFilter.FILTER_12DB
		AudioServer.add_bus_effect(at, _low_pass)
	_low_pass.cutoff_hz = hz
	for i in AudioServer.get_bus_effect_count(at):
		if AudioServer.get_bus_effect(at, i) == _low_pass:
			AudioServer.set_bus_effect_enabled(at, i, hz < OPEN_HZ)


func _exit_tree() -> void:
	if _reading >= 0:
		WorkerThreadPool.wait_for_task_completion(_reading)
		_reading = -1
	var at := AudioServer.get_bus_index("Music")
	for i in range(AudioServer.get_bus_effect_count(at) - 1 if at >= 0 else -1, -1, -1):
		if AudioServer.get_bus_effect(at, i) == _low_pass:
			AudioServer.remove_bus_effect(at, i)
	_low_pass = null


## Plays the music `to` times as fast, which raises it as much too. Call every frame; stop calling and it settles back.
## `speed` is how quickly it gets there, in tempo a second: 0.3 takes a third of a second for a tenth faster.
func hurry(to: float, speed := 0.3) -> void:
	_hurry_to = clampf(to, 0.5, 2.0)
	_hurry_speed = speed
	_hurry_frame = Engine.get_process_frames()


func _step_tempo(delta: float) -> void:
	if not get_tree().paused:   # under a menu the tempo stays put: it must not climb to what the last race asked for
		var held := Engine.get_process_frames() - _hurry_frame <= 2
		tempo = move_toward(tempo, _hurry_to if held else 1.0, _hurry_speed * delta)
	_player.pitch_scale = tempo
	for p in _layers:
		if is_instance_valid(p):
			p.pitch_scale = tempo


## Everybody stops dead, at once. Those who were playing come back one at a time, `every` beats apart after `rest` beats
## of nothing, in the order of the track's `back_in`. The music itself runs on underneath, so they are still in time.
func stop_band(rest := 3.0, every := 2.0) -> void:
	if track == null or band_stopped():
		return
	var now := music_time()
	var beat_s := track.seconds_per_beat()
	var first := ceilf(now / beat_s + rest) * beat_s
	var shares := _shares()
	_back_at.resize(track.stems.size())
	_back_at.fill(first)
	_stopped_at = now
	var turn := 0
	for i in track.back_in:
		if shares[i] > 0.05:
			_back_at[i] = first + turn * every * beat_s
			turn += 1
	_log("the band stops; back from %s, %d players" % [_where(first), turn])


func band_stopped() -> bool:
	return not _back_at.is_empty()


func _step_stopped(now: float) -> void:
	for t in _back_at:
		if now < t + STOP_S:
			return
	_back_at.clear()


## Each stem's share now: the mood's mix, and every shape on top of it.
func _shares() -> PackedFloat32Array:
	var gains := track.gains_at(level)
	for s: Dictionary in _shapes.values():
		for i in gains.size():
			gains[i] *= s["now"][i]
	return gains


## Fades the music out to silence over `fade` seconds and leaves it so until the next track starts (a screen
## that wants no music, ScreenMusic "none"). Asking again while it is already silent does nothing.
func silence(fade := 1.5) -> void:
	_pool.clear()
	resting = false
	if track_path == "none":
		return
	track_path = "none"
	if is_node_ready():
		_requested = null
	if not is_node_ready():
		ready.connect(func() -> void: _fade_out(0.01), CONNECT_ONE_SHOT)
		return
	_fade_out(fade)


func _fade_out(fade: float) -> void:
	_silencing = create_tween()
	var from := db_to_linear(_fade_db)
	_silencing.tween_method(func(k: float) -> void: _fade_db = _gain_db(from * cos(k * PI / 2.0)), 0.0, 1.0, fade)


static func _gain_db(gain: float) -> float:
	return maxf(linear_to_db(maxf(gain, 0.0)), SILENT_DB)


func _start(next: MusicTrack, fade: float) -> void:
	for e in next.errors:
		push_error("Music: " + e)
	var mood := _requested_mood if _requested_mood != "" else current_mood()
	_requested_mood = ""
	var old := _player
	track = next
	resting = false
	if _silencing != null:
		_silencing.kill()  # a quick return mustn't be faded out by the silence before it
	if OS.has_feature("web"):
		_start_web()
		if old != null:
			old.queue_free()  # its other stems are its children, so they go with it
		old = null
	else:
		_stream = AudioStreamSynchronized.new()
		_stream.stream_count = track.stems.size()
		for i in track.stems.size():
			var layer := _load_stem(i)
			if layer:
				_stream.set_sync_stream(i, layer)
		_player = AudioStreamPlayer.new()
		_player.name = "Track"
		_player.stream = _stream
		_player.bus = GameSettings.bus("Music")
		add_child(_player)
	var start_mood := maxi(track.mood_index(mood), 0)
	_mood_from = start_mood
	_mood_to = start_mood
	_mood_len = 0.0
	_pending_mood = {}
	_pending_stingers.clear()
	_shapes.clear()   # whoever holds one asks again next frame
	_back_at.clear()
	tempo = 1.0
	level = start_mood
	_easing_home = false
	_last_beat = -1
	_apply()
	_fade_db = 0.0
	_player.volume_db = volume_db
	if old != null and fade > 0.0:
		_fade_db = SILENT_DB
		_player.volume_db = SILENT_DB
		# Equal power: the old one leaves as the new one arrives, with no dip between them. (Fading in dB leaves
		# both near silent half way, which sounds like a cut.)
		var span := fade * 0.5 if _parted else fade
		var arrive := create_tween()
		if _parted:
			arrive.tween_interval(span)
		arrive.tween_method(func(k: float) -> void: _fade_db = _gain_db(sin(k * PI / 2.0)), 0.0, 1.0, span)
		var from := db_to_linear(old.volume_db)
		var out := old.create_tween()
		out.tween_method(func(k: float) -> void: old.volume_db = _gain_db(from * cos(k * PI / 2.0)), 0.0, 1.0, span)
		out.tween_callback(old.queue_free)
	elif old != null:
		old.queue_free()
	_parted = false
	_player.play()
	for p in _layers.slice(1):
		p.play()
	clock.follow(_player, track.bpm, track.loop_seconds())
	_log("track %s: %d stems, %s bpm, %d-beat loop, moods %s" % [track.name, track.stems.size(), track.bpm, track.loop_beats, track.moods])


## Web: a plain player per stem. The first is _player; the rest are its children, so they go when it does.
func _start_web() -> void:
	_layers.clear()
	_layer_db.clear()
	for i in track.stems.size():
		var p := AudioStreamPlayer.new()
		p.name = "Track" if i == 0 else "Stem%d" % i
		p.bus = GameSettings.bus("Music")
		p.stream = _load_stem(i)
		if i == 0:
			_player = p
			add_child(p)
		else:
			_player.add_child(p)
		_layers.append(p)
		_layer_db.append(SILENT_DB)


func _load_stem(i: int) -> AudioStream:
	if track == _read_for and i < _read.size():
		return _read[i]
	return _open_stem(track.stem_files[i])


## May run on another thread.
static func _open_stem(path: String) -> AudioStream:
	var layer: AudioStream = null
	if ResourceLoader.exists(path):
		layer = load(path) as AudioStream
	elif path.ends_with(".ogg") and FileAccess.file_exists(path):
		# A private track in local_music/ that the editor hasn't imported (or a build that carries it as a plain file).
		layer = AudioStreamOggVorbis.load_from_file(path)
	if layer == null:
		push_warning("Music: missing %s" % path)
		return null
	if layer is AudioStreamOggVorbis:
		(layer as AudioStreamOggVorbis).loop = true
	elif layer is AudioStreamWAV:
		(layer as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	return layer


## Seconds of music since beat 0 of the track, running on through loops: where the mix is, which is what
## sounds are scheduled against.
func music_time() -> float:
	if clock == null or track == null:
		return 0.0
	return clock.audio_time() - track.first_beat


## The beat the player is hearing now (after output latency), for visuals.
func heard_beat() -> float:
	if clock == null or track == null:
		return 0.0
	return (clock.time_now() + BeatClock.calibration - track.first_beat) / track.seconds_per_beat()


## The mood the music is set to (or crossfading to).
func current_mood() -> String:
	if track == null:
		return ""
	return track.moods[clampi(roundi(_mood_to), 0, track.moods.size() - 1)]


## Crossfades to `mood` from the next `on` boundary ("now", "beat", "bar" or "phrase"), over `fade_beats`
## beats (the track's own fade_beats when left at -1). Replaces a change that hasn't started yet. Returns the
## music time it starts at, or -1 for a mood the track doesn't have.
func set_mood(mood: String, on := "bar", fade_beats := -1.0) -> float:
	if track == null:
		_requested_mood = mood
		return 0.0
	if _reading >= 0 and _requested != null:   # for the song on its way in too
		_requested_mood = mood
	var i := track.mood_index(mood)
	if i < 0:
		push_warning("Music: %s has no mood %s (it has %s)" % [track.name, mood, track.moods])
		return -1.0
	var now := music_time()
	var at := track.next_boundary(now, on, LEAD)
	var fade := (track.fade_beats if fade_beats < 0.0 else fade_beats) * track.seconds_per_beat()
	_pending_mood = {"index": float(i), "at": at, "fade": fade, "name": mood}
	_log("mood %s asked for, starts at %s, fades over %.2f beats" % [mood, _where(at), fade / track.seconds_per_beat()])
	return at


## Plays a stinger so its hit lands on the next `on` boundary (the stinger's own default when left empty).
## Returns the beat its hit lands on, or -1 for a stinger the track doesn't have.
func play_stinger(stinger: String, on := "") -> float:
	if track == null:
		push_warning("Music: stinger %s asked for before the music started" % stinger)
		return -1.0
	if not track.stingers.has(stinger):
		push_warning("Music: %s has no stinger %s (it has %s)" % [track.name, stinger, track.stingers.keys()])
		return -1.0
	var info: Dictionary = track.stingers[stinger]
	var when: String = on if on != "" else str(info["on"])
	var pickup: float = info["pickup_beats"] * track.seconds_per_beat()
	var now := music_time()
	var hit := track.next_boundary(now, when, LEAD + pickup)
	_pending_stingers.append({"name": stinger, "start": hit - pickup, "hit": hit, "info": info})
	_log("stinger %s asked for, hit at %s (on the %s)" % [stinger, _where(hit), when])
	return hit / track.seconds_per_beat()


## Drivers call this every frame they want the music somewhere on the ladder; skipping a frame lets it ease
## back to the set mood.
func drive(to: float, fast := 0.0) -> void:
	if track == null:
		return
	target = clampf(to, 0.0, track.moods.size() - 1.0)
	_driven = true
	if fast > 0.0:
		urgent_speed = fast


## Where the set mood is on the ladder at music time `t` (mid-crossfade, a fraction).
func mood_level(t: float) -> float:
	if _mood_len <= 0.0 or t >= _mood_start + _mood_len:
		return _mood_to
	if t <= _mood_start:
		return _mood_from
	return lerpf(_mood_from, _mood_to, (t - _mood_start) / _mood_len)


func _process(delta: float) -> void:
	_step_fetch()
	if track == null or _player == null:
		return
	if _in_order and not _pool.is_empty():
		_step_list()
	elif not _pool.is_empty():
		_pool_left -= delta
		if _pool_left <= 0.0:
			if resting:
				_next_in_pool()
			else:
				_rest()
	var now := music_time()
	if not _pending_mood.is_empty() and now >= float(_pending_mood["at"]):
		var at: float = _pending_mood["at"]
		_mood_from = mood_level(at)
		_mood_to = _pending_mood["index"]
		_mood_start = at
		_mood_len = _pending_mood["fade"]
		var name_: String = _pending_mood["name"]
		_pending_mood = {}
		_log("mood %s starts (%.1f ms after its %s)" % [name_, (now - at) * 1000.0, _where(at)])
		mood_changed.emit(name_)
	_fire_stingers(now)
	_step_level(now, delta)
	_step_duck(now, delta)
	_hush_db = move_toward(_hush_db, _hush_to if Engine.get_process_frames() - _hush_frame <= 2 else 0.0,
			HUSH_SPEED * Feel.real(delta))   # slow motion slows nothing you hear
	_step_shapes(now, delta)
	_step_stopped(now)
	_step_tempo(delta)
	_apply()
	var master := volume_db + _duck_db + _fade_db + _hush_db
	if _layers.is_empty():
		_player.volume_db = master
	else:
		for i in _layers.size():
			if is_instance_valid(_layers[i]):
				_layers[i].volume_db = maxf(master + _layer_db[i], SILENT_DB)
	_emit_beats()


func _step_level(now: float, delta: float) -> void:
	var rest := mood_level(now)
	if _driven:
		var speed := rise_speed if target > level else fall_speed
		if urgent_speed > 0.0:
			speed = maxf(speed, urgent_speed)
		level = move_toward(level, target, speed * delta)
		if is_equal_approx(level, target):
			urgent_speed = 0.0
		_easing_home = true
	elif _easing_home:
		urgent_speed = 0.0
		level = move_toward(level, rest, fall_speed * delta)
		if is_equal_approx(level, rest):
			_easing_home = false
	else:
		level = rest
	_driven = false


func _fire_stingers(now: float) -> void:
	var i := 0
	while i < _pending_stingers.size():
		var s := _pending_stingers[i]
		if now < float(s["start"]):
			i += 1
			continue
		_pending_stingers.remove_at(i)
		var info: Dictionary = s["info"]
		var sound := load(str(info["file"])) as AudioStream
		if sound == null:
			push_warning("Music: missing stinger file %s" % info["file"])
			continue
		var p := AudioStreamPlayer.new()
		p.name = "Stinger"
		p.stream = sound
		p.bus = GameSettings.bus("Music")
		p.volume_db = volume_db + float(info["volume_db"])
		add_child(p)
		# Started a little late (frames come when they come), so skip that much of it: it stays on the beat.
		var late := now - float(s["start"])
		p.play(late)
		p.finished.connect(p.queue_free)
		var end := float(s["start"]) + sound.get_length()
		_playing_stingers.append({"end": end, "duck": float(info["duck_db"])})
		_log("stinger %s plays (%.1f ms after its start, skipped in), hit at %s" % [s["name"], late * 1000.0, _where(float(s["hit"]))])
		stinger_played.emit(str(s["name"]), float(s["hit"]) / track.seconds_per_beat())


func _step_duck(now: float, delta: float) -> void:
	var want := 0.0
	var i := 0
	while i < _playing_stingers.size():
		var s := _playing_stingers[i]
		if now >= float(s["end"]):
			_playing_stingers.remove_at(i)
			continue
		want = minf(want, float(s["duck"]))
		i += 1
	_duck_db = move_toward(_duck_db, want, DUCK_SPEED * delta)


## Each stem's share at the current level.
func _apply() -> void:
	var gains := _shares()
	for i in gains.size():
		if band_stopped():
			var now := music_time()
			gains[i] *= maxf(clampf(1.0 - (now - _stopped_at) / STOP_S, 0.0, 1.0), clampf((now - _back_at[i]) / STOP_S, 0.0, 1.0))
		var db := linear_to_db(gains[i]) if gains[i] > 0.0001 else SILENT_DB
		if _layers.is_empty():
			_stream.set_sync_stream_volume(i, db)
		elif i < _layer_db.size():
			_layer_db[i] = db


func _emit_beats() -> void:
	var b := floori(heard_beat())
	while _last_beat < b:
		_last_beat += 1
		if _last_beat >= 0:
			beat.emit(_last_beat)
			if _last_beat % track.beats_per_bar == 0:
				bar.emit(_last_beat / track.beats_per_bar)


## "bar 3 beat 2 (7.81 s)" for a music time, counting bars and beats from 1 the way musicians do.
func _where(t: float) -> String:
	var b := t / track.seconds_per_beat()
	var whole := floori(b + 0.0001)
	return "bar %d beat %d (%.3f s)" % [whole / track.beats_per_bar + 1, whole % track.beats_per_bar + 1, t]


func _log(msg: String) -> void:
	if log_events:
		print("[Music %7.3f] %s" % [music_time(), msg])
