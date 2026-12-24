extends RefCounted
## What stands in the way in one piece of town, sorted by place, so that asking about a spot looks at the few things near it and not
## at all 900 in town (THE-314). A blocker is {"c", "r"} or a box {"c", "hx", "hz", "yaw"}. Those that move about are kept apart
## and always looked at: the villagers' own, and any `check_some` finds away from where it was sorted.

const CELL := 4.0
const SPARE := 0.4      ## the most `margin` a question may have

var _cells := {}         # Vector2i -> Array of blockers whose edge, and SPARE, reaches into it
var _movers: Array[Dictionary] = []
var _fixed: Array[Dictionary] = []
var _at := PackedVector2Array()   # where each of _fixed was sorted
var _next := 0


## `movers` are the blockers in `all` known to move.
func _init(all: Array, movers: Array) -> void:
	for b: Dictionary in all:
		if b.has("mover") or movers.any(func(m: Dictionary) -> bool: return is_same(m, b)):
			_movers.append(b)
			continue
		var c: Vector2 = b["c"]
		_fixed.append(b)
		_at.append(c)
		var far := (float(b["r"]) if b.has("r") else Vector2(b["hx"], b["hz"]).length()) + SPARE
		for x in range(floori((c.x - far) / CELL), floori((c.x + far) / CELL) + 1):
			for z in range(floori((c.y - far) / CELL), floori((c.y + far) / CELL) + 1):
				_cells.get_or_add(Vector2i(x, z), []).append(b)


## Is something in the way at `p`? `margin` is added to its size, `own` never counts, and `from` lets one already inside move out.
func hit(p: Vector2, margin := 0.0, own := {}, from := Vector2.INF) -> bool:
	var near: Variant = _cells.get(Vector2i(floori(p.x / CELL), floori(p.y / CELL)))
	return (near != null and any_at(near, p, margin, own, from)) or any_at(_movers, p, margin, own, from)


static func any_at(some: Array, p: Vector2, margin: float, own: Dictionary, from: Vector2) -> bool:
	for b: Dictionary in some:
		var c: Vector2 = b["c"]
		if b.has("r"):
			var r := float(b["r"]) + margin
			if p.distance_to(c) < r:
				# already inside (a villager was placed on top of Pip): moving away is allowed
				if from != Vector2.INF and from.distance_to(c) < r and p.distance_to(c) >= from.distance_to(c):
					continue
				if not is_same(b, own):
					return true
		else:
			var deep := _depth(b, p, margin)
			if deep > 0.0 and not is_same(b, own):
				# the same for a box (a street that came up round him, or a sign put up since where he saved): out by the nearest side
				if from != Vector2.INF and deep <= _depth(b, from, margin):
					continue
				return true
	return false


## How far inside a box `p` is, from its nearest side: 0 or less is outside.
static func _depth(b: Dictionary, p: Vector2, margin: float) -> float:
	var local := (p - (b["c"] as Vector2)).rotated(deg_to_rad(float(b["yaw"])))
	return minf(float(b["hx"]) + margin - absf(local.x), float(b["hz"]) + margin - absf(local.y))


## Looks whether the next `n` of the fixed ones still stand where they were sorted. One that has gone is a mover from now on.
func check_some(n: int) -> void:
	for i in mini(n, _fixed.size()):
		_next = (_next + 1) % _fixed.size()
		var b := _fixed[_next]
		if _at[_next] != b["c"]:
			_movers.append(b)
			for cell: Array in _cells.values():
				for k in range(cell.size() - 1, -1, -1):
					if is_same(cell[k], b):
						cell.remove_at(k)
			_fixed.remove_at(_next)
			_at.remove_at(_next)
			return
