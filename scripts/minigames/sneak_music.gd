class_name SneakMusic
extends RefCounted
## The spy tune under the Cypress Banks sneak (assets/music/spy/, made by tools/music/spy_tune.py). It follows how much trouble he is
## in: bass and brushes while nobody knows, the guitar once somebody is looking for something, everybody while the ring fills.
## Hidden in a closet or behind a door it goes muffled. To put a real recording in, cut it into that folder (docs/recipes/music.md).

const TRACK := "res://assets/music/spy/track.json"

var _game: SneakTest
var _music: Music
var _resting := false              ## something else has the tune (the waltz)


func _init(game: SneakTest) -> void:
	_game = game
	_music = Music.ensure(game)
	_music.borrow(TRACK)


## How far up the ladder the music should be: 0 nobody knows, 1 they are looking, 2 they have him.
static func trouble(ring: float, hunting: bool) -> float:
	return maxf(1.0 if hunting else 0.0, clampf(ring * 2.5, 0.0, 2.0))


func step() -> void:
	if _resting:
		return
	var hunting := not _game.in_cell and _game.guards.any(func(g: Dictionary) -> bool: return g.state in ["hear", "go", "look"])
	_music.drive(trouble(_game.seen, hunting), 4.0)
	if _game.hidden or _game.in_cell:
		_music.shape("sneak_hidden", {"*": 0.8}, "now", 0.5, 700.0)


func sting(which: String) -> void:
	if not _resting:
		_music.play_stinger(which)


## Makes way for a tune of the game's own, and comes back after it.
func rest(quiet: bool) -> void:
	if quiet == _resting:
		return
	_resting = quiet
	if quiet:
		_music.silence(0.5)
	else:
		_music.play_track(TRACK, 0.8)


func stop() -> void:
	if is_instance_valid(_music):
		_music.give_back()
