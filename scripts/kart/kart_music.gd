class_name KartMusic
extends Node
## A race's song (THE-366, docs/plans/stems.md): the band grows as Pip moves up the field, and goes frantic on his last
## lap. Which song is `music` in data/kart/<course>_race.json, a track id of screen_music.json. The songs are private:
## without the file this does nothing, and whatever was playing plays on. The town takes its own music back afterwards.

## Who joins, by the jobs in track.json, for each place gained from the back. The beat and the low end are always there.
const JOINS: Array[String] = ["body", "tune", "lead"]
const SETTLE := 0.9              ## seconds a new place has to last before the band believes it
const LAST_LAP := 1.1            ## how fast the last lap is played
const BOOST := 0.06              ## a boost pushes the band on by this much more
const SPIN := 0.8                ## and a spin drags it down to this
const UNDER := {"*": 0.7}
const UNDER_HZ := 420.0

var race: KartRace
var place := 0                   ## the one the band is playing for
var _new_place := 0
var _for := 0.0


func _init(of_race: KartRace) -> void:
	name = "KartMusic"
	race = of_race


func _ready() -> void:
	var path: String = ScreenMusic.data().get("tracks", {}).get(String(race.cast.get("music", "")), "")
	if not FileAccess.file_exists(path):
		set_process(false)
		return
	Music.ensure(self).play_track_once(path, 0.6)


## How much of each job is heard in `at` of `field`: last has only the beat and the low end, and first has everybody.
static func band(at: int, field: int) -> Dictionary:
	var out := {}
	var up := float(field - at) / maxf(field - 1, 1) * JOINS.size()
	for i in JOINS.size():
		out[JOINS[i]] = 1.0 if up > i + 0.001 else 0.0
	return out


func _process(delta: float) -> void:
	var music := Music.current()
	if music == null or race.racers.is_empty():
		return
	var body := race.racers[0].body
	match race.state:
		KartGame.State.COUNT:   # the drums alone, until the lights. At once, or the start of the song leaks everybody
			place = race.racers.size()
			_new_place = place
			music.shape("race", {"low": 0.0, "body": 0.0, "tune": 0.0, "lead": 0.0}, "now", 0.0)
		KartGame.State.RACE:
			_follow(delta)
			music.shape("race", band(place, race.racers.size()), "beat", 0.5)
			var fast := LAST_LAP if race.lap >= race.course.laps else 1.0
			if race.racers[0].washing > 0.0:
				music.shape("under", UNDER, "now", 0.3, UNDER_HZ)
			if body.spinning > 0.0:
				music.hurry(fast * SPIN, 1.2)
			else:
				music.hurry(fast + (BOOST if body.boost > 0.0 else 0.0))
		KartGame.State.DONE:   # everybody for a win; for anything else the drums and the bass have gone home
			music.shape("race", {} if race.racers[0].place == 1 else {"beat": 0.0, "low": 0.3}, "beat", 1.0)


## Two karts swapping places on every bend shouldn't have the band jumping in and out.
func _follow(delta: float) -> void:
	var now := race.racers[0].place
	if now != _new_place:
		_new_place = now
		_for = 0.0
	_for += delta
	if _for >= SETTLE and now > 0:
		place = now
