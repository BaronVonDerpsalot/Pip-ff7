extends Poke
## A door with nothing round it on Pipe Hill. Behind it is a smaller door. Behind that is a smaller door. At the end is somebody in the
## bath, who would like them all shut.

const DOORS := 5
const ENDS := 3
const COLOURS: Array[String] = ["3f7f86", "b8503a", "d9a53f", "6a8f4a", "8a5a9a"]
const WIDE := 1.3
const TALL := 2.3
const SMALLER := 0.64

var _hinges: Array[Node3D] = []
var _open := 0
var _eyes: Node3D


func prompt() -> String:
	return "Door (knock)" if _open == 0 else "Smaller door (knock)"


func _build() -> void:
	voice = "tadpole"
	mouth = Vector3(0.0, 1.5, 0.5)
	box(Vector3(WIDE + 0.5, 0.12, 0.7), "8d8578", Vector3.ZERO)
	var w := WIDE
	var h := TALL
	var z := 0.0
	for i in DOORS:
		var frame := "6b4a30" if i % 2 == 0 else "8a6240"
		var post := 0.13 * w / WIDE + 0.02
		var deep := 0.12
		for side: float in [-1.0, 1.0]:
			box(Vector3(post, h, deep), frame, Vector3(side * (w + post) / 2.0, 0.12, z))
		box(Vector3(w + post * 2.0, post, deep), frame, Vector3(0.0, 0.12 + h, z))
		var hinge := pivot(Vector3(-w / 2.0, 0.12, z + 0.02))
		box(Vector3(w, h, 0.05), COLOURS[i], Vector3(w / 2.0, 0.0, 0.0), hinge)
		for y: float in [0.14, 0.56]:   # its panels
			box(Vector3(w * 0.66, h * 0.3, 0.02), COLOURS[i], Vector3(w / 2.0, h * y, 0.03), hinge)
		ball(0.05 * w / WIDE + 0.012, "f0c54a", Vector3(w * 0.87, h * 0.47, 0.06), hinge, 1.0, 0.01)
		_hinges.append(hinge)
		# what fills the frame round the next one in
		var nw := w * SMALLER
		var nh := h * SMALLER
		var wall := "d9c8a4"
		if i < DOORS - 1:
			var npost := 0.13 * nw / WIDE + 0.02
			var gap := (w - nw) / 2.0 - npost
			for side: float in [-1.0, 1.0]:
				box(Vector3(gap, h, 0.04), wall, Vector3(side * (w - gap) / 2.0, 0.12, z - 0.07))
			box(Vector3(nw + npost * 2.0, h - nh - npost, 0.04), wall, Vector3(0.0, 0.12 + nh + npost, z - 0.07))
		else:
			box(Vector3(w, h, 0.04), "1d1518", Vector3(0.0, 0.12, z - 0.07))
			_eyes = pivot(Vector3(0.0, 0.12 + h * 0.45, z - 0.03))
			eyes(Vector3.ZERO, w * 0.42, w * 0.15, _eyes)
			_eyes.visible = false
		w = nw
		h = nh
		z -= 0.06


func _swing(i: int, to: float, seconds: float) -> void:
	var tw := _hinges[i].create_tween()
	tw.tween_property(_hinges[i], "rotation:y", to, seconds).set_trans(Tween.TRANS_BACK if to != 0.0 else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if to != 0.0 else Tween.EASE_IN)


func _poked(_n: int) -> void:
	noise(preload("res://assets/audio/rooms/knock.ogg"), 0.9 + 0.15 * _open)
	_busy = true
	await secs(0.55)
	_busy = false
	noise(preload("res://assets/audio/rooms/creak.ogg"), 0.8 + 0.2 * _open)
	_swing(_open, deg_to_rad(-118.0 + 5.0 * _open), 0.6)
	_open += 1
	if _open < DOORS:
		say("doors_%d" % _open)
		return
	_eyes.visible = true
	_busy = true
	await secs(0.4)
	await say("doors_in_%d" % turn(_count("poke_doors_in"), ENDS))
	await _slam()
	_busy = false


func _slam() -> void:
	for i in range(_open - 1, -1, -1):
		_swing(i, 0.0, 0.13)
		await secs(0.13)
		noise("slam", 1.9 - 0.25 * (DOORS - 1 - i), -8.0 + 2.5 * (DOORS - 1 - i))
		await secs(0.1)
	_eyes.visible = false
	_open = 0


func _farted(_size: float) -> void:
	if _busy:
		return
	_busy = true
	if _open > 0:
		await _slam()
	else:
		noise("slam", 1.6, -6.0)
	await say("doors_fart_%d" % (1 if _count("poke_doors_fart") % 2 == 1 else 2))
	_busy = false
