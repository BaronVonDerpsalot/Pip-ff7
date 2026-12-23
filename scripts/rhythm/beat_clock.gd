class_name BeatClock
extends Node
## The beat clock for rhythm games: plays one looping song and says, at any moment, where in the music the
## player is hearing, in beats. Built on Godot's "sync the gameplay with audio and music" technique (the same
## one the Conductor add-on wraps): the stream's playback position, plus the time since the last audio mix,
## minus the output latency. On top of that comes the player's own `calibration` (set by the tap-along screen,
## kept in user://rhythm.cfg), which covers what Godot can't see: the TV, a Bluetooth pad, a browser build.
##
## Use: add it, call use_song() (a generated ChipSynth tune) or use_track() (a recorded track: its BPM and where
## its first beat falls), then start(). Read `beat_now()` when an input arrives and compare it with the note's
## beat through `judge()`. `beat` fires once per whole beat for visuals.
##
## It can also follow a player something else owns (`follow`), which is how the layered Music keeps time:
## then it never plays or stops anything. `audio_time()` is where the mix itself is, without the output
## latency, the first beat or the player's calibration: use it to schedule sounds against the music, since a
## sound started now goes through the same latency as the music.

## Fires as each whole beat is heard (n counts from 0, keeps counting through loops).
signal beat(n: int)

const CONFIG := "user://rhythm.cfg"

## Hit windows, in seconds either side of the beat (the card's "roughly ±100 ms good, ±50 ms perfect").
const PERFECT := 0.05
const GOOD := 0.1
## How much wider both windows are in easy mode.
const EASY_WINDOW := 1.8

@export var bpm := 100.0
@export var stream: AudioStream
## Seconds from the start of the stream to its first beat (beat 0). Generated tunes start on the beat (0).
@export var first_beat := 0.0
@export var volume_db := -6.0
## Seconds of silence before the music starts, so the first beats aren't missed.
@export var lead_in := 1.0

## How late the player hears and answers the music, in seconds, measured by tap-along. Shared by every game.
static var calibration := 0.0
static var _loaded := false

var player: AudioStreamPlayer
var running := false
## Beats per loop of the stream (0 = it doesn't loop).
var loop_beats := 0.0
## The loop's length in seconds, when the stream's own length isn't it (0 = use the stream's).
var loop_length := 0.0

var _following := false

var _last_beat := -1
var _started_usec := 0
var _paused_usec := 0
var _loops := 0
var _last_raw := 0.0
var _audio_seen := false
var _smoothed := -INF


static func load_calibration() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG) == OK:
		calibration = float(cfg.get_value("rhythm", "calibration", 0.0))


static func save_calibration(value: float) -> void:
	calibration = value
	_loaded = true
	var cfg := ConfigFile.new()
	cfg.load(CONFIG)
	cfg.set_value("rhythm", "calibration", value)
	cfg.save(CONFIG)


func _ready() -> void:
	load_calibration()
	if player == null:
		player = AudioStreamPlayer.new()
		player.bus = GameSettings.bus("Music")
		player.volume_db = volume_db
		add_child(player)


## Keeps time for a player that something else owns and has already started (or starts this frame). The
## clock never plays or stops it. `length` is the loop in seconds (0 = the stream's own length).
func follow(other: AudioStreamPlayer, new_bpm: float, length := 0.0) -> void:
	if player != null and player != other and player.get_parent() == self:
		player.queue_free()
	player = other
	stream = other.stream
	bpm = new_bpm
	loop_length = length
	loop_beats = (length if length > 0.0 else stream.get_length()) / seconds_per_beat()
	_following = true
	lead_in = 0.0
	_started_usec = Time.get_ticks_usec()
	_loops = 0
	_last_raw = 0.0
	_last_beat = -1
	_smoothed = -INF
	_audio_seen = false
	running = true


## Sets the music from a ChipSynth song.
func use_song(song: Dictionary) -> void:
	bpm = float(song["bpm"])
	stream = ChipSynth.render(song)
	loop_beats = float(song["beats"])
	first_beat = 0.0


## Sets the music from a recorded track (an imported Ogg, MP3 or WAV): `tempo` in beats per minute (0 reads the
## BPM from the Ogg or MP3 import settings) and `first` the seconds from the file's start to its first downbeat.
## For a seamless loop, set loop (and loop offset, if the loop doesn't restart at 0) in the import settings, and
## make the looped part a whole number of bars.
func use_track(track: AudioStream, tempo := 0.0, first := 0.0) -> void:
	stream = track
	bpm = tempo
	if bpm <= 0.0 and "bpm" in track:
		bpm = float(track.get("bpm"))
	if bpm <= 0.0:
		push_warning("BeatClock: no BPM for %s; using 100" % track.resource_path)
		bpm = 100.0
	first_beat = first
	loop_beats = 0.0
	if "beat_count" in track and int(track.get("beat_count")) > 0:
		loop_beats = float(track.get("beat_count"))


func start() -> void:
	if loop_beats == 0.0 and stream is AudioStreamWAV and (stream as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED:
		loop_beats = stream.get_length() / seconds_per_beat()
	player.stream = stream
	_started_usec = Time.get_ticks_usec()
	_loops = 0
	_last_raw = 0.0
	_last_beat = -1
	_smoothed = -INF
	running = true
	# Not while the game is paused, or the music would set off without the player.
	get_tree().create_timer(lead_in, false).timeout.connect(func() -> void:
		if running:
			player.play())


## Time spent paused doesn't count against the lead-in.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		_paused_usec = Time.get_ticks_usec()
	elif what == NOTIFICATION_UNPAUSED and _paused_usec > 0:
		_started_usec += Time.get_ticks_usec() - _paused_usec
		_paused_usec = 0


func stop() -> void:
	running = false
	if not _following:
		player.stop()


func seconds_per_beat() -> float:
	return 60.0 / bpm


## Seconds into the music that the player is hearing right now (negative during the lead-in).
func time_now() -> float:
	if not running:
		return -lead_in
	var t := audio_time()
	if player.playing and _audio_seen:
		t -= AudioServer.get_output_latency()
	return t - first_beat - calibration


## Seconds into the music that the mix has reached, running on through loops, with no output latency or
## calibration taken off (negative during the lead-in). Without an audio device the wall clock stands in.
func audio_time() -> float:
	if not running:
		return -lead_in
	var wall := (Time.get_ticks_usec() - _started_usec) / 1000000.0 - lead_in
	if not player.playing:
		return minf(wall, -0.001)
	var raw := player.get_playback_position() + AudioServer.get_time_since_last_mix()
	if raw > 0.0:
		_audio_seen = true
	if not _audio_seen and wall > 0.3:
		# No audio device (a headless run): the music never moves, so the wall clock stands in.
		return wall
	# A loop jumps back to its loop offset (0 for generated tunes), so each pass adds the looped part's length.
	var loop_from := float(stream.get("loop_offset")) if "loop_offset" in stream else 0.0
	var period := loop_length if loop_length > 0.0 else stream.get_length() - loop_from
	if raw < _last_raw - period / 2.0:
		_loops += 1
	_last_raw = raw
	var t := raw + _loops * period
	# Mixing comes in chunks, so the raw time can step back a hair; never let the clock run backwards.
	if t < _smoothed and _smoothed - t < 0.05:
		t = _smoothed
	_smoothed = t
	return t


func beat_now() -> float:
	return time_now() / seconds_per_beat()


static func window_scale() -> float:
	return EASY_WINDOW if MinigameAssist.easy() else 1.0


## Seconds either side of a beat that still count.
static func good_window() -> float:
	return GOOD * window_scale()


## How close a press now is to `target_beat`: "perfect", "good" or "miss", plus the error in seconds
## (negative = early). Callers decide which note a press belongs to.
func judge(target_beat: float) -> Array:
	var err := (beat_now() - target_beat) * seconds_per_beat()
	if absf(err) <= PERFECT * window_scale():
		return ["perfect", err]
	if absf(err) <= good_window():
		return ["good", err]
	return ["miss", err]


func _process(_delta: float) -> void:
	if not running:
		return
	var b := floori(beat_now())
	while _last_beat < b:
		_last_beat += 1
		if _last_beat >= 0:
			beat.emit(_last_beat)
