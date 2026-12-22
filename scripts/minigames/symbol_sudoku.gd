extends Control
## Symbol sudoku, the badger's rock in the Lantern Market. Pip can't do numbers, so the 9x9 grid uses nine marsh
## symbols. A fresh puzzle each time, always with one solution, scratched into a rock, with Pip beside it offering
## confidently wrong hints. Three difficulties, picked on the rock:
##   Tadpole: about 40 givens, and every step is a cell with only one symbol left (naked singles).
##   Frog:    about 32 givens, and it needs "this symbol fits only one place in this row/column/box" (hidden singles).
##   Toad:    about 25 givens, and singles alone get stuck: it needs deeper reasoning or a careful guess.
## Each level is checked by a small solver that only knows the moves that level allows.
## Nobody can get stuck: every third time he's asked, Pip peeks at the answers and is right, and he starts with any
## symbol that's wrong. In easy mode (MinigameAssist) he always peeks.
## The puzzle in hand is kept in the save after every move, so the rock offers to carry on with it next time.
## Controls: move_* moves (held, it repeats: MenuNav). talk opens the 3x3 symbol picker on a cell and places the
## symbol; fart asks Pip, or rubs a symbol out in the picker. ui_cancel closes the picker, then goes back to the
## choice, then leaves (held, it leaves at any time: MinigameLink).

const COIN := preload("res://assets/minigames/platformer/kenney/coin.ogg")
const PLOP := preload("res://assets/audio/skim/plop.ogg")
const SCRATCH := preload("res://assets/audio/skim/skip_1.ogg")
const TOOT := preload("res://assets/pip/fart.wav")

## Symbols, in picker order (the picker is laid out 3x3 like a phone keypad).
const SYMBOLS := ["mushroom", "ice cream", "frog", "firefly", "pom-pom", "lily pad", "cattail", "acorn", "snail"]
const SIZE := Vector2(1920, 1080)
const CELL := 96.0
const ORIGIN := Vector2(300, 108)
const SLAB := Rect2(260, 68, CELL * 9 + 80, CELL * 9 + 80)
const PIP_AT := Vector2(1560, 690)
const PIP_SCALE := 1.35

const INK := Color(0.16, 0.1, 0.09)
const STONE := Color(0.7, 0.68, 0.64)
const CREAM := Color(1, 0.98, 0.92)
const GOLD := Color(1.0, 0.85, 0.5)
const RED := Color(0.85, 0.15, 0.1)

## Every this many asks, Pip peeks at the answers.
const PEEK_EVERY := 3
## Seconds a win ignores talk, so a press meant for the last symbol doesn't skip it.
const WIN_PAUSE := 1.0
## Seconds a symbol takes to pop in, and a finished row, column or box to flash.
const POP := 0.25
const FLASH := 0.7

const DONE_FLAG := "symbol_sudoku_done"
## Followed by the level's number: how many of that level have been solved.
const SOLVED_FLAG := "symbol_sudoku_solved_"
## The unfinished puzzle: "level|solution|givens|board", the last three as 81 digits.
const KEPT_FLAG := "symbol_sudoku_kept"

## [name, givens to aim for, hardest move the solver may use, chance Pip's hint is right, Pip's blurb].
## Moves: 1 naked singles only, 2 naked and hidden singles, 3 anything (and singles alone must not be enough).
const LEVELS := [
	["Tadpole", 40, 1, 0.5, "Tadpole: lots of symbols to start. Every empty spot has only one thing that fits. Even I could do it."],
	["Frog", 32, 2, 0.25, "Frog: you'll have to find where a symbol MUST go in a row or a box. Proper thinking. I'll supervise."],
	["Toad", 25, 3, 1.0 / 6.0, "Toad: the grumpy one. The easy tricks run out halfway. I've never finished one. Nobody has. Probably."],
]

## Which level to start on: -1 asks on the rock first; 0-2 skips straight to Tadpole, Frog or Toad.
@export_range(-1, 2) var difficulty := -1
## Mark symbols that clash with another in their row, column or box.
@export var show_clashes := true
## Seed for the puzzle; 0 makes a new one each run.
@export var puzzle_seed := 0

## {a} is the symbol with its article, {n} without.
const PIP_LINES := [
	"Obviously {a}. I can smell it.",
	"{n}. Trust me, I'm basically a professor.",
	"That one's {a}. Christine told me. Probably.",
	"Ooh! {a}! I'd bet my pom-pom on it.",
	"{n} goes there. Don't check, just believe.",
	"I counted on my toes. {n}.",
]
const PIP_RIGHT := [
	"...wait, is that actually right? {n}? Huh.",
	"{n}. Even I'm surprised.",
]
const PIP_PEEKED := [
	"Fine. I peeked at the back of the rock. It's {a}. Really.",
	"Don't tell the badger, but I looked. {a}. Honest.",
]
const PIP_WRONG_ONE := "I peeked at the back of the rock. That {n} is wrong. It wasn't me."

var _rng := RandomNumberGenerator.new()
## choose, making (a puzzle, on another thread), playing, picking (a symbol), won, leaving
var _state := "choose"
var _row := 0                    # the row picked on the choice
var _level := 0
var _solution: Array[int] = []   # 81 values 1..9
var _givens: Array[bool] = []
var _board: Array[int] = []      # 0 empty
var _made := {}                  # what the maker's thread hands back
var _task := -1
var _cursor := Vector2i(4, 4)
var _pick := 4                   # 0..8 in the picker
var _hint_cell := -1
var _hint_symbol := 0
var _hint_true := false
var _asks := 0
var _won_for := 0.0
var _pops := {}                  # cell -> seconds left of its pop
var _flashes := {}               # cell -> seconds left of its flash
var _shown_pad := false
var _nav: MenuNav
var _live: PipLive3D
var _pip: Sprite2D
var _pip_tween: Tween
var _bubble: Label
var _status: Label
var _prompts: Label
var _unit_cache: Array = []  # rows, columns and boxes (_units)


func _ready() -> void:
	if puzzle_seed != 0:
		_rng.seed = puzzle_seed
	else:
		_rng.randomize()
	size = SIZE
	var scenery := Control.new()
	scenery.show_behind_parent = true
	scenery.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scenery.draw.connect(_draw_scenery.bind(scenery))
	add_child(scenery)
	_live = PipLive3D.new()
	add_child(_live)
	_pip = Sprite2D.new()
	_pip.texture = _live.viewport.get_texture()
	_pip.position = PIP_AT
	_pip.scale = Vector2.ONE * PIP_SCALE
	add_child(_pip)
	_bubble = _make_label(36, Rect2(1270, 150, 580, 290))
	_bubble.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status = _make_label(40, Rect2(1246, 56, 628, 56))
	_prompts = _make_label(34, Rect2(1246, 940, 628, 118))
	_prompts.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_nav = MenuNav.new()
	_nav.moved.connect(_on_moved)
	add_child(_nav)
	_nav.process_mode = Node.PROCESS_MODE_INHERIT  # a held direction stops with the game when it's paused
	_board.resize(81)
	_board.fill(0)
	_givens.resize(81)
	_givens.fill(false)
	if difficulty >= 0:
		_start(difficulty)
	else:
		_choose()


func _exit_tree() -> void:
	if _task != -1:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED and _nav != null:
		_nav.rest()  # a direction let go behind the pause menu


## Back to the rock's choice: the unfinished puzzle first, if there is one.
func _choose() -> void:
	_state = "choose"
	_row = 0 if _has_kept() else _level
	_say_row()
	_refresh()


## The rows of the choice: -1 carries on, 0 to 2 start a level.
func _rows() -> Array[int]:
	var rows: Array[int] = [0, 1, 2]
	if _has_kept():
		rows.push_front(-1)
	return rows


func _say_row() -> void:
	var level := _rows()[_row]
	_bubble.text = LEVELS[level][4] if level >= 0 else "That's the one we started! I didn't touch it. I licked it once."


func _start(level: int) -> void:
	_level = level
	_state = "making"
	_bubble.text = "Hold on. Scratching..."
	_play(SCRATCH, 0.8)
	_task = WorkerThreadPool.add_task(_make_puzzle.bind(level))
	_refresh()


func _puzzle_made() -> void:
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_board = _made.puzzle
	_solution = _made.solution
	_givens.clear()
	for v in _board:
		_givens.append(v != 0)
	_cursor = Vector2i(4, 4)
	_keep()
	_begin("I scratched this %s one myself. Stuck? Ask me! If I'm wrong, ask again. I'll crack and look at the answers."
			% _level_word())


func _begin(line: String) -> void:
	_state = "playing"
	_hint_cell = -1
	_asks = 0
	_pops.clear()
	_flashes.clear()
	_bubble.text = line
	_refresh()


func _level_word() -> String:
	return (LEVELS[_level][0] as String).to_lower()


# --- The unfinished puzzle, kept in the save ---------------------------------------------------------------

func _keep() -> void:
	var givens := ""
	for g in _givens:
		givens += "1" if g else "0"
	GameState.set_flag(KEPT_FLAG, "%d|%s|%s|%s" % [_level, "".join(_solution), givens, "".join(_board)])


func _has_kept() -> bool:
	return not _kept().is_empty()


## The kept puzzle as {level, solution, givens, board}, or {} if there is none or it doesn't add up.
func _kept() -> Dictionary:
	var parts := str(GameState.get_flag(KEPT_FLAG, "")).split("|")
	if parts.size() != 4 or not parts[0].is_valid_int() or int(parts[0]) < 0 or int(parts[0]) >= LEVELS.size():
		return {}
	var solution: Array[int] = []
	var givens: Array[bool] = []
	var board: Array[int] = []
	for k in [1, 2, 3]:
		if parts[k].length() != 81 or not parts[k].is_valid_int():
			return {}
	for i in 81:
		solution.append(int(parts[1][i]))
		givens.append(parts[2][i] == "1")
		board.append(int(parts[3][i]))
		if givens[i] and board[i] != solution[i]:
			return {}
	for i in 81:
		var d := solution[i]
		solution[i] = 0
		var fits := d > 0 and _allowed(solution, i, d)
		solution[i] = d
		if not fits:
			return {}
	return {"level": int(parts[0]), "solution": solution, "givens": givens, "board": board}


func _carry_on() -> void:
	var kept := _kept()
	_level = kept.level
	_solution = kept.solution
	_givens = kept.givens
	_board = kept.board
	_begin("Right where we left it. I'd nearly cracked it.")


# --- Words, prompts and sounds -----------------------------------------------------------------------------

func _make_label(font_size: int, box: Rect2) -> Label:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.position = box.position
	l.size = box.size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", INK)
	add_child(l)
	return l


## The first button or key the player has set for an action, for whatever they last touched.
func _key(action: StringName) -> String:
	return GameSettings.binding_name(action, _shown_pad).get_slice(" / ", 0).replace("Escape", "Esc")


## The status line, the prompts and the rock.
func _refresh() -> void:
	_shown_pad = ButtonHints.using_pad()
	var talk := _key(&"talk")
	var fart := _key(&"fart")
	var back := _key(&"ui_cancel")
	var level_name: String = LEVELS[_level][0]
	_status.text = ""
	match _state:
		"choose":
			_prompts.text = "%s: start" % talk
			if MinigameLink.active():
				_prompts.text += "      %s: leave" % back
		"playing":
			_status.text = "%s: %d to go" % [level_name, _board.count(0)]
			_prompts.text = "%s: scratch a symbol\n%s: ask Pip      %s: back" % [talk, fart, back]
		"picking":
			_status.text = "%s: %d to go" % [level_name, _board.count(0)]
			_prompts.text = "%s: this one\n%s: rub it out      %s: never mind" % [talk, fart, back]
		"won":
			_status.text = "%s: solved!" % level_name
			_prompts.text = "%s: another one" % talk
			if MinigameLink.active():
				_prompts.text += "      %s: leave" % back
		_:
			_prompts.text = ""
	queue_redraw()


func _play(stream: AudioStream, pitch := 1.0, volume_db := 0.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.pitch_scale = pitch
	p.volume_db = volume_db
	p.bus = GameSettings.bus("Effects")
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()


## Pip squashes and springs back, or hops for joy.
func _bounce(hops := 0) -> void:
	if _pip_tween:
		_pip_tween.kill()
	_pip.position = PIP_AT
	_pip.scale = Vector2(1.45, 1.25)
	_pip_tween = create_tween()
	_pip_tween.tween_property(_pip, "scale", Vector2.ONE * PIP_SCALE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for k in hops:
		_pip_tween.tween_property(_pip, "position:y", PIP_AT.y - 60.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_pip_tween.tween_property(_pip, "position:y", PIP_AT.y, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


# --- Puzzle -----------------------------------------------------------------------------------------------

## Runs on another thread (a Toad can take a while): touches only _rng, the unit cache and _made.
func _make_puzzle(level: int) -> void:
	var target: int = LEVELS[level][1]
	var moves: int = LEVELS[level][2]
	var best := {}
	var best_givens := 82
	# Each level must need its own hardest move, so Frog isn't secretly a Tadpole and Toad beats the singles
	# solver. A dig that the level below can finish is tried again (a few times, then the best one stands).
	for attempt in 8:
		var solution := _full_grid()
		var dug := _dig(solution, target, moves)
		var givens: int = 81 - dug.count(0)
		var ok := moves == 1 or _logic_solve(dug.duplicate(), moves - 1) < 81
		if ok or givens < best_givens:
			best = {"puzzle": dug, "solution": solution}
			best_givens = givens
		if ok:
			break
	_made = best


## The full grid with symbols taken away in a random order. Each removal is kept only if the puzzle can still be
## finished with the level's moves (Tadpole, Frog), or still has exactly one solution (Toad).
func _dig(solution: Array[int], target: int, moves: int) -> Array[int]:
	var puzzle: Array[int] = solution.duplicate()
	var order: Array[int] = []
	for i in 81:
		order.append(i)
	_shuffle(order)
	var givens := 81
	for i in order:
		if givens <= target:
			break
		var keep := puzzle[i]
		puzzle[i] = 0
		var fine := false
		if moves < 3:
			fine = _logic_solve(puzzle.duplicate(), moves) == 81
		else:
			var scratch: Array[int] = puzzle.duplicate()
			fine = _count_solutions(scratch, 2) == 1
		if fine:
			givens -= 1
		else:
			puzzle[i] = keep
	return puzzle


## Fills what it can with singles and returns how many cells are filled at the end (81: solved).
## moves 1: naked singles (a cell with one symbol left). moves 2: also hidden singles (a symbol with one place
## left in a row, column or box). Filling only forced cells means a full grid is the one and only solution.
func _logic_solve(grid: Array[int], moves: int) -> int:
	var progress := true
	while progress:
		progress = false
		for i in 81:
			if grid[i] != 0:
				continue
			var only := 0
			var count := 0
			for d in range(1, 10):
				if _allowed(grid, i, d):
					count += 1
					only = d
					if count > 1:
						break
			if count == 0:
				return 81 - grid.count(0) # a contradiction: stuck
			if count == 1:
				grid[i] = only
				progress = true
		if progress or moves < 2:
			continue
		for unit in _units():
			for d in range(1, 10):
				var spot := -1
				var places := 0
				for i: int in unit:
					if grid[i] == d:
						places = -1
						break
					if grid[i] == 0 and _allowed(grid, i, d):
						places += 1
						spot = i
				if places == 1:
					grid[spot] = d
					progress = true
	return 81 - grid.count(0)


## The 27 rows, columns and boxes, each as nine cell indices.
func _units() -> Array:
	if not _unit_cache.is_empty():
		return _unit_cache
	for k in 9:
		var row: Array[int] = []
		var col: Array[int] = []
		var box: Array[int] = []
		for j in 9:
			row.append(k * 9 + j)
			col.append(j * 9 + k)
			box.append(((k / 3) * 3 + j / 3) * 9 + (k % 3) * 3 + j % 3)
		_unit_cache.append_array([row, col, box])
	return _unit_cache


## Which moves a puzzle needs, for the test: "naked singles", "hidden singles" or "beyond singles".
func _grade(puzzle: Array[int]) -> String:
	if _logic_solve(puzzle.duplicate(), 1) == 81:
		return "naked singles"
	if _logic_solve(puzzle.duplicate(), 2) == 81:
		return "hidden singles"
	return "beyond singles"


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
	if ScreenChanger.busy or _state == "leaving" or _nav.feed(event) or event.is_echo():
		return
	if event.is_action_pressed("talk"):
		_talk()
	elif event.is_action_pressed("ui_cancel"):
		_back()
	elif event.is_action_pressed("fart"):
		if _state == "picking":
			_place(0)
		elif _state == "playing":
			_pip_hint()


func _on_moved(dir: Vector2i, _repeated: bool) -> void:
	if ScreenChanger.busy:
		return
	match _state:
		"choose":
			if dir.y == 0:
				return
			_row = wrapi(_row + dir.y, 0, _rows().size())
			_say_row()
		"playing":
			_cursor = Vector2i(wrapi(_cursor.x + dir.x, 0, 9), wrapi(_cursor.y + dir.y, 0, 9))
		"picking":
			var to := Vector2i(_pick % 3, _pick / 3) + dir
			if to != to.clamp(Vector2i.ZERO, Vector2i(2, 2)):
				return
			_pick = to.y * 3 + to.x
		_:
			return
	MenuSound.play(MenuSound.Kind.MOVE)
	queue_redraw()


func _talk() -> void:
	match _state:
		"choose":
			var level := _rows()[_row]
			if level < 0:
				MenuSound.play(MenuSound.Kind.PICK)
				_carry_on()
			else:
				_start(level)
		"playing":
			var i := _cursor.y * 9 + _cursor.x
			if _givens[i]:
				MenuSound.play(MenuSound.Kind.NO)
				_bubble.text = "That one was here from the start. It's scratched in really deep."
				return
			MenuSound.play(MenuSound.Kind.PICK)
			_state = "picking"
			if _board[i] > 0:
				_pick = _board[i] - 1
			elif i == _hint_cell and _hint_symbol > 0:
				_pick = _hint_symbol - 1
			_refresh()
		"picking":
			_place(_pick + 1)
		"won":
			if _won_for >= WIN_PAUSE:
				MenuSound.play(MenuSound.Kind.PICK)
				_choose()


func _back() -> void:
	match _state:
		"picking":
			_state = "playing"
			_refresh()
		"playing":
			_choose()
		"choose", "won":
			if MinigameLink.active():
				_state = "leaving"
				MinigameLink.leave()
			elif _state == "won":
				_choose()
			return
		_:
			return
	MenuSound.play(MenuSound.Kind.BACK)


## Puts a symbol (0: nothing) in the cell under the cursor.
func _place(value: int) -> void:
	var i := _cursor.y * 9 + _cursor.x
	var changed := _board[i] != value
	_board[i] = value
	_state = "playing"
	if i == _hint_cell:
		_hint_cell = -1
	if changed:
		_keep()
		_pops[i] = POP
	if _board == _solution:
		_win()
		return
	if value == 0:
		_play(SCRATCH, 1.2, -6.0)
	elif _clashes().has(i):
		MenuSound.play(MenuSound.Kind.NO)
		if show_clashes:
			_bubble.text = "There's already %s in that %s. Even I saw that." % [_with_article(value), _clash_place(i)]
	else:
		_play(PLOP, 1.0 + value * 0.04)
		Feel.vibrate(0.3, 0.0, 0.06)
		if changed:
			_flash_finished(i)
	if not _board.has(0):
		_bubble.text = "It's full, but something's off. Look for the red ones. I wasn't looking."
	_refresh()


## Which of a cell's row, column and box already has its symbol.
func _clash_place(at: int) -> String:
	var units := _units_of(at)
	for k in 3:
		for i: int in units[k]:
			if i != at and _board[i] == _board[at]:
				return ["row", "column", "box"][k]
	return "spot"


## The row, column and box a cell is in, in that order.
func _units_of(at: int) -> Array:
	var row := at / 9
	var col := at % 9
	var units := _units()
	return [units[row * 3], units[col * 3 + 1], units[((row / 3) * 3 + col / 3) * 3 + 2]]


## Lights up each row, column or box this cell just finished with nine different symbols.
func _flash_finished(at: int) -> void:
	var finished := 0
	for unit: Array in _units_of(at):
		var seen := {}
		for i: int in unit:
			seen[_board[i]] = true
		if seen.size() == 9 and not seen.has(0):
			finished += 1
			for i: int in unit:
				_flashes[i] = FLASH
	if finished > 0:
		_play(COIN, 1.0 + 0.12 * finished, -4.0)


func _win() -> void:
	_state = "won"
	_won_for = 0.0
	_hint_cell = -1
	GameState.clear_flag(KEPT_FLAG)
	GameState.set_flag(DONE_FLAG)
	GameState.set_flag(SOLVED_FLAG + str(_level), _solved(_level) + 1)
	for i in 81:
		_pops[i] = POP + (i / 9 + i % 9) * 0.06  # a wave from the top left corner
	for k in 4:
		var t := create_tween()
		t.tween_interval(k * 0.14)
		t.tween_callback(_play.bind(COIN, [0.8, 1.0, 1.2, 1.6][k] as float))
	Feel.rumble(&"heavy")
	_bounce(5)
	_bubble.text = "SOLVED! A whole %s one! I helped. You're welcome." % _level_word()
	_refresh()


func _solved(level: int) -> int:
	return int(GameState.get_flag(SOLVED_FLAG + str(level), 0))


## Pip picks an empty cell and names a symbol with total confidence. Usually it's wrong, but never a symbol
## already in that row, column or box, so it sounds plausible. How often he's accidentally right depends on the
## level: half the time on Tadpole, one in four on Frog, one in six on Toad. Every third ask he peeks instead.
func _pip_hint() -> void:
	_asks += 1
	_play(TOOT, 1.5, -8.0)
	_bounce()
	if _asks % PEEK_EVERY == 0 or MinigameAssist.easy():
		_peek()
	else:
		_guess()
	_refresh()


func _guess() -> void:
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
	if plausible.is_empty() or _rng.randf() < float(LEVELS[_level][3]):
		_point_at(i, right, false)
		_bubble.text = _line(PIP_RIGHT[_rng.randi() % PIP_RIGHT.size()], right)
	else:
		var wrong := plausible[_rng.randi() % plausible.size()]
		_point_at(i, wrong, false)
		_bubble.text = _line(PIP_LINES[_rng.randi() % PIP_LINES.size()], wrong)


## The truth: a symbol that's wrong if there is one, otherwise the empty cell with the least left to choose from,
## so the player can see why.
func _peek() -> void:
	var at := -1
	var fewest := 10
	for i in 81:
		if _board[i] == 0:
			var options := 0
			for d in range(1, 10):
				options += 1 if _allowed(_board, i, d) else 0
			if options < fewest:
				fewest = options
				at = i
		elif _board[i] != _solution[i]:
			_point_at(i, 0, true)
			_bubble.text = _line(PIP_WRONG_ONE, _board[i])
			return
	_point_at(at, _solution[at], true)
	_bubble.text = _line(PIP_PEEKED[_rng.randi() % PIP_PEEKED.size()], _solution[at])


func _point_at(cell: int, symbol: int, honest: bool) -> void:
	_hint_cell = cell
	_hint_symbol = symbol
	_hint_true = honest
	_cursor = Vector2i(cell % 9, cell / 9)


func _line(text: String, d: int) -> String:
	var said := text.replace("{a}", _with_article(d)).replace("{n}", SYMBOLS[d - 1])
	# A symbol that opens a sentence takes a capital.
	for opening: String in [_with_article(d), SYMBOLS[d - 1]]:
		if said.begins_with(opening):
			said = said.left(1).to_upper() + said.substr(1)
		for end: String in [". ", "! ", "? "]:
			said = said.replace(end + opening, end + opening.left(1).to_upper() + opening.substr(1))
	return said


func _with_article(d: int) -> String:
	var word: String = SYMBOLS[d - 1]
	return ("an " if word.left(1) in ["a", "e", "i", "o", "u"] else "a ") + word


func _process(delta: float) -> void:
	_live.step(Vector2(-0.6, 1.0), "idle", 1.0, delta)
	if _shown_pad != ButtonHints.using_pad():
		_refresh()
	if _state == "making" and WorkerThreadPool.is_task_completed(_task):
		_puzzle_made()
	if _state == "won":
		_won_for += delta
	if _pops.is_empty() and _flashes.is_empty():
		return
	for fading: Dictionary in [_pops, _flashes]:
		for i: int in fading.keys():
			fading[i] -= delta
			if fading[i] <= 0.0:
				fading.erase(i)
	queue_redraw()


# --- Drawing -----------------------------------------------------------------------------------------------

## What never changes: the moss, the rock with its cracks, and Pip's shadow.
func _draw_scenery(on: Control) -> void:
	on.draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.5, 0.62, 0.42))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in 60:
		var at := Vector2(rng.randf() * SIZE.x, rng.randf() * SIZE.y)
		on.draw_circle(at, rng.randf_range(20, 90), Color(0.42, 0.55, 0.35, 0.25) if k % 2 == 0 else Color(0.62, 0.72, 0.48, 0.22))
	for k in 90:
		var foot := Vector2(rng.randf() * SIZE.x, rng.randf() * SIZE.y)
		for blade in 3:
			on.draw_line(foot, foot + Vector2((blade - 1) * 7.0, -rng.randf_range(12, 22)), Color(0.34, 0.47, 0.28, 0.7), 3.0, true)
	on.draw_set_transform(PIP_AT + Vector2(0, 160), 0.0, Vector2(1.0, 0.28))
	on.draw_circle(Vector2.ZERO, 120.0, Color(0.1, 0.16, 0.08, 0.35))
	on.draw_set_transform(Vector2.ZERO)
	var rock := StyleBoxFlat.new()
	rock.bg_color = STONE
	rock.border_color = Color(0.3, 0.29, 0.28)
	rock.set_border_width_all(7)
	rock.border_width_bottom = 20
	rock.set_corner_radius_all(34)
	rock.shadow_color = Color(0.1, 0.16, 0.08, 0.4)
	rock.shadow_size = 16
	rock.shadow_offset = Vector2(6, 12)
	on.draw_style_box(rock, SLAB.grow(10))
	for k in 14:
		var y := SLAB.position.y + 30 + k * 62.0
		on.draw_line(Vector2(SLAB.position.x + 10, y), Vector2(SLAB.position.x + 60 + (k * 37) % 120, y + 8), Color(0.62, 0.6, 0.56), 3.0, true)
	for k in 26:
		on.draw_circle(SLAB.position + Vector2(k % 13 * 11.0 - 12.0, rng.randf_range(-14, 16)), rng.randf_range(8, 16), Color(0.4, 0.55, 0.3))


func _box(colour: Color, radius := 14, border := 0, border_colour := INK) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(radius)
	box.set_border_width_all(border)
	box.border_color = border_colour
	return box


func _draw() -> void:
	# Pip's speech bubble, and the board his prompts are on.
	var bubble := Rect2(_bubble.position, _bubble.size).grow(20)
	var tail := PackedVector2Array([Vector2(1590, bubble.end.y - 6), Vector2(1650, bubble.end.y - 6), Vector2(1580, bubble.end.y + 44)])
	draw_style_box(_box(CREAM, 28, 4), bubble)
	draw_colored_polygon(tail, CREAM)
	draw_polyline(PackedVector2Array([tail[0], tail[2], tail[1]]), INK, 4.0, true)
	if _prompts.text != "":
		draw_style_box(_box(Color(CREAM, 0.8), 18), Rect2(1246, 940, 628, 118))
	if _status.text != "":
		draw_style_box(_box(Color(CREAM, 0.8), 18), Rect2(1246, 52, 628, 62))
	match _state:
		"choose":
			_draw_choice()
		"making":
			_text("Scratching a %s one..." % _level_word(), SLAB.position.y + 490, 56)
		_:
			_draw_grid()
			if _state == "won":
				_draw_win()


func _draw_grid() -> void:
	var clashes := _clashes() if show_clashes else {}
	var here := _board[_cursor.y * 9 + _cursor.x]
	for i in 81:
		var c := i % 9
		var r := i / 9
		var rect := Rect2(ORIGIN + Vector2(c, r) * CELL, Vector2(CELL, CELL))
		if _givens[i]:
			draw_rect(rect, Color(0, 0, 0, 0.09))
		if _state != "won":
			if c == _cursor.x or r == _cursor.y or (c / 3 == _cursor.x / 3 and r / 3 == _cursor.y / 3):
				draw_rect(rect, Color(1, 1, 0.85, 0.22))
			if here > 0 and _board[i] == here:
				draw_rect(rect, Color(GOLD, 0.75))
		if i == _hint_cell:
			draw_rect(rect, Color(RED, 0.4) if _hint_symbol == 0 else Color(GOLD, 0.8))
		if clashes.has(i):
			draw_rect(rect.grow(-3), Color(RED, 0.35))
		if _flashes.has(i):
			draw_rect(rect, Color(1, 1, 0.8, 0.8 * clampf(_flashes[i] / FLASH, 0.0, 1.0)))
		if i == _hint_cell and _board[i] == 0 and _hint_symbol > 0:
			# Pip's suggestion, small, until something is placed there; with a question mark unless he peeked.
			draw_set_transform(rect.get_center(), 0.0, Vector2.ONE * 0.65)
			_draw_symbol(_hint_symbol, Vector2.ZERO, CELL * 0.36, true)
			draw_set_transform(Vector2.ZERO)
			draw_string(UIStyle.menu_font(), rect.position + Vector2(CELL - 26, 34), "!" if _hint_true else "?",
					HORIZONTAL_ALIGNMENT_LEFT, -1, 34, INK)
		if _board[i] > 0:
			var pop := clampf((_pops.get(i, 0.0) as float) / POP, 0.0, 1.0)
			draw_set_transform(rect.get_center(), 0.0, Vector2.ONE * (1.0 + 0.35 * sin(pop * PI)))
			_draw_symbol(_board[i], Vector2.ZERO, CELL * 0.36, not _givens[i])
			draw_set_transform(Vector2.ZERO)
	# Scratched grid lines, thicker between boxes.
	for k in 10:
		var w := 7.0 if k % 3 == 0 else 2.0
		var col := Color(0.25, 0.22, 0.2)
		draw_line(ORIGIN + Vector2(k * CELL, 0), ORIGIN + Vector2(k * CELL, CELL * 9), col, w)
		draw_line(ORIGIN + Vector2(0, k * CELL), ORIGIN + Vector2(CELL * 9, k * CELL), col, w)
	if _state == "won":
		return
	var cur := Rect2(ORIGIN + Vector2(_cursor) * CELL, Vector2(CELL, CELL))
	draw_rect(cur.grow(-2), Color(0.85, 0.3, 0.1), false, 7.0)
	if _state == "picking":
		_draw_picker(cur)


## The nine symbols beside the cell, so its row and column stay in sight. One with all nine on the rock is faded.
func _draw_picker(cell: Rect2) -> void:
	var step := CELL * 1.05
	var wide := step * 3.0
	var at := Vector2(cell.end.x + 26, cell.get_center().y - wide * 0.5)
	if _cursor.x > 4:
		at.x = cell.position.x - 26 - wide
	at.y = clampf(at.y, SLAB.position.y + 10, SLAB.end.y - wide - 10)
	draw_style_box(_box(CREAM, 20, 6), Rect2(at, Vector2(wide, wide)).grow(12))
	for k in 9:
		var r := Rect2(at + Vector2(k % 3, k / 3) * step, Vector2(step, step))
		if k == _pick:
			draw_style_box(_box(GOLD, 12, 5, Color(0.85, 0.3, 0.1)), r.grow(-2))
		_draw_symbol(k + 1, r.get_center(), CELL * 0.35, false)
		if _board.count(k + 1) >= 9:
			draw_style_box(_box(Color(GOLD if k == _pick else CREAM, 0.75), 12), r.grow(-8))


## A line of words across the middle of the rock.
func _text(words: String, y: float, font_size: int, colour := INK) -> void:
	draw_string(UIStyle.menu_font(), Vector2(SLAB.position.x, y), words, HORIZONTAL_ALIGNMENT_CENTER, SLAB.size.x, font_size, colour)


func _draw_win() -> void:
	if _won_for < WIN_PAUSE:
		return
	var card := Rect2(SLAB.get_center() - Vector2(330, 130), Vector2(660, 260))
	draw_style_box(_box(Color(INK, 0.92), 34, 6, GOLD), card)
	_text("Solved!", card.position.y + 122, 96, GOLD)
	var n := _solved(_level)
	_text("Your first %s" % _level_word() if n == 1 else "%d %ss solved" % [n, _level_word()], card.position.y + 205, 44, CREAM)


## The choice, scratched into the rock: the rules, then a row to carry on if a puzzle is waiting, then one row per
## level, with its creature and how many symbols it starts with.
func _draw_choice() -> void:
	var top := SLAB.position.y
	_text("Symbol sudoku", top + 88, 72)
	_text("Every row, column and box needs one of each:", top + 142, 34)
	for d in range(1, 10):
		_draw_symbol(d, Vector2(SLAB.get_center().x + (d - 5) * 84.0, top + 200), 27.0, false)
	var font := UIStyle.menu_font()
	var rows := _rows()
	for k in rows.size():
		var level := rows[k]
		var row := Rect2(SLAB.position + Vector2(70, 256 + k * 166), Vector2(SLAB.size.x - 140, 148))
		if k == _row:
			draw_style_box(_box(GOLD, 20, 7, Color(0.85, 0.3, 0.1)), row)
		else:
			draw_style_box(_box(Color(1, 1, 1, 0.14), 20, 3, Color(0.25, 0.22, 0.2)), row)
		var kept := _kept() if level < 0 else {}
		var creature: int = kept.level if level < 0 else level
		draw_set_transform(row.position + Vector2(105, 74), 0.0, Vector2.ONE * 0.85)
		_draw_level_creature(creature, Vector2.ZERO)
		draw_set_transform(Vector2.ZERO)
		var line: String = "Carry on" if level < 0 else LEVELS[level][0]
		var under := "about %d symbols to start" % LEVELS[creature][1]
		if level < 0:
			under = "your %s, %d to go" % [(LEVELS[creature][0] as String).to_lower(), (kept.board as Array).count(0)]
		elif _solved(level) > 0:
			under += ", %d solved" % _solved(level)
		draw_string(font, row.position + Vector2(220, 74), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 60, INK)
		draw_string(font, row.position + Vector2(222, 122), under, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, INK.lerp(STONE, 0.15))


## Tadpole, frog, or a big warty toad.
func _draw_level_creature(k: int, at: Vector2) -> void:
	var ink := Color(0.16, 0.1, 0.09)
	match k:
		0:
			var tail := PackedVector2Array()
			for t in 9:
				tail.append(at + Vector2(10 + t * 9, sin(t * 0.9) * 10))
			draw_polyline(tail, ink, 9.0)
			draw_circle(at, 30, ink)
			draw_circle(at, 25, Color(0.35, 0.4, 0.3))
			draw_circle(at + Vector2(-10, -8), 6, Color.WHITE)
		1:
			_draw_symbol(3, at, 56.0, false)
		_:
			draw_circle(at + Vector2(0, 10), 58, ink)
			draw_circle(at + Vector2(0, 10), 53, Color(0.55, 0.42, 0.25))
			for w: Vector2 in [Vector2(-25, 20), Vector2(20, 35), Vector2(28, 0), Vector2(-5, 45)]:
				draw_circle(at + w, 7, Color(0.42, 0.3, 0.17))
			for sx: float in [-24.0, 24.0]:
				draw_circle(at + Vector2(sx, -36), 16, ink)
				draw_circle(at + Vector2(sx, -36), 12, Color(1.0, 0.85, 0.3))
				draw_line(at + Vector2(sx - 12, -36), at + Vector2(sx + 12, -36), ink, 4.0)  # heavy lids
			draw_line(at + Vector2(-30, 18), at + Vector2(30, 18), ink, 5.0)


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
