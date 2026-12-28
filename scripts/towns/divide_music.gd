class_name DivideMusic
extends Node
## The Divide's song (THE-365, docs/plans/stems.md): one track, split between the two banks. The Archduke's has the beat
## and the low end and no tune; the Duchess's has the tune and nothing under it. The whole band plays while a cousin's
## swirl is out, and for good once the bridge is down. On top of that the drums step back while somebody talks, murk
## muffles it, and too many farts in company stop it dead. The track is private: without it this does nothing.

const TRACK := "divide"           ## in screen_music.json, both the track and the pool of one that rests it now and then
## Metres across the town where it is only the west's half, and only the east's.
const WEST_X := 70.0
const EAST_X := 126.0
const TALK := {"beat": 0.06, "low": 0.45, "body": 0.65, "tune": 0.35}
## The tune goes first, and what is left sounds like next door.
const MURK := {"tune": 0.15, "body": 0.5, "beat": 0.25}
const MURK_HZ := 650.0
const MURK_NEAR := 6.0           ## metres from the gate's murk where the band has sunk all the way in
const MURK_FAR := 17.0           ## and where it starts to
const CLEARED := 6.0             ## seconds a fart keeps the gate's murk out of the music
const GRUDGE := 3.0              ## seconds the band is under after the swirl goes back in
## This many farts within FART_S, with this many people close by, and the band stops. Then not again for a good while.
const FARTS := 3
const FART_S := 14.0
const COMPANY := 2
const STOP_AGAIN := 150.0

var town: Node3D                 ## the_divide.gd
var stops := 0                   ## times the band has stopped, for tests
var _nice := false               ## a swirl is out
var _grudge := 0.0
var _clear := 0.0
var _farts: Array[float] = []
var _clock := 0.0
var _stopped := -STOP_AGAIN
var _raced := false              ## a race has had the music, and hasn't given it back
var _down := false               ## the bridge has landed, and the band has been told


func _init(of_town: Node3D) -> void:
	name = "DivideMusic"
	town = of_town


func _ready() -> void:
	if not FileAccess.file_exists(ScreenMusic.data().get("tracks", {}).get(TRACK, "")):
		set_process(false)
		return
	ScreenMusic.play(self, TRACK)
	var folk: DivideFolk = town.get("folk")
	folk.farted.connect(_farted)
	folk.swirled.connect(_swirled)
	_down = _bridge() >= 1.0


## How much of each half is heard at `x`: x is the west's share, y the east's. In the middle there is a little of both.
static func halves(x: float) -> Vector2:
	var across := inverse_lerp(WEST_X, EAST_X, x)
	return Vector2(smoothstep(0.0, 1.0, (0.72 - across) / 0.5), smoothstep(0.0, 1.0, (across - 0.28) / 0.5))


func _process(delta: float) -> void:
	_clock += delta
	_grudge = maxf(0.0, _grudge - delta)
	_clear = maxf(0.0, _clear - delta)
	var music := Music.current()
	var folk: DivideFolk = town.get("folk")
	if music == null or folk == null:
		return
	if folk.away != _raced:
		_raced = folk.away
		if not _raced:
			ScreenMusic.play(self, TRACK)   # the race may have brought a song of its own (KartMusic)
	var talking := folk.talking or DialogueBox.is_open(get_tree())
	_nice = _nice and folk.talking
	_banks(music, folk)
	if talking and not _nice and _grudge <= 0.0:
		music.shape("talk", TALK)
	if _grudge > 0.0:
		music.shape("grudge", MURK, "now", 1.0, MURK_HZ)
	elif not talking:
		_gate_murk(music)


func _banks(music: Music, folk: DivideFolk) -> void:
	var bridge := _bridge()
	if bridge < 1.0:
		_down = false
	if folk.away:   # a race, which borrows the bridge. Without a song of its own it gets this one's engine room
		_down = GameState.get_flag(DivideFolk.BRIDGE)
		music.shape("banks", {} if _down else {"east": 0.0})
	elif _nice:
		music.shape("banks", {}, "now", 0.3)
	elif bridge >= 1.0:
		# the first bar after it lands, the whole band
		music.shape("banks", {}, "now" if _down else "bar", 0.3)
		_down = true
	elif bridge > 0.0:
		if music.resting:
			music.wake_pool()
		music.shape("banks", {"*": 0.2}, "now", 0.5)   # everybody holds their breath while it falls
	else:
		var share := halves((town.get("pip") as Node3D).position.x)
		music.shape("banks", {"west": share.x, "east": share.y}, "now", 1.0)


## How far down the bridge is, 0 jammed to 1 lying flat. Opening or shutting it is all or nothing for the song.
func _bridge() -> float:
	return float(town.get("_down"))


## The murk on the jammed gate gets into the music as he comes near it. A fart clears it for a while.
func _gate_murk(music: Music) -> void:
	var murk: Node3D = town.get("_murk")
	if murk == null or not murk.is_visible_in_tree() or town.get("held"):
		return
	var pip: Vector3 = (town.get("pip") as Node3D).position
	var far := INF
	for h: Dictionary in town.get("_hinges"):
		far = minf(far, (h["foot"] as Vector2).distance_to(Vector2(pip.x, pip.z)))
	var deep := smoothstep(MURK_FAR, MURK_NEAR, far) if _clear <= 0.0 else 0.0
	if deep <= 0.0:
		return
	var gains := {}
	for part: String in MURK:
		gains[part] = lerpf(1.0, MURK[part], deep)
	music.shape("murk", gains, "now", 1.5, exp(lerpf(log(Music.OPEN_HZ), log(MURK_HZ), deep)))


func _swirled(out: bool) -> void:
	_nice = out
	if out and Music.current() != null:
		Music.current().wake_pool()
	_grudge = 0.0 if out else GRUDGE


func _farted(_at: Vector2, near: int) -> void:
	_clear = CLEARED
	if near < COMPANY:
		return
	_farts.append(_clock)
	_farts = _farts.filter(func(t: float) -> bool: return _clock - t < FART_S)
	if _farts.size() < FARTS or _clock - _stopped < STOP_AGAIN or Music.current() == null:
		return
	_farts.clear()
	_stopped = _clock
	stops += 1
	Music.current().stop_band()
