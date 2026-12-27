class_name KartCourse
extends RefCounted
## One kart circuit (THE-336), read from data/kart/<id>.json: a closed curve through the points there, sampled every
## metre or so. Places on it are `s`, metres round from the first point, and `u`, metres right of the middle.
## The driving, the barriers, the road and the bot all read the lap from here, so moving a point moves everything.
## A lap may have one short cut (`cut`): a course of its own with two ends (`main` is the lap it leaves), which is why a
## kart's `s` only means something together with the course it is on. `round_at` turns either into metres round the lap.

const FOLDER := "res://data/kart/"
const STEP := 1.0
## How many samples either side of the last place are searched for the next one.
const NEAR := 14

var title := ""
var town := false
var laps := 3
var start := 0.0             ## `s` of the start line
var middle := Vector2.ZERO   ## the middle of the lap, for streaming the town round it
var length := 0.0
var points := PackedVector2Array()
var tangents := PackedVector2Array()
var heights := PackedFloat32Array()
var halves := PackedFloat32Array()
var bends := PackedFloat32Array()      ## radians a metre, + to the right
var jumps: Array[Vector3] = []         ## s of the lip, height, length of the ramp up to it
var away: Array[Vector3] = []          ## x, z, metres: what stands there is put away, however big
var cut: KartCourse          ## the short cut, if the lap has one
var main: KartCourse         ## on a short cut: the lap it belongs to
var leaves := 0.0            ## on a short cut: `s` on the lap where it leaves, and how many metres of the lap it saves going round
var spans := 0.0
var open := true             ## a short cut that is shut can't be driven into, only out of
var laid := false            ## `lay` has been given the ground
var _step := STEP
var _floor := PackedFloat32Array()     ## the ground's height, ACROSS of them for every sample, from the left barrier to the right
const ACROSS := 7


static func read(id: String) -> KartCourse:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + id + ".json"))
	if not raw is Dictionary:
		push_error("KartCourse: can't read '%s'" % id)
		return null
	var c := KartCourse.new()
	c._build(raw)
	if raw.has("cut"):
		var short := KartCourse.new()
		short.main = c
		short._build({"title": raw["cut"]["name"], "points": raw["cut"]["points"]})
		short.leaves = c.locate(short.points[0]).x
		short.spans = fposmod(c.locate(short.points[-1]).x - short.leaves, c.length)
		c.cut = short
	return c


func _build(raw: Dictionary) -> void:
	title = raw["title"]
	town = raw.get("town", false)
	laps = int(raw.get("laps", 3))
	var mid: Array = raw.get("middle", [0, 0])
	middle = Vector2(mid[0], mid[1])
	var ctrl: Array[Vector4] = []
	for p: Array in raw["points"]:
		ctrl.append(Vector4(p[0], p[1], p[2], p[3]))
	# finely along the curve first, then at even steps
	var fine: Array[Vector4] = []
	var starts := PackedInt32Array()
	var n := ctrl.size()
	var ends := main != null   # it doesn't come back to where it began
	for i in (n - 1 if ends else n):
		starts.append(fine.size())
		for k in 40:
			if ends:
				fine.append(_catmull(ctrl[maxi(i - 1, 0)], ctrl[i], ctrl[i + 1], ctrl[mini(i + 2, n - 1)], k / 40.0))
			else:
				fine.append(_catmull(ctrl[(i + n - 1) % n], ctrl[i], ctrl[(i + 1) % n], ctrl[(i + 2) % n], k / 40.0))
	if ends:
		fine.append(ctrl[n - 1])
	var along := PackedFloat32Array([0.0])
	for i in (fine.size() - 1 if ends else fine.size()):
		var a := fine[i]
		var b := fine[(i + 1) % fine.size()]
		along.append(along[i] + Vector2(b.x - a.x, b.y - a.y).length())
	length = along[-1]
	start = along[starts[int(raw.get("start", 0))]]
	var count := int(round(length / STEP))
	_step = length / count
	var j := 0
	for i in (count + 1 if ends else count):
		var want := i * _step
		while along[j + 1] < want and j < along.size() - 2:
			j += 1
		var k := (want - along[j]) / maxf(along[j + 1] - along[j], 0.0001)
		var v := fine[j].lerp(fine[(j + 1) % fine.size()], k)
		points.append(Vector2(v.x, v.y))
		heights.append(v.z)
		halves.append(v.w)
	for i in points.size():
		tangents.append((points[_near(i + 1)] - points[_near(i - 1)]).normalized())
	for i in points.size():
		bends.append(tangents[_near(i - 2)].angle_to(tangents[_near(i + 2)]) / (4.0 * _step))
	for a: Array in raw.get("away", []):
		away.append(Vector3(a[0], a[1], a[2]))
	for jump: Array in raw.get("jumps", []):
		jumps.append(Vector3(jump[0], jump[1], jump[2]))


static func _catmull(a: Vector4, b: Vector4, c: Vector4, d: Vector4, t: float) -> Vector4:
	return 0.5 * (2.0 * b + (c - a) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t * t + (3.0 * b - a - 3.0 * c + d) * t * t * t)


## Sample `i`, round again past the end of a lap, and stopping at the end of a short cut.
func _near(i: int) -> int:
	return posmod(i, points.size()) if main == null else clampi(i, 0, points.size() - 1)


func _on(s: float) -> float:
	return fposmod(s, length) if main == null else clampf(s, 0.0, length)


func _at(s: float) -> int:
	return _near(int(_on(s) / _step))


## Metres round the lap, on the lap or on its short cut, which counts the same metres faster.
func round_at(s: float) -> float:
	return s if main == null else fposmod(main_s(s), main.length)


## Where on the lap a place on the short cut counts as.
func main_s(s: float) -> float:
	return leaves + clampf(s / length, 0.0, 1.0) * spans


## The course a kart at `at` should be on, when it is on this one: the other, once it has gone past this one's barrier
## through the mouth between them.
func lane_for(at: Vector2, u: float, s: float) -> KartCourse:
	var other := cut if main == null else main
	if other == null:
		return self
	if main != null and (s <= 0.05 or s >= length - 0.05):
		return main
	if absf(u) <= half_width(s) - KartBody.SIDE or (main == null and not cut.open):
		return self
	return other if other.holds(at) else self


## Is this spot between its barriers?
func holds(at: Vector2) -> bool:
	var here := locate(at)
	if main != null and (here.x <= 0.05 or here.x >= length - 0.05):
		return false
	return absf(here.y) <= half_width(here.x) - KartBody.SIDE


## Takes the ground from the town, once: (x, z) -> height, so a race never has to ask it again. A short cut is flat from
## side to side, at the height of its middle, wherever the ground isn't higher.
func lay(ground: Callable) -> void:
	var n := points.size()
	var mid := PackedFloat32Array()
	for i in n:
		mid.append(float(ground.call(points[i].x, points[i].y)))
	_floor.resize(n * ACROSS)
	for i in n:
		var side := Vector2(-tangents[i].y, tangents[i].x)
		var level := 0.0
		for k in range(-4, 5):
			level += mid[_near(i + k)] / 9.0
		for a in ACROSS:
			var at := points[i] + side * lerpf(-halves[i], halves[i], float(a) / (ACROSS - 1))
			_floor[i * ACROSS + a] = maxf(level, float(ground.call(at.x, at.y))) if main != null else float(ground.call(at.x, at.y))
	var rough := _floor.duplicate()   # kerbs and the edges of the boards are eased out
	for i in n:
		for a in ACROSS:
			var sum := 0.0
			for k in range(-2, 3):
				sum += rough[_near(i + k) * ACROSS + a]
			_floor[i * ACROSS + a] = sum / 5.0
	laid = true


## How high the ground is there, once laid.
func surface(s: float, u: float) -> float:
	var i := _at(s)
	var j := _near(i + 1)
	var along := clampf(_on(s) / _step - i, 0.0, 1.0)
	var x := clampf((u / halves[i] + 1.0) * 0.5, 0.0, 1.0) * (ACROSS - 1)
	var a := mini(int(x), ACROSS - 2)
	var f := x - a
	return lerpf(lerpf(_floor[i * ACROSS + a], _floor[i * ACROSS + a + 1], f), lerpf(_floor[j * ACROSS + a], _floor[j * ACROSS + a + 1], f), along)


func point(s: float) -> Vector2:
	var i := _at(s)
	return points[i].lerp(points[_near(i + 1)], _on(s) / _step - i)


func tangent(s: float) -> Vector2:
	var i := _at(s)
	return tangents[i].lerp(tangents[_near(i + 1)], _on(s) / _step - i).normalized()


## A spot `s` metres along and `u` to the right, carrying on along the lap past the end of a short cut.
func spot(s: float, u := 0.0) -> Vector2:
	if main != null and s > length:
		return main.point(leaves + spans + s - length) + main.right(leaves + spans + s - length) * u
	return point(s) + right(s) * u


## To the right of the way round.
func right(s: float) -> Vector2:
	var t := tangent(s)
	return Vector2(-t.y, t.x)


func half_width(s: float) -> float:
	return halves[_at(s)]


## The road's height, ramps and all. On the town's streets the height is the town's own and this is nought.
func height(s: float) -> float:
	var i := _at(s)
	var here := _on(s)
	var h := lerpf(heights[i], heights[_near(i + 1)], here / _step - i)
	for j in jumps:
		var k := (here - (j.x - j.z)) / j.z
		if k > 0.0 and k <= 1.0:
			h += j.y * k * k
	return h


## The sharpest bend between here and `ahead` metres on, radians a metre.
func bend_ahead(s: float, ahead: float) -> float:
	var worst := 0.0
	var i := _at(s)
	for k in int(ahead / _step):
		worst = maxf(worst, absf(bends[_near(i + k)]))
	return worst


## Where a point is on the lap: x is `s`, y is `u`. `hint` is where it was a moment ago, or below nought to look everywhere.
func locate(at: Vector2, hint := -1.0) -> Vector2:
	var n := points.size()
	var best := -1
	var far := INF
	var from := 0
	var count := n
	if hint >= 0.0:
		from = _at(hint) - NEAR
		count = NEAR * 2 + 1
	for k in count:
		var i := _near(from + k)
		var d := points[i].distance_squared_to(at)
		if d < far:
			far = d
			best = i
	var t := tangents[best]
	var off := at - points[best]
	return Vector2(_on(best * _step + off.dot(t)), off.dot(Vector2(-t.y, t.x)))


## Metres from the start line, 0 to `length`.
func from_start(s: float) -> float:
	return fposmod(s - start, length)
