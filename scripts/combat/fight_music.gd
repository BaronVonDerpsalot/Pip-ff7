class_name FightMusic
extends RefCounted
## The music of a fight, which follows how it is going: even, well, badly, or down to the wire (both sides nearly
## out). The change lands on a beat. TurnFight calls follow() every frame. The track is OWN if that is on this
## machine, else the stand-in. The road's fights (RoadFight) take turns with the tracks of ROAD instead, if any are here.
## How to put a new one in: docs/recipes/music.md, "Fight music".

const EVEN := "even"
const WELL := "well"
const BADLY := "badly"
const WIRE := "wire"
const OWN := "res://local_music/tracks/fight/track.json"
const ROAD := "uppbeat_fight"     ## a pool in screen_music.json
const STAND_IN := "res://assets/music/olympus/fight.json"

## Both sides at or under this much health: down to the wire.
const WIRE_AT := 0.3
## Pip at or under this, or this far behind the foes: badly. This far ahead of them: well.
const LOW := 0.3
const LEAD := 0.3
## How far past a line the health has to come back before the music lets go of it.
const STICKY := 0.06
## A track cut from a pack has no moods of its own for a fight, only jobs for its stems (`parts`): how much of each
## one plays. Whatever isn't named plays in full.
const PARTS := {
	EVEN: {"tune": 0.45, "lead": 0.0},
	WELL: {},
	BADLY: {"beat": 0.4, "tune": 0.0, "lead": 0.0},
	WIRE: {"body": 0.0, "tune": 0.0, "lead": 0.0},
}
## A whole recording has no jobs to share out, so it is turned down and muffled instead: [share, low-pass in Hz, 0 for none].
const WHOLE := {EVEN: [0.8, 0.0], WELL: [1.0, 0.0], BADLY: [0.7, 1500.0], WIRE: [0.85, 520.0]}

static var _last := ""           ## the road's last one, so that two fights running don't sound the same

var state := EVEN
var _music: Music
var _set := ""
var _path := ""


static func track() -> String:
	return OWN if FileAccess.file_exists(OWN) else STAND_IN


## The track for the next fight on the road.
static func road_track() -> String:
	var here := ScreenMusic.here(ROAD)
	if here.size() > 1:
		here.erase(_last)
	_last = here.pick_random() if not here.is_empty() else ""
	return _last if _last != "" else track()


func _init(music: Music) -> void:
	_music = music
	_path = road_track() if Combat.on_top else track()
	_music.borrow(_path)


## Every frame of the fight: `pip` and `foes` are how much health each side has left, 0 to 1.
func follow(pip: float, foes: float) -> void:
	state = how(pip, foes, state)
	if _music.track == null or _music.track_path != _path:
		return
	if _music.track.mood_index(state) >= 0:
		if _set != state:
			_music.set_mood(state, "beat" if _set != "" else "now")
			_set = state
	elif _music.track.parts.is_empty():
		_music.shape("fight", {"*": WHOLE[state][0]}, "beat", 2.0, WHOLE[state][1])
	else:
		_music.shape("fight", PARTS[state], "beat", 2.0)


## How the fight is going, given how it was going a moment ago.
static func how(pip: float, foes: float, was := EVEN) -> String:
	var wire := WIRE_AT + (STICKY if was == WIRE else 0.0)
	if pip <= wire and foes <= wire:
		return WIRE
	var slack := STICKY if was == BADLY else 0.0
	if pip <= LOW + slack or foes - pip >= LEAD - slack:
		return BADLY
	if pip - foes >= LEAD - (STICKY if was == WELL else 0.0):
		return WELL
	return EVEN
