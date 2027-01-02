class_name DivideMusic
extends Node
## The Divide's music (docs/recipes/music.md, "The Divide's two banks"): each cousin's bank has songs of its own, French for the
## Archduke's bank, where Pip comes in, and Indian for the Duchess's (swapped, the user, 2026-12-31). They are different songs, so they change over as Pip crosses the water and never play
## together. On top of that the music steps back while somebody talks, murk muffles it, too many farts in company stop it
## dead, and Tad's evening has songs for the dark. The tracks are private: without them this does nothing.

## Pools in screen_music.json. To swap a song, change its line there.
const WEST := "divide_archduke"
const EAST := "divide_duchess"
const EVENING := "uppbeat_night"
## The middle of the water, in metres across the town: it bends, so further out at the ferry and the bridge than up by the bluff.
const MID_X := Vector2(100.0, 117.0)
const MID_Z := Vector2(130.0, 180.0)
const GIVE := 7.0                ## metres past the middle before the other bank's song comes in, so that standing on the bridge doesn't flap it
const FADE := 4.0                ## seconds from one bank's song to the other's: half out, then half in
const SIDES := {WEST: "The Archduke's side", EAST: "The Duchess's side"}
const TALK := {"beat": 0.06, "low": 0.45, "body": 0.65, "tune": 0.35}
const TALK_WHOLE := {"*": 0.45}  ## for a whole recording, which has no parts to pick from
## The tune goes first, and what is left sounds like next door.
const MURK := {"tune": 0.15, "body": 0.5, "beat": 0.25}
const MURK_WHOLE := {"*": 0.6}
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
var _side := ""                  ## the bank he was last on: WEST or EAST
var _on := ""                    ## the pool that has the music, or "" when something else has had it
var _songs := true              ## the private tracks are on this machine


func _init(of_town: Node3D) -> void:
	name = "DivideMusic"
	town = of_town


func _ready() -> void:
	if ScreenMusic.here(WEST).is_empty() and ScreenMusic.here(EAST).is_empty() and ScreenMusic.here(EVENING).is_empty():
		_songs = false   # it still says which side he is on
		return
	var folk: DivideFolk = town.get("folk")
	folk.farted.connect(_farted)
	folk.swirled.connect(_swirled)


## He has walked back in from the next district, which has had the music.
func _notification(what: int) -> void:
	if what == NOTIFICATION_ENABLED:
		_on = ""


## Which bank's songs are heard at `at`, given which it was a moment ago.
static func bank(at: Vector2, was := "") -> String:
	var past := at.x - lerpf(MID_X.x, MID_X.y, clampf(inverse_lerp(MID_Z.x, MID_Z.y, at.y), 0.0, 1.0))
	if was == "" or absf(past) > GIVE:
		return WEST if past < 0.0 else EAST
	return was


func _process(delta: float) -> void:
	_clock += delta
	_grudge = maxf(0.0, _grudge - delta)
	_clear = maxf(0.0, _clear - delta)
	var folk: DivideFolk = town.get("folk")
	if folk == null:
		return
	if folk.away:   # a race. It may have a song of its own (KartMusic), else this one plays on
		_on = ""
		return
	_cross(folk)
	if not _songs:
		return
	_home()
	var music := Music.current()
	if music == null:
		return
	var talking := folk.talking or DialogueBox.is_open(get_tree())
	_nice = _nice and folk.talking
	var whole := music.track != null and music.track.parts.is_empty()
	var bridge := float(town.get("_down"))   # 0 jammed to 1 lying flat
	if bridge > 0.0 and bridge < 1.0:
		if music.resting:
			music.wake_pool()
		music.shape("bridge", {"*": 0.2}, "now", 0.5)   # everybody holds their breath while it falls
	if talking and not _nice and _grudge <= 0.0:
		music.shape("talk", TALK_WHOLE if whole else TALK)
	if _grudge > 0.0:
		music.shape("grudge", MURK_WHOLE if whole else MURK, "now", 1.0, MURK_HZ)
	elif not talking:
		_gate_murk(music)


## Says whose side he has just crossed to.
func _cross(folk: DivideFolk) -> void:
	var pip: Vector3 = (town.get("pip") as Node3D).position
	var now := bank(Vector2(pip.x, pip.z), _side)
	if now != _side and _side != "" and not town.get("held") and not folk.talking:
		town.call("say", SIDES[now])
	_side = now


## Sees that the bank he is on has the music, or the evening. A pool with nothing on this machine leaves on what is on.
func _home() -> void:
	var quest: DivideQuest = town.get("quest")
	var want := EVENING if quest != null and quest.tad.dusk.look in ["dusk", "night"] else _side
	if want != _on:
		_on = want
		var songs := ScreenMusic.here(want)
		if not songs.is_empty():
			Music.ensure(self).swap_pool(songs, FADE, true)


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
	var murky: Dictionary = MURK_WHOLE if music.track != null and music.track.parts.is_empty() else MURK
	for part: String in murky:
		gains[part] = lerpf(1.0, murky[part], deep)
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
