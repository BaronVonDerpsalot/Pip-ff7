class_name StoryHum
extends Node
## The humming in Wickwater's reeds that the story tells Pip to follow: Bulratha's three tadpoles, and the band's fat
## green reed. "Louder means closer": each hum swells as Pip nears whoever makes it, and stops for good once they are
## found. The tadpoles hum one tune in three parts, all running on the same clock, so two in earshot are in harmony.
## CrowdAmbience makes one and ticks it, so every 3D district has it; where nobody hums it stays silent.
## The loops are made by tools/audio/make_hum.py.

const DIR := "res://assets/audio/ambience/"
## Story npc id -> its loop, the flag that ends it and the flag it waits for ("" hums from the start).
const HUMMERS := {
	"tadpole_1": ["hum_tadpole_1", "tadpole_1_found", ""],
	"tadpole_2": ["hum_tadpole_2", "tadpole_2_found", ""],
	"tadpole_3": ["hum_tadpole_3", "tadpole_3_found", ""],
	"band_reed": ["hum_reed", "band_reed_found", "band_asked"],
}
const NEAR_M := 2.5       ## this close, a hum is at its loudest
const FAR_M := 45.0       ## and this far off, silent
const NEAR_DB := 0.0
const FAR_DB := -24.0
const HUSH_DB := -16.0    ## how far the music drops with Pip right by a hum
const OFF_DB := -60.0
const EASE_S := 0.35
const TALK_DB := -8.0     ## under a conversation

var host: Node
var levels := {}          ## npc id -> 0..1, how loud each hum is heading for
var _players := {}
var _t := 0.0


func setup(host_: Node) -> void:
	host = host_


func tick(delta: float, pip_xz: Vector2, busy: bool) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.2
		measure(pip_xz)
	var loudest := 0.0
	for level: float in levels.values():
		loudest = maxf(loudest, level)
	if loudest > 0.0 and Music.current() != null:
		Music.current().hush(HUSH_DB * loudest)
	for id: String in _players:
		var p: AudioStreamPlayer = _players[id]
		var level: float = levels.get(id, 0.0)
		var want := OFF_DB if level <= 0.0 else lerpf(FAR_DB, NEAR_DB, level) + (TALK_DB if busy else 0.0)
		p.volume_db = lerpf(p.volume_db, want, clampf(delta / EASE_S, 0.0, 1.0))
	# All start together and run on, however quiet, so the parts keep time; all stop once nobody near is humming.
	if levels.values().any(func(l: float) -> bool: return l > 0.0):
		_start()
	elif _players.values().all(func(p: AudioStreamPlayer) -> bool: return p.volume_db < OFF_DB + 2.0):
		_stop()


## How loud each hum should be with Pip at `pip_xz`.
func measure(pip_xz: Vector2) -> void:
	levels.clear()
	if host == null or not host.has_method("npc_position"):
		return
	for id: String in HUMMERS:
		var of: Array = HUMMERS[id]
		if GameState.get_flag(of[1]) or (of[2] != "" and not GameState.get_flag(of[2])):
			continue
		var at: Vector3 = host.call("npc_position", id)
		if at == Vector3.INF:
			continue
		var near := clampf(inverse_lerp(FAR_M, NEAR_M, Vector2(at.x, at.z).distance_to(pip_xz)), 0.0, 1.0)
		if near > 0.0:
			levels[id] = near


func _start() -> void:
	if not _players.is_empty():
		return
	for id: String in HUMMERS:
		var path: String = DIR + HUMMERS[id][0] + ".ogg"
		if not ResourceLoader.exists(path):
			continue
		var stream := load(path) as AudioStreamOggVorbis
		stream.loop = true
		var p := AudioStreamPlayer.new()
		p.name = id
		p.stream = stream
		p.volume_db = OFF_DB
		p.autoplay = true
		add_child(p)
		_players[id] = p


func _stop() -> void:
	for p: AudioStreamPlayer in _players.values():
		p.queue_free()
	_players.clear()
