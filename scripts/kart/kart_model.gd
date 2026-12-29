class_name KartModel
extends Node3D
## A kart, made by script, with whoever drives it sat in it: the plain red one (THE-336), or any mix of the garage's parts
## (THE-361, `build`). A part is a small function that hangs plain pieces on `_body`; `_melt` then makes them one mesh, so a
## built kart costs no more to draw than the red one, but for the silly thing's moving half.
## The node's origin is the ground under the middle of the kart; +z is forwards.

const RED := Color(0.80, 0.20, 0.16)
const CREAM := Color(0.95, 0.88, 0.72)
const DARK := Color(0.16, 0.15, 0.17)
const WOOD := Color(0.42, 0.29, 0.18)
const PALE_WOOD := Color(0.72, 0.55, 0.35)
const BRASS := Color(0.85, 0.64, 0.26)
const IRON := Color(0.38, 0.39, 0.42)
const ENAMEL := Color(0.95, 0.94, 0.90)
const BOOT := Color(0.40, 0.25, 0.16)
const WHEEL := 0.2

signal rang(hard: float)      ## the ship's bell, on every bump

## Set before it is in the tree: the kart's colour, and who drives it. {} is Pip; otherwise {creature, skin, height, hue}.
var colour := RED
var build := {}               ## what it is made of (KartParts); {} is the red kart, in `colour`
var driver := {}
var hat := ""                 ## the rider's: "tall", "lampshade" or none
var voice := {"pitch": 1.0, "wave": null}   ## how its exhaust sounds
var bell: AudioStreamWAV
var pip: KartPip
var rider: KitCreature
var _whirl := 0.0
var _hat: Node3D
var _hat_now := ""
var _hat_in := 0.0            # seconds until it puts its own back on
var _settled := 0             # frames sat down, so the head is where it will be
var _body := Node3D.new()     # leans; the wheels and shadow don't
var _front: Array[Node3D] = []
var _drums: Array[MeshInstance3D] = []
var _wheel: Node3D
var _shadow: MeshInstance3D
var _spin := 0.0
var _lean := 0.0
var _squash := 0.0
var _t := 0.0
var _top: Node3D              # the part of the silly thing that moves
var _lamp: StandardMaterial3D
var _swing := Vector2.ZERO    # radians to the side and forward
var _swing_v := Vector2.ZERO
var _jump := 0.0
var _jump_v := 0.0
var _glow := 0.0
var _boost_was := 0.0
var _speed_was := 0.0


func _ready() -> void:
	add_child(_body)
	if build.has("colour"):
		colour = KartParts.colour(build)
	voice = KartParts.voice(_part("exhaust"))
	match _part("body"):
		"bathtub": _bathtub()
		"boat": _boat()
		_: _red_kart()
	_seat_hole()
	# the engine is a keg, which is where a fart would go
	var keg := _drum(_body, 0.17, 0.42, Vector3(0, 0.42, -0.58), CREAM if driver.is_empty() else colour)
	keg.rotation.z = PI / 2.0
	var column := _drum(_body, 0.02, 0.36, Vector3(0, 0.52, 0.42), DARK)
	column.rotation.x = -0.95
	_wheel = Node3D.new()
	_wheel.position = Vector3(0, 0.62, 0.28)
	_wheel.rotation.x = -0.95
	_body.add_child(_wheel)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.1
	torus.outer_radius = 0.14
	torus.rings = 16
	torus.ring_segments = 6
	ring.mesh = torus
	ring.material_override = paint(DARK)
	_wheel.add_child(ring)
	for at: Vector3 in [Vector3(-0.46, WHEEL, 0.55), Vector3(0.46, WHEEL, 0.55), Vector3(-0.48, WHEEL, -0.5), Vector3(0.48, WHEEL, -0.5)]:
		var hub := Node3D.new()
		hub.position = at
		add_child(hub)
		var drum := _tyre(hub, _part("wheels"))
		drum.rotation.z = PI / 2.0
		_melt(drum)
		_drums.append(drum)
		if at.z > 0.0:
			_front.append(hub)
	match _part("exhaust"):
		"teapot": _teapot()
		"tuba": _tuba()
		_: _pipe()
	_silly_thing(_part("top"))
	_melt(_body)
	if driver.is_empty():
		pip = KartPip.new()
		pip.position = Vector3(0, 0.3, -0.12)
		_body.add_child(pip)
	else:
		rider = KitCreature.new()
		rider.creature = driver["creature"]
		rider.skin = driver.get("skin", "")
		rider.height = driver.get("height", 1.0)
		rider.hue_turn = driver.get("hue", 0.0)
		rider.action = "sit"
		rider.walking = true
		rider.position = Vector3(0, driver.get("seat", 0.3), driver.get("back", -0.12))
		_body.add_child(rider)
		_hat_now = hat
	_shadow = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.7, 2.2)
	_shadow.mesh = plane
	_shadow.material_override = _blob()
	_shadow.position.y = 0.04
	add_child(_shadow)


func _part(kind: String) -> String:
	return build.get(kind, KartParts.RED[kind])


# --- The bodies ---------------------------------------------------------------------------------------------------------------------------

func _red_kart() -> void:
	_box(_body, Vector3(0.62, 0.12, 1.35), Vector3(0, 0.2, 0.05), colour)
	_box(_body, Vector3(0.5, 0.16, 0.42), Vector3(0, 0.32, 0.6), colour)
	_box(_body, Vector3(0.56, 0.05, 0.5), Vector3(0, 0.42, 0.62), CREAM)
	_box(_body, Vector3(0.96, 0.1, 0.12), Vector3(0, 0.2, 0.86), CREAM)
	_box(_body, Vector3(0.96, 0.1, 0.12), Vector3(0, 0.22, -0.72), CREAM if driver.is_empty() else colour)
	for side: float in [-1.0, 1.0]:
		_box(_body, Vector3(0.1, 0.16, 0.7), Vector3(side * 0.38, 0.24, 0.0), CREAM)
	_box(_body, Vector3(0.5, 0.5, 0.1), Vector3(0, 0.5, -0.38), DARK)


## Roll-topped, on its axles, with the taps at his toes and the plug still on its chain.
func _bathtub() -> void:
	_axles()
	var out: Array[PackedVector3Array] = []
	for r: Array in [[0.15, 0.24, 0.52], [0.19, 0.31, 0.62], [0.3, 0.36, 0.70], [0.5, 0.40, 0.76], [0.58, 0.42, 0.79]]:
		out.append(_oval(r[0], r[1], r[2], 0.12))
	_loft(_body, out, colour)
	var rim: Array[PackedVector3Array] = []
	for r: Array in [[0.57, 0.42, 0.79], [0.565, 0.47, 0.84], [0.60, 0.485, 0.855], [0.63, 0.46, 0.83], [0.62, 0.41, 0.78], [0.57, 0.38, 0.75]]:
		rim.append(_oval(r[0], r[1], r[2], 0.12))
	_loft(_body, rim, ENAMEL)
	var within: Array[PackedVector3Array] = []
	for r: Array in [[0.58, 0.385, 0.755], [0.36, 0.34, 0.68], [0.27, 0.27, 0.58], [0.26, 0.01, 0.01]]:
		within.append(_oval(r[0], r[1], r[2], 0.12))
	_loft(_body, within, ENAMEL)
	for side: float in [-1.0, 1.0]:
		_drum(_body, 0.025, 0.16, Vector3(side * 0.12, 0.7, 0.86), BRASS)
		_box(_body, Vector3(0.11, 0.025, 0.025), Vector3(side * 0.12, 0.79, 0.86), BRASS)
		_box(_body, Vector3(0.025, 0.025, 0.11), Vector3(side * 0.12, 0.79, 0.86), BRASS)
	var spout := _drum(_body, 0.03, 0.2, Vector3(0, 0.7, 0.82), BRASS)
	spout.rotation.x = 1.1
	for i in 5:   # the chain, over the side, and the plug on the end of it
		_box(_body, Vector3(0.02, 0.045, 0.02), Vector3(0.475 + 0.006 * i, 0.55 - i * 0.055, 0.42), BRASS)
	_drum(_body, 0.05, 0.05, Vector3(0.5, 0.26, 0.42), DARK)


## A clinker rowing boat, sharp at the front and square at the back.
func _boat() -> void:
	_axles()
	const FROM := -0.72
	const TO := 1.02
	var strakes := 4
	for k in strakes:   # each plank laps over the one below
		for inside: bool in [false, true]:
			var rows: Array[PackedVector3Array] = []
			for edge in 2:
				var up := float(k + edge) / strakes
				var row := PackedVector3Array()
				for side: float in [-1.0, 1.0]:
					for i in 11:
						var t := i / 10.0 if side < 0.0 else 1.0 - i / 10.0
						row.append(_plank(t, up, side, FROM, TO, (0.0 if edge == 1 else 0.022) - (0.03 if inside else 0.0)))
				rows.append(row)
			if inside:
				rows.reverse()
			_loft(_body, rows, PALE_WOOD if inside else colour if k != 2 else colour.lightened(0.55), false)
	for side: float in [-1.0, 1.0]:   # the top rail
		for i in 10:
			var a := _plank(i / 10.0, 1.0, side, FROM, TO, 0.0)
			var b := _plank((i + 1) / 10.0, 1.0, side, FROM, TO, 0.0)
			var rail := _box(_body, Vector3(0.05, 0.045, a.distance_to(b) + 0.02), (a + b) * 0.5, CREAM)
			rail.basis = Basis.looking_at(b - a, Vector3.UP)
	_box(_body, Vector3(0.68, 0.36, 0.05), Vector3(0, 0.38, FROM), CREAM)   # the flat stern
	_box(_body, Vector3(0.54, 0.05, 1.05), Vector3(0, 0.24, -0.15), PALE_WOOD)
	_box(_body, Vector3(0.64, 0.05, 0.16), Vector3(0, 0.47, 0.55), PALE_WOOD)
	_box(_body, Vector3(0.06, 0.24, 0.06), Vector3(0, 0.62, TO + 0.01), CREAM)


## A spot on the boat's side: `t` 0 at the stern to 1 at the bow, `up` 0 at the keel to 1 at the rail.
static func _plank(t: float, up: float, side: float, from: float, to: float, out: float) -> Vector3:
	var wide := 0.42 * sqrt(maxf(1.0 - pow(t, 3.2), 0.0)) * lerpf(0.82, 1.0, minf(t * 3.0, 1.0))
	var round_ := lerpf(0.55, 1.0, sin(up * PI * 0.5))
	var low := 0.16 + 0.10 * t * t
	var high := 0.52 + 0.14 * t * t
	return Vector3(side * maxf(wide * round_ + out, 0.0), lerpf(low, high, up), lerpf(from, to, t))


func _axles() -> void:
	for z: float in [0.55, -0.5]:
		_box(_body, Vector3(0.86, 0.06, 0.08), Vector3(0, WHEEL, z), DARK)
	_box(_body, Vector3(0.12, 0.06, 1.05), Vector3(0, WHEEL - 0.03, 0.02), DARK)


## In every seat, so that Pip can feed the engine: a wooden ring round a hole, with a pipe under it that runs back to the keg.
func _seat_hole() -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.085
	ring.outer_radius = 0.17
	ring.rings = 18
	ring.ring_segments = 6
	_hang(_body, ring, Vector3(0, 0.275, -0.12), PALE_WOOD)
	_drum(_body, 0.09, 0.015, Vector3(0, 0.272, -0.12), Color(0.03, 0.03, 0.04))
	var feed := _drum(_body, 0.045, 0.46, Vector3(0, 0.17, -0.36), BRASS)
	feed.rotation.x = PI / 2.0
	_drum(_body, 0.045, 0.24, Vector3(0, 0.28, -0.6), BRASS)


# --- The wheels ---------------------------------------------------------------------------------------------------------------------------

func _tyre(hub: Node3D, which: String) -> MeshInstance3D:
	match which:
		"mangle":   # a length of wooden roller, banded, with an iron pin through it
			var roller := _drum(hub, WHEEL, 0.32, Vector3.ZERO, PALE_WOOD)
			for x: float in [-0.13, 0.0, 0.13]:
				_drum(roller, WHEEL + 0.006, 0.03, Vector3(0, x, 0), WOOD)
			_drum(roller, 0.045, 0.40, Vector3.ZERO, DARK)
			_box(roller, Vector3(0.24, 0.335, 0.05), Vector3.ZERO, WOOD)
			return roller
		"pulleys":   # two cheeks and a groove
			var core := _drum(hub, WHEEL * 0.68, 0.14, Vector3.ZERO, Color("cbb58c"))
			for x: float in [-0.075, 0.075]:
				_drum(core, WHEEL, 0.05, Vector3(0, x, 0), WOOD)
				_drum(core, WHEEL * 0.72, 0.056, Vector3(0, x, 0), PALE_WOOD)
			_drum(core, 0.06, 0.23, Vector3.ZERO, BRASS)
			_box(core, Vector3(0.26, 0.212, 0.05), Vector3.ZERO, WOOD)
			return core
	var drum := _drum(hub, WHEEL, 0.2, Vector3.ZERO, DARK)
	_box(drum, Vector3(0.09, 0.21, 0.09), Vector3.ZERO, CREAM)
	return drum


# --- The exhausts, which join on under the engine ---------------------------------------------------------------------------------------------

func _pipe() -> void:
	var pipe := _drum(_body, 0.045, 0.34, Vector3(0.0, 0.27, -0.82), IRON)
	pipe.rotation.x = PI / 2.0 - 0.15
	var end := _drum(_body, 0.06, 0.05, Vector3(0.0, 0.296, -0.985), IRON)
	end.rotation.x = PI / 2.0 - 0.15


func _teapot() -> void:
	const GLAZE := Color("7fb5ad")
	var mid := Vector3(0, 0.44, -0.93)
	_box(_body, Vector3(0.12, 0.05, 0.3), Vector3(0, 0.25, -0.84), IRON)
	var pot: Array[PackedVector3Array] = []
	for r: Array in [[-0.16, 0.10], [-0.14, 0.15], [-0.06, 0.205], [0.03, 0.215], [0.10, 0.18], [0.15, 0.11]]:
		pot.append(_ring(mid + Vector3.UP * float(r[0]), Vector3.UP, Vector3.RIGHT, r[1]))
	_loft(_body, pot, GLAZE)
	_drum(_body, 0.125, 0.03, mid + Vector3(0, 0.155, 0), CREAM)
	_drum(_body, 0.075, 0.05, mid + Vector3(0, 0.185, 0), GLAZE)
	_ball(_body, 0.035, mid + Vector3(0, 0.235, 0), CREAM)
	# its spout points backwards, which is the way the fart goes
	var spout := PackedVector3Array([mid + Vector3(0, -0.04, -0.17), mid + Vector3(0, 0.0, -0.30), mid + Vector3(0, 0.10, -0.36), mid + Vector3(0, 0.17, -0.43)])
	_tube(_body, spout, PackedFloat32Array([0.065, 0.05, 0.036, 0.042]), GLAZE)
	var handle := PackedVector3Array()
	for i in 9:
		var a := PI * i / 8.0
		handle.append(mid + Vector3(0.19 + sin(a) * 0.13, cos(a) * 0.11, 0.0))
	_tube(_body, handle, PackedFloat32Array([0.022]), CREAM)


func _tuba() -> void:
	# once round, up the side, and out of a great bell pointing back and up
	var mid := Vector3(-0.05, 0.42, -0.88)
	var way := PackedVector3Array([Vector3(0, 0.27, -0.66)])
	for i in 17:
		var a := -PI * 0.5 + TAU * 1.05 * i / 16.0
		way.append(mid + Vector3(cos(a) * 0.19, sin(a) * 0.19, -0.09 * i / 16.0))
	way.append(mid + Vector3(0.12, 0.02, -0.12))
	way.append(mid + Vector3(0.17, 0.22, -0.16))
	_tube(_body, way, PackedFloat32Array([0.035, 0.036, 0.038, 0.04, 0.042, 0.044, 0.046, 0.048, 0.05, 0.052, 0.054, 0.056, 0.058, 0.06, 0.062, 0.064, 0.066, 0.068, 0.07, 0.075]), BRASS)
	var up := Vector3(0.12, 0.8, -0.58).normalized()
	var foot: Vector3 = way[-1]
	var out: Array[PackedVector3Array] = []
	var within: Array[PackedVector3Array] = []
	for r: Array in [[0.0, 0.075], [0.10, 0.095], [0.19, 0.13], [0.25, 0.19], [0.28, 0.27]]:
		out.append(_ring(foot + up * float(r[0]), up, Vector3.RIGHT, r[1]))
		within.append(_ring(foot + up * (float(r[0]) + 0.004), up, Vector3.RIGHT, float(r[1]) - 0.004))
	within.reverse()
	_loft(_body, out, BRASS)
	_loft(_body, within, BRASS.darkened(0.35))
	for i in 3:   # the valves
		_drum(_body, 0.022, 0.16, mid + Vector3(-0.05 + i * 0.05, 0.02, 0.06), CREAM)


# --- The silly things: they never touch the driving ---------------------------------------------------------------------------------------------

## The still part goes in with the body; what moves is `_top`.
func _silly_thing(which: String) -> void:
	if which == "none":
		return
	var foot := Vector3(0.36, 0.25, -0.66)
	_box(_body, Vector3(0.12, 0.12, 0.12), foot, DARK)
	_top = Node3D.new()
	_body.add_child(_top)
	match which:
		"rod":
			var tip := foot + Vector3(0.42, 1.2, -0.85)
			_tube(_body, PackedVector3Array([foot, foot + Vector3(0.12, 0.5, -0.24), foot + Vector3(0.25, 0.92, -0.52), tip]), PackedFloat32Array([0.024, 0.02, 0.015, 0.009]), WOOD)
			_drum(_body, 0.05, 0.05, foot + Vector3(0.10, 0.3, -0.13), BRASS).rotation.z = PI / 2.0
			_top.position = tip
			_box(_top, Vector3(0.008, 0.5, 0.008), Vector3(0, -0.25, 0), CREAM)
			var boot: Array[PackedVector3Array] = []
			for r: Array in [[-0.48, 0.075], [-0.56, 0.07], [-0.66, 0.066], [-0.73, 0.075]]:
				boot.append(_ring(Vector3(0, r[0], 0), Vector3.DOWN, Vector3.RIGHT, r[1]))
			boot.reverse()
			_loft(_top, boot, BOOT)
			_drum(_top, 0.08, 0.04, Vector3(0, -0.485, 0), BOOT.lightened(0.25))
			_box(_top, Vector3(0.13, 0.09, 0.2), Vector3(0, -0.70, 0.09), BOOT)
			_box(_top, Vector3(0.145, 0.03, 0.29), Vector3(0, -0.755, 0.05), DARK)
		"bell":
			bell = KartParts.bell()
			_drum(_body, 0.025, 0.95, foot + Vector3(0, 0.47, 0), WOOD)
			_box(_body, Vector3(0.05, 0.04, 0.34), foot + Vector3(0, 0.94, -0.12), WOOD)
			_top.position = foot + Vector3(0, 0.92, -0.2)
			var side: Array[PackedVector3Array] = []
			for r: Array in [[-0.27, 0.16], [-0.24, 0.135], [-0.16, 0.105], [-0.08, 0.09], [-0.04, 0.06], [-0.03, 0.01]]:
				side.append(_ring(Vector3(0, r[0], 0), Vector3.UP, Vector3.RIGHT, r[1]))
			_loft(_top, side, BRASS)
			_drum(_top, 0.150, 0.012, Vector3(0, -0.262, 0), DARK)
			_ball(_top, 0.035, Vector3(0, -0.29, 0), IRON)
			_drum(_top, 0.012, 0.05, Vector3(0, -0.015, 0), IRON)
		"hat":
			_drum(_body, 0.025, 0.85, foot + Vector3(0, 0.42, 0), WOOD)
			_ball(_body, 0.07, foot + Vector3(0, 0.88, 0), PALE_WOOD)
			_top.position = foot + Vector3(0, 0.86, 0)
			_hat_shape(_top, "tall")
			_top.scale = Vector3.ONE * 0.8
		"lampshade":
			_drum(_body, 0.022, 0.95, foot + Vector3(0, 0.47, 0), BRASS)
			_drum(_body, 0.09, 0.03, foot + Vector3(0, 0.07, 0), BRASS)
			_top.position = foot + Vector3(0, 0.98, 0)
			_ball(_top, 0.07, Vector3(0, 0.02, 0), CREAM)
			_hat_shape(_top, "lampshade")
			_top.scale = Vector3.ONE * 0.85
	if which == "rod" or which == "bell":   # the hats are one mesh already
		_melt(_top)
	if which == "lampshade":
		_lamp = (_top.get_child(0) as MeshInstance3D).material_override as StandardMaterial3D
		_lamp.emission = Color(1.0, 0.72, 0.28)
		_lamp.emission_energy_multiplier = 0.0


## Each does its one thing: the boot swings, the bell sways, the hat jumps on a boost, the lampshade lights up in a drift.
func _play_top(body: KartBody, steer: float, delta: float) -> void:
	if _top == null or delta <= 0.0:
		return
	delta = minf(delta, 0.05)
	match _part("top"):
		"rod", "bell":
			var push := Vector2(-steer * absf(body.speed) * (3.4 if body.drift != 0 else 1.7), (_speed_was - body.speed) / delta * 0.5 - body.speed * 0.5)
			push += Vector2(sin(_t * 9.0), cos(_t * 7.3)) * absf(body.speed) * 0.25
			var soft := 1.0 if _part("top") == "rod" else 0.45
			_swing_v += (push * soft - _swing * (26.0 if soft == 1.0 else 60.0) - _swing_v * 2.2) * delta
			_swing = (_swing + _swing_v * delta).limit_length(1.25)
			_top.rotation = Vector3(-_swing.y, 0, _swing.x)
		"hat":
			if body.boost > 0.0 and _boost_was <= 0.0:
				_jump_v = 5.2
			_jump_v -= 15.0 * delta
			_jump += _jump_v * delta
			if _jump <= 0.0:
				_jump = 0.0
				_jump_v = -_jump_v * 0.35 if _jump_v < -1.2 else 0.0
			_top.position.y = 1.11 + _jump
			_top.rotation = Vector3(sin(_t * 13.0) * minf(_jump, 0.4), _jump * 5.0, _jump * 0.5)
		"lampshade":
			_glow = move_toward(_glow, 1.0 if body.drift != 0 else 0.0, delta * (9.0 if body.drift != 0 else 2.5))
			_lamp.emission_enabled = _glow > 0.0
			_lamp.emission_energy_multiplier = 1.5 * _glow
			_top.rotation.z = _lean * 0.8
	_boost_was = body.boost
	_speed_was = body.speed


# --- Shapes made of rings -------------------------------------------------------------------------------------------------------------------------

static func _oval(y: float, half_x: float, half_z: float, z: float) -> PackedVector3Array:
	var row := PackedVector3Array()
	for i in 21:
		var a := TAU * (i % 20) / 20.0
		row.append(Vector3(cos(a) * half_x, y, z - sin(a) * half_z))
	return row


static func _ring(mid: Vector3, up: Vector3, across: Vector3, r: float, parts := 14) -> PackedVector3Array:
	var x := (across - up * across.dot(up)).normalized()
	var z := x.cross(up)
	var row := PackedVector3Array()
	for i in parts + 1:
		var a := TAU * (i % parts) / parts
		row.append(mid + (x * cos(a) - z * sin(a)) * r)
	return row


## A skin over rows of spots, each as long as the last, seen from outside when the rows go up and each runs anticlockwise from above.
static func _loft(parent: Node3D, rows: Array[PackedVector3Array], tint: Color, smooth := true) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0 if smooth else -1)
	for j in rows.size() - 1:
		for i in rows[j].size() - 1:
			var a := rows[j][i]
			var b := rows[j][i + 1]
			var c := rows[j + 1][i + 1]
			var d := rows[j + 1][i]
			for tri: Array in [[a, c, b], [a, d, c]]:
				if ((tri[1] - tri[0]) as Vector3).cross(tri[2] - tri[0]).length_squared() < 1e-12:
					continue
				for p: Vector3 in tri:
					st.add_vertex(p)
	st.generate_normals()
	st.index()
	return _hang(parent, st.commit(), Vector3.ZERO, tint)


## A pipe through `way`; the last of `radii` goes on to the end.
static func _tube(parent: Node3D, way: PackedVector3Array, radii: PackedFloat32Array, tint: Color) -> void:
	var rows: Array[PackedVector3Array] = []
	var across := Vector3.RIGHT if absf((way[1] - way[0]).normalized().x) < 0.9 else Vector3.BACK
	for i in way.size():
		var on := (way[mini(i + 1, way.size() - 1)] - way[maxi(i - 1, 0)]).normalized()
		across = (across - on * across.dot(on)).normalized()
		rows.append(_ring(way[i], on, across, radii[mini(i, radii.size() - 1)], 8))
	_loft(parent, rows, tint)


static func _ball(parent: Node3D, r: float, at: Vector3, tint: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mesh.radial_segments = 10
	mesh.rings = 5
	return _hang(parent, mesh, at, tint)


## A small swallow-tailed pennant at the back corner, in the colour of the side it races for.
func fly(team: Color) -> void:
	var at := Node3D.new()
	at.position = Vector3(-0.4, 0.25, -0.7)
	_body.add_child(at)
	_box(at, Vector3(0.03, 0.95, 0.03), Vector3(0, 0.47, 0), DARK)
	for i in 3:
		_box(at, Vector3(0.02, 0.24 - i * 0.05, 0.13), Vector3(0, 0.82, -0.075 - i * 0.13), team if i != 1 else team.lightened(0.2))
	_melt(at)


## Into this hat, and after `secs` back into its own, with a hop.
func change_hat(into: String, secs: float) -> void:
	_wear(into)
	_hat_in = secs


func _wear(which: String) -> void:
	_hat_now = which
	if _hat != null:
		_hat.queue_free()
		_hat = null


## On top of the head as it is held now, upright, and moving with it from then on.
func _put_on() -> void:
	var skel := rider._skeleton
	if skel == null:
		return
	var bone := skel.find_bone("Head")
	var top := skel.find_bone("head_end")
	if bone < 0:
		_hat_now = ""
		return
	var on := BoneAttachment3D.new()
	on.bone_name = "Head"
	skel.add_child(on)
	on.transform = skel.get_bone_global_pose(bone)
	_hat = on
	var shape := Node3D.new()
	on.add_child(shape)
	_hat_shape(shape, _hat_now)
	var crown := skel.global_transform * skel.get_bone_global_pose(top if top >= 0 else bone).origin
	shape.global_transform = Transform3D(global_transform.basis.orthonormalized(), crown + Vector3.UP * float(driver.get("hat_up", 0.0)))


static func _hat_shape(parent: Node3D, which: String) -> void:
	var pieces: Array = []   # [bottom radius, top radius, height, middle, colour]
	if which == "tall":
		pieces = [[0.25, 0.25, 0.03, 0.0, Color("d9a520")], [0.15, 0.17, 0.62, 0.32, Color("d9a520")], [0.156, 0.158, 0.07, 0.06, Color("5b3a1c")]]
	else:
		pieces = [[0.31, 0.15, 0.3, 0.1, Color("24479c")], [0.32, 0.31, 0.035, -0.05, Color("e8d9a8")], [0.155, 0.15, 0.03, 0.25, Color("e8d9a8")]]
	for p: Array in pieces:
		var mesh := CylinderMesh.new()
		mesh.bottom_radius = p[0]
		mesh.top_radius = p[1]
		mesh.height = p[2]
		mesh.radial_segments = 14
		mesh.rings = 1
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.position.y = p[3]
		mi.material_override = paint(p[4])
		parent.add_child(mi)
	_melt(parent)


## Every plain piece straight under `parent`, and `parent` itself if it is one, made into one mesh that keeps their
## colours: four karts in boxes were 300 draw calls.
static func _melt(parent: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pieces: Array[MeshInstance3D] = []
	for c in parent.get_children():
		if c is MeshInstance3D:
			pieces.append(c)
	if parent is MeshInstance3D:
		pieces.append(parent)
	for mi in pieces:
		var at := mi.transform if mi != parent else Transform3D.IDENTITY
		var a := mi.mesh.surface_get_arrays(0)
		st.set_color((mi.material_override as StandardMaterial3D).albedo_color)
		for i: int in a[Mesh.ARRAY_INDEX]:
			st.set_normal((at.basis * (a[Mesh.ARRAY_NORMAL][i] as Vector3)).normalized())
			st.add_vertex(at * (a[Mesh.ARRAY_VERTEX][i] as Vector3))
		if mi != parent:
			mi.free()
	var whole := parent as MeshInstance3D
	if whole == null:
		whole = MeshInstance3D.new()
		parent.add_child(whole)
	whole.mesh = st.commit()
	var m := paint(Color.WHITE)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	whole.material_override = m


static func paint(colour: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = 0.75
	return m


static func _blob() -> StandardMaterial3D:
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.42), Color(0, 0, 0, 0.0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = ramp
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = tex
	return m


static func _box(parent: Node3D, size: Vector3, at: Vector3, colour: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _hang(parent, mesh, at, colour)


static func _drum(parent: Node3D, radius: float, tall: float, at: Vector3, colour: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = tall
	mesh.radial_segments = 14
	mesh.rings = 1
	return _hang(parent, mesh, at, colour)


static func _hang(parent: Node3D, mesh: Mesh, at: Vector3, colour: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = paint(colour)
	mi.position = at
	parent.add_child(mi)
	return mi


func thump(hard: float) -> void:
	_squash = maxf(_squash, hard)
	if bell != null:
		_swing_v += Vector2(4.0, 5.0) * hard
		rang.emit(hard)


## Stands the kart where `body` says. `floor_y` is the ground under it, `tilt` the road's slope ahead (radians, + is up).
func follow(body: KartBody, steer: float, floor_y: float, tilt: float, delta: float) -> void:
	_t += delta
	position = Vector3(body.pos.x, body.y + body.lift(), body.pos.y)
	rotation = Vector3.ZERO
	_whirl = TAU * 2.0 * ease(body.spinning / KartBody.SPIN_SECONDS, 1.6) if body.spinning > 0.0 else 0.0
	rotate_object_local(Vector3.UP, body.heading + _whirl)
	rotate_object_local(Vector3.RIGHT, -tilt)
	# a held line leans the one way however the stick is pushed, only more or less
	if body.holds_line and body.drift != 0:
		steer = body.drift * lerpf(0.3, 1.0, (steer * body.drift + 1.0) * 0.5)
	_lean = lerpf(_lean, -steer * clampf(absf(body.speed) / KartBody.TOP, 0.0, 1.0) * (0.16 if body.drift != 0 else 0.07), 1.0 - exp(-9.0 * delta))
	_squash = maxf(_squash - delta * 4.0, 0.0)
	_body.rotation.z = _lean
	_body.rotation.x = -0.09 * clampf(body.boost * 2.0, 0.0, 1.0)
	_body.position.y = 0.012 * sin(_t * 41.0) - 0.07 * _squash * sin(_squash * PI)
	_spin = wrapf(_spin + body.speed * delta / WHEEL, 0.0, TAU)
	for d in _drums:
		d.basis = Basis(Vector3.RIGHT, _spin) * Basis(Vector3.BACK, PI / 2.0)
	for f in _front:
		f.rotation.y = lerp_angle(f.rotation.y, -steer * 0.5 if body.drift == 0 else body.drift * 0.35, 1.0 - exp(-14.0 * delta))
	_wheel.rotation.z = steer * 0.9
	_play_top(body, steer, delta)
	_shadow.position.y = floor_y - position.y + 0.04
	if pip != null:
		pip.sit(delta, steer, body)
	elif rider != null:
		rider.rotation.z = _lean * 1.4
		_settled += 1
		if _hat_in > 0.0:
			_hat_in -= delta
			if _hat_in <= 0.0:
				_wear(hat)
				thump(0.6)
		if _hat == null and _hat_now != "" and _settled > 8:
			_put_on()
