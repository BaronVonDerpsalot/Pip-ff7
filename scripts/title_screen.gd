extends Control
## Title screen test (Parking lot card "Title screen (slow pan across a painting) and credits ending
## 'for Christine'"). Not wired into the slice: the game still starts on the marsh. Run this scene on its own.
##
## A painting drifts slowly behind the title, FF7-style: a wide painting pans from one edge to the other and
## back, and a 16:9 one is zoomed in a little so it has room to drift. Up and down pick a choice, and `talk`
## confirms. Start (New game once there's a save) begins a fresh run in `start_scene` through ScreenChanger, as
## an exit would; Credits opens the credits scene. With a save on disk, Continue loads the newest one and Load
## opens the slot list (SaveMenu). Options opens the Options menu (OptionsMenu). The font is the placeholder until the font decision closes (BRIEF, open decision 1).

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

const VIEW := Vector2(1920, 1080)
var _choices: Array[String] = []

var _choice := 0
var _items: Array[Label] = []
var _art: TextureRect
var _veil: ColorRect
var _busy := true


func _ready() -> void:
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

	var name_label := _label(title, 190, Color(1.0, 0.97, 0.9))
	name_label.position = Vector2(0, 560)
	if subtitle != "":
		var sub := _label(subtitle, 44, Color(0.95, 0.88, 0.7))
		sub.position = Vector2(0, 780)
	# A build with a release switch (release.json) starts the Prologue and has no Rough run, which would reach
	# into regions the build doesn't hold.
	var rough := not Release.gating()
	if SaveGame.has_any():
		_choices.assign(["Continue", "Load", "New game"] + (["Rough run"] if rough else []) + ["Options", "Credits"])
	else:
		_choices.assign(["Start"] + (["Rough run"] if rough else []) + ["Options", "Credits"])
	var few := _choices.size() <= 2
	for i in _choices.size():
		var item := _label(_choices[i], 46 if few else 42, Color.WHITE)
		item.position = Vector2(0, (850 + i * 70) if few else (800 - maxi(_choices.size() - 4, 0) * 30 + i * 56))
		_items.append(item)
	_highlight()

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


func _highlight() -> void:
	for i in _items.size():
		var on := i == _choice
		_items[i].text = ("›  %s  ‹" if on else "%s") % _choices[i]
		_items[i].modulate = Color.WHITE if on else Color(1, 1, 1, 0.6)


## Hides the title and its choices while the slot list is over them.
func _show_choices(on: bool) -> void:
	for child in get_children():
		if child is Label:
			(child as Label).visible = on


func _unhandled_input(event: InputEvent) -> void:
	if _busy or event.is_echo():
		return
	if event.is_action_pressed("move_up") or event.is_action_pressed("move_down"):
		_choice = wrapi(_choice + (1 if event.is_action_pressed("move_down") else -1), 0, _choices.size())
		_highlight()
		Sfx.play(self, "menu_click", -8.0)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("talk") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_busy = true
		Sfx.play(self, "menu_click", -8.0)
		match _choices[_choice]:
			"Continue":
				if not SaveGame.load_slot(SaveGame.latest()):
					_busy = false
			"Load":
				_show_choices(false)
				var menu := SaveMenu.open(get_tree(), SaveMenu.Mode.LOAD)
				if await menu.closed < 0:
					_show_choices(true)
					_busy = false  # backed out: still on the title
			"Options":
				await OptionsMenu.open(get_tree()).closed
				_busy = false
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
