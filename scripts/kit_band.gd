class_name KitBand
extends Node3D
## Plays an instrument on a kit creature (KitCreature.instrument): holds it where it fits the body (KitFit), and moves the
## hands to the beat, over whatever clip the body plays. The bow crosses the strings a stroke a beat, the sticks take turns on the
## drum, the fingers walk on the pipe. The models are made by tools/instruments/make_instruments.py, except the log drum.

const DIR := "res://assets/creatures/props/"
const INSTRUMENTS := {"fiddle": "fiddle", "pipe": "reed_pipe", "drum": "log_drum"}

## The beat everyone plays to: Cinema3D keeps it on the band's own music.
static var beat := 0.0

var playing := true
var _kind := ""
var _hold: Node3D             # the instrument, in its own space
var _tool: Array[Node3D] = [] # the bow, or the two sticks
var _hands: Array[Node3D] = []
var _top := Vector3.ZERO      # the middle of the drum's head
var _wide := 0.0
var _unit := 1.0              # one creature height in the instrument's own space


## The instrument as a prop: the drum is held lower and is bigger when it is played than when it is only carried.
static func hold(kind: String) -> KitProp:
	var p := KitProp.fit(INSTRUMENTS[kind])
	if kind == "drum":
		p.nudge_size = 1.6
		p.nudge_offset = Vector3(0, -0.07, 0.07)
	return p


## Hands `kc` its instrument. `prop` is the instrument's model on its bone, already sized.
func setup(kc: KitCreature, kind: String, prop: Node3D, skeleton: Skeleton3D) -> void:
	_kind = kind
	_hold = prop
	var arms: KitHoldArms = null
	for old in skeleton.get_children():
		if old is KitHoldArms:
			arms = old
	if arms == null:
		arms = KitHoldArms.new()
		arms.set_meta("kit_built", true)
		skeleton.add_child(arms)
	for i in 2:
		var hand := Node3D.new()
		prop.add_child(hand)
		_hands.append(hand)
	arms.left_target = _hands[0]
	arms.right_target = _hands[1]
	if kind == "drum":
		var box := AABB()
		for mi: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
			var b := prop.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
			box = b if box.size == Vector3.ZERO else box.merge(b)
		_top = Vector3(box.get_center().x, box.end.y, box.get_center().z)
		_wide = box.size.x
		_unit = kc.height * kc.global_basis.get_scale().y / maxf(prop.global_basis.get_scale().y, 0.0001)
	for i in {"fiddle": 1, "pipe": 0, "drum": 2}[kind]:
		var t := (load(DIR + ("fiddle_bow" if kind == "fiddle" else "drum_stick") + ".glb") as PackedScene).instantiate() as Node3D
		prop.add_child(t)
		kc.dress_prop(t)
		_tool.append(t)
	_move(beat)


func _process(_delta: float) -> void:
	if playing and _hold != null and is_visible_in_tree():
		_move(beat)


func _move(b: float) -> void:
	match _kind:
		"fiddle":
			# a stroke a beat, two quick ones at the end of each bar
			var bar := fposmod(b, 4.0)
			var stroke := 0.5 - 0.5 * cos(bar * PI) if bar < 3.0 else 0.5 + 0.5 * cos((bar - 3.0) * TAU + 0.0)
			var bow := _tool[0]
			var tilt := 0.12 * sin(b * PI * 0.5)
			# across the strings: the bow's own x runs from the player's right hand to the far side of the fiddle
			bow.basis = Basis(Vector3(0, sin(tilt), -cos(tilt)), Vector3(0, cos(tilt), sin(tilt)), Vector3(1, 0, 0))
			bow.position = Vector3(0.012, 0.062, 0.0) - bow.basis.x * lerpf(0.1, 0.4, stroke)
			_hands[1].position = bow.position + bow.basis.x * 0.03
			_hands[0].position = Vector3(0.24 + 0.03 * sin(floorf(b * 2.0) * 2.4), -0.01, 0.0)
		"pipe":
			for i in 2:
				var tap := 0.012 * absf(sin(b * TAU + i * 1.6))
				_hands[i].position = Vector3(0.15 + 0.11 * i, -0.02 + tap, 0.0)
		"drum":
			for i in 2:
				# left on the beat, right between, and a roll at the end of the bar
				var bar := fposmod(b, 4.0)
				var quick := 2.0 if bar >= 3.0 else 1.0
				var up := absf(sin((b * quick + i * 0.5) * PI))
				var side := 1.0 if i == 0 else -1.0
				var hit := _top + Vector3(side * _wide * 0.14, 0.0, _wide * 0.05)
				var from := _top + Vector3(side * _wide * 0.42, _unit * (0.1 + 0.07 * up), -_wide * 0.18)
				var tip := hit + Vector3.UP * _unit * (0.012 + 0.2 * up)
				var x := (tip - from).normalized()
				var z := x.cross(Vector3.UP).normalized()
				_tool[i].transform = Transform3D(Basis(x, z.cross(x), z).scaled(Vector3.ONE * _unit), tip - x * 0.28 * _unit)
				_hands[i].position = tip - x * 0.24 * _unit
