class_name MoleMusic
extends Node
## Drives the slice's Music from a hypnotised villager (the mole on the marsh): the closer Pip gets, the
## tenser it gets, and the fart that wakes him brings in the full track.
##   far away                    ambient (level 0)
##   nearer                      uneasy (1), fully in by `near`
##   close enough to stir him    alert (2), fully in at his fart range, where a fart would wake him
##   the fart wakes him          full (3), held through his wake-up and walk aside, then eases home
## Distances are ground distance between their feet in Pip-heights at the villager's depth, the same
## measure as his fart and talk ranges. Once he is awake for good (woken earlier this run), it stays ambient.

## The villager to listen to.
@export var villager: NodePath
## Beyond this many Pip-heights, ambient only.
@export var far := 12.0
## Uneasy is fully in by here.
@export var near := 6.0
## Alert starts creeping in from here, and is fully in at his fart range.
@export var stir := 3.5
## Seconds the full track holds after he has stepped aside, before easing back to ambient.
@export var calm_after := 4.0
## How fast the full track comes in when he wakes, in levels per second.
@export var wake_speed := 3.0

var _villager: Villager
var _music: Music
var _woke_here := false
## Set once he has finished stepping aside after waking: from then on only the calm-down counts.
var _settled := false
var _calm_in := 0.0


func _ready() -> void:
	_villager = get_node_or_null(villager) as Villager
	_music = Music.ensure(self)
	_music.play_track_once(Music.DEFAULT_TRACK)  # its moods are Olympus's, whatever a pool left playing


func _process(delta: float) -> void:
	if _villager == null or not is_instance_valid(_music):
		return
	match _villager.state:
		Villager.State.HYPNOTISED:
			_music.drive(_level_for_distance())
		Villager.State.WAKING:
			_woke_here = true
			_music.drive(3.0, wake_speed)
		Villager.State.AWAKE:
			if not _woke_here:
				return
			if not _settled:
				# His waking lines, then the walk aside.
				if _villager.is_walking() or _villager.is_talking():
					_music.drive(3.0, wake_speed)
					return
				_settled = true
				_calm_in = calm_after
			if _calm_in > 0.0:
				_calm_in -= delta
				_music.drive(3.0)
			# After that nobody drives it, and Music eases back to ambient.


## 0 far away, rising to 1 by `near`, then to 2 at the fart range.
func _level_for_distance() -> float:
	var d := _villager.pip_distance()
	if d < 0.0:
		return 0.0
	if d >= near:
		return inverse_lerp(far, near, clampf(d, near, far))
	var alert := inverse_lerp(stir, _villager.fart_range, clampf(d, _villager.fart_range, stir))
	return 1.0 + alert
