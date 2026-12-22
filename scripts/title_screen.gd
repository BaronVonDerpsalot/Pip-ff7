extends Control
## Title screen test (Parking lot card "Title screen (slow pan across a painting) and credits ending
## 'for Christine'"). Not wired into the slice: the game still starts on the marsh. Run this scene on its own.
##
## A painting drifts slowly behind the title, FF7-style: a wide painting pans from one edge to the other and
## back, and a 16:9 one is zoomed in a little so it has room to drift. Up and down pick a choice, and `talk`
## confirms. Start (New game once there's a save) begins a fresh run in `start_scene` through ScreenChanger, as
## an exit would; Credits opens the credits scene. With a save on disk, Continue loads the newest one and Load
## opens the slot list (SaveMenu). Extras opens the dev log and the private film (ExtrasMenu). Options opens the Options menu (OptionsMenu), and Quit, on a computer, ends the game. The font is the placeholder until the font decision closes (BRIEF, open decision 1).

## The painting behind the title. Any screen painting works; a wider one pans further.
@export var painting: Texture2D = preload("res://assets/screens/marsh/marsh_willow_bg.jpg")
## Seconds for one sweep across the painting (it sweeps back the same way).
@export var pan_seconds := 40.0
## How much a 16:9 painting is enlarged so it has room to drift (1.0: none).
@export var zoom := 1.18
@export var title := "Pip"
@export var subtitle := ""
## Where Start goes.
@export_file("*.tscn") var start_scene := "res://scenes/prologue_overworld.tscn"
@export_file("*.tscn") var credits_scene := "res://scenes/credits.tscn"
@export_file("*.tscn") var extras_scene := "res://scenes/extras.tscn"

const VIEW := Vector2(1920, 1080)
## The height of a choice, and the top of the lowest one.
const ROW := 66.0
const LAST_ROW := 940.0
var _choices: Array[String] = []

var _choice := 0
var _items: Array[Label] = []
var _nav := MenuNav.new()
var _hints := ButtonHints.new()
var _swell: Tween
var _art: TextureRect
var _veil: ColorRect
var _busy := true


func _ready() -> void:
	ReviewList.on_title()  # a review jump's scratch run is put away before Continue can be pressed
	if Music.current() != null:
		Music.current().silence()  # the last place's music doesn't follow Pip out to the title
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_art = TextureRect.new()
	_art.texture = painting
	_art.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(_art)
	var size := painting.get_size()
	var cover := maxf(VIEW.x / size.x, VIEW.y / size.y)
	if size.x * cover < VIEW.x * zoom - 1.0:
		cover *= zoom
	_art.size = size * cover
	var travel := VIEW.x - _art.size.x
	_art.position = Vector2(0.0, (VIEW.y - _art.size.y) * 0.5)
	if travel < 0.0:
		var pan := create_tween().set_loops()
		pan.tween_property(_art, "position:x", travel, pan_seconds).set_trans(Tween.TRANS_SINE)
		pan.tween_property(_art, "position:x", 0.0, pan_seconds).set_trans(Tween.TRANS_SINE)

	# A soft dark band so the title reads over any painting.
	var shade := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(0, 0, 0, 0.0))
	grad.set_color(1, Color(0, 0, 0, 0.55))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	shade.texture = gt
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.position = Vector2(0, VIEW.y * 0.35)
	shade.size = Vector2(VIEW.x, VIEW.y * 0.65)
	add_child(shade)

	# A build with a release switch (release.json) starts the Prologue and has no Rough run, which would reach
	# into regions the build doesn't hold.
	var rough := not Release.gating()
	if SaveGame.has_any():
		_choices.assign(["Continue", "Load", "New game"] + (["Rough run"] if rough else []) + ["Options", "Extras", "Credits"])
	else:
		_choices.assign(["Start"] + (["Rough run"] if rough else []) + ["Options", "Extras", "Credits"])
	if GameSettings.has_window():
		_choices.append("Quit")
	# The choices sit on the bottom edge a TV shows, and the title above them however many there are.
	var first := LAST_ROW - (_choices.size() - 1) * ROW
	var name_label := _label(title, 190, Color(1.0, 0.97, 0.9))
	name_label.position = Vector2(0, minf(560.0, first - 270.0))
	if subtitle != "":
		var sub := _label(subtitle, 44, Color(0.95, 0.88, 0.7))
		sub.position = Vector2(0, name_label.position.y + 215.0)
	for i in _choices.size():
		var item := _label(_choices[i], 48, Color.WHITE)
		item.position = Vector2(0, first + i * ROW)
		item.pivot_offset = item.size * 0.5
		_items.append(item)
	_highlight()
	_hints.at_foot()
	_hints.show_hints([[ButtonHints.PICK, "Choose"]])
	add_child(_hints)
	_nav.moved.connect(_on_moved)
	add_child(_nav)

	_veil = ColorRect.new()
	_veil.color = Color.BLACK
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veil)
	var fade := create_tween()
	fade.tween_property(_veil, "color:a", 0.0, 1.6)
	await fade.finished
	_busy = false


func _label(text: String, font_size: int, colour: Color) -> Label:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.text = text
	l.size = Vector2(VIEW.x, font_size * 1.4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.05, 0.9))
	l.add_theme_constant_override("outline_size", maxi(6, font_size / 10))
	add_child(l)
	return l


## The picked choice is gold, arrowed and swells a little.
func _highlight() -> void:
	if _swell != null:
		_swell.kill()
	_swell = create_tween().set_parallel()
	for i in _items.size():
		var on := i == _choice
		_items[i].text = ("›  %s  ‹" if on else "%s") % _choices[i]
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
		if child is Label or child == _hints:
			(child as Control).visible = on


## Back on the title after another menu.
func _come_back() -> void:
	_show_choices(true)
	_nav.rest()
	_busy = false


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
				SaveGame.new_game()
				var release_start := Release.start_scene()  # Start opens the fakeout then the Prologue marsh, gate on or off (THE-88)
				if release_start != "":
					GameState.set_flag(Prologue.FLAG)  # the Prologue's beats play on this run
					var intro := Release.intro_scene()  # the fakeout opens the game, then hands on to the start
					ScreenChanger.go(intro if intro != "" else release_start, &"")
				else:
					ScreenChanger.go(start_scene, &"")
			"Rough run":
				# The whole story as placeholder lines, start to end (Playthrough, THE-71).
				SaveGame.new_game()
				GameState.set_flag(Playthrough.FLAG)
				ScreenChanger.go(Playthrough.start_screen(), &"")
			_:
				var fade := create_tween()
				fade.tween_property(_veil, "color:a", 1.0, 0.8)
				await fade.finished
				get_tree().change_scene_to_file(credits_scene)
