extends Node
## Font shortlist for the dialogue box (BRIEF, open decision 1). Not part of the game.
## Shows the marsh with the mole's conversation in the real dialogue box, in each candidate font in turn.
## move_left / move_right: previous / next font. talk: next line (the conversation starts again after the last).
## Pip is frozen beside the mole so the arrows only change the font. The box sits along the top, as it does
## when Pip talks to the mole in the game (Villager opens it at the top for speakers low on the screen).

const SCREEN := preload("res://scenes/screens/marsh.tscn")
const CONVERSATION := "mole_hypnotised"
const PIP_AT := Vector2(1010, 700)

## Each candidate: its name, the font file (null = Godot's default, today's placeholder) and the weight for variable fonts.
var fonts: Array[Dictionary] = [
	# Round 2 (9 Dec): more fantasy, after Mike found round 1 too plain.
	{"name": "IM Fell English (old printed storybook)", "file": "res://assets/fonts/imfellenglish/IMFellEnglish-Regular.ttf", "wght": 0},
	{"name": "Almendra (medieval calligraphic)", "file": "res://assets/fonts/almendra/Almendra-Regular.ttf", "wght": 0},
	{"name": "Fondamento (pen calligraphy)", "file": "res://assets/fonts/fondamento/Fondamento-Regular.ttf", "wght": 0},
	{"name": "Macondo (whimsical fantasy)", "file": "res://assets/fonts/macondo/Macondo-Regular.ttf", "wght": 0},
	{"name": "Eagle Lake (ornate calligraphy)", "file": "res://assets/fonts/eaglelake/EagleLake-Regular.ttf", "wght": 0},
	{"name": "Uncial Antiqua (Celtic uncial)", "file": "res://assets/fonts/uncialantiqua/UncialAntiqua-Regular.ttf", "wght": 0},
	# Round 1.
	{"name": "Nunito (rounded sans)", "file": "res://assets/fonts/nunito/Nunito.ttf", "wght": 600},
	{"name": "Alegreya (storybook serif)", "file": "res://assets/fonts/alegreya/Alegreya.ttf", "wght": 500},
	{"name": "Patrick Hand (hand-lettered)", "file": "res://assets/fonts/patrickhand/PatrickHand-Regular.ttf", "wght": 0},
	{"name": "Fredoka (chunky rounded)", "file": "res://assets/fonts/fredoka/Fredoka.ttf", "wght": 500},
	{"name": "Godot default (today's placeholder)", "file": "", "wght": 0},
]

var index := 0
var _box: DialogueBox
var _caption: Label


func _ready() -> void:
	var screen := SCREEN.instantiate()
	add_child(screen)
	var pip := screen.find_child("Pip", true, false)
	if pip != null:
		pip.process_mode = Node.PROCESS_MODE_DISABLED
		(pip as Node2D).global_position = PIP_AT
	var top := CanvasLayer.new()
	top.layer = 60
	add_child(top)
	_caption = Label.new()
	_caption.position = Vector2(24, 1030)
	_caption.add_theme_font_size_override("font_size", 28)
	_caption.add_theme_color_override("font_outline_color", Color.BLACK)
	_caption.add_theme_constant_override("outline_size", 8)
	top.add_child(_caption)
	_open()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed("move_right"):
		show_font(index + 1)
	elif event.is_action_pressed("move_left"):
		show_font(index - 1)


## Switches the box to candidate i (wraps around).
func show_font(i: int) -> void:
	index = posmod(i, fonts.size())
	_apply()


func _open() -> void:
	_box = DialogueBox.open(get_tree(), CONVERSATION, true)
	if _box == null:
		return
	_box.finished.connect(_open.call_deferred)
	_apply.call_deferred()


func _apply() -> void:
	var entry: Dictionary = fonts[index]
	_caption.text = "%d/%d  %s   (left/right: font, talk: next line)" % [index + 1, fonts.size(), entry.name]
	if _box == null or not is_instance_valid(_box):
		return
	var font: Font = null
	if entry.file != "":
		var base: FontFile = load(entry.file)
		if entry.wght > 0:
			var v := FontVariation.new()
			v.base_font = base
			v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): entry.wght}
			font = v
		else:
			font = base
	for label: Label in _box.find_children("*", "Label", true, false):
		if font == null:
			label.remove_theme_font_override("font")
		else:
			label.add_theme_font_override("font", font)
