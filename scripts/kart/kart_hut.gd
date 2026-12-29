class_name KartHut
extends Node3D
## Tad Fairweather's kart garage from outside (THE-361): a boat turned upside down on the mudflats, with a door in its side, a sign, and
## the bits that wouldn't fit indoors. Inside is KartGarage.

const LONG := 11.0           ## metres, bow to stern
const WIDE := 5.6
const TALL := 3.5
const WINDOW := Vector3(-3.4, 1.95, WIDE * 0.5 - 0.42)
const DOORWAY := Vector3(-0.6, 0.0, WIDE * 0.5 - 0.55)   ## just inside the porch, out of sight
const HULL := Color("8d5a45")
const HULL_2 := Color("a06b50")

var _at := Vector2.ZERO
var _out := Vector2.ZERO     ## the way the door faces
var _pane: StandardMaterial3D
var _open: Node3D             ## the doors, open and
var _shut: Node3D             ## shut: one or the other shows


## His window. The first night ends on it: dark mud, and one light (lines/tad.txt, dv_tad_bed).
func light_window(on: bool) -> void:
	if _pane != null:
		_pane.albedo_color = Color("ffd27a") if on else Color("3d5a5e")
		_pane.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if on else BaseMaterial3D.SHADING_MODE_PER_PIXEL


func open_doors(on: bool) -> void:
	if _open != null and _open.visible != on:
		_open.visible = on
		_shut.visible = not on


## Makes room for it among the houses: call it before they are made solid.
static func plot(ground: TownGround, spot: Dictionary) -> void:
	if spot.is_empty():
		return
	var out := _facing(spot)
	ground._add_house(_middle(spot), LONG - 1.6, WIDE - 0.6, out.angle() + PI * 0.5, TALL, "")


static func _middle(spot: Dictionary) -> Vector2:
	return Vector2(spot["at"][0], spot["at"][1])


static func _facing(spot: Dictionary) -> Vector2:
	return (Vector2(spot["face"][0], spot["face"][1]) - _middle(spot)).normalized()


func _init(town: Node3D, spot: Dictionary) -> void:
	name = "KartHut"
	if spot.is_empty():
		_at = Vector2.INF
		return
	_out = _facing(spot)
	_at = _middle(spot) + _out * (WIDE * 0.5 + 0.9)
	var ground: TownGround = town.get("ground")
	position = Vector3(_middle(spot).x, ground.height(_middle(spot)), _middle(spot).y)
	rotation.y = atan2(_out.x, _out.y)
	_build(spot["name"])


func near(at: Vector3) -> bool:
	return Vector2(at.x, at.z).distance_to(_at) < 2.4


func _build(words: String) -> void:
	# the hull, keel up: planks that lap downwards, pointed at the bow (+x) and square at the stern
	const PLANKS := 7
	for k in PLANKS:
		for side in 2:   # each tucks its top edge under the one above
			var rows: Array[PackedVector3Array] = []
			for edge: Array in [[float(k), 0.08], [minf(k + 1.3, PLANKS), -0.02]]:
				var row := PackedVector3Array()
				var round_: float = float(edge[0]) / (PLANKS * 2)
				for i in 17:
					row.append(_side(i / 16.0, round_ if side == 0 else 1.0 - round_, edge[1]))
				rows.append(row)
			if side == 1:
				rows.reverse()
			KartModel._loft(self, rows, HULL if k % 2 == 0 else HULL_2, false)
	var stern: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	for i in 15:
		stern[0].append(_side(0.0, i / 14.0, 0.02))
		stern[1].append(Vector3(-LONG * 0.5, 0, 0))
	KartModel._loft(self, stern, HULL.darkened(0.2), false)
	for i in 8:   # the keel along the top
		var a := _side(i / 8.0, 0.5, 0.0)
		var b := _side((i + 1) / 8.0, 0.5, 0.0)
		var keel := KartModel._box(self, Vector3(0.2, 0.34, a.distance_to(b) + 0.05), (a + b) * 0.5 + Vector3.UP * 0.12, HULL.darkened(0.35))
		keel.basis = Basis.looking_at(b - a, Vector3.UP)
	# a porch in its side
	var z := WIDE * 0.5
	KartModel._box(self, Vector3(2.9, 2.35, 1.5), Vector3(-0.6, 1.17, z - 0.75), HULL.darkened(0.25))
	KartModel._box(self, Vector3(3.3, 0.14, 1.9), Vector3(-0.6, 2.42, z - 0.65), KartModel.WOOD)
	KartModel._box(self, Vector3(2.3, 2.05, 0.04), Vector3(-0.6, 1.02, z + 0.01), Color(0.07, 0.05, 0.05))
	KartModel._box(self, Vector3(2.9, 0.62, 0.08), Vector3(-0.6, 2.86, z + 0.2), KartModel.CREAM)
	# what wouldn't fit: a spare wing, wheels, and a windsock on the bow
	var wing := KartModel._box(self, Vector3(1.0, 3.6, 0.1), Vector3(2.35, 1.62, z - 0.05), Color("9c3b2c"))
	wing.rotation = Vector3(-0.42, 0, 0.16)
	var stripe := KartModel._box(self, Vector3(1.02, 0.35, 0.12), Vector3(2.12, 2.7, z - 0.52), KartModel.CREAM)
	stripe.rotation = wing.rotation
	for w: Array in [[-3.0, 0.12, 0.45, 0.0], [-3.05, 0.36, 0.42, 0.0], [-2.95, 0.60, 0.36, 0.0], [-3.75, 0.42, 0.42, 1.2]]:
		var tyre := KartModel._drum(self, w[2], 0.22, Vector3(w[0], w[1], z - 0.1), KartModel.DARK)
		tyre.rotation.x = w[3]
		var hub := KartModel._drum(self, float(w[2]) * 0.45, 0.24, Vector3(w[0], w[1], z - 0.1), KartModel.CREAM)
		hub.rotation.x = w[3]
	var frame := KartModel._drum(self, 0.42, 0.14, WINDOW, KartModel.CREAM)   # a round window, over the wheels
	frame.rotation.x = PI * 0.5 - 0.42
	KartModel._drum(self, 0.06, 5.4, Vector3(4.6, 2.7, 0.6), KartModel.WOOD)
	for i in 4:
		var ring := KartModel._drum(self, 0.26 - i * 0.045, 0.45, Vector3(4.85 + i * 0.42, 5.2 - i * i * 0.05, 0.6), Color("9c3b2c") if i % 2 == 0 else KartModel.CREAM)
		ring.rotation.z = PI * 0.5 - i * 0.12
	KartModel._melt(self)
	(get_child(-1) as MeshInstance3D).visibility_range_end = 160.0
	_open = _doors(1.62, z + 0.38, 0.9)
	_shut = _doors(0.58, z + 0.08, 0.0)
	_shut.visible = false
	var pane := KartModel._drum(self, 0.32, 0.16, WINDOW, Color("3d5a5e"))
	pane.rotation.x = PI * 0.5 - 0.42
	pane.visibility_range_end = 160.0
	_pane = pane.material_override.duplicate()
	pane.material_override = _pane
	for turn: float in [0.0, PI * 0.5]:
		var bar := KartModel._box(pane, Vector3(0.05, 0.02, 0.62), Vector3(0, 0.085, 0), KartModel.CREAM)
		bar.rotation.y = turn
	var l := Label3D.new()
	l.text = words
	l.font_size = 72
	l.pixel_size = 0.0058
	l.outline_size = 0
	l.modulate = Color("5b2a20")
	l.position = Vector3(-0.6, 2.86, z + 0.25)
	UIStyle.paint_sign(l, "shop")
	add_child(l)


## Both of them, `off` from the middle of the doorway and swung round by `turn`.
func _doors(off: float, z: float, turn: float) -> Node3D:
	var both := Node3D.new()
	add_child(both)
	for side: float in [-1.0, 1.0]:
		var door := KartModel._box(both, Vector3(1.15, 2.05, 0.08), Vector3(-0.6 + side * off, 1.02, z), Color("9c3b2c"))
		door.rotation.y = side * -turn
		var bar := KartModel._box(both, Vector3(1.0, 0.14, 0.1), Vector3(-0.6 + side * off, 1.02, z + 0.02), KartModel.CREAM)
		bar.rotation = Vector3(0, side * -turn, side * 0.9)
	KartModel._melt(both)
	(both.get_child(-1) as MeshInstance3D).visibility_range_end = 160.0
	return both


## A spot on the hull: `t` 0 at the stern to 1 at the bow, `round_` 0 at one edge, over the keel, to 1 at the other. The edge on the
## door's side is +z.
static func _side(t: float, round_: float, out: float) -> Vector3:
	var a := PI * round_
	var wide := WIDE * 0.5 * sqrt(maxf(1.0 - pow(t, 3.0), 0.0)) * lerpf(0.84, 1.0, minf(t * 3.0, 1.0))
	var high := TALL * (1.0 - 0.22 * pow(t, 3.0))
	return Vector3(lerpf(-LONG * 0.5, LONG * 0.5, t), (high + out) * pow(sin(a), 0.72), cos(a) * (wide + out))
