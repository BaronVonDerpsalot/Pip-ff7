class_name CrowdAmbience
extends Node
## Crowd sound for the 3D districts whose loudness follows how many villagers are near Pip (THE-229).
## Two looping beds: `crowd_murmur` (people talking) swells with everyone within MURMUR_R, `market_bustle` (clatter, coins,
## carts) with the villagers who are queueing or standing in a group near him, so a busy stall sounds busier than an
## empty lane. Files are in assets/audio/ambience/ (placeholders from tools/audio/make_crowd_placeholders.py; drop real
## recordings of the same name over them). Cost: one pass over the villager list four times a second.

const DIR := "res://assets/audio/ambience/"
const MURMUR_R := 16.0       ## villagers within this many metres count, nearer ones more
const BUSTLE_R := 12.0
const FULL_MURMUR := 9.0     ## weighted villagers at which the murmur is at its loudest
const FULL_BUSTLE := 5.0
const QUIET_DB := -46.0      ## below this a bed is switched off
const MURMUR_MAX_DB := -9.0
const BUSTLE_MAX_DB := -12.0
const EASE_S := 1.6          ## seconds to follow a change, so a villager walking past is a swell, not a flicker

var enabled := true
var host: Node3D
var murmur_level := 0.0      ## 0..1, what the murmur is heading for
var bustle_level := 0.0
var _murmur: AudioStreamPlayer
var _bustle: AudioStreamPlayer
var _t := 0.0


func setup(host_: Node3D) -> void:
	host = host_
	_murmur = _make_player("crowd_murmur")
	_bustle = _make_player("market_bustle")


func _make_player(name_: String) -> AudioStreamPlayer:
	var path := DIR + name_ + ".ogg"
	if not ResourceLoader.exists(path):
		return null
	var stream := load(path) as AudioStreamOggVorbis
	if stream == null:
		return null
	stream.loop = true
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = QUIET_DB
	p.name = name_
	add_child(p)
	return p


## Called every frame by the district with Pip's ground position and whether a talk or cutscene is open.
func tick(delta: float, pip_xz: Vector2, busy: bool) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.25
		_measure(pip_xz)
	var talk := -6.0 if busy else 0.0   # sit under a conversation
	_follow(_murmur, murmur_level, MURMUR_MAX_DB + talk, delta)
	_follow(_bustle, bustle_level, BUSTLE_MAX_DB + talk, delta)


func _measure(pip_xz: Vector2) -> void:
	if not enabled or host == null:
		murmur_level = 0.0
		bustle_level = 0.0
		return
	var m := 0.0
	var b := 0.0
	var routines := host.get("_routines") as NpcRoutines
	if routines != null:
		for s: Dictionary in routines.states:
			if s["inside"]:
				continue
			var d: float = (s["pos"] as Vector2).distance_to(pip_xz)
			if d < MURMUR_R:
				var k := 1.0 - d / MURMUR_R
				m += k
				if d < BUSTLE_R and (s["phase"] == "queue" or s["phase"] == "group"):
					b += 1.0 - d / BUSTLE_R
	murmur_level = clampf(m / FULL_MURMUR, 0.0, 1.0)
	bustle_level = clampf(b / FULL_BUSTLE, 0.0, 1.0)


## Eases a bed toward its level: silent at 0, full at 1, on a curve that is gentle when it is only a few people.
func _follow(p: AudioStreamPlayer, level: float, max_db: float, delta: float) -> void:
	if p == null:
		return
	var target := QUIET_DB if level < 0.02 else lerpf(QUIET_DB, max_db, pow(level, 0.7))
	p.volume_db = lerpf(p.volume_db, target, clampf(delta / EASE_S, 0.0, 1.0))
	if p.volume_db > QUIET_DB + 1.0:
		if not p.playing:
			p.play(randf() * maxf(p.stream.get_length() - 0.1, 0.0))
	elif p.playing:
		p.stop()
