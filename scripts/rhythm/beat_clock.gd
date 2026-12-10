class_name BeatClock
extends Node
## The beat clock for rhythm games: plays one looping song and says, at any moment, where in the music the
## player is hearing, in beats. Built on Godot's "sync the gameplay with audio and music" technique (the same
## one the Conductor add-on wraps): the stream's playback position, plus the time since the last audio mix,
## minus the output latency. On top of that comes the player's own `calibration` (set by the tap-along screen,
## kept in user://rhythm.cfg), which covers what Godot can't see: the TV, a Bluetooth pad, a browser build.
##
## Use: add it, set `song` (ChipSynth.render) or `stream` + `bpm`, call start(). Read `beat_now()` when an input
## arrives and compare it with the note's beat through `judge()`. `beat` fires once per whole beat for visuals.
##
## It can also follow a player something else owns (`follow`), which is how the layered Music keeps time:
## then it never plays or stops anything. `audio_time()` is where the mix itself is, without the output
## latency or the player's calibration: use it to schedule sounds against the music, since a sound started
## now goes through the same latency as the music.

## Fires as each whole beat is heard (n counts from 0, keeps counting through loops).
signal beat(n: int)

const CONFIG := "user://rhythm.cfg"

## Hit windows, in seconds either side of the beat (the card's "roughly ±100 ms good, ±50 ms perfect").
const PERFECT := 0.05
const GOOD := 0.1

@export var bpm := 100.0
@export var stream: AudioStream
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
	get_tree().create_timer(lead_in).timeout.connect(func() -> void:
		if running:
			player.play())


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
	return t - calibration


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
	var length := loop_length if loop_length > 0.0 else stream.get_length()
	if loop_beats > 0.0 and raw < _last_raw - length / 2.0:
		_loops += 1
	_last_raw = raw
	var t := raw + _loops * length
	# Mixing comes in chunks, so the raw time can step back a hair; never let the clock run backwards.
	if t < _smoothed and _smoothed - t < 0.05:
		t = _smoothed
	_smoothed = t
	return t


func beat_now() -> float:
	return time_now() / seconds_per_beat()


## How close a press now is to `target_beat`: "perfect", "good" or "miss", plus the error in seconds
## (negative = early). Callers decide which note a press belongs to.
func judge(target_beat: float) -> Array:
	var err := (beat_now() - target_beat) * seconds_per_beat()
	if absf(err) <= PERFECT:
		return ["perfect", err]
	if absf(err) <= GOOD:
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
