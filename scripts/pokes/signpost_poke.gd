extends Poke
## A signpost that points at Pip. Wherever he goes, all three arms go with him; poke it and it says something else. After a fart two of
## them would like it known that it was him.

const SETS: Array = [
	["TOWN", "MORE TOWN", "HIM"], ["HERE HE IS", "THERE HE IS", "STILL HIM"], ["LEFT A BIT", "RIGHT A BIT", "PERFECT"],
	["BEHIND YOU", "NO, BEHIND YOU", "MADE YOU LOOK"], ["IT'S RUDE", "TO POINT", "SORRY"], ["THE SEA", "NOT THE SEA", "LUNCH"],
]
const BLAME: Array = ["NOT ME", "NOT ME", "HIM"]
const AT_REST: Array[float] = [0.4, 2.6, -1.7]
const SEES := 11.0

var _arms: Array[Node3D] = []
var _words: Array[Label3D] = []
var _turns: Array[float] = [0.4, 2.6, -1.7]
var _spin := 0.0
var _blame := 0.0
var _droop := 0.0


func prompt() -> String:
	return "Signpost (poke)"


func _build() -> void:
	can(0.16, 2.75, "7a5236", Vector3.ZERO, null, 0.13)
	ball(0.12, "c8452f", Vector3(0.0, 2.8, 0.0))
	for i in 3:
		var a := pivot(Vector3(0.0, 2.42 - i * 0.42, 0.0))
		var plank := pivot(Vector3.ZERO, a)
		box(Vector3(0.05, 0.32, 1.3), ["e8c68a", "dcb676", "efd49c"][i], Vector3(0.0, -0.16, 0.55), plank)
		var tip := PrismMesh.new()
		tip.size = Vector3(0.32, 0.24, 0.05)
		var t: MeshInstance3D = _host._shape(tip, paint(["e8c68a", "dcb676", "efd49c"][i]), Vector3(0.0, 0.0, 1.32), 0.0, plank, true, 0.02)
		t.rotation = Vector3(PI / 2.0, 0.0, PI / 2.0)
		for side: float in [-1.0, 1.0]:
			var l := words_on("", Vector3(side * 0.032, 0.0, 0.66), 0.2, plank)
			l.rotation.y = side * PI / 2.0
			_words.append(l)
		a.rotation.y = _turns[i]
		_arms.append(a)
	_say_set(SETS[int(GameState.get_flag("poke_signpost", 0)) % SETS.size()])


func _say_set(set_: Array) -> void:
	for i in 3:
		for l: Label3D in [_words[i * 2], _words[i * 2 + 1]]:
			l.text = set_[i]
			l.pixel_size = minf(0.2, 1.75 / String(set_[i]).length()) / 64.0


func _tick(delta: float) -> void:
	_spin = maxf(0.0, _spin - delta)
	_droop = maxf(0.0, _droop - delta)
	if _blame > 0.0:
		_blame -= delta
		if _blame <= 0.0:
			_say_set(SETS[int(GameState.get_flag("poke_signpost", 0)) % SETS.size()])
	var to := to_local(pip().global_position)
	var at_him := atan2(to.x, to.z)
	var sees := pip_away() < SEES
	for i in 3:
		if _spin > 0.0:
			_turns[i] += delta * (14.0 - 3.0 * i) * (1.0 if i % 2 == 0 else -1.0) * minf(1.0, _spin * 1.5)
		else:
			var want := at_him if sees else AT_REST[i]
			if sees and _blame > 0.0 and i < 2:
				want = at_him + PI + (0.4 if i == 0 else -0.4)
			_turns[i] = lerp_angle(_turns[i], want, minf(1.0, delta * (3.4 - 0.7 * i)))
		_arms[i].rotation.y = _turns[i]
		(_arms[i].get_child(0) as Node3D).rotation.x = lerpf((_arms[i].get_child(0) as Node3D).rotation.x, 0.95 if _droop > 0.0 else 0.0, minf(1.0, delta * 5.0))


func _poked(n: int) -> void:
	noise("spin")
	_spin = 1.0
	_droop = 0.0
	_blame = 0.0
	_say_set(SETS[n % SETS.size()])
	if n % SETS.size() == 4:   # ashamed of itself
		_droop = 5.0
	if n == 1:
		mouth.y = 3.2
		say("signpost_1")


func _farted(_size: float) -> void:
	noise("spin", 1.4)
	_spin = 0.3
	_blame = 6.0
	_say_set(BLAME)
