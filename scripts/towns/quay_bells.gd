class_name QuayBells
extends Node3D
## Mr Peel's handbells, eight on a rail on the wharf (docs/plans/quay-story.md): Talk bonks the one he stands at. Play "Frère Jacques" a line at a time and
## somebody behind a window sings it back. Go on for long enough and somebody else complains. It is for nothing.

const AT := Vector2(250.2, 158.2)        ## the rail's middle, and the way along it
const ALONG := Vector2(0.86, -0.51)
const GAP := 0.95
const SCALE: Array[float] = [0.5, 0.5612, 0.63, 0.6674, 0.7492, 0.8409, 0.9439, 1.0]   ## ting.ogg's pitch, doh to doh
const COLOURS: Array[Color] = [Color("c8553d"), Color("d98b3a"), Color("e0b64a"), Color("7fae5a"), Color("4f9c93"), Color("4a76ad"), Color("7a5aa0"), Color("c8553d")]
const TUNE: Array = [[0, 1, 2, 0], [2, 3, 4], [4, 5, 4, 3, 2, 0]]   ## each answered by itself, whenever it is played
const ENOUGH := 22                       ## strikes before somebody minds

var answered := 0
var struck := 0
var town: Node3D
var folk: TownFolk
var _bells: Array[Node3D] = []
var _spots: Array[Vector3] = []
var _played: Array[int] = []
var _sung := {}


func _init(for_town: Node3D, with_folk: TownFolk) -> void:
	town = for_town
	folk = with_folk
	name = "Handbells"


func _ready() -> void:
	var ground: TownGround = town.get("ground")
	var wood := Color("7d6248")
	var turn := atan2(-ALONG.y, ALONG.x)
	var mid := Vector3(AT.x, ground.stand(AT), AT.y)
	folk._box(Vector3(GAP * 8.2, 0.1, 0.1), wood, mid + Vector3.UP * 1.5, Vector3(0, turn, 0), self)
	for s: float in [-1.0, 0.0, 1.0]:
		folk._box(Vector3(0.12, 1.6, 0.12), wood, mid + Vector3(ALONG.x, 0, ALONG.y) * s * GAP * 4.1 + Vector3.UP * 0.8, Vector3(0, turn, 0), self)
	for i in SCALE.size():
		var at := mid + Vector3(ALONG.x, 0, ALONG.y) * (i - 3.5) * GAP + Vector3.UP * 1.45
		var b := Node3D.new()
		b.position = at
		b.rotation.y = turn
		add_child(b)
		var big := 1.25 - i * 0.07
		folk._pole(0.03, 0.03, 0.2, Color("3b3330"), Vector3(0, -0.08, 0), Vector3.ZERO, b)
		folk._pole(0.21 * big, 0.09 * big, 0.34 * big, COLOURS[i], Vector3(0, -0.16 - 0.17 * big, 0), Vector3.ZERO, b)
		folk._pole(0.235 * big, 0.235 * big, 0.05, COLOURS[i].darkened(0.25), Vector3(0, -0.16 - 0.34 * big, 0), Vector3.ZERO, b)
		_bells.append(b)
		_spots.append(at)
	folk.to_read.append({"at": mid + Vector3(ALONG.x, 0, ALONG.y) * GAP * 5.2, "talk": "qy_bells"})
	folk._board("PLEASE DO\nNOT RING", mid + Vector3(ALONG.x, 0, ALONG.y) * GAP * 5.2, turn, 1.1)


## The one he is at, or -1.
func near(pip: Vector3) -> int:
	var best := -1
	var reach := 1.15
	for i in _spots.size():
		var d := Vector2(_spots[i].x - pip.x, _spots[i].z - pip.z).length()
		if d < reach and absf(pip.y - _spots[i].y) < 2.2:
			reach = d
			best = i
	return best


func strike(i: int) -> void:
	if i < 0:
		return
	struck += 1
	_sound("ting", _spots[i], SCALE[i], 1.0)
	var b := _bells[i]
	var swing := create_tween()
	swing.tween_property(b, "rotation:x", 0.7, 0.08)
	swing.tween_property(b, "rotation:x", 0.0, 1.1).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_played.append(i)
	for n in TUNE.size():
		var line: Array = TUNE[n]
		if _played.size() >= line.size() and _played.slice(-line.size()) == line:
			_answer(n)
	if struck == ENOUGH and not folk.heard.has("qy_bells_cross") and not folk.talking and not folk.quick:
		_say("qy_bells_cross")


## Somebody at home, half a breath later.
func _answer(n: int) -> void:
	answered += 1
	_played.clear()
	if folk.quick:
		return
	var houses: PlankHouses = town.get("_houses")
	var at := _spots[0]
	var off := INF
	for d: Dictionary in houses.doors:
		var far := (d["at"] as Vector3).distance_to(_spots[3])
		if far < off and far > 12.0:
			off = far
			at = d["at"]
	at = _spots[3].lerp(at + Vector3.UP * 3.0, 0.7)
	for k in (TUNE[n] as Array).size():
		get_tree().create_timer(0.9 + 0.36 * k).timeout.connect(_sound.bind("sing", at, SCALE[TUNE[n][k]] * 1.6, 2.0))
	if not folk.heard.has("qy_bells_tune"):
		await get_tree().create_timer(0.9 + 0.36 * (TUNE[n] as Array).size()).timeout
		if is_inside_tree() and not folk.talking:
			_say("qy_bells_tune")


func _say(id: String) -> void:
	folk.talking = true
	folk.hush()
	await folk.play(id)
	folk.talking = false


func _sound(what: String, at: Vector3, pitch: float, db: float) -> void:
	var sounds: PlaceSounds = town.get("sounds")
	if sounds != null:
		sounds.call_out("res://assets/audio/pokes/%s.ogg" % what, at, db, pitch)
