class_name EndCard
extends Control
## "To be continued": where a build that keeps a region shut sends Pip when he walks into it (Release). Shows the
## painting of the way on with snow falling, the words from lines/prologue.txt ("== end_card"), and goes on to the
## credits and the dedication when `talk` is pressed. Pip's last autosave is still the screen before, so
## Continue puts him back there, and once the region is open the same save walks on into it.

const VIEW := Vector2(1920, 1080)
const LINES := "res://lines/prologue.txt"
## The screen Pip tried to enter (set by ScreenChanger just before it swaps in this scene).
static var blocked_path := ""
## Set before going there to show other words or another picture, once.
static var next_conversation := ""
static var next_painting: Texture2D

@export var painting: Texture2D = preload("res://assets/prologue/end_card.jpg")
@export var conversation := "end_card"
@export_file("*.tscn") var credits_scene := "res://scenes/credits.tscn"
@export_file("*.tscn") var after_credits := "res://scenes/title_screen.tscn"

var _ready_for_input := false
var _hint: Label


func _ready() -> void:
	ScreenMusic.play(self, "exit")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if next_conversation != "":
		conversation = next_conversation
		next_conversation = ""
	if next_painting != null:
		painting = next_painting
		next_painting = null
	var art := TextureRect.new()
	art.texture = painting
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.modulate = Color(1.0, 0.86, 0.72).darkened(0.35)  # late light
	add_child(art)

	var snow := CPUParticles2D.new()
	snow.position = Vector2(VIEW.x * 0.5, -40)
	snow.amount = 220
	snow.lifetime = 9.0
	snow.preprocess = 9.0
	snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	snow.emission_rect_extents = Vector2(VIEW.x * 0.6, 10)
	snow.direction = Vector2(0.15, 1)
	snow.spread = 12.0
	snow.gravity = Vector2.ZERO
	snow.initial_velocity_min = 70.0
	snow.initial_velocity_max = 130.0
	snow.scale_amount_min = 3.0
	snow.scale_amount_max = 7.0
	snow.color = Color(1, 1, 1, 0.85)
	add_child(snow)
	snow.visible = conversation == "end_card"   # it snows on the way to Wickwater, and not by the sea

	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 26)
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(column)
	var lines := DialogueBox.load_conversation(conversation, LINES)
	if lines.is_empty():
		lines.append({"speaker": "", "text": "To be continued", "choices": []})
	var labels: Array[Label] = []
	for i in lines.size():
		var text: String = lines[i].text
		var big := i == 0
		var l := _label(text.trim_prefix("(").trim_suffix(")"), 150 if big else 46)
		l.modulate.a = 0.0
		column.add_child(l)
		labels.append(l)
	var fade := create_tween()
	fade.tween_interval(1.2)
	for l in labels:
		fade.tween_property(l, "modulate:a", 1.0, 2.0).set_trans(Tween.TRANS_SINE)
		fade.tween_interval(1.4)
	fade.tween_callback(func() -> void: _ready_for_input = true)

	_hint = _label("", 34)
	_hint.modulate.a = 0.0
	_hint.position = Vector2(0, VIEW.y - 90)
	_hint.size = Vector2(VIEW.x, 60)
	add_child(_hint)
	fade.tween_callback(_name_the_button)
	fade.tween_property(_hint, "modulate:a", 0.7, 1.5)


func _name_the_button() -> void:
	_hint.text = "%s to go on" % GameSettings.binding_name(&"talk", ButtonHints.using_pad()).get_slice(" / ", 0)


func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(1.0, 0.97, 0.9))
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.05, 0.9))
	l.add_theme_constant_override("outline_size", maxi(6, size / 10))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(VIEW.x - 300, 0)
	return l


func _unhandled_input(event: InputEvent) -> void:
	if _ready_for_input and event.is_action_pressed("talk") and not event.is_echo():
		get_viewport().set_input_as_handled()
		_ready_for_input = false
		Credits.return_to = after_credits
		get_tree().change_scene_to_file(credits_scene)
