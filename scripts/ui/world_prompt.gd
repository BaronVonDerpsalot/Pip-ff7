class_name WorldPrompt
extends CenterContainer
## A prompt out in the world, with the pad's button or the keyboard's key drawn in it: "(A) Fennick".
##   prompt.say("{talk} Go in: Bathhouse")     # {action} becomes the button or key in use; say("") clears it
## It changes over by itself when the player swaps between pad and keyboard, and after the keys are remapped. Whoever
## makes it places it (the words sit in the middle of its box) and owns `visible`; no words means nothing is drawn.

const INK := Color("2a1a10")

## What it says in plain words, the button's name included; "" when it says nothing.
var text := ""

var _words := ""
var _shown_pad := false
var _plate := PanelContainer.new()
var _row := HBoxContainer.new()
var _letters: Label


## `letters` is a label to copy the lettering from: its font, size and colours. `plate` puts a dark plate behind, so
## the words read over sunlit paving too.
func _init(letters: Label = null, plate := true) -> void:
	_letters = letters if letters != null else world_letters()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override("separation", 12)
	var back: StyleBox = StyleBoxEmpty.new()
	if plate:
		var flat := StyleBoxFlat.new()
		flat.bg_color = Color(0.09, 0.08, 0.07, 0.72)
		flat.set_corner_radius_all(14)
		flat.content_margin_left = 18.0
		flat.content_margin_right = 24.0
		flat.content_margin_top = 6.0
		flat.content_margin_bottom = 6.0
		back = flat
	_plate.add_theme_stylebox_override("panel", back)
	_plate.visible = false
	_plate.add_child(_row)
	add_child(_plate)


## The lettering of the prompts in the 3D world.
static func world_letters() -> Label:
	var l := UIStyle.menu_font_on(Label.new())
	l.add_theme_font_size_override("font_size", 34)
	l.add_theme_color_override("font_color", Color("fff1b0"))
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 10)
	return l


## Cheap to call every frame: it only rebuilds when the words change.
func say(words: String) -> void:
	if words == _words:
		return
	_words = words
	_build()


func _process(_delta: float) -> void:
	if _words != "" and _shown_pad != ButtonHints.using_pad():
		_build()


func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED and _words != "":
		_build()   # back from the pause menu, where the keys can be remapped
	elif what == NOTIFICATION_PREDELETE and is_instance_valid(_letters):
		_letters.free()


func _build() -> void:
	_shown_pad = ButtonHints.using_pad()
	text = ButtonHints.fill(_words)
	for child in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	_plate.visible = _words != ""
	var from := 0
	for m in RegEx.create_from_string("\\{(\\w+)\\}").search_all(_words):
		if not InputMap.has_action(m.get_string(1)):
			continue
		_add_words(_words.substr(from, m.get_start() - from))
		_row.add_child(ButtonHints.cap_for(m.get_string(1), _shown_pad))
		from = m.get_end()
	_add_words(_words.substr(from))


func _add_words(words: String) -> void:
	if words.strip_edges() == "":
		return
	var l := _letters.duplicate() as Label
	l.text = words.strip_edges()
	_row.add_child(l)
