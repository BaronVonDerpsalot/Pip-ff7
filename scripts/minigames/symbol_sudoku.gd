extends Control
## Minigame prototype (Later: Minigames, throwaway): symbol sudoku. Pip can't do numbers, so the 9x9 grid uses
## nine marsh symbols. Full sudoku at real difficulty (a fresh puzzle each time, with one solution and about 25
## givens), scratched into a rock, with Pip beside it offering confidently wrong hints.
## Not part of the game: open scenes/minigames/symbol_sudoku.tscn and run it (F6).
## Controls: move_* moves the cursor. talk (pad A, Space, Enter) opens the 3x3 symbol picker on an empty cell;
## in the picker move_* picks, talk places, fart clears the cell. fart (pad X, Q) outside the picker asks Pip.

## Symbols, in picker order (the picker is laid out 3x3 like a phone keypad).
const SYMBOLS := ["mushroom", "ice cream", "frog", "firefly", "pom-pom", "lily pad", "cattail", "acorn", "snail"]
const SIZE := Vector2(1920, 1080)
const CELL := 96.0
const ORIGIN := Vector2(300, 108)

## Givens to aim for: about 22-26 is a hard puzzle; more is easier.
@export var target_givens := 25
## Mark symbols that clash with another in their row, column or box.
@export var show_clashes := true
## Seed for the puzzle; 0 makes a new one each run.
@export var puzzle_seed := 0

const PIP_LINES := [
	"Obviously a %s. I can smell it.",
	"%s. Trust me, I'm basically a professor.",
	"That one's a %s. Christine told me. Probably.",
	"Ooh! %s! I'd bet my pom-pom on it.",
	"%s goes there. Don't check, just believe.",
	"I counted on my toes. %s.",
]
const PIP_RIGHT := [
	"...wait, is that actually right? %s? Huh.",
	"%s. Even I'm surprised.",
]

var _rng := RandomNumberGenerator.new()
var _solution: Array[int] = []   # 81 values 1..9
var _givens: Array[bool] = []
var _board: Array[int] = []      # 0 empty
var _cursor := Vector2i(4, 4)
var _picking := false
var _pick := 4                   # 0..8 in the picker
var _hint_cell := -1
var _hint_symbol := 0
var _solved := false
var _live: PipLive3D
var _pip: Sprite2D
var _bubble: Label
var _status: Label


func _ready() -> void:
	if puzzle_seed != 0:
		_rng.seed = puzzle_seed
	else:
		_rng.randomize()
	size = SIZE
	_live = PipLive3D.new()
	add_child(_live)
	_pip = Sprite2D.new()
	_pip.texture = _live.viewport.get_texture()
	_pip.position = Vector2(1560, 700)
	_pip.scale = Vector2.ONE * 1.35
	add_child(_pip)
	_bubble = _make_label(34, Vector2(1270, 150), Vector2(580, 300))
	_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble.text = "I scratched this one into the rock myself. Press X if you get stuck. I'm very good at these."
	_status = _make_label(26, Vector2(270, 1032), Vector2(900, 40))
	_new_puzzle()


func _make_label(font_size: int, at: Vector2, box: Vector2) -> Label:
	var l := Label.new()
	l.position = at
	l.size = box
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color(0.16, 0.1, 0.09))
	add_child(l)
	return l


# --- Puzzle -----------------------------------------------------------------------------------------------

func _new_puzzle() -> void:
	var started := Time.get_ticks_msec()
	_solution = _full_grid()
	var puzzle: Array[int] = _solution.duplicate()
	var order: Array[int] = []
	for i in 81:
		order.append(i)
	_shuffle(order)
	var givens := 81
	# Take symbols away in a random order, keeping each removal only if the puzzle still has one solution.
	for i in order:
		if givens <= target_givens:
			break
		var keep := puzzle[i]
		puzzle[i] = 0
		var scratch: Array[int] = puzzle.duplicate()
		if _count_solutions(scratch, 2) != 1:
			puzzle[i] = keep
		else:
			givens -= 1
	_board = puzzle
	_givens.clear()
	for v in puzzle:
		_givens.append(v != 0)
	_solved = false
	_hint_cell = -1
	_status.text = "%d givens, one solution (made in %d ms)" % [givens, Time.get_ticks_msec() - started]
	print("Sudoku: %d givens in %d ms" % [givens, Time.get_ticks_msec() - started])
	queue_redraw()


func _full_grid() -> Array[int]:
	var grid: Array[int] = []
	grid.resize(81)
	grid.fill(0)
	_fill(grid, 0)
	return grid


func _fill(grid: Array[int], at: int) -> bool:
	if at == 81:
		return true
	var digits: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9]
	_shuffle(digits)
	for d in digits:
		if _allowed(grid, at, d):
			grid[at] = d
			if _fill(grid, at + 1):
				return true
	grid[at] = 0
	return false


func _allowed(grid: Array[int], at: int, d: int) -> bool:
	var r := at / 9
	var c := at % 9
	for k in 9:
		if grid[r * 9 + k] == d or grid[k * 9 + c] == d:
			return false
	var br := (r / 3) * 3
	var bc := (c / 3) * 3
	for y in 3:
		for x in 3:
			if grid[(br + y) * 9 + bc + x] == d:
				return false
	return true


## Counts solutions up to limit, filling the emptiest-choice cell first (fast enough for removals one by one).
func _count_solutions(grid: Array[int], limit: int) -> int:
	var best := -1
	var best_options: Array[int] = []
	for i in 81:
		if grid[i] != 0:
			continue
		var options: Array[int] = []
		for d in range(1, 10):
			if _allowed(grid, i, d):
				options.append(d)
		if options.is_empty():
			return 0
		if best == -1 or options.size() < best_options.size():
			best = i
			best_options = options
			if options.size() == 1:
				break
	if best == -1:
		return 1
	var total := 0
	for d in best_options:
		grid[best] = d
		total += _count_solutions(grid, limit - total)
		if total >= limit:
			break
	grid[best] = 0
	return total


func _shuffle(list: Array[int]) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var t := list[i]
		list[i] = list[j]
		list[j] = t


# --- Input -------------------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	var step := Vector2i.ZERO
	if event.is_action_pressed("move_left", true):
		step = Vector2i(-1, 0)
	elif event.is_action_pressed("move_right", true):
		step = Vector2i(1, 0)
	elif event.is_action_pressed("move_up", true):
		step = Vector2i(0, -1)
	elif event.is_action_pressed("move_down", true):
		step = Vector2i(0, 1)
	if _solved:
		if event.is_action_pressed("talk"):
			_new_puzzle()
		return
	if _picking:
		if step != Vector2i.ZERO:
			var p := Vector2i(_pick % 3, _pick / 3) + step
			_pick = clampi(p.y, 0, 2) * 3 + clampi(p.x, 0, 2)
		elif event.is_action_pressed("talk"):
			_place(_pick + 1)
		elif event.is_action_pressed("fart"):
			_place(0)
		queue_redraw()
		return
	if step != Vector2i.ZERO:
		_cursor = Vector2i(wrapi(_cursor.x + step.x, 0, 9), wrapi(_cursor.y + step.y, 0, 9))
	elif event.is_action_pressed("talk"):
		var i := _cursor.y * 9 + _cursor.x
		if not _givens[i]:
			_picking = true
			_pick = _board[i] - 1 if _board[i] > 0 else 4
	elif event.is_action_pressed("fart"):
		_pip_hint()
	queue_redraw()


func _place(value: int) -> void:
	_board[_cursor.y * 9 + _cursor.x] = value
	_picking = false
	if not _board.has(0):
		if _board == _solution:
			_solved = true
			_bubble.text = "SOLVED! I helped. You're welcome. (A for another)"
		else:
			_bubble.text = "Hmm, it's full but something's off. Not my fault, I wasn't looking."


## Pip picks an empty cell and names a symbol with total confidence. Usually it's wrong, but never a symbol
## already in that row, column or box, so it sounds plausible. One time in six he's accidentally right.
func _pip_hint() -> void:
	var empty: Array[int] = []
	for i in 81:
		if _board[i] == 0:
			empty.append(i)
	if empty.is_empty():
		_bubble.text = "It's all full! Unless... no, it's full."
		return
	var i := empty[_rng.randi() % empty.size()]
	var right := _solution[i]
	var plausible: Array[int] = []
	for d in range(1, 10):
		if d != right and _allowed(_board, i, d):
			plausible.append(d)
	_hint_cell = i
	_cursor = Vector2i(i % 9, i / 9)
	if plausible.is_empty() or _rng.randf() < 1.0 / 6.0:
		_hint_symbol = right
		_bubble.text = _sentence((PIP_RIGHT[_rng.randi() % PIP_RIGHT.size()] as String) % _symbol_name(right))
	else:
		_hint_symbol = plausible[_rng.randi() % plausible.size()]
		_bubble.text = _sentence((PIP_LINES[_rng.randi() % PIP_LINES.size()] as String) % _symbol_name(_hint_symbol))
	_live.restart()
	var t := create_tween()
	t.tween_property(_pip, "scale", Vector2(1.45, 1.25), 0.1)
	t.tween_property(_pip, "scale", Vector2.ONE * 1.35, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _sentence(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


func _symbol_name(d: int) -> String:
	return SYMBOLS[d - 1]


func _process(delta: float) -> void:
	_live.step(Vector2(-0.6, 1.0), "idle", 1.0, delta)


# --- Drawing -----------------------------------------------------------------------------------------------

func _draw() -> void:
	# Mossy backdrop, then the rock slab with scratched lines.
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.55, 0.66, 0.45))
	var slab := Rect2(ORIGIN - Vector2(40, 40), Vector2(CELL * 9 + 80, CELL * 9 + 80))
	draw_rect(slab.grow(8), Color(0.3, 0.3, 0.3))
	draw_rect(slab, Color(0.7, 0.68, 0.64))
	for k in 14:
		var y := slab.position.y + 30 + k * 62.0
		draw_line(Vector2(slab.position.x + 10, y), Vector2(slab.position.x + 60 + (k * 37) % 120, y + 8), Color(0.62, 0.6, 0.56), 3.0)
	# Speech bubble behind Pip's words.
	var bubble := Rect2(_bubble.position - Vector2(24, 20), _bubble.size + Vector2(48, 40))
	draw_rect(bubble.grow(4), Color(0.16, 0.1, 0.09))
	draw_rect(bubble, Color(1, 0.98, 0.92))
	draw_colored_polygon(PackedVector2Array([bubble.end - Vector2(260, 0), bubble.end - Vector2(200, 0), Vector2(1520, 560)]), Color(1, 0.98, 0.92))

	var clashes := _clashes() if show_clashes else {}
	for r in 9:
		for c in 9:
			var i := r * 9 + c
			var rect := Rect2(ORIGIN + Vector2(c, r) * CELL, Vector2(CELL, CELL))
			if i == _hint_cell:
				draw_rect(rect, Color(1.0, 0.85, 0.5, 0.6))
			if Vector2i(c, r) == _cursor:
				draw_rect(rect, Color(0.95, 0.95, 0.7, 0.9))
			if _givens[i]:
				draw_rect(rect.grow(-3), Color(0, 0, 0, 0.07))
			if i == _hint_cell and _board[i] == 0 and _hint_symbol > 0:
				# Pip's suggestion, faint, until something is placed there.
				draw_set_transform(rect.get_center(), 0.0, Vector2.ONE * 0.6)
				_draw_symbol(_hint_symbol, Vector2.ZERO, CELL * 0.36, true)
				draw_set_transform(Vector2.ZERO)
			if _board[i] > 0:
				_draw_symbol(_board[i], rect.get_center(), CELL * 0.36, not _givens[i])
				if clashes.has(i):
					draw_circle(rect.position + Vector2(CELL - 14, 14), 8.0, Color(0.85, 0.15, 0.1))
	# Scratched grid lines, thicker between boxes.
	for k in 10:
		var w := 6.0 if k % 3 == 0 else 2.0
		var col := Color(0.25, 0.22, 0.2)
		draw_line(ORIGIN + Vector2(k * CELL, 0), ORIGIN + Vector2(k * CELL, CELL * 9), col, w)
		draw_line(ORIGIN + Vector2(0, k * CELL), ORIGIN + Vector2(CELL * 9, k * CELL), col, w)
	var cur := Rect2(ORIGIN + Vector2(_cursor) * CELL, Vector2(CELL, CELL))
	draw_rect(cur.grow(-2), Color(0.85, 0.3, 0.1), false, 5.0)

	if _picking:
		var at := cur.get_center() - Vector2(1.5, 1.5) * CELL * 0.95
		at.x = clampf(at.x, 10, SIZE.x - CELL * 3)
		at.y = clampf(at.y, 10, SIZE.y - CELL * 3)
		var panel := Rect2(at, Vector2(CELL, CELL) * 2.85)
		draw_rect(panel.grow(10), Color(0.16, 0.1, 0.09))
		draw_rect(panel, Color(1, 0.98, 0.92))
		for k in 9:
			var r := Rect2(at + Vector2(k % 3, k / 3) * CELL * 0.95, Vector2(CELL, CELL) * 0.95)
			if k == _pick:
				draw_rect(r.grow(-3), Color(1.0, 0.85, 0.5))
			_draw_symbol(k + 1, r.get_center(), CELL * 0.32, false)


func _clashes() -> Dictionary:
	var out := {}
	for i in 81:
		var d := _board[i]
		if d == 0:
			continue
		_board[i] = 0
		if not _allowed(_board, i, d):
			out[i] = true
		_board[i] = d
	return out


## The nine symbols, drawn simply: placed symbols get a scratchier, thinner ink than the givens.
func _draw_symbol(d: int, at: Vector2, s: float, placed: bool) -> void:
	var ink := Color(0.16, 0.1, 0.09) if not placed else Color(0.2, 0.25, 0.55)
	var w := 4.0
	match d:
		1:  # mushroom
			draw_rect(Rect2(at + Vector2(-s * 0.2, -s * 0.1), Vector2(s * 0.4, s * 0.8)), Color(0.97, 0.93, 0.85))
			draw_rect(Rect2(at + Vector2(-s * 0.2, -s * 0.1), Vector2(s * 0.4, s * 0.8)), ink, false, w)
			var cap := _arc(at + Vector2(0, -s * 0.05), s * 0.85, PI, TAU)
			draw_colored_polygon(cap, Color(0.88, 0.18, 0.15))
			draw_polyline(cap + PackedVector2Array([cap[0]]), ink, w)
			draw_circle(at + Vector2(-s * 0.35, -s * 0.4), s * 0.12, Color.WHITE)
			draw_circle(at + Vector2(s * 0.3, -s * 0.55), s * 0.1, Color.WHITE)
		2:  # ice cream
			var cone := PackedVector2Array([at + Vector2(-s * 0.45, 0), at + Vector2(s * 0.45, 0), at + Vector2(0, s)])
			draw_colored_polygon(cone, Color(0.86, 0.62, 0.32))
			draw_polyline(cone + PackedVector2Array([cone[0]]), ink, w)
			draw_circle(at + Vector2(0, -s * 0.25), s * 0.5, ink)
			draw_circle(at + Vector2(0, -s * 0.25), s * 0.5 - w, Color(1.0, 0.65, 0.75))
		3:  # frog
			draw_circle(at + Vector2(0, s * 0.15), s * 0.75, ink)
			draw_circle(at + Vector2(0, s * 0.15), s * 0.75 - w, Color(0.45, 0.72, 0.3))
			for sx: float in [-0.4, 0.4]:
				draw_circle(at + Vector2(s * sx, -s * 0.55), s * 0.25, ink)
				draw_circle(at + Vector2(s * sx, -s * 0.55), s * 0.25 - w, Color.WHITE)
				draw_circle(at + Vector2(s * sx, -s * 0.55), s * 0.1, ink)
			draw_arc(at + Vector2(0, s * 0.1), s * 0.4, 0.3, PI - 0.3, 12, ink, w)
		4:  # firefly
			draw_circle(at + Vector2(0, s * 0.3), s * 0.55, Color(1.0, 0.95, 0.4, 0.45))
			draw_circle(at + Vector2(0, s * 0.3), s * 0.3, Color(1.0, 0.9, 0.3))
			draw_circle(at + Vector2(0, -s * 0.25), s * 0.28, ink)
			draw_line(at + Vector2(-s * 0.1, -s * 0.45), at + Vector2(-s * 0.35, -s * 0.85), ink, w)
			draw_line(at + Vector2(s * 0.1, -s * 0.45), at + Vector2(s * 0.35, -s * 0.85), ink, w)
			draw_arc(at + Vector2(-s * 0.4, -s * 0.1), s * 0.3, 0, TAU, 14, ink, w * 0.7)
			draw_arc(at + Vector2(s * 0.4, -s * 0.1), s * 0.3, 0, TAU, 14, ink, w * 0.7)
		5:  # pom-pom
			for k in 10:
				var a := k * TAU / 10.0
				draw_circle(at + Vector2(cos(a), sin(a)) * s * 0.55, s * 0.3, ink)
			for k in 10:
				var a := k * TAU / 10.0
				draw_circle(at + Vector2(cos(a), sin(a)) * s * 0.55, s * 0.3 - w, Color(1.0, 0.95, 0.85))
			draw_circle(at, s * 0.55, Color(1.0, 0.95, 0.85))
		6:  # lily pad
			var pad := _arc(at, s * 0.85, 0.35, TAU - 0.35)
			pad.append(at)
			draw_colored_polygon(pad, Color(0.35, 0.6, 0.3))
			draw_polyline(pad + PackedVector2Array([pad[0]]), ink, w)
			draw_circle(at + Vector2(-s * 0.2, -s * 0.2), s * 0.22, Color(1.0, 0.75, 0.85))
		7:  # cattail
			draw_line(at + Vector2(0, s), at + Vector2(0, -s), ink, w + 2)
			draw_line(at + Vector2(0, s), at + Vector2(0, -s), Color(0.4, 0.6, 0.25), w - 1)
			var head := Rect2(at + Vector2(-s * 0.2, -s * 0.7), Vector2(s * 0.4, s * 0.9))
			draw_rect(head, Color(0.5, 0.3, 0.16))
			draw_rect(head, ink, false, w)
			draw_line(at + Vector2(0, s * 0.6), at + Vector2(s * 0.6, -s * 0.1), Color(0.4, 0.6, 0.25), w)
		8:  # acorn
			var nut := _arc(at + Vector2(0, s * 0.05), s * 0.55, 0, PI)
			nut.append(at + Vector2(-s * 0.55, s * 0.05))
			draw_colored_polygon(nut, Color(0.78, 0.55, 0.3))
			draw_polyline(nut, ink, w)
			var cup := _arc(at + Vector2(0, s * 0.05), s * 0.62, PI, TAU)
			draw_colored_polygon(cup, Color(0.48, 0.33, 0.2))
			draw_polyline(cup + PackedVector2Array([cup[0]]), ink, w)
			draw_line(at + Vector2(0, -s * 0.55), at + Vector2(s * 0.15, -s * 0.85), ink, w)
		9:  # snail
			draw_circle(at + Vector2(s * 0.1, -s * 0.05), s * 0.6, ink)
			draw_circle(at + Vector2(s * 0.1, -s * 0.05), s * 0.6 - w, Color(0.85, 0.65, 0.4))
			draw_arc(at + Vector2(s * 0.1, -s * 0.05), s * 0.3, 0, TAU * 0.8, 16, ink, w)
			draw_line(at + Vector2(-s * 0.9, s * 0.55), at + Vector2(s * 0.8, s * 0.55), ink, w + 2)
			draw_line(at + Vector2(-s * 0.7, s * 0.5), at + Vector2(-s * 0.85, -s * 0.2), ink, w)
			draw_circle(at + Vector2(-s * 0.85, -s * 0.2), s * 0.08, ink)


func _arc(centre: Vector2, r: float, from: float, to: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 17:
		var a := lerpf(from, to, k / 16.0)
		pts.append(centre + Vector2(cos(a), sin(a)) * r)
	return pts
