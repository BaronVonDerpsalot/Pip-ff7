extends Control
## The title. Behind it stands a real 3D place, live: wherever Pip was last saved, with him asleep there (TitleWorld,
## THE-296), or the marsh's willow before there is a save. The hand-drawn "Pip" and the choices have the left of the
## picture. Until the place is built the menu stands on the newest save's small picture, softened (plain evening blue
## with no save), and it works from the first moment.
##
## Up and down pick a choice, and `talk` confirms. Start (New game once there's a save) begins a fresh run through
## ScreenChanger. With a save on disk, Continue loads the newest one and Load opens the slot list (SaveMenu). Options opens
## the Options menu (OptionsMenu; the credits are in there), Extras the dev log and the private film (ExtrasMenu; in
## her copy only once the ending has been seen), and Quit,
## on a computer, ends the game. The old Rough run starts from the debug menu.

const SOFT := preload("res://assets/title/soft_picture.gdshader")
const LOGO := preload("res://assets/title/pip_logo.png")
## The logo's place and size, and where on it the dot of the i goes: that is a light, not paint.
const LOGO_AT := Vector2(92, 60)
const LOGO_WIDE := 640.0
const DOT := Vector2(582, 226) / 1100.0
const DUSK_TOP := Color(0.10, 0.17, 0.25)
const DUSK_LOW := Color(0.36, 0.33, 0.40)

## Where Start goes.
@export_file("*.tscn") var start_scene := "res://scenes/prologue_overworld.tscn"
@export_file("*.tscn") var extras_scene := "res://scenes/extras.tscn"

const VIEW := Vector2(1920, 1080)
## The height of a choice, the left edge of them all, and the top of the lowest one.
const ROW := 68.0
const LEFT := 150.0
const LAST_ROW := 900.0
var _choices: Array[String] = []

var _choice := 0
var _items: Array[Label] = []
var _glove := UICursor.new()
var _nav := MenuNav.new()
var _hints := ButtonHints.new()
var _swell: Tween
var _dusk: TextureRect
var _logo: TextureRect
var _dot: TextureRect
var _memory: TextureRect   # the newest save's picture, until the live place is ready
var _t := 0.0
## The place behind the menu, or null where nothing is drawn (headless) or it is switched off.
var world: TitleWorld
var _veil: ColorRect
var _busy := true
## Christine's updates (scripts/updater.gd): the news of one, and the small line under it saying which she has.
var _news: Label
## Seven quick taps on the logo take the setup line for AnswerPost from the clipboard. Only the user knows.
const TAPS := 7
var _taps := 0
var _tapped := 0


func _ready() -> void:
	ReviewList.on_title()  # a review jump's scratch run is put away before Continue can be pressed
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if SaveGame.has_any():
		SaveGame.restore(SaveGame.latest())  # the place behind the menu goes by how far the story has got
	_dusk = _wash(Vector2(0.5, 0.0), Vector2(0.5, 1.0), DUSK_TOP, DUSK_LOW, Rect2(Vector2.ZERO, VIEW))
	_show_memory()
	# Shade down the left, so the words read over any place.
	_wash(Vector2(0.0, 0.5), Vector2(1.0, 0.5), Color(0.05, 0.07, 0.12, 0.72), Color(0.05, 0.07, 0.12, 0.0), Rect2(0, 0, 1080, VIEW.y))

	if SaveGame.has_any():
		_choices.assign(["Continue", "Load", "New game", "Options", "Extras"])
	else:
		_choices.assign(["Start", "Options", "Extras"])
	if Release.first_play():
		_choices.erase("Extras")
	if GameSettings.has_window():
		_choices.append("Quit")
	_build_logo()
	var first := LAST_ROW - (_choices.size() - 1) * ROW
	for i in _choices.size():
		var item := _label(_choices[i], 50, Color.WHITE)
		item.position = Vector2(LEFT, first + i * ROW)
		item.pivot_offset = Vector2(0.0, item.size.y * 0.5)
		_items.append(item)
	_glove.clicks = false
	add_child(_glove)
	_highlight()
	_hints.at_foot()
	_hints.show_hints([[ButtonHints.PICK, "Choose"]])
	add_child(_hints)
	_nav.moved.connect(_on_moved)
	add_child(_nav)
	_show_update()
	Updater.changed.connect(_show_update)
	AnswerPost.start()

	_veil = ColorRect.new()
	_veil.color = Color.BLACK
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veil)
	_play_music()
	_show_world.call_deferred()
	var fade := create_tween()
	fade.tween_property(_veil, "color:a", 0.0, 1.0)
	await fade.finished
	_busy = false


## A gradient from one colour to another over `where`.
func _wash(from: Vector2, to: Vector2, a: Color, b: Color, where: Rect2) -> TextureRect:
	var grad := Gradient.new()
	grad.set_color(0, a)
	grad.set_color(1, b)
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = from
	tex.fill_to = to
	var rect := TextureRect.new()
	rect.texture = tex
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.position = where.position
	rect.size = where.size
	add_child(rect)
	return rect


func _build_logo() -> void:
	_logo = TextureRect.new()
	_logo.texture = LOGO
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.size = LOGO.get_size() * LOGO_WIDE / LOGO.get_width()
	_logo.position = LOGO_AT
	add_child(_logo)
	_dot = TextureRect.new()
	_dot.texture = Firefly3D.bright()
	_dot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dot.size = Vector2(150, 150)
	_dot.pivot_offset = _dot.size * 0.5
	_dot.position = DOT * LOGO_WIDE - _dot.size * 0.5
	_logo.add_child(_dot)


## In the top right corner: an update that has arrived (said once) or is waiting for the next start, and small under it
## the day of the one she has. Nothing at all in a game with no updates.
func _show_update() -> void:
	if _news == null:
		_news = _corner_note(34, 56)
		if Updater.version > 0:
			_corner_note(22, 108).text = "Updated %s" % _day(Updater.version)
	match Updater.note:
		Updater.Note.ARRIVED:
			_news.text = "Something new has arrived."
			Updater.told()
		Updater.Note.WAITING:
			_news.text = "Something new is ready. You'll see it next time you start the game."
		_:
			return
	_news.modulate.a = 0.0
	_news.create_tween().tween_property(_news, "modulate:a", 1.0, 1.2)


func _corner_note(font_size: int, y: float) -> Label:
	var l := _label("", font_size, Color(1.0, 0.95, 0.84))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.position = Vector2(620, y)
	l.size.x = 1240
	return l


## 2612251030 is 25 December.
static func _day(version: int) -> String:
	const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October",
			"November", "December"]
	var month := version / 1000000 % 100
	return "%d %s" % [version / 10000 % 100, MONTHS[clampi(month, 1, 12) - 1]]


## Brings the place up behind the menu once it is built.
func _show_world() -> void:
	if not TitleWorld.enabled or DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	for i in 3:  # the menu is drawn first: building the land holds everything up for a moment
		await get_tree().process_frame
		if not is_inside_tree():
			return
	world = TitleWorld.new()
	add_child(world)
	await world.build()
	if not is_inside_tree() or not world.is_ready:
		return
	for i in 3:  # the first frames of a new place are slow ones: they pass unseen
		await get_tree().process_frame
		if not is_inside_tree():
			return
	var lift := create_tween()
	lift.tween_property(_dusk, "modulate:a", 0.0, 1.8).set_trans(Tween.TRANS_SINE)
	lift.tween_callback(_dusk.hide)
	if _memory != null:
		var forget := create_tween()
		forget.tween_property(_memory, "modulate:a", 0.0, 1.8).set_trans(Tween.TRANS_SINE)
		forget.tween_callback(_memory.hide)


## The picture saved with the newest save, at once, so there is somewhere to look while the village is built.
func _show_memory() -> void:
	if not SaveGame.has_any():
		return
	var picture: Variant = SaveGame.info(SaveGame.latest()).get("thumb")
	if not picture is Texture2D:
		return
	_memory = TextureRect.new()
	_memory.texture = picture
	_memory.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_memory.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_memory.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_memory.size = VIEW
	_memory.material = ShaderMaterial.new()
	(_memory.material as ShaderMaterial).shader = SOFT
	add_child(_memory)


## The game's own music behind the menu (no lullaby: the user, 24 Dec): the village's tracks when Pip was saved in
## Wickwater, else the marsh's.
func _play_music() -> void:
	var at := ""
	if SaveGame.has_any():
		at = String(SaveGame.read(SaveGame.latest()).get("save", {}).get("screen", ""))
	ScreenMusic.play_pool(self, "wickwater" if "wickwater" in at else "marsh")


## Leaving: the music goes down with the picture, and the next place brings its own.
func _hush() -> void:
	if Music.current() != null:
		Music.current().silence(0.45)


func _process(delta: float) -> void:
	_t += delta
	_dot.scale = Vector2.ONE * (1.0 + sin(_t * 2.3) * 0.06 + sin(_t * 5.1) * 0.03)
	_dot.position = DOT * LOGO_WIDE - _dot.size * 0.5 + Vector2(sin(_t * 0.9) * 4.0, sin(_t * 1.4) * 5.0)


func _label(text: String, font_size: int, colour: Color) -> Label:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.text = text
	l.size = Vector2(700, font_size * 1.4)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.05, 0.9))
	l.add_theme_constant_override("outline_size", maxi(6, font_size / 10))
	add_child(l)
	return l


## The picked choice is gold, pointed at and swells a little.
func _highlight() -> void:
	if _swell != null:
		_swell.kill()
	_swell = create_tween().set_parallel()
	for i in _items.size():
		var on := i == _choice
		_items[i].text = _choices[i]
		if on:
			_glove.position = Vector2(_items[i].position.x - 76.0, _items[i].position.y + _items[i].size.y * 0.5 - 16.0)
		_items[i].modulate = Color(1.0, 0.86, 0.5) if on else Color(1, 1, 1, 0.85)
		_swell.tween_property(_items[i], "scale", Vector2.ONE * (1.16 if on else 1.0), 0.12) \
				.set_trans(Tween.TRANS_BACK if on else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _on_moved(dir: Vector2i, repeated: bool) -> void:
	if _busy or dir.y == 0 or (repeated and (_choice + dir.y < 0 or _choice + dir.y >= _choices.size())):
		return
	_choice = wrapi(_choice + dir.y, 0, _choices.size())
	_highlight()
	MenuSound.play(MenuSound.Kind.MOVE)


## Hides the title and its choices while another menu is over them.
func _show_choices(on: bool) -> void:
	for child in get_children():
		if child is Label or child == _hints or child == _logo:
			(child as Control).visible = on


## Back on the title after another menu.
func _come_back() -> void:
	_show_choices(true)
	_nav.rest()
	_busy = false


func _input(event: InputEvent) -> void:
	var tap := event as InputEventMouseButton  # a finger counts as the mouse too
	if _busy or tap == null or not tap.pressed or tap.button_index != MOUSE_BUTTON_LEFT:
		return
	if not _logo.get_global_rect().has_point(tap.position):
		return
	_taps = _taps + 1 if Time.get_ticks_msec() - _tapped < 1000 else 1
	_tapped = Time.get_ticks_msec()
	if _taps == TAPS:
		_taps = 0
		if AnswerPost.set_up(DisplayServer.clipboard_get()):
			_news.text = "Post box set up."
			_news.modulate.a = 1.0
			MenuSound.play(MenuSound.Kind.PICK)
		else:
			MenuSound.play(MenuSound.Kind.NO)


func _unhandled_input(event: InputEvent) -> void:
	if _busy:
		return
	if _nav.feed(event):
		get_viewport().set_input_as_handled()
	elif MenuNav.is_pick(event):
		get_viewport().set_input_as_handled()
		_busy = true
		_nav.rest()
		MenuSound.play(MenuSound.Kind.PICK)
		match _choices[_choice]:
			"Continue":
				if world != null and world.is_ready:
					world.get_up()
					_hush()
					await get_tree().create_timer(0.55).timeout
				if not SaveGame.load_slot(SaveGame.latest()):
					MenuSound.play(MenuSound.Kind.NO)
					_busy = false
			"Load":
				_show_choices(false)
				var menu := SaveMenu.open(get_tree(), SaveMenu.Mode.LOAD)
				if await menu.closed < 0:
					_come_back()  # backed out: still on the title
			"Options":
				_show_choices(false)
				var options := OptionsMenu.open(get_tree())
				await options.closed
				if is_inside_tree() and not options.went_elsewhere:
					_come_back()
				elif is_inside_tree():
					_show_choices(true)
					_busy = false
			"Extras":
				_hush()
				var away := create_tween()
				away.tween_property(_veil, "color:a", 1.0, 0.4)
				await away.finished
				get_tree().change_scene_to_file(extras_scene)
			"Quit":
				var out := create_tween()
				out.tween_property(_veil, "color:a", 1.0, 0.4)
				await out.finished
				get_tree().quit()
			"Start", "New game":
				_hush()
				SaveGame.new_game()
				Combat.forget_cards()
				if Release.first_play():
					ScreenChanger.go(Release.FIRST_PLAY_START, &"")
					return
				var release_start := Release.start_scene()  # Start opens the fakeout then the Prologue marsh, gate on or off (THE-88)
				if release_start != "":
					GameState.set_flag(Prologue.FLAG)  # the Prologue's beats play on this run
					var intro := Release.intro_scene()  # the fakeout opens the game, then hands on to the start
					ScreenChanger.go(intro if intro != "" else release_start, &"")
				else:
					ScreenChanger.go(start_scene, &"")
