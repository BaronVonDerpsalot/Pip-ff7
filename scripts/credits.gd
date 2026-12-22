class_name Credits
extends Control
## Credits test (Parking lot card "Title screen ... and credits ending 'for Christine'"). The credits roll up
## over a dimmed painting, then the dedication fades in alone in the middle and holds. The words come from
## res://lines/credits.txt (never from code); the dedication is set here. Holding `talk` speeds the roll, and
## pressing it once the dedication has shown goes to `after_scene`. Not wired into the slice's ending yet.

const VIEW := Vector2(1920, 1080)
const CREDITS_FILE := "res://lines/credits.txt"

@export var painting: Texture2D = preload("res://assets/screens/marsh/marsh_willow_bg.jpg")
## How dark the painting sits behind the words (0: not at all, 1: black).
@export_range(0.0, 1.0) var dim := 0.45
## Pixels a second the credits rise.
@export var roll_speed := 70.0
@export var dedication := "for Christine"
## Seconds the dedication takes to fade in.
@export var dedication_fade := 3.0
## Where a press goes once the dedication has shown. Empty: stay on it.
@export_file("*.tscn") var after_scene := "res://scenes/title_screen.tscn"

## Set just before changing to the credits (the Options menu's Credits row): the screen to go back to afterwards,
## instead of after_scene. Used once, then cleared.
static var return_to := ""

var _roll: VBoxContainer
var _dedication: Label
var _done := false


func _ready() -> void:
	ScreenMusic.play(self, "credits")
	if return_to != "":
		after_scene = return_to
		return_to = ""
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var art := TextureRect.new()
	art.texture = painting
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.modulate = Color(1, 1, 1).darkened(dim)
	add_child(art)

	_roll = VBoxContainer.new()
	_roll.add_theme_constant_override("separation", 14)
	_roll.custom_minimum_size = Vector2(VIEW.x, 0)
	add_child(_roll)
	for line in read_lines():
		if line.begins_with("## "):
			_roll.add_child(_spacer(60))
			_roll.add_child(_label(line.trim_prefix("## "), 34, Color(0.95, 0.8, 0.5)))
		elif line == "":
			_roll.add_child(_spacer(20))
		else:
			_roll.add_child(_label(line, 46, Color(0.97, 0.95, 0.9)))
	_roll.position = Vector2(0, VIEW.y)

	_dedication = _label(dedication, 84, Color(1.0, 0.96, 0.88))
	_dedication.size = Vector2(VIEW.x, 140)
	_dedication.position = Vector2(0, (VIEW.y - 140) * 0.5)
	_dedication.modulate.a = 0.0
	add_child(_dedication)


func _process(delta: float) -> void:
	if _done:
		return
	var speed := roll_speed * (4.0 if Input.is_action_pressed("talk") else 1.0)
	_roll.position.y -= speed * delta
	if _roll.position.y + _roll.size.y < 0.0:
		_done = true
		var fade := create_tween()
		fade.tween_interval(1.0)
		fade.tween_property(_dedication, "modulate:a", 1.0, dedication_fade).set_trans(Tween.TRANS_SINE)


func _unhandled_input(event: InputEvent) -> void:
	if _done and _dedication.modulate.a >= 1.0 and after_scene != "" and event.is_action_pressed("talk") \
			and not event.is_echo():
		get_viewport().set_input_as_handled()
		_done = false
		set_process(false)
		ScreenChanger.go(after_scene, &"")


## Is the roll finished and the dedication showing (for probes).
func is_on_dedication() -> bool:
	return _done


## The lines of the credits, without the notes (the ending rolls them too).
static func read_lines() -> Array[String]:
	var out: Array[String] = []
	var file := FileAccess.open(CREDITS_FILE, FileAccess.READ)
	if file == null:
		push_error("Can't read %s" % CREDITS_FILE)
		return out
	while not file.eof_reached():
		var line := file.get_line().strip_edges()
		if line.begins_with("# ") or line == "#":
			continue
		out.append(line)
	while not out.is_empty() and out[-1] == "":
		out.pop_back()
	return out


func _label(text: String, font_size: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.03, 0.85))
	l.add_theme_constant_override("outline_size", maxi(5, font_size / 10))
	return l


func _spacer(height: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	return c
