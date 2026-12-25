class_name KartCourse
extends RefCounted
## One kart circuit (THE-336), read from data/kart/<id>.json: a closed curve through the points there, sampled every
## metre or so. Places on it are `s`, metres round from the first point, and `u`, metres right of the middle.
## The driving, the barriers, the road and the bot all read the lap from here, so moving a point moves everything.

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
var _step := STEP


static func read(id: String) -> KartCourse:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + id + ".json"))
	if not raw is Dictionary:
		push_error("KartCourse: can't read '%s'" % id)
		return null
	var c := KartCourse.new()
	c._build(raw)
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
	for i in n:
		starts.append(fine.size())
		for k in 40:
			fine.append(_catmull(ctrl[(i + n - 1) % n], ctrl[i], ctrl[(i + 1) % n], ctrl[(i + 2) % n], k / 40.0))
	var along := PackedFloat32Array([0.0])
	for i in fine.size():
		var a := fine[i]
		var b := fine[(i + 1) % fine.size()]
		along.append(along[i] + Vector2(b.x - a.x, b.y - a.y).length())
	length = along[fine.size()]
	start = along[starts[int(raw.get("start", 0))]]
	var count := int(round(length / STEP))
	_step = length / count
	var j := 0
	for i in count:
		var want := i * _step
		while along[j + 1] < want:
			j += 1
		var k := (want - along[j]) / maxf(along[j + 1] - along[j], 0.0001)
		var v := fine[j].lerp(fine[(j + 1) % fine.size()], k)
		points.append(Vector2(v.x, v.y))
		heights.append(v.z)
		halves.append(v.w)
	for i in count:
		tangents.append((points[(i + 1) % count] - points[(i + count - 1) % count]).normalized())
	for i in count:
		bends.append(tangents[(i + count - 2) % count].angle_to(tangents[(i + 2) % count]) / (4.0 * _step))
	for a: Array in raw.get("away", []):
		away.append(Vector3(a[0], a[1], a[2]))
	for jump: Array in raw.get("jumps", []):
		jumps.append(Vector3(jump[0], jump[1], jump[2]))


static func _catmull(a: Vector4, b: Vector4, c: Vector4, d: Vector4, t: float) -> Vector4:
	return 0.5 * (2.0 * b + (c - a) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t * t + (3.0 * b - a - 3.0 * c + d) * t * t * t)


func _at(s: float) -> int:
	return int(fposmod(s, length) / _step) % points.size()


func point(s: float) -> Vector2:
	var i := _at(s)
	return points[i].lerp(points[(i + 1) % points.size()], fposmod(s, length) / _step - i)


func tangent(s: float) -> Vector2:
	var i := _at(s)
	return tangents[i].lerp(tangents[(i + 1) % points.size()], fposmod(s, length) / _step - i).normalized()


## To the right of the way round.
func right(s: float) -> Vector2:
	var t := tangent(s)
	return Vector2(-t.y, t.x)


func half_width(s: float) -> float:
	return halves[_at(s)]


## The road's height, ramps and all. On the town's streets the height is the town's own and this is nought.
func height(s: float) -> float:
	var i := _at(s)
	var here := fposmod(s, length)
	var h := lerpf(heights[i], heights[(i + 1) % points.size()], here / _step - i)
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
		worst = maxf(worst, absf(bends[(i + k) % points.size()]))
	return worst


## Where a point is on the lap: x is `s`, y is `u`. `hint` is where it was a moment ago, or below nought to look everywhere.
func locate(at: Vector2, hint := -1.0) -> Vector2:
	var n := points.size()
	var best := -1
	var far := INF
	var from := 0
	var count := n
	if hint >= 0.0:
		from = _at(hint) - NEAR + n
		count = NEAR * 2 + 1
	for k in count:
		var i := (from + k) % n
		var d := points[i].distance_squared_to(at)
		if d < far:
			far = d
			best = i
	var t := tangents[best]
	var off := at - points[best]
	return Vector2(fposmod(best * _step + off.dot(t), length), off.dot(Vector2(-t.y, t.x)))


## Metres from the start line, 0 to `length`.
func from_start(s: float) -> float:
	return fposmod(s - start, length)
