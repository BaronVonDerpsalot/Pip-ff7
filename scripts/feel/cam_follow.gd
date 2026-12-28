class_name CamFollow
extends RefCounted
## The gentle camera follow (Options, "Camera follows Pip"): while Pip is on the move the camera eases round behind him, so
## the right stick isn't needed to keep up. It never argues: touching the camera stops it for a few seconds, it does nothing
## while he stands, and nothing when he walks towards it.

const RATE := 0.45           ## radians a second at its quickest, with him going across the picture
const AFTER_LOOK := 2.5      ## seconds it leaves the camera alone after the player has moved it
const SET_OFF := 0.5         ## seconds of walking before it starts
const AT_US := 2.6           ## past this angle off (about 150 degrees) he is coming at the camera: leave it

var _quiet := 0.0
var _going := 0.0
var _was := Vector3.INF


## The player has just moved the camera.
func looked() -> void:
	_quiet = AFTER_LOOK


## The camera's yaw a step on, with Pip now at `pip`. The camera stands (sin yaw, cos yaw) off him.
func turn(yaw: float, pip: Vector3, delta: float) -> float:
	var moved := Vector2(pip.x - _was.x, pip.z - _was.z) if _was != Vector3.INF else Vector2.ZERO
	_was = pip
	var walking := delta > 0.0 and moved.length() > 0.5 * delta and moved.length() < 30.0 * delta   # more is a jump, not a walk
	_going = _going + delta if walking else 0.0
	_quiet = maxf(0.0, _quiet - delta)
	if not walking or _quiet > 0.0 or _going < SET_OFF or not GameSettings.value("camera_follow"):
		return yaw
	var off := angle_difference(yaw, atan2(-moved.x, -moved.y))
	if absf(off) > AT_US:
		return yaw
	return wrapf(yaw + signf(off) * minf(absf(off), RATE * sin(minf(absf(off), PI * 0.5)) * delta), -PI, PI)
