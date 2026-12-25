extends Poke
## The stone frog in the Organ Courtyard is a rubber one. He squeaks; the sixth boop has the valve out and he goes round the courtyard.

const LAST := 5
const FLY_S := 4.4

var _body: Node3D        # the model, off its holder's floor
var _squeaks := 0
var _full := 1.0


func prompt() -> String:
	return "Stone frog (boop)"


func _build() -> void:
	voice = "hobb"
	mouth = Vector3(0.0, 2.75, 0.0)
	_body = model


func _poked(_n: int) -> void:
	_squeaks += 1
	if _squeaks > LAST:
		_squeaks = 0
		_let_go()
		return
	noise("squeak", 0.85 + 0.07 * _squeaks)
	squash(_body, 0.18)
	say("frog_%d" % _squeaks)


func _farted(size: float) -> void:
	if _busy:
		return
	_full = minf(_full + 0.12 * size, 1.4)
	noise("pump", 0.8)
	_body.create_tween().tween_property(_body, "scale", Vector3.ONE * _full, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	say("frog_fart_2" if _full > 1.3 else "frog_fart_1")
	if _full > 1.3:   # it leaks out again
		_body.create_tween().tween_property(_body, "scale", Vector3.ONE, 2.5).set_delay(2.0)
		_full = 1.0


func _let_go() -> void:
	_busy = true
	noise("pop")
	await say("frog_6")
	noise("deflate", 1.0, 5.0)
	Feel.rumble(&"fart", 0.6)
	var home := _body.position
	var was := _body.rotation
	var fly := func(k: float) -> void:
		var a := k * TAU * 3.0
		var out := sin(k * PI) * 3.4
		_body.position = home + Vector3(sin(a) * out, sin(k * PI) * 3.6 + absf(sin(a * 1.7)) * 1.2 * sin(k * PI), cos(a * 1.3) * out - out)
		_body.rotation = was + Vector3(sin(a * 2.0) * 1.1, a * 2.0, cos(a * 1.4) * 1.2) * sin(minf(k * 1.6, 1.0) * PI / 2.0) * (1.0 - smoothstep(0.9, 1.0, k))
		_body.scale = Vector3.ONE * lerpf(1.0, 0.42, k)
	var tw := create_tween()
	tw.tween_method(fly, 0.0, 1.0, FLY_S)
	await tw.finished
	_body.position = home
	_body.rotation = was
	noise("boing", 0.7)
	_body.create_tween().tween_property(_body, "scale", Vector3(0.95, 0.12, 0.95), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await secs(0.6)
	mouth.y = 1.1
	await say("frog_down")
	for i in 4:   # he does it himself, and nobody is to ask how
		noise("pump", 0.9 + i * 0.12)
		var k := (i + 1) / 4.0
		_body.create_tween().tween_property(_body, "scale", Vector3(1.0, lerpf(0.12, 1.0, k), 1.0), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await secs(0.6)
	mouth.y = 2.75
	noise("squeak", 1.2)
	say("frog_up")
	_busy = false
