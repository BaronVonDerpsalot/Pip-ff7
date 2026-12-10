class_name Music
extends Node
## The slice's music: one track (Filmstro's "Olympus") in four states rendered at flat settings, played as
## layers of one AudioStreamSynchronized so they stay sample-locked, and blended by `level`:
## 0 ambient, 1 uneasy, 2 alert, 3 full. Between two whole numbers the two neighbouring states crossfade.
##
## One Music lives under the tree's root, so it keeps playing through screen changes (Music.ensure, from
## Screen). A screen that cares sets `target` every frame (MoleMusic on the marsh); with nobody setting it,
## it drifts back to ambient. The four files are 64-beat loops (62 bpm) cut from the same place in each
## render, so a level change never jumps the music, only its intensity.
##
## On the Web the layers are four plain players started together instead: a single-threaded web build plays
## a plain OGG through the browser's own audio ("Sample" playback), but has to mix an AudioStreamSynchronized
## itself, frame by frame, and on a phone that stuttered (`recipes/delivery.md`).

const STATES: Array[String] = [
	"res://assets/music/olympus/olympus_ambient.ogg",
	"res://assets/music/olympus/olympus_uneasy.ogg",
	"res://assets/music/olympus/olympus_alert.ogg",
	"res://assets/music/olympus/olympus_full.ogg",
]
## Quieter than this, a layer counts as off.
const SILENT_DB := -80.0

## The whole track's volume.
@export var volume_db := -4.0
## How fast the music climbs towards a higher target, and eases back to a lower one, in levels per second.
@export var rise_speed := 0.8
@export var fall_speed := 0.25

## Where the music is heading, 0 to 3. Set by whatever drives it; reset to 0 when nothing does.
var target := 0.0
## Where it is now.
var level := 0.0
## Set for one change to jump faster than rise_speed (the mole waking): levels per second.
var urgent_speed := 0.0

var _stream: AudioStreamSynchronized
var _player: AudioStreamPlayer
## Web only: one player per layer, in STATES order.
var _layers: Array[AudioStreamPlayer] = []
var _driven := false

static var _instance: Music


## The one Music, made and started the first time a screen asks.
static func ensure(from: Node) -> Music:
	if is_instance_valid(_instance):
		return _instance
	var music := Music.new()
	music.name = "Music"
	from.get_tree().root.add_child.call_deferred(music)
	_instance = music
	return music


## Drivers call this every frame they want the music somewhere; skipping a frame lets it ease home.
func drive(to: float, fast := 0.0) -> void:
	target = clampf(to, 0.0, STATES.size() - 1.0)
	_driven = true
	if fast > 0.0:
		urgent_speed = fast


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web"):
		_ready_web()
		return
	_stream = AudioStreamSynchronized.new()
	_stream.stream_count = STATES.size()
	for i in STATES.size():
		var layer := _load_layer(i)
		if layer:
			_stream.set_sync_stream(i, layer)
	_player = AudioStreamPlayer.new()
	_player.stream = _stream
	_player.volume_db = volume_db
	add_child(_player)
	_apply()
	_player.play()


func _ready_web() -> void:
	for i in STATES.size():
		var p := AudioStreamPlayer.new()
		p.stream = _load_layer(i)
		add_child(p)
		_layers.append(p)
	_apply()
	for p in _layers:
		if p.stream:
			p.play()


func _load_layer(i: int) -> AudioStreamOggVorbis:
	var layer := load(STATES[i]) as AudioStreamOggVorbis
	if layer == null:
		push_warning("Music: missing %s" % STATES[i])
		return null
	layer.loop = true
	return layer


func _process(delta: float) -> void:
	if not _driven:
		target = 0.0
		urgent_speed = 0.0
	_driven = false
	var speed := rise_speed if target > level else fall_speed
	if urgent_speed > 0.0:
		speed = maxf(speed, urgent_speed)
	level = move_toward(level, target, speed * delta)
	if is_equal_approx(level, target):
		urgent_speed = 0.0
	_apply()


## Each state's share: full at its own level, fading linearly to nothing one level away. The states are
## the same music with more on top, so a plain (not equal-power) crossfade keeps the loudness even.
func _apply() -> void:
	for i in STATES.size():
		var weight := maxf(0.0, 1.0 - absf(level - i))
		var db := maxf(linear_to_db(weight), SILENT_DB) if weight > 0.0 else SILENT_DB
		if _layers.is_empty():
			_stream.set_sync_stream_volume(i, db)
		elif not is_equal_approx(_layers[i].volume_db, db + volume_db):
			_layers[i].volume_db = db + volume_db
	if _player:
		_player.volume_db = volume_db
