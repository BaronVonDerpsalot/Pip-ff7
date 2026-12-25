extends Poke
## A bale of hay on Picnic Bank, with feet. It is a sheep who would rather not go down the hill in a ball again, and it is hay, thank you.

const TALKS := 6
const TALL := 1.35
const SHIFT := 0.55

var _body: Node3D
var _bale: Node3D
var _head: Node3D
var _feet: Node3D
var _lift := 0.0
var _peep := 0.0
var _peep_want := 0.0
var _lift_want := 0.0
var _side := 0.0
var _t := 0.0


func prompt() -> String:
	return "Hay"


func _build() -> void:
	voice = "ottoline"
	mouth = Vector3(0.0, 2.35, 0.0)
	_body = pivot(Vector3.ZERO)
	_bale = stand(NewModels.DIR + "zorb_bale.glb", TALL, Vector3.ZERO, -35.0)
	_bale.reparent(_body, false)
	_head = stand(NewModels.DIR + "zorb_sheep_loaf.glb", 1.3, Vector3.ZERO)
	_head.reparent(_body, false)
	_feet = pivot(Vector3.ZERO, _body)
	for x: float in [-0.3, 0.3]:
		for z: float in [-0.25, 0.3]:
			can(0.13, 0.34, "2c2628", Vector3(x, -0.34, z), _feet)
	_tick(0.0)


func _tick(delta: float) -> void:
	_t += delta
	_lift = move_toward(_lift, _lift_want, delta * 5.0)
	_peep = move_toward(_peep, _peep_want, delta * 3.5)
	_body.position = Vector3(_side, _lift * 0.32 + absf(sin(_t * 16.0)) * 0.05 * _lift, 0.0)
	_body.rotation.z = sin(_t * 16.0) * 0.05 * _lift
	_head.position = Vector3(0.0, -0.1 + _peep * 0.72, -0.05)
	_head.visible = _peep > 0.02
	_feet.visible = _lift > 0.02


func _poked(n: int) -> void:
	var step := turn(n, TALKS)
	noise("rustle")
	if step == 5:
		_shuffle()
	elif step == 6:
		_peep_want = 1.0
	else:
		squash(_bale, 0.08, 0.4)
	await say("hay_%d" % step)
	_peep_want = 0.0


## Up on its feet, along a bit, and down.
func _shuffle() -> void:
	_busy = true
	_lift_want = 1.0
	await secs(0.25)
	var tw := create_tween()
	tw.tween_property(self, "_side", SHIFT if _side <= 0.0 else -SHIFT, 0.9)
	noise("rustle", 1.2)
	await tw.finished
	_lift_want = 0.0
	_busy = false


func _farted(_size: float) -> void:
	if _busy:
		return
	_peep_want = 1.0
	await _shuffle()
	await say("hay_fart_%d" % turn(_count("poke_hay_fart"), 2))
	_peep_want = 0.0
