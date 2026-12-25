extends Poke
## Three mushrooms who will sing the next note of the tune whenever they are poked: Beethoven's, who is past minding. The little one
## has the last note, and likes it.

## Semitones from the A they were recorded on, for each press.
const TUNE: Array[int] = [7, 7, 8, 10, 10, 8, 7, 5, 3, 3, 5, 7, 7, 5, 5]
const SIZES: Array = [[1.75, Vector3(-0.1, 0.0, -0.35)], [1.2, Vector3(-1.0, 0.0, 0.2)], [0.8, Vector3(0.85, 0.0, 0.3)]]
const ENDS := 3
const FART_NOTE := -9

var _all: Array[Node3D] = []
var _mouths: Array[Node3D] = []
var _open: Array[float] = [0.0, 0.0, 0.0]
var _note := 0
var _t := 0.0


func prompt() -> String:
	return "Mushrooms (poke)"


func _build() -> void:
	voice = "bulratha"
	mouth = Vector3(-0.1, 2.35, -0.3)
	for s: Array in SIZES:
		var tall: float = s[0]
		var m := pivot(s[1])
		var body := stand(NewModels.DIR + "zorb_mushroom.glb", tall, Vector3.ZERO)
		body.reparent(m, false)
		eyes(Vector3(0.0, tall * 0.31, tall * 0.23), tall * 0.19, tall * 0.06, m)
		var lips := pivot(Vector3(0.0, tall * 0.17, tall * 0.26), m)
		ball(tall * 0.085, "5a2430", Vector3.ZERO, lips, 1.0, 0.0)
		_all.append(m)
		_mouths.append(lips)


func _mouth(speaker: String) -> Vector3:
	return SIZES[2][1] + Vector3(0.0, 1.2, 0.0) if speaker.begins_with("Little") else mouth


func _tick(delta: float) -> void:
	_t += delta
	for i in 3:
		_open[i] = maxf(0.0, _open[i] - delta)
		var k := minf(_open[i] * 6.0, 1.0)
		_mouths[i].scale = Vector3(1.0, 0.25 + 1.1 * k, 0.5)
		_all[i].rotation.z = sin(_t * 1.1 + i) * 0.03 + sin(_t * 6.0) * 0.05 * k


func _sing(who: int, note: int, long := false) -> void:
	_open[who] = 4.8 if long else 0.65
	noise("sing_long" if long else "sing", pow(2.0, note / 12.0), 2.0, _all[who].position + Vector3.UP)
	squash(_all[who], 0.12, 0.5)


## A press is a note, even while they are talking.
func talk(box_top: bool) -> void:
	if speaking() and not _busy:
		hush()
	super(box_top)


func _poked(_n: int) -> void:
	var pitch := TUNE[_note]
	_sing(2 if pitch >= 8 else (1 if pitch >= 5 else 0), pitch)
	_note += 1
	if _note < TUNE.size():
		return
	_note = 0
	_busy = true
	await secs(0.7)
	_sing(0, -9)
	_sing(1, 3)
	_sing(2, 10, true)   # he has been waiting for this
	await secs(0.8)
	for i in 2:   # the others look at him
		var to: Vector3 = _all[2].position - _all[i].position
		_all[i].create_tween().tween_property(_all[i], "rotation:y", atan2(to.x, to.z), 0.6)
	await say("choir_end_%d" % turn(_count("poke_choir_end"), ENDS, 2))
	_open[2] = 0.0
	for i in 2:
		_all[i].create_tween().tween_property(_all[i], "rotation:y", 0.0, 0.6)
	_busy = false


func _farted(_size: float) -> void:
	if _busy:
		return
	for i in 3:
		_sing(i, [FART_NOTE, FART_NOTE + 6, FART_NOTE + 13][i])   # a chord nobody asked for
	await secs(0.8)
	say("choir_fart_%d" % turn(_count("poke_choir_fart"), 2))
