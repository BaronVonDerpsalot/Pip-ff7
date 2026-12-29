class_name CamFollow
extends RefCounted
## The camera follow (Options, "Camera follows Pip"): while Pip is on the move the camera eases round behind him, so
## the right stick isn't needed to keep up. It never argues: touching the camera stops it for a few seconds, it does nothing
## while he stands, and nothing when he walks towards it.

## For each of GameSettings.FOLLOW_NAMES: radians a second at its quickest (him going across the picture), seconds it
## leaves the camera alone after the player has moved it, and seconds of walking before it starts. Gentle is as first made.
const LEVELS: Array[Dictionary] = [
	{"rate": 0.0, "after_look": 0.0, "set_off": 0.0},
	{"rate": 0.45, "after_look": 2.5, "set_off": 0.5},
	{"rate": 1.2, "after_look": 1.5, "set_off": 0.3},
	{"rate": 2.4, "after_look": 0.8, "set_off": 0.15},
]
const AT_US := 2.6           ## past this angle off (about 150 degrees) he is coming at the camera: leave it

var _quiet := 0.0
var _going := 0.0
var _was := Vector3.INF


## The player has just moved the camera.
func looked() -> void:
	_quiet = float(LEVELS[GameSettings.value("camera_follow")]["after_look"])


## The camera's yaw a step on, with Pip now at `pip`. The camera stands (sin yaw, cos yaw) off him.
func turn(yaw: float, pip: Vector3, delta: float) -> float:
	var moved := Vector2(pip.x - _was.x, pip.z - _was.z) if _was != Vector3.INF else Vector2.ZERO
	_was = pip
	var walking := delta > 0.0 and moved.length() > 0.5 * delta and moved.length() < 30.0 * delta   # more is a jump, not a walk
	_going = _going + delta if walking else 0.0
	_quiet = maxf(0.0, _quiet - delta)
	var level: int = GameSettings.value("camera_follow")
	if level == 0 or not walking or _quiet > 0.0 or _going < float(LEVELS[level]["set_off"]):
		return yaw
	var off := angle_difference(yaw, atan2(-moved.x, -moved.y))
	if absf(off) > AT_US:
		return yaw
	return wrapf(yaw + signf(off) * minf(absf(off), float(LEVELS[level]["rate"]) * sin(minf(absf(off), PI * 0.5)) * delta), -PI, PI)
