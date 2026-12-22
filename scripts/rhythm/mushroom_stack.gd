extends RhythmStage
## Mushroom stacking: a falling-block prototype in Pip's own shapes (Later: Minigames, theme 1 on its card).
## Lumpy mushrooms fall into a 9-wide basket in time with the music, one row per beat (faster each level).
## Fill a row and Pip eats it. Hard-drop on the beat for a double score. Throwaway; not the slice.
##
## Its own pieces, none of the classic seven: a button pair, a puffball corner, a morel stalk, a toadstool,
## a chanterelle, a fairy ring, an oyster cluster and a bracket fungus. Its own well size (9 x 15), its own tune.
## Controls (input actions only): left / right move, up turns, down drops faster, talk (A / Space) drops
## straight down, fart (X / Q) turns the other way. Esc / B goes back to the rhythm menu.

const COLS := 9
const ROWS := 15
const CELL := 60.0
const ORIGIN := Vector2(690, 130)
## Rows cleared per level; each level halves how many beats a row takes (down to a quarter beat).
const LINES_PER_LEVEL := 6
const POINTS := [0, 100, 250, 450, 700, 1000]

## name, cells (x, y), cap colour
const PIECES := [
	["Button pair", [Vector2i(0, 0), Vector2i(1, 0)], Color(0.95, 0.85, 0.6)],
	["Puffball", [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)], Color(0.92, 0.9, 0.82)],
	["Morel", [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2)], Color(0.6, 0.45, 0.3)],
	["Toadstool", [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(1, 2)], Color(0.88, 0.2, 0.18)],
	["Chanterelle", [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)], Color(0.98, 0.7, 0.2)],
	["Fairy ring", [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2)], Color(0.75, 0.55, 0.85)],
	["Oyster", [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2)], Color(0.7, 0.75, 0.8)],
	["Bracket", [Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)], Color(0.55, 0.35, 0.2)],
]

var _grid: Array = []  # ROWS rows of COLS cells: null or a Color
var _piece: Array[Vector2i] = []
var _piece_colour := Color.WHITE
var _piece_name := ""
var _pos := Vector2i.ZERO
var _next := 0
var _bag: Array[int] = []
var _lines := 0
var _level := 1
var _over := false
var _next_fall := 0.0
var _clearing: Array[int] = []
var _clear_until := 0.0
var _hold_dir := 0
var _hold_time := 0.0
var _pip: AnimatedSprite2D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	backdrop = load("res://assets/screens/marsh/marsh_willow_bg.jpg")
	backdrop_dim = 0.55
	super()
	_rng.randomize()
	for r in ROWS:
		var row: Array = []
		row.resize(COLS)
		_grid.append(row)
	_pip = AnimatedSprite2D.new()
	_pip.sprite_frames = load("res://assets/pip/pip_frames.tres")
	_pip.offset = Vector2(0, -117)
	_pip.position = Vector2(1480, 1000)
	_pip.scale = Vector2(1.5, 1.5)
	_pip.animation = &"idle_down"
	_pip.play()
	add_child(_pip)
	_next = _draw_from_bag()
	clock.lead_in = 0.5
	play_music(_song())
	_spawn()


## Our own jaunty tune in A minor, 112 bpm, 32 beats.
func _song() -> Dictionary:
	var lead := "a-e-a-B-C-B-a-g-|e-g-a---e---a---|f-a-C-a-g-e-d-e-|g-f-e-d-e-------"
	lead += "|C-B-a-B-C-E-D-C-|B-a-g-a-B---e---|a-C-B-a-g-a-f-e-|d-e-f-g-a-------"
	var bass := "a.E.a.E.|a.E.a.E.|f.C.f.C.|e.B.e.B.|a.E.a.E.|g.D.g.D.|f.C.f.C.|e.B.a.E."
	return {
		"bpm": 112, "beats": 32,
		"tracks": [
			{"wave": "square", "vol": 0.13, "notes": ChipSynth.notes_from(lead.replace("|", ""), 0.25, 4)},
			{"wave": "tri", "vol": 0.4, "notes": ChipSynth.notes_from(bass.replace("|", ""), 0.5, 2)},
			{"wave": "kick", "vol": 0.45, "notes": ChipSynth.notes_from("x.x.x.x.x.x.x.x.x.x.x.x.x.x.x.x.", 1.0)},
			{"wave": "hat", "vol": 0.14, "notes": ChipSynth.notes_from(".x".repeat(64), 0.5)},
		],
	}


## Shuffled bag, so every shape turns up once per round of eight.
func _draw_from_bag() -> int:
	if _bag.is_empty():
		for i in PIECES.size():
			_bag.append(i)
		for i in range(_bag.size() - 1, 0, -1):
			var j := _rng.randi_range(0, i)
			var t := _bag[i]
			_bag[i] = _bag[j]
			_bag[j] = t
	return _bag.pop_back()


func _spawn() -> void:
	var p: Array = PIECES[_next]
	_next = _draw_from_bag()
	_piece.clear()
	for c: Vector2i in p[1]:
		_piece.append(c)
	_piece_name = p[0]
	_piece_colour = p[2]
	_pos = Vector2i((COLS - _width(_piece)) / 2, 0)
	_next_fall = clock.beat_now() + _beats_per_row()
	if not _fits(_piece, _pos):
		_over = true
		popup("Pip is stuffed!", Vector2(960, 500), Color(1, 0.8, 0.5))


func _beats_per_row() -> float:
	return maxf(0.25, 1.0 / pow(2.0, (_level - 1) / 2.0)) * (1.6 if MinigameAssist.easy() else 1.0)


func _width(cells: Array[Vector2i]) -> int:
	var w := 0
	for c in cells:
		w = maxi(w, c.x + 1)
	return w


func _fits(cells: Array[Vector2i], at: Vector2i) -> bool:
	for c in cells:
		var p := c + at
		if p.x < 0 or p.x >= COLS or p.y >= ROWS:
			return false
		if p.y >= 0 and _grid[p.y][p.x] != null:
			return false
	return true


func _rotated(cells: Array[Vector2i], clockwise: bool) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var lo := Vector2i(99, 99)
	for c in cells:
		var r := Vector2i(-c.y, c.x) if clockwise else Vector2i(c.y, -c.x)
		out.append(r)
		lo = Vector2i(mini(lo.x, r.x), mini(lo.y, r.y))
	for i in out.size():
		out[i] -= lo
	return out


func _turn(clockwise: bool) -> void:
	var r := _rotated(_piece, clockwise)
	for kick: int in [0, -1, 1, -2, 2]:
		if _fits(r, _pos + Vector2i(kick, 0)):
			_piece = r
			_pos += Vector2i(kick, 0)
			return


func _move(dx: int) -> bool:
	if _fits(_piece, _pos + Vector2i(dx, 0)):
		_pos.x += dx
		return true
	return false


func _process(delta: float) -> void:
	super(delta)
	if _over or not clock.running:
		return
	var b := clock.beat_now()
	if not _clearing.is_empty():
		if b >= _clear_until:
			_finish_clear()
		return
	# Held left / right repeats after a short pause.
	var dir := int(Input.is_action_pressed("move_right")) - int(Input.is_action_pressed("move_left"))
	if dir != 0 and dir == _hold_dir:
		_hold_time += delta
		if _hold_time > 0.22:
			_hold_time = 0.17
			_move(dir)
	else:
		_hold_dir = dir
		_hold_time = 0.0
	var step := _beats_per_row()
	if Input.is_action_pressed("move_down"):
		step = minf(step, 0.125)
		_next_fall = minf(_next_fall, b + step)
	if b >= _next_fall:
		_next_fall += step
		if _next_fall < b:
			_next_fall = b + step
		if _fits(_piece, _pos + Vector2i(0, 1)):
			_pos.y += 1
		else:
			_lock(false)


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if _over:
		if event.is_action_pressed("talk"):
			get_tree().reload_current_scene()
		return
	if not _clearing.is_empty():
		return
	if event.is_action_pressed("move_left"):
		_move(-1)
	elif event.is_action_pressed("move_right"):
		_move(1)
	elif event.is_action_pressed("move_up"):
		_turn(true)
	elif event.is_action_pressed("fart"):
		_turn(false)
	elif event.is_action_pressed("talk"):
		while _fits(_piece, _pos + Vector2i(0, 1)):
			_pos.y += 1
		_lock(true)


## Sets the piece into the basket; a hard drop on the beat scores double.
func _lock(dropped: bool) -> void:
	var on_beat := false
	if dropped:
		var j := clock.judge(roundf(clock.beat_now()))
		on_beat = j[0] != "miss"
		if on_beat:
			popup("On the beat!", _cell_centre(_pos + Vector2i(1, 0)), Color(1, 0.95, 0.4))
	for c in _piece:
		var p := c + _pos
		if p.y >= 0:
			_grid[p.y][p.x] = _piece_colour
	shake(0.25 if dropped else 0.1)
	_clearing.clear()
	for r in ROWS:
		if not _grid[r].has(null):
			_clearing.append(r)
	if _clearing.is_empty():
		_spawn()
		return
	var gained: int = POINTS[mini(_clearing.size(), POINTS.size() - 1)] * _level * (2 if on_beat else 1)
	score += gained
	_lines += _clearing.size()
	popup(["", "Nom!", "Nom nom!", "NOM NOM NOM!", "Burp!", "BURP!"][mini(_clearing.size(), 5)], Vector2(1480, 560), Color(1, 0.85, 0.5))
	popup("+%d" % gained, Vector2(1480, 640), Color(1, 1, 1))
	# The rows flash for half a beat, then Pip eats them.
	_clear_until = clock.beat_now() + 0.5
	_munch()


func _finish_clear() -> void:
	for r in _clearing:
		_grid.remove_at(r)
		var row: Array = []
		row.resize(COLS)
		_grid.insert(0, row)
	_clearing.clear()
	var level := 1 + _lines / LINES_PER_LEVEL
	if level > _level:
		_level = level
		popup("Level %d: faster!" % _level, Vector2(960, 560), Color(0.6, 1, 0.8))
	_spawn()


func _munch() -> void:
	var tw := create_tween()
	tw.tween_property(_pip, "scale", Vector2(1.75, 1.3), 0.07)
	tw.tween_property(_pip, "scale", Vector2(1.4, 1.65), 0.08)
	tw.tween_property(_pip, "scale", Vector2(1.5, 1.5), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _cell_centre(p: Vector2i) -> Vector2:
	return ORIGIN + (Vector2(p) + Vector2(0.5, 0.5)) * CELL


func _draw() -> void:
	var b := clock.beat_now()
	# The basket.
	var well := Rect2(ORIGIN, Vector2(COLS, ROWS) * CELL)
	draw_rect(well.grow(14), Color(0.45, 0.3, 0.16))
	draw_rect(well, Color(0.08, 0.07, 0.05, 0.85))
	for x in range(1, COLS):
		draw_line(ORIGIN + Vector2(x * CELL, 0), ORIGIN + Vector2(x * CELL, ROWS * CELL), Color(1, 1, 1, 0.04), 2.0)
	# A beat light on the basket's rim.
	draw_rect(Rect2(ORIGIN + Vector2(0, -14), Vector2(COLS * CELL, 8)), Color(1, 0.9, 0.5, 0.2 + 0.7 * pulse))
	for r in ROWS:
		var flashing := _clearing.has(r)
		for x in COLS:
			if _grid[r][x] != null:
				var c: Color = _grid[r][x]
				if flashing:
					c = c.lerp(Color.WHITE, 0.5 + 0.5 * sin(b * TAU * 4.0))
				_mushroom(_cell_centre(Vector2i(x, r)), c, 1.0)
	if not _over and _clearing.is_empty():
		# Where it would land, faintly.
		var ghost := _pos
		while _fits(_piece, ghost + Vector2i(0, 1)):
			ghost.y += 1
		for c in _piece:
			_mushroom(_cell_centre(c + ghost), Color(_piece_colour, 0.18), 1.0)
		for c in _piece:
			if c.y + _pos.y >= 0:
				_mushroom(_cell_centre(c + _pos), _piece_colour, 1.0)
	# Next piece and numbers, on the left.
	text_at("Next", Vector2(450, 200), 34, Color(1, 0.95, 0.8))
	var np: Array = PIECES[_next]
	for c: Vector2i in np[1]:
		_mushroom(Vector2(390, 250) + (Vector2(c) + Vector2(0.5, 0.5)) * 50.0, np[2], 0.82)
	text_at(np[0], Vector2(450, 450), 26, Color(1, 1, 1, 0.7), 5)
	text_at("Level %d" % _level, Vector2(450, 560), 40, Color(0.7, 1, 0.8))
	text_at("Rows eaten %d" % _lines, Vector2(450, 620), 32, Color(1, 1, 1, 0.85))
	text_at("Score %d" % score, Vector2(450, 680), 32, Color(1, 0.95, 0.8))
	if _over:
		draw_rect(Rect2(0, 0, 1920, 1080), Color(0, 0, 0, 0.55))
		text_at("Pip is stuffed!", Vector2(960, 420), 90, Color(1, 0.85, 0.5))
		text_at("Score %d    Rows eaten %d" % [score, _lines], Vector2(960, 540), 50)
		text_at("A / Space: stack again", Vector2(960, 640), 34, Color(1, 1, 1, 0.7))
	var was_score := show_score
	show_score = false
	draw_hud("Mushroom stacking", "Left / Right: move   Up: turn   Down: faster   A / Space: drop   X / Q: turn back")
	show_score = was_score


## One lumpy mushroom cap filling a cell, with spots.
func _mushroom(at: Vector2, colour: Color, size: float) -> void:
	var s := CELL * 0.5 * size
	var rim := colour.darkened(0.35)
	rim.a = colour.a
	draw_circle(at + Vector2(0, s * 0.08), s * 0.98, rim)
	draw_circle(at, s * 0.9, colour)
	draw_circle(at + Vector2(-s * 0.3, -s * 0.35), s * 0.32, Color(1, 1, 1, 0.22 * colour.a))
	var spot := Color(1, 0.97, 0.9, 0.85 * colour.a)
	draw_circle(at + Vector2(s * 0.35, -s * 0.15), s * 0.16, spot)
	draw_circle(at + Vector2(-s * 0.15, s * 0.35), s * 0.12, spot)
