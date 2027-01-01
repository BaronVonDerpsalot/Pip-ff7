class_name PocketSenses
extends Node
## What the phone feels: which way it is tipped, a good shake, and, while `ears` is on, how loud it is and whether somebody is
## blowing on it. Nothing it hears is kept or sent anywhere, only those two numbers.

signal shaken

## Tipped this far is the stick all the way over.
const FULL := 0.5             ## sine of 30 degrees
const SHAKE := 9.0            ## m/s² on top of gravity
const SHAKE_REST := 0.5
## Loud enough to be a blow, and how much of a blow is rumble. Talking is mostly above it.
const BLOW_LOUD := 0.06
const BLOW_LOW := 0.5
const LOW_HZ := 180.0
const BLOW_ON := 0.09
const BLOW_OFF := 0.14

var tilt := Vector2.ZERO      ## x right, y towards her, -1 to 1
var gravity := Vector3(0, -0.7, -0.7)
var level := 0.0
var low_share := 0.0
var blowing := false
var shakes := 0
var loudness := 1.0           ## over 1 takes less blowing
var ears := false:
	set(value):
		if value != ears:
			ears = value
			_open_ears()
## The app is in the background: nothing is heard until it's back.
var resting := false:
	set(value):
		resting = value
		_open_ears()
var deaf := false             ## ears were asked for and the phone said no
## For tests and for trying it on a computer, which has neither: read in place of the phone's own.
var pretend_gravity := Vector3.ZERO

var _level_at := Vector3(0, -0.7, -0.7)
var _rest := 0.0
var _low := 0.0
var _for := 0.0
var _not_for := 0.0
var _open := false
var _asking := false         ## the phone's own question is up, which puts the app in the background meanwhile


func _ready() -> void:
	get_tree().on_request_permissions_result.connect(func(what: String, yes: bool) -> void:
		if what.ends_with("RECORD_AUDIO"):
			_asking = false
			deaf = not yes
			if yes:
				_open_ears())


func _exit_tree() -> void:
	ears = false


func _process(delta: float) -> void:
	var pull := pretend_gravity
	if pull == Vector3.ZERO:
		pull = Input.get_gravity()
		if pull == Vector3.ZERO:
			pull = Input.get_accelerometer()
	if pull.length() > 1.0 or pretend_gravity != Vector3.ZERO:
		gravity = gravity.lerp(pull.normalized(), 1.0 - exp(-22.0 * delta))
	tilt = lean(gravity, _level_at)
	_rest -= delta
	var felt := Input.get_accelerometer().length()
	if felt > 0.0 and absf(felt - 9.8) > SHAKE and _rest <= 0.0:
		_rest = SHAKE_REST
		shakes += 1
		shaken.emit()
	if _open:
		_listen()


## However it is held now is level.
func set_level() -> void:
	_level_at = gravity.normalized()


## How far `now` leans from `was`, as a stick: x to her right, y towards her. Works flat on the hand, upright or anything between,
## and sideways, because right is taken from the edge that is across.
static func lean(now: Vector3, was: Vector3) -> Vector2:
	var down := was.normalized()
	var edge := Vector3.RIGHT
	if absf(down.x) > 0.8:
		edge = Vector3.UP * signf(down.x)
	var right := (edge - down * edge.dot(down)).normalized()
	var near := down.cross(right)
	var g := now.normalized()
	var out := Vector2(g.dot(right), g.dot(near)) / FULL
	if g.dot(down) < 0.0 and out.length() > 0.01:
		out = out.normalized()   # past flat on its side: still all the way over
	return out.limit_length(1.0)


func _open_ears() -> void:
	var want := ears and not resting
	if want and OS.get_name() == "Android" and not OS.get_granted_permissions().has("android.permission.RECORD_AUDIO"):
		if not _asking:
			_asking = true
			OS.request_permission("android.permission.RECORD_AUDIO")
		return
	if want != _open:
		_open = AudioServer.set_input_device_active(want) == OK and want
	if not _open:
		level = 0.0
		blowing = false


func _listen() -> void:
	var n := AudioServer.get_input_frames_available()
	if n > 0:
		hear(AudioServer.get_input_frames(n), AudioServer.get_input_mix_rate())


func hear(frames: PackedVector2Array, rate: float) -> void:
	if frames.is_empty() or rate <= 0.0:
		return
	var k := 1.0 - exp(-TAU * LOW_HZ / rate)
	var all := 0.0
	var deep := 0.0
	for f in frames:
		_low += (f.x - _low) * k
		all += f.x * f.x
		deep += _low * _low
	all = sqrt(all / frames.size())
	deep = sqrt(deep / frames.size())
	var secs := frames.size() / rate
	level = clampf(maxf(all * 3.0 * loudness, level - secs * 4.0), 0.0, 1.0)
	low_share = lerpf(low_share, deep / maxf(all, 0.0001), minf(1.0, secs * 20.0))
	if all * loudness > BLOW_LOUD and low_share > BLOW_LOW:
		_for += secs
		_not_for = 0.0
	else:
		_not_for += secs
		if _not_for > BLOW_OFF:
			_for = 0.0
	blowing = _for >= BLOW_ON
