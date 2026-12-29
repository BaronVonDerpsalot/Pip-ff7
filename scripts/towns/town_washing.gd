class_name TownWashing
extends RefCounted
## The washing's give (THE-396): what hangs low enough for Pip to walk into rides up over him, slides off his back and swings till it settles.
## Every cloth is a pendulum on its rope, worked out here only while it is moving; the shader (TownDressing's copy of cloth.gdshader) bends the
## card to it. A cloth's place in its MultiMesh carries the numbers: custom.a is the angle, colour.a where along it he is, 0 to 1, and custom.b
## how much the wind moves it, which goes down while it lies on him: a gust would blow it through him.
## Nothing here stops him: it is cloth.

signal brushed(at: Vector3, how: float)   ## he has walked into one that hung still. `how`: his speed, metres a second

const TALL := 1.12           ## his head, over his feet
const ROUND := 0.34          ## half his width, ears not counted
const PULL := 9.8 * 1.35     ## a cloth's weight sits above its foot, so it swings quicker than a ball on a string
const DRAG := 1.5
const QUICKEST := 9.0        ## radians a second that he can push one
const MOST := 1.35
const CALM := 0.12           ## what is left of the wind in a cloth that lies on him
const GUST := 4.5            ## metres that a fart is felt

var lines: Array[Dictionary] = []   ## {box: AABB, cards: [{no, mm, i, top, across, face, wide, long, custom, colour, a, v, u, side}]}
var _moving := {}                   # its number -> card
var _count := 0
var _was := Vector3.INF


func add(mm: MultiMesh, buffer: PackedFloat32Array) -> void:
	var cards: Array[Dictionary] = []
	var box := AABB(Vector3(buffer[3], buffer[7], buffer[11]), Vector3.ZERO)
	for i in mm.instance_count:
		var t := _place(buffer, i * 20)
		var k := i * 20
		_count += 1
		var c := {"no": _count, "mm": mm, "i": i, "top": t.origin, "across": t.basis.x.normalized(), "face": t.basis.z.normalized(), "wide": t.basis.x.length(), "long": t.basis.y.length(),
				"colour": Color(buffer[k + 12], buffer[k + 13], buffer[k + 14]), "custom": Color(buffer[k + 16], buffer[k + 17], buffer[k + 18]), "a": 0.0, "v": 0.0, "u": 0.5, "side": 0.0, "lain": 0.0}
		cards.append(c)
		box = box.expand(t.origin - Vector3.UP * float(c["long"])).expand(t.origin - t.basis.x * 0.5).expand(t.origin + t.basis.x * 0.5)
	lines.append({"box": box.grow(ROUND + 0.1), "cards": cards})


## A thing on a peg of its own: `peg` turns about its own x, and `town` is what its place is told in. Nothing moves it while `peg` has the meta "stiff".
func add_peg(peg: Node3D, town: Node3D, wide: float, long: float) -> void:
	var t := town.global_transform.affine_inverse() * peg.global_transform
	_count += 1
	var c := {"no": _count, "peg": peg, "rest": peg.rotation.x, "top": t.origin, "across": t.basis.x.normalized(), "face": t.basis.z.normalized(), "wide": wide, "long": long,
			"a": 0.0, "v": 0.0, "u": 0.5, "side": 0.0, "lain": 0.0}
	lines.append({"box": AABB(t.origin - Vector3.UP * long, Vector3.UP * long).grow(ROUND + 0.1), "cards": [c]})


## The transform in a MultiMesh's buffer: three rows of four.
static func _place(b: PackedFloat32Array, k: int) -> Transform3D:
	return Transform3D(Vector3(b[k], b[k + 4], b[k + 8]), Vector3(b[k + 1], b[k + 5], b[k + 9]), Vector3(b[k + 2], b[k + 6], b[k + 10]), Vector3(b[k + 3], b[k + 7], b[k + 11]))


## `pip`: his feet, in the town's own metres.
func tick(delta: float, pip: Vector3) -> void:
	delta = minf(delta, 0.05)
	var went := pip - _was if _was.is_finite() and pip.distance_to(_was) < 2.0 else Vector3.ZERO
	_was = pip
	var body := AABB(pip - Vector3(0.05, 0, 0.05), Vector3(0.1, TALL, 0.1))
	for l in lines:
		if (l["box"] as AABB).intersects(body):
			for c: Dictionary in l["cards"]:
				if not _moving.has(c["no"]) and _push(c, pip) != 0.0:
					_moving[c["no"]] = c
					brushed.emit(c["top"] - Vector3.UP * float(c["long"]) * 0.8, went.length() / maxf(delta, 0.001))
	for c: Dictionary in _moving.values():
		_swing(c, _push(c, pip), delta)
		c["lain"] = move_toward(c["lain"], 1.0, delta * 5.0) if c["side"] != 0.0 else move_toward(c["lain"], 0.0, delta)
		if c.has("peg"):
			var peg: Node3D = c["peg"]
			if not is_instance_valid(peg) or peg.has_meta("stiff"):
				_moving.erase(c["no"])
			else:
				peg.rotation.x = float(c["rest"]) - float(c["a"])
			_settle(c)
			continue
		_settle(c)
		var mm: MultiMesh = c["mm"]
		var custom: Color = c["custom"]
		var colour: Color = c["colour"]
		mm.set_instance_custom_data(c["i"], Color(custom.r, custom.g, custom.b * lerpf(1.0, CALM, c["lain"]), c["a"]))
		mm.set_instance_color(c["i"], Color(colour.r, colour.g, colour.b, c["u"]))


## Hanging straight again, it needs no more thought.
func _settle(c: Dictionary) -> void:
	if absf(c["a"]) < 0.004 and absf(c["v"]) < 0.02 and c["side"] == 0.0 and c["lain"] == 0.0:
		c["a"] = 0.0
		c["v"] = 0.0
		_moving.erase(c["no"])


## The angle at which this one just clears him, 0 when he isn't touching it. The side he came from stays the side it lies on, till he is out of it:
## first it hangs down in front of him, and once he is too far on for that its foot lies on his head, till the back of his head is out from under it.
func _push(c: Dictionary, pip: Vector3) -> float:
	if c.has("peg") and (not is_instance_valid(c["peg"]) or (c["peg"] as Node3D).has_meta("stiff")):
		c["side"] = 0.0
		return 0.0
	var at := pip - (c["top"] as Vector3)
	var along := at.dot(c["across"])
	var long: float = c["long"]
	var down := maxf(0.2, -(at.y + TALL))
	var off := at.dot(c["face"])
	var side: float = c["side"] if c["side"] != 0.0 else (-1.0 if off > 0.0 else 1.0)
	var out := off * side + ROUND
	if absf(along) > float(c["wide"]) * 0.5 + ROUND * 0.7 or at.y > 0.0 or out <= 0.0 or down >= long or out - ROUND * 2.0 > sqrt(long * long - down * down):
		c["side"] = 0.0
		return 0.0
	c["side"] = side
	c["u"] = clampf(along / float(c["wide"]) + 0.5, 0.0, 1.0)
	return side * minf(atan2(out, down), acos(down / long))


func _swing(c: Dictionary, held: float, delta: float) -> void:
	var a: float = c["a"]
	var v: float = c["v"]
	v += (-PULL / maxf(float(c["long"]), 0.6) * sin(a) - DRAG * v) * delta
	var to := a + v * delta
	if held != 0.0 and to * signf(held) < absf(held):   # it lies on him
		to = move_toward(a, held, QUICKEST * delta)
		v = clampf((to - a) / delta, -QUICKEST, QUICKEST) * 0.6
	c["a"] = clampf(to, -MOST, MOST)
	c["v"] = v if absf(to) < MOST else 0.0


## A fart goes off at `at`: every cloth near by is blown away from it.
func gust(at: Vector3) -> void:
	for l in lines:
		if not (l["box"] as AABB).grow(GUST).has_point(at):
			continue
		for c: Dictionary in l["cards"]:
			var to := (c["top"] as Vector3) - Vector3.UP * float(c["long"]) * 0.6 - at
			var near := 1.0 - to.length() / GUST
			if near <= 0.0:
				continue
			var way := to.dot(c["face"])
			c["v"] = float(c["v"]) + (1.0 if way >= 0.0 else -1.0) * near * 5.5
			c["u"] = 0.5
			_moving[c["no"]] = c


## How many are on the move, for the checks.
func moving() -> int:
	return _moving.size()
