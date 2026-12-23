class_name WashingLane
extends Landmark
## Reed Row's landmark: four tall masts round Washing Lane with the whole row's washing strung between them, tier over
## tier, so you see it from the crossing and from each road in. Reed bundles, tubs and baskets stand round the edge.
## The district builder makes it with the square (dressed_shapes.gd, "washing_lane"), over the board's own two posts.

## Metres from the middle of the square, x east and z south. The masts stand clear of the three ways in.
const MASTS := {"nw": Vector2(-7.2, -7.0), "ne": Vector2(7.4, -7.0), "sw": Vector2(-6.0, 8.3), "se": Vector2(6.9, 7.9)}
const MAST_H := 8.6
## The board's own two posts, 6 m apart, with the low line you walk under.
const POSTS: Array[Vector2] = [Vector2(-2.41, -1.78), Vector2(2.41, 1.78)]
const POST_H := 3.0
## Each line: from, to, how high, how far it dips in the middle.
const LINES: Array[Array] = [
	["nw", "ne", 4.1, 0.35], ["nw", "ne", 6.1, 0.45], ["nw", "ne", 8.2, 0.55],
	["sw", "se", 4.1, 0.35], ["sw", "se", 6.1, 0.45], ["sw", "se", 8.2, 0.55],
	["nw", "sw", 5.0, 0.4], ["nw", "sw", 7.3, 0.5],
	["ne", "se", 5.4, 0.4],
]
## What hangs there: how wide and long, how much of the wind it takes, how often it turns up.
const KINDS := {
	What.SHEET: [Vector2(2.1, 1.6), 1.0, 5],
	What.STRIPES: [Vector2(1.5, 1.6), 1.0, 4],
	What.PATCHWORK: [Vector2(2.0, 1.6), 0.7, 3],
	What.SHIRT: [Vector2(1.45, 1.15), 1.1, 4],
	What.LONGJOHNS: [Vector2(0.9, 1.45), 1.1, 3],
	What.SOCK: [Vector2(0.45, 0.8), 1.4, 3],
}
const COLOURS: Array[Color] = [Color("fbf3df"), Color("fbf3df"), Color("5cc4a8"), Color("35a5ae"), Color("f4c04c"), Color("ee7f5c"), Color("b4da78"), Color("9ad4e4")]
const GAP := 0.14
const ROPE_BITS := 10

const BUNDLES: Array[Vector2] = [Vector2(8.9, -5.0), Vector2(9.9, -3.7), Vector2(-9.0, -4.7), Vector2(-7.9, 8.6), Vector2(8.9, 7.6), Vector2(5.6, 9.2)]
const TUBS: Array[Vector2] = [Vector2(6.3, -5.4), Vector2(-5.9, -5.3)]
const BASKETS: Array[Vector2] = [Vector2(5.4, 6.8), Vector2(-4.9, 6.9), Vector2(-3.4, -2.9)]


func solids() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for of: Array in [[MASTS.values(), 0.45], [BUNDLES, 0.75], [TUBS, 0.8], [BASKETS, 0.5]]:
		for p: Vector2 in of[0]:
			out.append(Vector3(p.x, p.y, of[1]))
	return out


func _make() -> void:
	_hang()
	_build_wood()


# --- The washing ----------------------------------------------------------------------------------------------

func _hang() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 321
	for l: Array in LINES:
		var a: Vector2 = MASTS[l[0]]
		var b: Vector2 = MASTS[l[1]]
		_line(Vector3(a.x, l[2], a.y), Vector3(b.x, l[2], b.y), l[3], rng)
	_line(Vector3(POSTS[0].x, POST_H - 0.1, POSTS[0].y), Vector3(POSTS[1].x, POST_H - 0.1, POSTS[1].y), 0.15, rng, 1.25)


## One line and everything pegged along it. `longest` cuts the washing short where people walk under it.
func _line(a: Vector3, b: Vector3, dip: float, rng: RandomNumberGenerator, longest := INF) -> void:
	var len_ := a.distance_to(b)
	for i in ROPE_BITS:
		var p := _on_line(a, b, dip, float(i) / ROPE_BITS)
		var q := _on_line(a, b, dip, float(i + 1) / ROPE_BITS)
		_card(What.ROPE, (p + q) / 2.0 + Vector3.UP * 0.025, q - p, Vector2(p.distance_to(q) + 0.02, 0.05), Color("4a3626"), 0.0, 0.0, rng)
	var bag: Array[int] = []
	for k: int in KINDS:
		for i in int(KINDS[k][2]):
			bag.append(k)
	var along := rng.randf_range(0.5, 0.9)
	var last := -1
	while along < len_ - 0.6:
		var what := bag[rng.randi() % bag.size()]
		if what == last and what != What.SOCK:
			continue
		last = what
		var size: Vector2 = (KINDS[what][0] as Vector2) * rng.randf_range(0.88, 1.1)
		size.y = minf(size.y, longest)
		if along + size.x > len_ - 0.5:
			break
		var col := COLOURS[rng.randi() % COLOURS.size()]
		for i in (2 if what == What.SOCK else 1):   # socks come in pairs
			var t := (along + size.x / 2.0) / len_
			var slope := _on_line(a, b, dip, t + 0.01) - _on_line(a, b, dip, t - 0.01)
			_card(what, _on_line(a, b, dip, t), slope, size, col, float(KINDS[what][1]), 1.0, rng)
			along += size.x + GAP * rng.randf_range(0.6, 1.6)
		if rng.randf() < 0.12:
			along += 0.7   # a gap somebody has just taken something from


static func _on_line(a: Vector3, b: Vector3, dip: float, t: float) -> Vector3:
	return a.lerp(b, t) + Vector3.DOWN * dip * 4.0 * t * (1.0 - t)


# --- What stands there ------------------------------------------------------------------------------------------

func _build_wood() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var dark := Color("6e4c32")
	var pole := Color("9a7048")
	var rope := Color("d9c08c")
	for m: Vector2 in MASTS.values():
		var foot := Vector3(m.x, 0, m.y)
		_tube(pole, 0.17, 0.1, MAST_H, foot)
		_tube(dark, 0.32, 0.26, 0.5, foot)
		for h: float in [4.1, 6.1, 8.2]:
			_tube(rope, 0.2, 0.2, 0.16, foot + Vector3.UP * (h - 0.06))
		_ball(Color("e8b84a"), 0.24, foot + Vector3.UP * (MAST_H + 0.12))
		# rungs, for whoever pegs out the top line
		var side := Basis(Vector3.UP, atan2(-m.x, -m.y))
		for i in 9:
			_box(dark, Vector3(0.62, 0.07, 0.07), Transform3D(side, foot + Vector3.UP * (0.9 + i * 0.8)))
	for p in POSTS:
		_tube(dark, 0.12, 0.1, POST_H + 0.15, Vector3(p.x, 0, p.y))
	for b in BUNDLES:
		_bundle(Vector3(b.x, 0, b.y), rng)
	for b in TUBS:
		var at := Vector3(b.x, 0, b.y)
		_tube(Color("a97a52"), 0.55, 0.66, 0.62, at, 14)
		_tube(dark, 0.62, 0.64, 0.09, at + Vector3.UP * 0.16, 14)
		_tube(Color("cfe9ee"), 0.57, 0.57, 0.02, at + Vector3.UP * 0.62, 14)
		for i in 7:
			var a := TAU * i / 7.0
			_ball(Color("f4fbfb"), rng.randf_range(0.13, 0.24), at + Vector3(cos(a) * 0.3, 0.66, sin(a) * 0.3))
	for b in BASKETS:
		var at := Vector3(b.x, 0, b.y)
		_tube(Color("c79a5a"), 0.3, 0.42, 0.42, at, 12)
		_tube(Color("a97a42"), 0.45, 0.45, 0.07, at + Vector3.UP * 0.38, 12)
		for i in 3:
			_ball(COLOURS[(i * 3 + rng.randi()) % COLOURS.size()], 0.22, at + Vector3(rng.randf_range(-0.14, 0.14), 0.45, rng.randf_range(-0.14, 0.14)))


## Cut reeds stood up to dry: splayed at the foot, tied at the waist, cattail heads at the top.
func _bundle(at: Vector3, rng: RandomNumberGenerator) -> void:
	var tall := rng.randf_range(2.1, 2.7)
	var straw := Color("c9b25e").lerp(Color("8fae58"), rng.randf() * 0.6)
	_tube(straw, 0.62, 0.26, tall * 0.5, at, 9)
	_tube(straw.lightened(0.08), 0.26, 0.52, tall * 0.4, at + Vector3.UP * tall * 0.5, 9)
	_tube(Color("7a4f2e"), 0.31, 0.31, 0.14, at + Vector3.UP * tall * 0.46, 9)
	for i in 9:
		var a := TAU * i / 9.0 + rng.randf()
		var lean := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.1, 0.34)
		var turn := Basis(Quaternion(Vector3.UP, (Vector3.UP + lean).normalized()))
		var foot := at + Vector3.UP * tall * 0.82 + lean * 1.1
		var stem := rng.randf_range(0.35, 0.75)
		_tube(straw.darkened(0.12), 0.03, 0.02, stem, foot, 4, turn)
		_tube(Color("6b4326"), 0.075, 0.065, 0.34, foot + turn.y * stem, 6, turn)
