class_name StoryHum
extends Node
## The humming in Wickwater's reeds that the story tells Pip to follow: Bulratha's three tadpoles, and the band's fat
## green reed. "Louder means closer": each hum swells as Pip nears whoever makes it. The tadpoles hum one tune in three
## parts, all running on the same clock, so two in earshot are in harmony. A found one sings on as it bounces along
## behind Pip, and then beside Bulratha, so each one found adds its part; the reed stops for good once found.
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
const FOUND_DB := -6.0    ## a found tadpole sings softer: it is right at Pip's heels
const FOUND_HUSH_DB := -8.0
const HOME_FAR_M := 14.0  ## back with their mum they are only heard close by
const HOME_FLAG := "tadpoles_returned"
const HOME_ID := "her_moistness_bulratha"
const EASE_S := 0.35
const TALK_DB := -8.0     ## under a conversation

var host: Node
var levels := {}          ## npc id -> 0..1, how loud each hum is heading for
var _found := {}          ## npc id -> true for those in `levels` who are already found
var _players := {}
var _t := 0.0


func setup(host_: Node) -> void:
	host = host_


func tick(delta: float, pip_xz: Vector2, busy: bool) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.2
		measure(pip_xz)
	var hush := 0.0
	for id: String in levels:
		hush = minf(hush, (FOUND_HUSH_DB if _found.has(id) else HUSH_DB) * float(levels[id]))
	if hush < 0.0 and Music.current() != null:
		Music.current().hush(hush)
	for id: String in _players:
		var p: AudioStreamPlayer = _players[id]
		var level: float = levels.get(id, 0.0)
		var trim := (FOUND_DB if _found.has(id) else 0.0) + (TALK_DB if busy else 0.0)
		var want := OFF_DB if level <= 0.0 else lerpf(FAR_DB, NEAR_DB, level) + trim
		p.volume_db = lerpf(p.volume_db, want, clampf(delta / EASE_S, 0.0, 1.0))
	# All start together and run on, however quiet, so the parts keep time; all stop once nobody near is humming.
	if levels.values().any(func(l: float) -> bool: return l > 0.0):
		_start()
	elif _players.values().all(func(p: AudioStreamPlayer) -> bool: return p.volume_db < OFF_DB + 2.0):
		_stop()


## How loud each hum should be with Pip at `pip_xz`.
func measure(pip_xz: Vector2) -> void:
	levels.clear()
	_found.clear()
	if host == null or not host.has_method("npc_position"):
		return
	for id: String in HUMMERS:
		var of: Array = HUMMERS[id]
		var found: bool = GameState.get_flag(of[1])
		if of[2] != "" and not GameState.get_flag(of[2]):
			continue
		var at := Vector3.INF
		var far := FAR_M
		if not found:
			at = host.call("npc_position", id)
		elif id.begins_with("tadpole"):
			if GameState.get_flag(HOME_FLAG):
				at = host.call("npc_position", HOME_ID)
				far = HOME_FAR_M
			else:
				at = _follower_position(id)
		if at == Vector3.INF:
			continue
		var near := clampf(inverse_lerp(far, NEAR_M, Vector2(at.x, at.z).distance_to(pip_xz)), 0.0, 1.0)
		if near > 0.0:
			levels[id] = near
			if found:
				_found[id] = true


## Where a found one is, bouncing along behind Pip; Vector3.INF if it isn't out.
func _follower_position(id: String) -> Vector3:
	var hud := host.get("_map_hud") as WorldMapHud
	if hud == null or hud.followers == null:
		return Vector3.INF
	return hud.followers.position_of(id)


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
		p.bus = GameSettings.bus("Music")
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
