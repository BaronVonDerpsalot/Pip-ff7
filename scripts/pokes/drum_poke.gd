extends Poke
## The festival drum on Bandstand Green knocks "shave and a haircut" and stops. It cannot rest until somebody gives it the other two.

const ASK: Array = [[0.0, "drum_low"], [0.42, "drum_high"], [0.63, "drum_high"], [0.84, "drum_low"], [1.26, "drum_low"]]
const LEFT := 9.0        ## metres away at which it calls after him
const DONE := 3

var _waits := false
var _given := 0          # of the two it wants
var _tense := 0.0
var _called := 0
var _home := Vector3.ZERO


func prompt() -> String:
	return "Drum (bom bom)" if _waits else "Drum (knock)"


func _build() -> void:
	voice = "drummer"
	mouth = Vector3(0.0, 2.45, 0.0)


func _poked(_n: int) -> void:
	if _waits:
		_give()
		return
	_busy = true
	var from := 0.0
	for beat: Array in ASK:
		await secs(maxf(0.01, float(beat[0]) - from))
		from = beat[0]
		_hit(beat[1])
	await secs(0.5)
	_home = model.position
	_waits = true
	_given = 0
	_called = 0
	_tense = 0.0
	_busy = false
	say("drum_ask")


## The presses that count come while it is still talking, so they mustn't only hurry it along.
func talk(box_top: bool) -> void:
	if _waits and not _busy:
		_give()
	else:
		super(box_top)


func _hit(what: String) -> void:
	noise(what, 1.0, 5.0)
	squash(model, 0.1, 0.4)
	Feel.rumble(&"fart", 0.25)


func _give() -> void:
	_given += 1
	_hit("drum_low" if _given == 2 else "drum_high")
	if _given == 1:
		hush()
		await secs(1.6)
		if _waits and _given == 1:
			say("drum_one")
		return
	_rest()
	await secs(0.35)
	say("drum_done_%d" % turn(_count("poke_drum_done"), DONE, 2))


func _rest() -> void:
	_waits = false
	model.position = _home
	model.rotation.z = 0.0


func _farted(_size: float) -> void:
	if not _waits:
		return
	_given += 1
	_hit("drum_low")
	if _given >= 2:
		_rest()
	say("drum_fart")


func _tick(delta: float) -> void:
	if not _waits:
		return
	_tense = minf(_tense + delta / 12.0, 1.0)
	model.position = _home + Vector3(randf_range(-1, 1), 0.0, randf_range(-1, 1)) * 0.035 * _tense
	model.rotation.z = sin(Time.get_ticks_msec() * 0.03) * 0.03 * _tense
	var d := pip_away()
	if _called == 0 and d > LEFT:
		_called = 1
		say("drum_left_1")
	elif _called == 1 and d > LEFT + 3.5 and not speaking():
		_called = 2
		say("drum_left_2")
	elif d < LEFT - 3.0:
		_called = 0
