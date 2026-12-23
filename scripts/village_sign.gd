class_name VillageSign
extends Node3D
## The boards in Wickwater that somebody reads out (lines/wickwater.txt): built from planks, with their words painted on, so
## there is a sign where the talk says there is one. The player can read them before Firefly joins. Pip still can't.
## A district's `marker` item names one with "sign": "programme", "shhh", "rail", "doorpost" or "hall".
## The front faces +z, the way the camera looks from.

const HAND := preload("res://assets/fonts/patrickhand/PatrickHand-Regular.ttf")
const GRAND := preload("res://assets/fonts/almendra/Almendra-Regular.ttf")
const WOOD := Color("9a6c42")
const PALE := Color("c79a63")
const DARK := Color("5b3b26")
const PAPER := Color("f3e6c4")
const INK := Color("3a2416")
const RED_INK := Color("a3302a")
const BLUE_INK := Color("2c4f86")
const SEEN_FROM := 30.0   ## metres the words show from

## Where each one's posts stand, metres from its middle, so Pip walks round them: [x, z, radius].
const POSTS := {
	"programme": [[-1.0, 0.0, 0.3], [0.0, 0.0, 0.3], [1.0, 0.0, 0.3]],
	"shhh": [[0.0, 0.0, 0.4]],
	"rail": [[-0.8, 0.0, 0.25], [0.0, 0.0, 0.25], [0.8, 0.0, 0.25]],
	"doorpost": [[0.0, 0.0, 0.3]],
	"hall": [[0.0, 0.0, 0.3]],
}

var _host: Node3D


static func build(host: Node3D, which: String) -> VillageSign:
	var s := VillageSign.new()
	s.name = "Sign_" + which
	s._host = host
	host.add_child(s)
	s.call("_" + which)
	return s


## A big paper notice, crowded with tiny writing and margin notes in three different hands.
func _programme() -> void:
	for x: float in [-1.12, 1.12]:
		_plank(Vector3(0.16, 2.5, 0.16), DARK, Vector3(x, 0.0, 0.0))
	_plank(Vector3(2.3, 1.62, 0.08), WOOD, Vector3(0.0, 0.62, 0.0))
	for side: float in [-1.0, 1.0]:   # a little roof, for the committee's paper
		_plank(Vector3(1.5, 0.08, 0.62), Color("3f7a5c"), Vector3(side * 0.66, 2.44, 0.04)).rotation.z = -side * 0.3
	_plank(Vector3(1.86, 1.42, 0.02), PAPER, Vector3(0.0, 0.72, 0.05)).rotation.z = -0.015
	_words("The Marsh Festival", Vector3(0.0, 1.98, 0), 0.19, INK, GRAND)
	_words("OFFICIAL PROGRAMME", Vector3(0.0, 1.81, 0), 0.085, RED_INK)
	_words("Opening Address by the Chair\nThe Barrow Race. Bring your own barrow\nThe Lamplighters' Procession\nThe Overture, by the band",
			Vector3(-0.2, 1.47, 0), 0.085, INK)
	_words("Please do not wake the Organ.\nPlease do not wake the Organ.\nPlease do not wake the Organ.", Vector3(-0.2, 1.05, 0), 0.09, INK)
	_words("Approved, two votes to one, one abstention", Vector3(-0.1, 0.81, 0), 0.06, INK)
	_words("it was a draw", Vector3(0.68, 1.66, 0), 0.075, BLUE_INK, HAND, 0.16)
	_words("it was NOT", Vector3(0.7, 1.53, 0), 0.08, RED_INK, HAND, -0.08)
	_words("three times\ntoo many?", Vector3(0.67, 1.12, 0), 0.075, BLUE_INK, HAND, 0.1)
	_words("no", Vector3(0.72, 0.93, 0), 0.1, RED_INK, HAND, -0.12)
	for at: Vector2 in [Vector2(-0.86, 2.06), Vector2(0.86, 2.04), Vector2(-0.86, 0.78), Vector2(0.86, 0.8)]:
		_plank(Vector3(0.05, 0.05, 0.03), RED_INK, Vector3(at.x, at.y, 0.07), false)


## A tall board with big letters on it. The big letters are bossy. The small ones are bossier.
func _shhh() -> void:
	_plank(Vector3(0.18, 2.6, 0.14), DARK, Vector3(0.0, 0.0, -0.07))
	var board := _plank(Vector3(1.6, 1.66, 0.08), PAPER, Vector3(0.0, 0.92, 0.02))
	for y: float in [0.86, 2.54]:
		_plank(Vector3(1.76, 0.1, 0.12), RED_INK, Vector3(0.0, y, 0.02))
	for x: float in [-0.84, 0.84]:
		_plank(Vector3(0.1, 1.66, 0.12), RED_INK, Vector3(x, 0.9, 0.02))
	board.set_meta("noshift", true)
	_words("SHHH.", Vector3(0.0, 2.12, 0), 0.54, RED_INK, GRAND)
	_words("Organ sleeping.", Vector3(0.0, 1.68, 0), 0.24, INK, GRAND)
	_words("By order of the Festival Committee.", Vector3(0.0, 1.44, 0), 0.1, INK)
	_words("Carried. One for, one against.", Vector3(-0.08, 1.24, 0), 0.095, BLUE_INK, HAND, 0.05)
	_words("I abstained. Minuted. O.T.", Vector3(0.08, 1.06, 0), 0.08, INK, HAND, -0.02)


## A board that hangs on the rail, not quite straight.
func _rail() -> void:
	for x: float in [-0.95, 0.95]:
		_plank(Vector3(0.13, 1.25, 0.13), DARK, Vector3(x, 0.0, 0.0))
	_plank(Vector3(2.2, 0.1, 0.13), DARK, Vector3(0.0, 1.16, 0.0))
	var hung := Node3D.new()
	hung.position = Vector3(0.0, 1.16, 0.08)
	hung.rotation.z = -0.07
	add_child(hung)
	for x: float in [-0.5, 0.5]:
		_plank(Vector3(0.03, 0.24, 0.03), Color("d8c79a"), Vector3(x, -0.2, 0.0), false, hung)
	_plank(Vector3(1.42, 0.72, 0.06), PALE, Vector3(0.0, -0.88, 0.0), true, hung)
	_words("BAND.", Vector3(0.0, -0.32, -0.04), 0.27, INK, GRAND, 0.0, hung)
	_words("Please do not feed.", Vector3(0.0, -0.54, -0.04), 0.15, INK, HAND, 0.0, hung)
	_words("Or ask for anything loud.", Vector3(0.04, -0.74, -0.04), 0.1, RED_INK, HAND, 0.03, hung)


## All that is left of somebody's front door: the post with the second rule of the Treaty on it, and the mat.
func _doorpost() -> void:
	_plank(Vector3(0.56, 2.35, 0.22), PALE, Vector3.ZERO)
	_plank(Vector3(1.0, 0.24, 0.28), WOOD, Vector3(-0.22, 2.3, 0.0)).rotation.z = 0.06
	var faded := Color(0.10, 0.20, 0.26, 0.9)
	_words("II", Vector3(0.0, 2.1, 0.03), 0.24, faded, GRAND)
	_words("No\ntraveller\nfrom\nthe dry\nshall be\nrefused\na mat", Vector3(0.0, 1.32, 0.03), 0.145, faded, GRAND)
	_plank(Vector3(1.0, 0.05, 0.6), Color("4c5f45"), Vector3(-0.75, 0.0, 0.4))
	_plank(Vector3(0.8, 0.02, 0.4), Color("6d8260"), Vector3(-0.75, 0.05, 0.4), false)


## A finger post at the bottom of a great many stairs.
func _hall() -> void:
	_plank(Vector3(0.17, 2.4, 0.17), DARK, Vector3.ZERO)
	_plank(Vector3(1.9, 0.46, 0.08), PALE, Vector3(0.1, 1.78, 0.1)).rotation.z = 0.04
	_plank(Vector3(1.5, 0.3, 0.07), PALE, Vector3(0.02, 1.36, 0.1)).rotation.z = -0.05
	_words("Stair Alley", Vector3(0.1, 2.02, 0.1), 0.24, INK, GRAND, 0.04)
	_words("Up. Then more up.", Vector3(0.02, 1.52, 0.1), 0.14, INK, HAND, -0.05)


func _plank(size: Vector3, colour: Color, base: Vector3, inked := true, to: Node3D = null) -> MeshInstance3D:
	# what is written on has some light of its own: most of them have their backs to the evening sun
	var glow := 0.55 if colour == PAPER else (0.3 if colour == PALE or colour == WOOD else 0.0)
	return _host._box(size, _host._mat(7 if colour != PAPER and colour != RED_INK else 0, colour, Color.WHITE, 1.0, glow), base, 0.0, to if to != null else self, inked)


## Words `tall` metres high (a line of them), middle at `at`; its z is how far in front of the usual board they lie.
func _words(text: String, at: Vector3, tall: float, colour: Color, font: Font = HAND, tilt := 0.0, to: Node3D = null) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = font
	l.font_size = 72
	l.pixel_size = tall / 72.0
	l.line_spacing = -14.0
	l.modulate = colour
	l.outline_size = 0
	l.shaded = false
	l.double_sided = false
	l.position = at + Vector3(0, 0, 0.085)
	l.rotation.z = tilt
	l.visibility_range_end = SEEN_FROM
	l.set_meta("painted", true)   # part of the thing it is on: Cinema3D leaves it in the picture
	(to if to != null else self).add_child(l)
