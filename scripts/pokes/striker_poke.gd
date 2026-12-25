extends Poke
## Test Your Wind, at the Festival Games: a high striker that hands can't work. A fart sends the puck up, three close together ring the
## bell, and then it needs a minute to find its puck.

const TALL := 4.6
const LOW := 0.75
const ROW_S := 12.0
const MARKS: Array = [[0.12, "DAMP"], [0.34, "A DRAUGHT"], [0.56, "BLUSTERY"], [0.78, "HAT WEATHER"]]

var _puck: Node3D
var _bell: Node3D
var _row := 0
var _since := INF


func prompt() -> String:
	return "Test Your Wind (hit it)"


func _build() -> void:
	voice = "marshal"
	mouth = Vector3(0.0, 2.6, 0.5)
	box(Vector3(1.3, 0.3, 1.0), "8a3b2c", Vector3.ZERO)
	can(0.55, 0.14, "f0c54a", Vector3(0.0, 0.3, 0.22))
	box(Vector3(0.5, TALL, 0.14), "f3e6c4", Vector3(0.0, 0.3, -0.25))
	box(Vector3(0.09, TALL - 0.7, 0.05), "4a3226", Vector3(0.0, LOW, -0.16))
	for i in MARKS.size():
		var y := lerpf(LOW, TALL, MARKS[i][0])
		var x := 0.74 if i % 2 == 0 else -0.74
		box(Vector3(1.0, 0.32, 0.06), ["6fae9a", "e0b04a", "de8a3c", "c8452f"][i], Vector3(x, y - 0.16, -0.2))
		words_on(MARKS[i][1], Vector3(x, y, -0.16), minf(0.2, 1.6 / String(MARKS[i][1]).length()), null, "fff6e0" if i == 3 else "3a2418")
	var board := pivot(Vector3(0.0, TALL + 0.62, -0.25))
	box(Vector3(1.9, 0.44, 0.1), "8a3b2c", Vector3.ZERO, board)
	words_on("TEST YOUR WIND", Vector3(0.0, 0.22, 0.06), 0.2, board, "ffe9a8")
	_bell = pivot(Vector3(0.0, TALL + 0.42, 0.0))
	can(0.42, 0.26, "f0c54a", Vector3(0.0, -0.26, 0.0), _bell, 0.16)
	_puck = pivot(Vector3(0.0, LOW, -0.08))
	can(0.26, 0.16, "c8452f", Vector3.ZERO, _puck)


func _tick(delta: float) -> void:
	_since += delta


func _poked(n: int) -> void:
	noise("slam", 1.2, -3.0)
	_send(0.06)
	say("striker_%d" % turn(n, 3, 2))


func _farted(size: float) -> void:
	if _busy:
		return
	_row = _row + 1 if _since < ROW_S else 1
	_since = 0.0
	var high := 0.3 * size + 0.24 * (_row - 1)
	if high < 0.76:
		_send(high)
		await secs(0.7)
		say("striker_fart_%d" % clampi(ceili(high / 0.31), 1, 3))
		return
	_row = 0
	_win()


func _send(high: float) -> void:
	noise("slide_up", 0.8 + high * 0.5)
	var tw := _puck.create_tween()
	tw.tween_property(_puck, "position:y", lerpf(LOW, TALL, high), 0.28 + 0.3 * high).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_puck, "position:y", LOW, 0.3 + 0.35 * high).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: noise("slam", 1.6, -9.0))


func _win() -> void:
	_busy = true
	noise("slide_up", 1.2)
	var home := _puck.position
	var tw := _puck.create_tween()
	tw.tween_property(_puck, "position:y", TALL + 0.1, 0.4).set_ease(Tween.EASE_IN)
	await tw.finished
	Feel.rumble(&"fart", 1.0)
	for i in 3:
		noise("ting", 0.62 + 0.03 * i, 8.0 - i * 3.0, Vector3(0.0, TALL, 0.0))
		_bell.create_tween().tween_property(_bell, "rotation:z", 0.0, 0.5).from(0.6 - i * 0.15).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		if i == 0:   # it goes straight on through
			_puck.create_tween().tween_property(_puck, "position", home + Vector3(0.6, 26.0, -4.0), 1.1)
		await secs(0.22)
	await secs(0.7)
	_puck.hide()
	await say("striker_win")
	await secs(5.0)
	_puck.show()
	_puck.position = home + Vector3(0.0, 24.0, 0.0)
	tw = _puck.create_tween()
	tw.tween_property(_puck, "position", home, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	noise("slam", 1.0)
	_busy = false
	say("striker_land")
