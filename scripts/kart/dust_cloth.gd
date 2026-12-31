class_name DustCloth
extends MeshInstance3D
## The dust sheet over "the shelf", as cloth (THE-434): it hangs over the bed, slides off when it is pulled, and falls in a heap. Hang it on the
## bed (TadHome._bed), so its places are the bed's own. `hold` its near edge, move `hand`, and `let_go`.
## Points on springs that remember where they were a moment ago (verlet), kept out of the bed and the floor.

const ACROSS := 15
const ALONG := 20
const GAP := 0.15                       ## metres between points
const TOP := 0.62                       ## of the blanket
const HALF := Vector2(0.60, 1.02)       ## of the bed
const BOARD := 1.10                     ## the top of the headboard, at -z
const FALL := 7.5
const STEP := 1.0 / 60.0
const UV_AT := Vector2(0.562, 0.983)    ## the plain cream in the plank kit's picture

var hand := Vector3.ZERO                ## where the held edge is being taken
var _p := PackedVector3Array()
var _was := PackedVector3Array()
var _links := PackedInt32Array()
var _long := PackedFloat32Array()
var _loose := PackedByteArray()          ## links that only stop it stretching
var _held := PackedInt32Array()
var _from := PackedVector3Array()
var _grip := 0.0
var _left := 0.0
var _still := false
var _faces := PackedInt32Array()


func _ready() -> void:
	for j in ALONG:
		for i in ACROSS:
			var x := (i - (ACROSS - 1) * 0.5) * GAP
			var z := (j - (ALONG - 1) * 0.5) * GAP
			var over := maxf(absf(x) - HALF.x, 0.0) + maxf(absf(z) - HALF.y, 0.0)
			var up := (BOARD - TOP) * smoothstep(-0.45, -0.85, z)
			_p.append(Vector3(signf(x) * (minf(absf(x), HALF.x + 0.05) + 0.05 * over), maxf(TOP + up + 0.05 - over, 0.03), signf(z) * (minf(absf(z), HALF.y + 0.05) + 0.05 * over)))
	_was = _p.duplicate()
	for j in ALONG:
		for i in ACROSS:
			var a := j * ACROSS + i
			for to: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 0), Vector2i(0, 2)]:
				if i + to.x < ACROSS and j + to.y < ALONG:
					_links.append(a)
					_links.append(a + to.y * ACROSS + to.x)
					_long.append(Vector2(to).length() * GAP)
					_loose.append(int(to.x + to.y > 1))
			if i + 1 < ACROSS and j + 1 < ALONG:
				_faces.append_array([a, a + 1, a + ACROSS, a + 1, a + ACROSS + 1, a + ACROSS])
	for i in 30:
		_step()
	_draw()


## Takes hold of the edge on +x, by the pillow.
func hold() -> void:
	for j in range(4, 8):
		_held.append(j * ACROSS + ACROSS - 1)
	for i in _held:
		_from.append(_p[i])


func let_go() -> void:
	_held.clear()


## Once it has fallen it needs no more working out.
func stop() -> void:
	_still = true


func _process(delta: float) -> void:
	if _still:
		return
	_left = minf(_left + delta, STEP * 3.0)
	while _left >= STEP:
		_left -= STEP
		_step()
	_draw()


func _step() -> void:
	for i in _p.size():
		var now := _p[i]
		var went := now - _was[i]
		_was[i] = now
		_p[i] = now + went * 0.975 + Vector3(0, -FALL * STEP * STEP, 0)
	if not _held.is_empty():
		_grip = minf(_grip + STEP / 0.35, 1.0)
	for r in 6:
		for k in _long.size():
			var a := _links[k * 2]
			var b := _links[k * 2 + 1]
			var d := _p[b] - _p[a]
			var l := d.length()
			if l < 0.0001 or (l < _long[k] and _loose[k] == 1):   # folds easily, stretches hardly
				continue
			d *= 0.5 * (l - _long[k]) / l
			_p[a] += d
			_p[b] -= d
		for h in _held.size():
			_p[_held[h]] = _from[h].lerp(hand + Vector3(0, 0.03, 0.03) * (h - 1.5), _grip)
	for i in _p.size():
		_p[i] = _out_of_things(_p[i], i)


## Out through the nearest side of the bed, and dragging a little on whatever it lies on.
func _out_of_things(p: Vector3, i: int) -> Vector3:
	var top := TOP if p.z > -0.80 else BOARD
	var on := false
	if absf(p.x) < HALF.x and absf(p.z) < HALF.y and p.y < top:
		var up := top - p.y
		var side := HALF.x - absf(p.x)
		var end := HALF.y - absf(p.z)
		if up <= side and up <= end or up < 0.12:
			p.y = top
		elif side < end:
			p.x = signf(p.x) * HALF.x
		else:
			p.z = signf(p.z) * HALF.y
		on = true
	if p.y < 0.025:
		p.y = 0.025
		on = true
	if on:
		_was[i] = _was[i].lerp(p, 0.35)
	return p


func _draw() -> void:
	var ways := PackedVector3Array()
	ways.resize(_p.size())
	for j in ALONG:
		for i in ACROSS:
			var a := j * ACROSS + i
			var x := _p[a + (1 if i + 1 < ACROSS else 0)] - _p[a - (1 if i > 0 else 0)]
			var z := _p[a + (ACROSS if j + 1 < ALONG else 0)] - _p[a - (ACROSS if j > 0 else 0)]
			ways[a] = z.cross(x).normalized()
	var n := _p.size()
	var at := _p.duplicate()
	at.append_array(_p)
	var out := ways.duplicate()
	var uv := PackedVector2Array()
	uv.resize(n * 2)
	uv.fill(UV_AT)
	for w in ways:
		out.append(-w)
	var faces := _faces.duplicate()
	for k in range(0, _faces.size(), 3):   # and its back
		faces.append_array([_faces[k] + n, _faces[k + 2] + n, _faces[k + 1] + n])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_NORMAL] = out
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = faces
	var it := ArrayMesh.new()
	it.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = it
