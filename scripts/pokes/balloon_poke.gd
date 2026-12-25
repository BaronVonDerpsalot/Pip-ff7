extends Poke
## A nervous balloon tied to a post outside the bathhouse. Farts fill it. The fourth has the post out of the ground, and off it goes,
## and back it comes.

const TALKS := 4
const STRING := 1.5
const FULL := 4
const AWAY_S := 14.0

var _all: Node3D         # post, string and balloon
var _ball: Node3D
var _string: Node3D
var _t := 0.0
var _puffs := 0
var _size := 1.0
var _hat: Node3D


func prompt() -> String:
	return "Balloon (pat)" if _all.visible else "Hole"


func _build() -> void:
	voice = "tuppence"
	can(0.34, 0.03, "4a3226", Vector3.ZERO, null, -1.0, 0.0)
	_all = pivot(Vector3.ZERO)
	can(0.16, 0.8, "8a6240", Vector3(0.0, -0.25, 0.0), _all)
	_string = pivot(Vector3(0.0, 0.5, 0.0), _all)
	can(0.02, STRING, "f6efdc", Vector3.ZERO, _string, -1.0, 0.0)
	_ball = pivot(Vector3(0.0, STRING, 0.0), _string)
	ball(0.36, "e2564a", Vector3(0.0, 0.42, 0.0), _ball, 1.18)
	can(0.12, 0.08, "c8423a", Vector3(0.0, -0.06, 0.0), _ball, 0.04)
	ball(0.07, "f7a79c", Vector3(-0.14, 0.64, 0.26), _ball, 1.4, 0.0)
	eyes(Vector3(0.0, 0.45, 0.335), 0.2, 0.062, _ball)
	ball(0.04, "7a2222", Vector3(0.0, 0.31, 0.335), _ball, 0.7, 0.0)
	_hat = pivot(Vector3(0.0, 0.83, 0.0), _ball)
	can(0.3, 0.03, "3f7f86", Vector3.ZERO, _hat)
	can(0.18, 0.17, "3f7f86", Vector3.ZERO, _hat, 0.14)
	_hat.visible = false


func _mouth(_speaker: String) -> Vector3:
	return _all.position + Vector3(0.0, 0.5 + STRING + 1.05 * _size, 0.0)


func _tick(delta: float) -> void:
	_t += delta
	_string.rotation = Vector3(sin(_t * 0.9) * 0.07, 0.0, sin(_t * 1.3) * 0.09)
	_ball.scale = _ball.scale.lerp(Vector3.ONE * _size, minf(1.0, delta * 6.0))


func _poked(n: int) -> void:
	if not _all.visible:
		return
	noise("squeak", 1.5, -5.0)
	_string.create_tween().tween_property(_string, "position:x", 0.0, 0.8).from(0.18).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	say("balloon_%d" % turn(n, TALKS))


func _farted(size: float) -> void:
	if _busy:
		return
	_puffs = mini(_puffs + (2 if size > 1.6 else 1), FULL)
	_size = 1.0 + 0.24 * _puffs
	noise("pump", 1.0 + 0.1 * _puffs)
	if _puffs < FULL:
		say("balloon_fart_%d" % _puffs)
		return
	_go()


func _go() -> void:
	_busy = true
	_puffs = 0
	noise("squeak", 0.6)
	var tw := create_tween()
	tw.tween_property(_all, "position:y", 0.35, 0.8).set_trans(Tween.TRANS_BACK)
	await tw.finished
	noise("pop", 0.6, 4.0)
	tw = create_tween()
	tw.tween_property(_all, "position", Vector3(3.0, 24.0, -5.0), 7.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	say("balloon_go")
	await tw.finished
	_all.visible = false
	await secs(AWAY_S)
	_size = 1.0
	_hat.visible = true      # he won't say where he got it
	_all.visible = true
	tw = create_tween()
	tw.tween_property(_all, "position", Vector3.ZERO, 5.0).from(Vector3(-2.0, 15.0, -3.0)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw.finished
	noise("slam", 1.8, -8.0)
	_busy = false
	if pip_away() < LEAVES:
		say("balloon_back")
