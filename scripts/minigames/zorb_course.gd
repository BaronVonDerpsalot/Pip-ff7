class_name ZorbCourse
extends RefCounted
## The hill Pip zorbs down (scripts/minigames/zorbing.gd), as numbers. A point on it is (s, u): s metres down the
## hill, u metres right of the middle of the run. In the world, -z is downhill. Everything that shapes the course
## is in the tables below; the game and the set both read them.

const LENGTH := 520.0
## Where the ground stops being built, past the finish.
const END := 580.0
## Sideways moves of the run's middle: [from s, to s, metres right].
const BENDS := [[45.0, 105.0, 11.0], [130.0, 195.0, -18.0], [225.0, 275.0, 13.0], [290.0, 345.0, -15.0],
		[380.0, 430.0, 16.0], [445.0, 500.0, -9.0]]
## Steepness (metres down per metre along), from s onwards.
const SLOPES := [[0.0, 0.10], [30.0, 0.19], [115.0, 0.14], [200.0, 0.28], [265.0, 0.13], [355.0, 0.22], [505.0, 0.02]]
## Half the run's width, from s onwards (blended over 12 m).
const WIDTHS := [[0.0, 7.0], [110.0, 5.0], [200.0, 6.0], [278.0, 4.0], [350.0, 6.5], [440.0, 4.2], [500.0, 9.0]]
## Stretches with hay bales down both sides. Elsewhere the edges are open and Pip can go off them.
const RAILS := [[0.0, 75.0], [190.0, 240.0], [345.0, 385.0], [495.0, END]]
## Streams across the run: [from s, to s]. A kicker ramp throws the ball over.
const GAPS := [[160.0, 166.0], [405.0, 412.0]]
const RAMP_LENGTH := 9.0
const RAMP_HEIGHT := 2.3
## Where a fallen ball is put back.
const CHECKPOINTS := [0.0, 90.0, 176.0, 250.0, 345.0, 422.0, 490.0]
## [s, u]
const SHEEP := [[64.0, -2.5], [98.0, 2.0], [216.0, -3.0], [228.0, 2.8], [312.0, -1.2], [372.0, 3.2], [376.0, -2.0],
		[462.0, 1.4]]
const MUSHROOMS := [[124.0, 0.0], [252.0, -2.6], [260.0, 2.4], [366.0, 0.0], [478.0, -2.0], [486.0, 2.0]]
## Rows of beans: [first s, first u, last s, last u, how many].
const BEANS := [[18.0, 0.0, 38.0, 0.0, 5], [70.0, 2.5, 90.0, -2.5, 5], [142.0, 0.0, 156.0, 0.0, 4],
		[208.0, 3.0, 236.0, -3.0, 6], [284.0, -2.6, 304.0, 0.0, 5], [330.0, 2.6, 346.0, 2.6, 4],
		[390.0, 0.0, 400.0, 0.0, 3], [424.0, -3.0, 440.0, 2.0, 5], [504.0, -3.0, 512.0, 3.0, 5]]


static func centre(s: float) -> float:
	var x := 0.0
	for b: Array in BENDS:
		x += float(b[2]) * smoothstep(float(b[0]), float(b[1]), s)
	return x


## How hard the run is bending at s (d²x/ds²): what throws the ball outward.
static func bend(s: float) -> float:
	return (centre(s + 3.0) - 2.0 * centre(s) + centre(s - 3.0)) / 9.0


## Height of the hillside at s, without ramps.
static func base_height(s: float) -> float:
	var h := 0.0
	for i in SLOPES.size():
		var from: float = SLOPES[i][0]
		var to: float = SLOPES[i + 1][0] if i + 1 < SLOPES.size() else 10000.0
		if s <= from and i > 0:
			break
		h -= float(SLOPES[i][1]) * (minf(s, to) - from)
	return h


## Height of what the ball rolls on, ramps and all.
static func ground(s: float) -> float:
	var h := base_height(s)
	for g: Array in GAPS:
		var lip: float = g[0]
		if s > lip - RAMP_LENGTH and s <= lip:
			var k := (s - lip + RAMP_LENGTH) / RAMP_LENGTH
			h += RAMP_HEIGHT * k * k
	return h


static func slope(s: float) -> float:
	var x := 0.0
	for p: Array in SLOPES:
		if s >= float(p[0]):
			x = p[1]
	return x


static func half_width(s: float) -> float:
	var w: float = WIDTHS[0][1]
	for i in range(1, WIDTHS.size()):
		w = lerpf(w, float(WIDTHS[i][1]), smoothstep(float(WIDTHS[i][0]) - 6.0, float(WIDTHS[i][0]) + 6.0, s))
	return w


static func railed(s: float) -> bool:
	for r: Array in RAILS:
		if s >= float(r[0]) and s <= float(r[1]):
			return true
	return false


## The run-in to a stream and its ramp.
static func on_ramp(s: float) -> bool:
	for g: Array in GAPS:
		if s > float(g[0]) - RAMP_LENGTH - 8.0 and s <= float(g[0]):
			return true
	return false


static func in_gap(s: float) -> bool:
	for g: Array in GAPS:
		if s > float(g[0]) and s < float(g[1]):
			return true
	return false


static func checkpoint_before(s: float) -> float:
	var at := 0.0
	for c: float in CHECKPOINTS:
		if c <= s:
			at = c
	return at


static func world(s: float, u: float, y: float) -> Vector3:
	return Vector3(centre(s) + u, y, -s)


static func beans() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for row: Array in BEANS:
		var n: int = row[4]
		for i in n:
			var k := float(i) / maf(n - 1)
			out.append(Vector2(lerpf(row[0], row[2], k), lerpf(row[1], row[3], k)))
	return out


static func maf(n: int) -> float:
	return float(maxi(n, 1))
