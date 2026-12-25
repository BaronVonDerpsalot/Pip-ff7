extends Poke
## The gong by the Festival Kitchen, with a board that says not to. The board has more to say each time, and gives in at the end,
## which takes all the fun out of it.

const BOARD: Array[String] = ["DO NOT\nRING", "WHAT DID\nIT SAY?", "IT SAID\n\"NOT\"", "NOBODY EVEN\nLIVES IN\nTHERE", "THE SOUP HAS\nGONE FLAT", "FINE.\nPLEASE RING\nTHE GONG",
		"NOT SO FUN\nNOW, IS IT?"]
const DUD := 6           ## the press that nothing comes of
const HEARD := "WE HEARD\nTHAT TOO"
const WIDE := 1.35

var _gong: Node3D
var _words: Label3D
var _board: Node3D
var _swing := 0.0
var _t := 0.0
var _run_of := 0


func prompt() -> String:
	return "Gong (ring it)"


func _build() -> void:
	mouth = Vector3(0.0, 2.6, 0.0)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.14, 2.3, 0.14), "8a3b2c", Vector3(side * 0.95, 0.0, -0.2))
		box(Vector3(0.24, 0.1, 0.8), "6b2f24", Vector3(side * 0.95, 0.0, -0.2))
	box(Vector3(2.3, 0.15, 0.17), "8a3b2c", Vector3(0.0, 2.3, -0.2))
	_gong = pivot(Vector3(0.0, 2.25, -0.2))
	for side: float in [-1.0, 1.0]:
		can(0.03, 0.4, "4a3226", Vector3(side * 0.4, -0.38, 0.0), _gong, -1.0, 0.0)
	var face := pivot(Vector3(0.0, -0.95, 0.0), _gong)
	face.rotation.x = PI / 2.0
	can(WIDE, 0.09, "f0b93c", Vector3(0.0, -0.045, 0.0), face)
	can(WIDE * 0.74, 0.03, "ffd668", Vector3(0.0, 0.04, 0.0), face)
	can(WIDE * 0.26, 0.05, "f0b93c", Vector3(0.0, 0.06, 0.0), face, WIDE * 0.18)
	_board = pivot(Vector3(0.72, 0.0, 0.42))   # beside where he stands, so his ears aren't in the way of it
	box(Vector3(0.09, 0.62, 0.07), "6b4a30", Vector3(0.0, 0.0, -0.05), _board)
	box(Vector3(0.94, 0.56, 0.06), "f3e6c4", Vector3(0.0, 0.42, 0.0), _board)
	_words = words_on("", Vector3(0.0, 0.7, 0.04), 0.13, _board)
	_words.line_spacing = -10.0
	_read(BOARD[0])


func _read(text: String) -> void:
	_words.text = text
	var longest := 1
	for l in text.split("\n"):
		longest = maxi(longest, l.length())
	_words.pixel_size = minf(minf(0.17, 1.55 / longest), 0.46 / text.split("\n").size()) / 64.0


func _tick(delta: float) -> void:
	_t += delta
	_swing = maxf(0.0, _swing - delta * 0.35)
	_gong.rotation.x = sin(_t * 5.0) * 0.28 * _swing


## The board starts again whenever he comes back to it.
func _poked(n: int) -> void:
	_run_of += 1
	if _run_of == DUD:
		noise("rustle", 0.6)
		say("gong_dud")
	else:
		noise("gong", randf_range(0.96, 1.04), 8.0)
		Feel.rumble(&"fart", 0.7)
		_swing = 1.0
		if n == 1:
			say("gong_1")
	var next := BOARD[mini(_run_of, BOARD.size() - 1)]
	if _run_of > DUD:
		_run_of = 0
		next = BOARD[0]
	_flip(next)


func _flip(text: String) -> void:
	var tw := _board.create_tween()
	tw.tween_interval(0.7)
	tw.tween_property(_board, "rotation:y", PI / 2.0, 0.12)
	tw.tween_callback(_read.bind(text))
	tw.tween_property(_board, "rotation:y", 0.0, 0.4).from(-PI / 2.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _farted(_size: float) -> void:
	noise("gong", 0.7, 0.0)
	_swing = 0.7
	_flip(HEARD)
