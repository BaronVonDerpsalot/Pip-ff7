class_name StackBoard
extends RefCounted
## The rules of mushroom stacking (THE-16), with nothing drawn: a basket of COLS by ROWS, the seven four-cell shapes, a
## shuffled bag, one piece kept to one side, turns that shuffle off a wall or a neighbour, and a moment to slide a piece
## after it lands. scripts/rhythm/mushroom_stack.gd ticks it, draws it and makes the noise.
## Rows count down from the top. The first HIDDEN rows are above the basket, where pieces come in.

const COLS := 10
const ROWS := 18
const HIDDEN := 4
const DEEP := ROWS + HIDDEN
const LINES_PER_LEVEL := 8
## How often a move or a turn may put the settling clock back before a piece settles whatever you do.
const FIDGETS := 15
## How many coming pieces are known.
const AHEAD := 4

const I := 0
const O := 1
const T := 2
const S := 3
const Z := 4
const J := 5
const L := 6
const NAMES: Array[String] = ["Morel", "Puffball", "Toadstool", "Roundhead", "Chanterelle", "Milk cap", "Amethyst"]
## Each shape's box, and its cells in it as it arrives.
const BOX: Array[int] = [4, 2, 3, 3, 3, 3, 3]
const SHAPES := [
	[Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
	[Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
	[Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1)],
	[Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
	[Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
]
## Where a turn that doesn't fit tries next, in order (x right, y down). For the threes: turning into the right-hand
## pose, and into the left-hand one; coming out of either is the same list backwards in sign.
const NUDGE_RIGHT: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, 2), Vector2i(-1, 2)]
const NUDGE_LEFT: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, 2), Vector2i(1, 2)]
## The long one's own lists; the others are these with the signs turned round.
const NUDGE_LONG_A: Array[Vector2i] = [Vector2i(-2, 0), Vector2i(1, 0), Vector2i(-2, 1), Vector2i(1, -2)]
const NUDGE_LONG_B: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(2, 0), Vector2i(-1, -2), Vector2i(2, 1)]

const POINTS: Array[int] = [0, 100, 300, 500, 800]
const TWIST_POINTS: Array[int] = [400, 800, 1200, 1600]

## Set by the game (and so by easy mode) before each tick.
var fall_time := 0.9
var lock_delay := 0.7

var grid: Array[PackedInt32Array] = []   # -1, or the shape that filled it
var kind := -1
var cells: Array[Vector2i] = []          # the falling piece, in its box
var at := Vector2i.ZERO
var pose := 0
var queue: Array[int] = []
var kept := -1
var may_keep := true
var over := false
var score := 0
var lines := 0
var level := 1
var combo := -1                          # clears in a row, less one
var streak := false                      # the last clear was a four or a twist
var full: Array[int] = []                # rows waiting for `clear_rows`
var settling := 0.0                      # seconds it has been down
var rng := RandomNumberGenerator.new()

var _bag: Array[int] = []
var _fall := 0.0
var _fidgets := 0
var _lowest := 0
var _turned := false                     # the last thing it did was turn


func _init() -> void:
	rng.randomize()
	reset()


func reset() -> void:
	grid.clear()
	for r in DEEP:
		grid.append(_empty_row())
	_bag.clear()
	queue.clear()
	full.clear()
	kept = -1
	over = false
	score = 0
	lines = 0
	level = 1
	combo = -1
	streak = false
	kind = -1
	cells = []


static func _empty_row() -> PackedInt32Array:
	var row := PackedInt32Array()
	row.resize(COLS)
	row.fill(-1)
	return row


func _draw() -> int:
	if _bag.is_empty():
		_bag = [I, O, T, S, Z, J, L]
		for i in range(6, 0, -1):
			var j := rng.randi_range(0, i)
			var was := _bag[i]
			_bag[i] = _bag[j]
			_bag[j] = was
	return _bag.pop_back()


## The next piece comes in. False when there is no room for it: the basket is full.
func bring_next() -> bool:
	while queue.size() <= AHEAD:
		queue.append(_draw())
	may_keep = true
	return _bring(queue.pop_front())


func _bring(which: int) -> bool:
	kind = which
	cells = []
	cells.assign(SHAPES[which])
	pose = 0
	at = Vector2i((COLS - BOX[which]) / 2, HIDDEN - 2)
	_fall = 0.0
	settling = 0.0
	_fidgets = 0
	_lowest = at.y
	_turned = false
	if not fits(cells, at):
		over = true
		return false
	if fits(cells, at + Vector2i(0, 1)):
		at.y += 1
		_lowest = at.y
	return true


func fits(shape: Array[Vector2i], where: Vector2i) -> bool:
	for c in shape:
		var p := c + where
		if p.x < 0 or p.x >= COLS or p.y < 0 or p.y >= DEEP or grid[p.y][p.x] >= 0:
			return false
	return true


func grounded() -> bool:
	return not fits(cells, at + Vector2i(0, 1))


## Seconds a row takes to fall at this level.
func row_time() -> float:
	return maxf(fall_time * pow(0.8, level - 1), 0.03)


## Where it would come to rest from here.
func landing() -> Vector2i:
	var p := at
	while fits(cells, p + Vector2i(0, 1)):
		p.y += 1
	return p


## A move or a turn while it is settling gives it a little longer, up to FIDGETS times.
func _fidget() -> void:
	if settling > 0.0 and _fidgets < FIDGETS:
		settling = 0.0
		_fidgets += 1


func shift(dx: int) -> bool:
	if kind < 0 or not fits(cells, at + Vector2i(dx, 0)):
		return false
	at.x += dx
	_turned = false
	_fidget()
	return true


func turn(clockwise: bool) -> bool:
	if kind < 0:
		return false
	if kind == O:
		return true
	var n := BOX[kind] - 1
	var shape: Array[Vector2i] = []
	for c in cells:
		shape.append(Vector2i(n - c.y, c.x) if clockwise else Vector2i(c.y, n - c.x))
	var to := posmod(pose + (1 if clockwise else -1), 4)
	for nudge in _nudges(pose, to):
		if fits(shape, at + nudge):
			cells = shape
			at += nudge
			pose = to
			_turned = true
			_fidget()
			_note_depth()
			return true
	return false


func _nudges(from: int, to: int) -> Array[Vector2i]:
	var list: Array[Vector2i]
	var sign_ := 1
	if kind == I:
		var step := Vector2i(from, to)
		if step in [Vector2i(0, 1), Vector2i(3, 2), Vector2i(1, 0), Vector2i(2, 3)]:
			list = NUDGE_LONG_A
			sign_ = 1 if step in [Vector2i(0, 1), Vector2i(3, 2)] else -1
		else:
			list = NUDGE_LONG_B
			sign_ = 1 if step in [Vector2i(1, 2), Vector2i(0, 3)] else -1
	else:
		list = NUDGE_RIGHT if 1 in [from, to] else NUDGE_LEFT
		sign_ = 1 if to in [1, 3] else -1
	var out: Array[Vector2i] = [Vector2i.ZERO]
	for v in list:
		out.append(v * sign_)
	return out


## Puts the falling piece to one side and takes back the one that was there. Once for each piece that lands.
func keep() -> bool:
	if kind < 0 or not may_keep:
		return false
	var was := kept
	kept = kind
	if was < 0:
		bring_next()
	else:
		_bring(was)
	may_keep = false
	return true


## Time passes. `hurry` is the down button. Returns what happened when a piece settled, else {}.
func tick(delta: float, hurry: bool) -> Dictionary:
	if kind < 0 or over:
		return {}
	var step := row_time()
	if hurry:
		step = minf(step / 12.0, 0.05)
	_fall += delta
	while _fall >= step and not grounded():
		_fall -= step
		at.y += 1
		_turned = false
		if hurry:
			score += 1
		_note_depth()
	if not grounded():
		return {}
	_fall = 0.0
	settling += delta
	return settle() if settling >= lock_delay else {}


## A row it hasn't been down to before starts its settling afresh.
func _note_depth() -> void:
	if at.y > _lowest:
		_lowest = at.y
		_fidgets = 0
		settling = 0.0


## Straight down and settled at once.
func drop() -> Dictionary:
	if kind < 0 or over:
		return {}
	var to := landing()
	var far := to.y - at.y
	if far > 0:
		_turned = false
	score += far * 2
	at = to
	var out := settle()
	out["far"] = far
	return out


## Leaves the piece where it is. Full rows wait in `full` until `clear_rows`.
func settle() -> Dictionary:
	var out := {"kind": kind, "cells": [] as Array[Vector2i], "rows": [] as Array[int], "far": 0, "twist": _twisted(),
			"points": 0, "combo": 0, "streak": false, "level_up": false, "empty": false}
	var seen := false
	for c in cells:
		var p := c + at
		grid[p.y][p.x] = kind
		(out["cells"] as Array[Vector2i]).append(p)
		seen = seen or p.y >= HIDDEN
	kind = -1
	full.clear()
	for r in DEEP:
		if not grid[r].has(-1):
			full.append(r)
	(out["rows"] as Array[int]).assign(full)
	var n := full.size()
	var points: int = TWIST_POINTS[mini(n, 3)] if out["twist"] else POINTS[n]
	if n == 0:
		combo = -1
		over = not seen
	else:
		combo += 1
		var grand: bool = n == 4 or out["twist"]
		out["streak"] = grand and streak
		if out["streak"]:
			points = points * 3 / 2
		streak = grand
		points += 50 * combo
		out["combo"] = combo
		var held := 0
		for r in DEEP:
			if not full.has(r):
				for x in COLS:
					held += int(grid[r][x] >= 0)
		out["empty"] = held == 0
		if out["empty"]:
			points += 2000
	points *= level
	score += points
	out["points"] = points
	lines += n
	var now := 1 + lines / LINES_PER_LEVEL
	out["level_up"] = now > level
	level = now
	return out


## Whether the toadstool was turned into a gap it could not have dropped into: three of its four corners are taken.
func _twisted() -> bool:
	if kind != T or not _turned:
		return false
	var taken := 0
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 2), Vector2i(2, 2)]:
		var p := at + corner
		taken += int(p.x < 0 or p.x >= COLS or p.y >= DEEP or (p.y >= 0 and grid[p.y][p.x] >= 0))
	return taken >= 3


func clear_rows() -> void:
	for r in full:   # top to bottom, so the rows under it keep their numbers
		grid.remove_at(r)
		grid.insert(0, _empty_row())
	full.clear()


## Rows of the basket in use, 0 to ROWS.
func height() -> int:
	for r in DEEP:
		for x in COLS:
			if grid[r][x] >= 0:
				return mini(DEEP - r, ROWS)
	return 0
