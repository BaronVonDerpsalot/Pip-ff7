class_name CrowdAmbience
extends Node
## Crowd sound for the 3D districts whose loudness follows how many villagers are near Pip (THE-229).
## Two looping beds: `crowd_murmur` (people talking) swells with everyone within MURMUR_R, `market_bustle` (clatter, coins,
## carts) with the villagers who are queueing or standing in a group near him, so a busy stall sounds busier than an
## empty lane. A third bed, `lake_lapping`, follows how near Pip is to the shore of a big lake (the district's `lakes`).
## It also runs the hums the story tells Pip to follow (StoryHum).
## Files are in assets/audio/ambience/, cut from CC0 recordings by tools/audio/make_ambience.py (docs/audio/sources.md).
## Cost: one pass over the villager list four times a second.

const DIR := "res://assets/audio/ambience/"
const MURMUR_R := 16.0       ## villagers within this many metres count, nearer ones more
const BUSTLE_R := 12.0
const FULL_MURMUR := 9.0     ## weighted villagers at which the murmur is at its loudest
const FULL_BUSTLE := 5.0
const QUIET_DB := -46.0      ## below this a bed is switched off
const MURMUR_MAX_DB := -7.0
const BUSTLE_MAX_DB := -11.0
const LAKE_MAX_DB := -8.0
const LAKE_FULL_M := 3.0     ## this close to the water's edge (or on it) the lapping is at its loudest
const LAKE_FAR_M := 30.0     ## and this far from it, silent
const EASE_S := 1.6          ## seconds to follow a change, so a villager walking past is a swell, not a flicker

var enabled := true
var host: Node3D
var murmur_level := 0.0      ## 0..1, what the murmur is heading for
var bustle_level := 0.0
var lake_level := 0.0
var _lake: AudioStreamPlayer
var _murmur: AudioStreamPlayer
var _bustle: AudioStreamPlayer
var _hum: StoryHum
var _t := 0.0


func setup(host_: Node3D) -> void:
	host = host_
	_murmur = _make_player("crowd_murmur")
	_bustle = _make_player("market_bustle")
	_lake = _make_player("lake_lapping")
	_hum = StoryHum.new()
	_hum.name = "StoryHum"
	add_child(_hum)
	_hum.setup(host)


func _make_player(name_: String) -> AudioStreamPlayer:
	var path := DIR + name_ + ".ogg"
	if not ResourceLoader.exists(path):
		return null
	var stream := load(path) as AudioStreamOggVorbis
	if stream == null:
		return null
	stream.loop = true
	var p := AudioStreamPlayer.new()
	p.bus = GameSettings.bus(GameSettings.BEDS)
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
	_hum.tick(delta, pip_xz, busy)
	var talk := -6.0 if busy else 0.0   # sit under a conversation
	_follow(_murmur, murmur_level, MURMUR_MAX_DB + talk, delta)
	_follow(_bustle, bustle_level, BUSTLE_MAX_DB + talk, delta)
	_follow(_lake, lake_level, LAKE_MAX_DB, delta)  # the water doesn't hush for talk, or for skimming stones on it


func _measure(pip_xz: Vector2) -> void:
	if not enabled or host == null:
		murmur_level = 0.0
		bustle_level = 0.0
		lake_level = 0.0
		return
	lake_level = 0.0
	var lakes: Variant = host.get("lakes")
	if lakes != null:
		for lk: Dictionary in lakes:
			var from_shore := pip_xz.distance_to(lk["c"]) - float(lk["r"])
			lake_level = maxf(lake_level, clampf(inverse_lerp(LAKE_FAR_M, LAKE_FULL_M, from_shore), 0.0, 1.0))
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
