extends "res://scripts/minigames/symbol_sudoku.gd"
## Pipdoku as a phone app of its own: the badger's rock laid out for a portrait screen and played by touch. The puzzles,
## hints and symbols are the game's (symbol_sudoku.gd). Tap a square, then a symbol. A finished row or column, box or
## set of one symbol gets a fart, bigger for more; a solved puzzle gets the lot. The symbols are the numbers 1 to 9
## underneath, so a switch shows them as numbers, any time. Pip can't do numbers: they turn his eyes to swirls.
## Unlike the badger's rock, Pip is always right here, and a wrong symbol goes red at once, even where it fits.
## Built with: tools/android/build_apk.sh --portrait --only res://scenes/pipdoku/pipdoku_app.tscn (recipes/delivery.md).

const SAVE := "user://pipdoku.cfg"
const BACKDROP := "res://assets/pipdoku/backdrop.jpg"
const WIDE := 1080.0
const PHONE_CELL := 114.0
const GRID_X := (WIDE - PHONE_CELL * 9) / 2.0
const PAD_HIGH := 300.0
## A square of the palette is a symbol (1 to 9) or the rubber (0).
const PAD_ACROSS := 5
## Seconds without a touch before Pip sits, then lies down.
const SIT_AFTER := 20.0
const LIE_AFTER := 45.0
## Solved in Pipdoku 1, which was another app to the phone (Tadpole, Frog, Toad): added once to what this one has counted.
const BROUGHT_OVER: Array[int] = [0, 0, 83]
const NEW_ONE := "I scratched this %s one myself, and I know where everything goes. Stuck? Ask me!"
const WRONG_BUT_FITS := [
	"I know it fits. So did I, in a drainpipe. {n} is still wrong.",
	"Not {a}. Nothing's in the way, it's just wrong.",
	"{n}? It fits, but it doesn't belong there.",
]
## The long yes is in here twice, so it's half of them.
const YES := ["react_yes_1", "react_yes"]

var _safe_top := 0.0
var _grid_y := 0.0
var _pad_y := 0.0
var _pip_at := Vector2.ZERO
var _pip_size := 1.0
var _fart_left := 0.0            # seconds Pip still acts his fart
var _idle := 0.0
var _scored := {}                # finished rows, columns, boxes and symbols already farted for
var _muted := false
var _backdrop: Texture2D
var _numbers := false
var _brought := false            # BROUGHT_OVER has been added
var _daze: Node2D                # the swirls over his eyes and the question marks, above his picture
var _eyes: Array[MeshInstance3D] = []
var _dazed_for := 0.0


func _ready() -> void:
	TouchControls.put_away()
	_load()
	_cell = PHONE_CELL
	_rng.randomize()
	_sheet = KitForms.Sheet.new()
	add_child(_sheet)
	if ResourceLoader.exists(BACKDROP):
		_backdrop = load(BACKDROP)
	_live = PipLive3D.new()
	add_child(_live)
	_pip = Sprite2D.new()
	_pip.texture = _live.viewport.get_texture()
	add_child(_pip)
	for mesh: MeshInstance3D in _live.viewport.find_children("*", "MeshInstance3D", true, false):
		if String(mesh.get_parent().name).begins_with("eye_"):
			_eyes.append(mesh)
	_daze = Node2D.new()
	_daze.draw.connect(_draw_daze)
	add_child(_daze)
	_bubble = _make_label(40, Rect2())
	_bubble.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status = _make_label(44, Rect2())
	_board.resize(81)
	_board.fill(0)
	_givens.resize(81)
	_givens.fill(false)
	get_tree().quit_on_go_back = false
	get_viewport().size_changed.connect(_lay_out)
	_lay_out()
	_choose()
	_say_later(["hello_l1"], 0.6)


## Places everything for this screen's shape: the palette at the bottom, the grid above it, Pip in what's left.
func _lay_out() -> void:
	var view := get_viewport_rect().size
	size = view
	var window := Vector2(DisplayServer.window_get_size())
	if OS.has_feature("mobile") and window.y > 0.0:
		_safe_top = DisplayServer.get_display_safe_area().position.y * view.y / window.y
	_pad_y = view.y - PAD_HIGH - 36.0
	_grid_y = _pad_y - PHONE_CELL * 9 - 30.0
	_origin = Vector2(GRID_X, _grid_y)
	var top := _safe_top + 205.0
	var room := _grid_y - 20.0 - top
	_pip_size = clampf(room / 270.0, 1.1, 2.0)
	_pip_at = Vector2(230.0, _grid_y - 135.0 * _pip_size)
	_pip.position = _pip_at
	_pip.scale = Vector2.ONE * _pip_size
	_bubble.position = Vector2(476.0, top + 24.0)
	_bubble.size = Vector2(556.0, minf(room - 48.0, 420.0))
	_status.position = Vector2(300.0, _safe_top + 132.0)
	_status.size = Vector2(480.0, 60.0)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _state == "playing" or _state == "won":
			_choose()
		elif _state == "choose":
			get_tree().quit()


# --- Saving ------------------------------------------------------------------------------------------------

func _load() -> void:
	var file := ConfigFile.new()
	if file.load(SAVE) == OK:
		for flag: String in file.get_section_keys("flags") if file.has_section("flags") else PackedStringArray():
			GameState.set_flag(flag, file.get_value("flags", flag))
		_muted = file.get_value("app", "muted", false)
		_numbers = file.get_value("app", "numbers", false)
		_brought = file.get_value("app", "brought_over", false)
	if not _brought:
		_brought = true
		for level in BROUGHT_OVER.size():
			if BROUGHT_OVER[level] > 0:
				GameState.set_flag(SOLVED_FLAG + str(level), _solved(level) + BROUGHT_OVER[level])
		_save()
	AudioServer.set_bus_mute(0, _muted)


func _save() -> void:
	var file := ConfigFile.new()
	for flag: String in [KEPT_FLAG, SOLVED_FLAG + "0", SOLVED_FLAG + "1", SOLVED_FLAG + "2"]:
		if GameState.get_flag(flag, null) != null:
			file.set_value("flags", flag, GameState.get_flag(flag))
	file.set_value("app", "muted", _muted)
	file.set_value("app", "numbers", _numbers)
	file.set_value("app", "brought_over", _brought)
	file.save(SAVE)


func _keep() -> void:
	super()
	_save()


# --- Play --------------------------------------------------------------------------------------------------

func _begin(line: String) -> void:
	_scored.clear()
	super(line)
	for key: String in _finished():
		_scored[key] = true


func _puzzle_made() -> void:
	super()
	_bubble.text = NEW_ONE % _level_word()


## The red ones: every symbol that isn't the answer, whether or not anything is in its way yet. A puzzle has only one
## solution, so a clash always has a wrong one in it, and the right one beside it stays clean.
func _clashes() -> Dictionary:
	var out := {}
	for i in 81:
		if _board[i] > 0 and _board[i] != _solution[i]:
			out[i] = true
	return out


## Every row, column, box and symbol that is complete and right.
func _finished() -> Array[String]:
	var out: Array[String] = []
	var clashes := _clashes()
	var units := _units()
	for u in units.size():
		var done := true
		for i: int in units[u]:
			done = done and _board[i] > 0 and not clashes.has(i)
		if done:
			out.append("u%d" % u)
	for d in range(1, 10):
		var good := 0
		for i in 81:
			good += 1 if _board[i] == d and not clashes.has(i) else 0
		if good == 9:
			out.append("s%d" % d)
	return out


## Called by _place for a symbol that's right: flash and fart for whatever it has just finished.
func _flash_finished(_at: int) -> void:
	var lines := 0
	var boxes := 0
	var symbols := 0
	var units := _units()
	for key: String in _finished():
		if _scored.has(key):
			continue
		_scored[key] = true
		var n := int(key.substr(1))
		if key.begins_with("s"):
			symbols += 1
			for i in 81:
				if _board[i] == n:
					_flashes[i] = FLASH
			continue
		if n % 3 == 2:   # _units goes row, column, box
			boxes += 1
		else:
			lines += 1
		for i: int in units[n]:
			_flashes[i] = FLASH
	var score := lines + boxes * 2 + symbols * 2
	if _board.count(0) == 0:
		return   # the win has its own
	if score == 0:
		_say_later(YES, 0.05, 0.6, 2.0)
		return
	# A line is a small one; a box or a full set is bigger; several at once, bigger and more of them.
	var size_of := clampi(score, 1, 4)
	for k in mini(lines + boxes + symbols, 3):
		_later(0.22 * k, _fart.bind(1.35 - 0.2 * size_of + 0.08 * k, -10.0 + 3.0 * size_of))
	_bounce(0 if size_of < 3 else 2)
	_say_later(["feel_laugh", "react_yay", "react_yes_1"], 0.9, 0.6 if size_of < 2 else 1.0)


func _place(value: int) -> void:
	var i := _cursor.y * 9 + _cursor.x
	var changed := _board[i] != value
	super(value)
	if changed and value > 0 and _state == "playing":
		if _clashes().has(i):
			if _clash_place(i) == "spot" and _board.has(0):
				_bubble.text = _line(WRONG_BUT_FITS.pick_random(), value)
			_live.face.flash(&"worried", 2.0)
			_say_later(["react_uhoh", "react_no"], 0.15, 1.0, 3.0)
		else:
			Input.vibrate_handheld(30)


func _win() -> void:
	_state = "won"
	_won_for = 0.0
	_hint_cell = -1
	GameState.clear_flag(KEPT_FLAG)
	GameState.set_flag(SOLVED_FLAG + str(_level), _solved(_level) + 1)
	_save()
	for i in 81:
		_pops[i] = POP + (i / 9 + i % 9) * 0.06
	# The big one: a drum roll of farts, then the long one, then another for luck.
	for k in 7:
		_later(0.2 * k, _fart.bind(0.85 + 0.1 * k, -4.0))
	_later(1.6, _play.bind(load(PipSounds.FART_FALLBACK), 0.6, 6.0))
	_later(1.6, _bounce.bind(6))
	_say_later(["react_yay"], 2.8)
	_say_later(["feel_laugh"], 4.2)
	_later(3.2, _fart.bind(0.6, 2.0))
	_later(0.3, func() -> void: WinFlourish.throw(self, false))
	Input.vibrate_handheld(600)
	_bubble.text = "SOLVED! A whole %s one! I helped. You're welcome." % _level_word()
	_refresh()


func _pip_hint() -> void:
	super()
	_fart_act()
	_say_later(["react_oh"], 0.8, 0.5)


## Always the truth, and a wrong symbol on the board comes before a new one: guesses are too much to unpick at the end.
func _guess() -> void:
	_peek()
	if _hint_symbol > 0:
		_bubble.text = _line(PIP_LINES.pick_random(), _hint_symbol)


# --- Numbers -----------------------------------------------------------------------------------------------

func _switch_numbers() -> void:
	_numbers = not _numbers
	_save()
	_dazed_for = 0.0
	if _numbers:
		_bubble.text = "Numbers?! Where did everybody go? Why is that one a worm standing up?"
		_say_later(["react_uhoh", "react_oh"], 0.1)
	else:
		_bubble.text = "Oh good. Proper things again. I never doubted them."
		_say_later(["react_yay"], 0.1)
	queue_redraw()


## Pip can't read a number, so he can't name one either.
func _with_article(d: int) -> String:
	return "that squiggle" if _numbers else super(d)


func _line(text: String, d: int) -> String:
	if not _numbers:
		return super(text, d)
	var said := text.replace("{a}", "that squiggle").replace("{n}", "that squiggle")
	said = said.replace(". that", ". That").replace("! that", "! That").replace("? that", "? That")
	return said.left(1).to_upper() + said.substr(1)


func _draw_symbol(d: int, at: Vector2, s: float, placed: bool) -> void:
	if not _numbers:
		super(d, at, s, placed)
		return
	if placed:
		draw_circle(at, s * 1.18, Color(0.42, 0.62, 0.95, 0.36))
	var points := roundi(s * 1.9)
	draw_string(UIStyle.menu_font(), at + Vector2(-s, points * 0.36), str(d), HORIZONTAL_ALIGNMENT_CENTER, s * 2.0, points, INK)


## Where something in Pip's little 3D world shows on this screen.
func _on_screen(world: Vector3) -> Vector2:
	var half := Vector2(PipLive3D.FRAME, PipLive3D.FRAME) / 2.0
	return _pip.position + ((_live._camera.unproject_position(world) - half) * _pip.scale).rotated(_pip.rotation)


func _draw_daze() -> void:
	if not _numbers:
		return
	var unit := PipLive3D.FRAME / PipLive3D.ORTHO_SIZE * _pip.scale.x
	for k in _eyes.size():
		var shape := _eyes[k].global_transform
		var radius := shape.basis.x.length() * unit * 1.08
		var middle := _on_screen(shape.origin + (_live._camera.global_position - shape.origin).normalized() * shape.basis.x.length())
		_daze.draw_circle(middle, radius, Color(0.97, 0.95, 1.0))
		var turn := _dazed_for * (5.0 if k == 0 else -5.0)
		var spiral := PackedVector2Array()
		for i in 48:
			var t := i / 47.0
			spiral.append(middle + Vector2.from_angle(turn + t * TAU * 2.4) * radius * 0.92 * t)
		_daze.draw_polyline(spiral, Color(0.42, 0.12, 0.62), maxf(radius * 0.17, 2.0), true)
		_daze.draw_arc(middle, radius, 0.0, TAU, 32, INK, 2.5, true)
	for k in 3:
		var up := Vector2((k - 1) * 70.0, -118.0 - 14.0 * sin(_dazed_for * 2.2 + k * 2.1) - (18.0 if k == 1 else 0.0)) * _pip_size
		_daze.draw_string_outline(UIStyle.menu_font(), _pip_at + up, "?", HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(30.0 * _pip_size), 10, INK)
		_daze.draw_string(UIStyle.menu_font(), _pip_at + up, "?", HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(30.0 * _pip_size), CREAM)


# --- Pip and his noises ------------------------------------------------------------------------------------

func _later(seconds: float, what: Callable) -> void:
	if seconds <= 0.0:
		what.call()
		return
	var t := create_tween()
	t.tween_interval(seconds)
	t.tween_callback(what)


func _fart(pitch: float, db: float) -> void:
	_play(PipSounds.fart_stream(), pitch, db)
	_fart_act()


func _fart_act() -> void:
	if _fart_left <= 0.0:
		_live.restart()
	_fart_left = maxf(_live.clip_length(PipLive3D.FART_CLIP), 0.8)
	_idle = 0.0


func _say_later(kinds: Array, seconds: float, chance := 1.0, rest := 0.0) -> void:
	_later(seconds, func() -> void: PipVoice.now(self, kinds, chance, rest))


func _bounce(hops := 0) -> void:
	if _pip_tween:
		_pip_tween.kill()
	_pip.position = _pip_at
	_pip.scale = Vector2(1.08, 0.92) * _pip_size
	_pip_tween = create_tween()
	_pip_tween.tween_property(_pip, "scale", Vector2.ONE * _pip_size, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for k in hops:
		_pip_tween.tween_property(_pip, "position:y", _pip_at.y - 60.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_pip_tween.tween_property(_pip, "position:y", _pip_at.y, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _process(delta: float) -> void:
	_idle += delta
	_fart_left -= delta
	_live.rest = PipLive3D.Rest.LIE if _idle > LIE_AFTER else PipLive3D.Rest.SIT if _idle > SIT_AFTER else PipLive3D.Rest.STAND
	_live.step(Vector2(0.15, 1.0), "fart" if _fart_left > 0.0 else "idle", 1.0, delta)
	if _numbers:
		_dazed_for += delta
		_live.rest = PipLive3D.Rest.STAND
		_pip.rotation = 0.09 * sin(_dazed_for * 1.6)
		if _fart_left <= 0.0:
			_live.face.flash(&"surprised", 0.3)
	else:
		_pip.rotation = 0.0
	_daze.queue_redraw()
	if _state == "making" and WorkerThreadPool.is_task_completed(_task):
		_puzzle_made()
	if _state == "won":
		_won_for += delta
		queue_redraw()
	if _pops.is_empty() and _flashes.is_empty():
		return
	for fading: Dictionary in [_pops, _flashes]:
		for i: int in fading.keys():
			fading[i] -= delta
			if fading[i] <= 0.0:
				fading.erase(i)
	queue_redraw()


# --- Touch -------------------------------------------------------------------------------------------------

func _unhandled_input(_event: InputEvent) -> void:
	pass   # no keys or pad: this one is played by touch (which reaches _gui_input as a mouse click)


func _gui_input(event: InputEvent) -> void:
	var tap := event as InputEventMouseButton
	if tap == null or not tap.pressed or tap.button_index != MOUSE_BUTTON_LEFT:
		return
	_idle = 0.0
	var at := tap.position
	if _mute_box().has_point(at):
		_muted = not _muted
		AudioServer.set_bus_mute(0, _muted)
		_save()
		queue_redraw()
		return
	if _numbers_box().has_point(at):
		MenuSound.play(MenuSound.Kind.PICK)
		_switch_numbers()
		return
	match _state:
		"choose":
			var rows := _rows()
			for k in rows.size():
				if _row_box(k).has_point(at):
					MenuSound.play(MenuSound.Kind.PICK)
					if rows[k] < 0:
						_carry_on()
					else:
						_start(rows[k])
					return
		"playing":
			if _new_box().has_point(at):
				MenuSound.play(MenuSound.Kind.BACK)
				_choose()
			elif _ask_box().has_point(at) or Rect2(_pip_at - Vector2(130, 120) * _pip_size, Vector2(260, 250) * _pip_size).has_point(at):
				_pip_hint()
			elif Rect2(_origin, Vector2.ONE * _cell * 9).has_point(at):
				var square := Vector2i((at - _origin) / _cell)
				_cursor = square.clamp(Vector2i.ZERO, Vector2i(8, 8))
				MenuSound.play(MenuSound.Kind.MOVE)
				queue_redraw()
			else:
				for d in 10:
					if _pad_box(d).has_point(at):
						if _givens[_cursor.y * 9 + _cursor.x]:
							MenuSound.play(MenuSound.Kind.NO)
							_bubble.text = "That one was here from the start. It's scratched in really deep."
						else:
							_place(d)
						return
		"won":
			if _won_for >= WIN_PAUSE and (_again_box().has_point(at) or _new_box().has_point(at)):
				_choose()
				_say_later(["game_again"], 0.2)


func _mute_box() -> Rect2:
	return Rect2(WIDE - 270.0, _safe_top + 30.0, 240.0, 90.0)


func _numbers_box() -> Rect2:
	return Rect2(WIDE / 2.0 - 190.0, _safe_top + 30.0, 380.0, 90.0)


func _new_box() -> Rect2:
	return Rect2(30.0, _safe_top + 30.0, 240.0, 90.0)


func _ask_box() -> Rect2:
	return Rect2(724.0, _grid_y - 112.0, 326.0, 96.0)


func _again_box() -> Rect2:
	return Rect2(WIDE / 2.0 - 240.0, _grid_y + _cell * 9 + 90.0, 480.0, 130.0)


func _row_box(k: int) -> Rect2:
	return Rect2(90.0, _grid_y + 60.0 + k * 230.0, WIDE - 180.0, 190.0)


## Where symbol d is in the palette (0 is the rubber, after the 9).
func _pad_box(d: int) -> Rect2:
	var k := 9 if d == 0 else d - 1
	var each := Vector2((WIDE - 54.0) / PAD_ACROSS, PAD_HIGH / 2.0)
	return Rect2(Vector2(27.0 + (k % PAD_ACROSS) * each.x, _pad_y + (k / PAD_ACROSS) * each.y), each).grow(-7.0)


# --- Drawing -----------------------------------------------------------------------------------------------

func _refresh() -> void:
	_status.text = ""
	match _state:
		"playing":
			_status.text = "%s: %d to go" % [LEVELS[_level][0], _board.count(0)]
		"won":
			_status.text = "%s: solved!" % LEVELS[_level][0]
	queue_redraw()


func _button(box: Rect2, words: String, font_size := 40, colour := CREAM) -> void:
	draw_style_box(_box(colour, 24, 4), box)
	if words != "":
		_words(words, box.get_center().x, box.get_center().y + font_size * 0.36, font_size, box.size.x)


func _words(words: String, middle: float, baseline: float, font_size: int, wide: float, colour := INK) -> void:
	draw_string(UIStyle.menu_font(), Vector2(middle - wide / 2.0, baseline), words, HORIZONTAL_ALIGNMENT_CENTER, wide, font_size, colour)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.36, 0.5, 0.28))
	if _backdrop:
		var art := _backdrop.get_size()
		var fill := maxf(size.x / art.x, size.y / art.y)
		draw_texture_rect(_backdrop, Rect2((size - art * fill) / 2.0, art * fill), false)
	var bubble := Rect2(_bubble.position, _bubble.size).grow(18)
	draw_style_box(_box(CREAM, 30, 4), bubble)
	var tail := PackedVector2Array([Vector2(bubble.position.x + 4, bubble.end.y - 110), Vector2(bubble.position.x + 4, bubble.end.y - 50),
			Vector2(bubble.position.x - 56, bubble.end.y - 40)])
	draw_colored_polygon(tail, CREAM)
	draw_polyline(PackedVector2Array([tail[0], tail[2], tail[1]]), INK, 4.0, true)
	_button(_mute_box(), "Sound off" if _muted else "Sound on", 38, Color(0.8, 0.77, 0.72) if _muted else CREAM)
	_button(_numbers_box(), "Show marsh things" if _numbers else "Show numbers", 36)
	if _status.text != "":
		draw_style_box(_box(Color(CREAM, 0.85), 18), Rect2(_status.position, _status.size))
	# The rock.
	var slab := Rect2(_origin, Vector2.ONE * _cell * 9).grow(16)
	draw_style_box(_box(STONE, 28, 7, Color(0.3, 0.29, 0.28)), slab)
	match _state:
		"choose":
			var rows := _rows()
			for k in rows.size():
				var box := _row_box(k)
				var level: int = rows[k]
				_button(box, "")
				var head: String = "Carry on" if level < 0 else LEVELS[level][0]
				var sub: String = "the one we started" if level < 0 else "%d symbols to start%s" % [LEVELS[level][1],
						"" if _solved(level) == 0 else "  ·  %d solved" % _solved(level)]
				_words(head, WIDE / 2.0, box.position.y + 95.0, 70, box.size.x)
				_words(sub, WIDE / 2.0, box.position.y + 152.0, 36, box.size.x)
		"making":
			_words("Scratching a %s one..." % _level_word(), WIDE / 2.0, _grid_y + _cell * 4.5, 56, WIDE)
		_:
			_draw_grid()
			if _state == "playing":
				_button(_new_box(), "New puzzle", 38)
				_button(_ask_box(), "Ask Pip", 46, GOLD)
				_draw_palette()
			elif _won_for >= WIN_PAUSE:
				_button(_new_box(), "New puzzle", 38)
				_button(_again_box(), "Another one", 52, GOLD)


func _draw_palette() -> void:
	for d in 10:
		var box := _pad_box(d)
		var placed := _board.count(d) if d > 0 else 0
		_button(box, "", 40, Color(CREAM, 0.55) if d > 0 and placed >= 9 else CREAM)
		if d == 0:
			_words("Rub out", box.get_center().x, box.get_center().y + 13.0, 36, box.size.x)
		else:
			_draw_symbol(d, box.get_center(), minf(box.size.x, box.size.y) * 0.34, false)
