class_name ButtonHints
extends HBoxContainer
## The line of buttons at the foot of a menu: "(A) Choose  (B) Back", drawn as the pad's buttons or the keyboard's
## keys, whichever the player touched last. It changes over by itself.
##   hints.show_hints([[ButtonHints.PICK, "Choose"], [ButtonHints.BACK, "Back"]])
## Enter and Esc (A and B) work in every menu whatever is remapped (MenuNav), so those are the ones named.

const PICK := "pick"
const BACK := "back"
const SIDES := "sides"
## The spare button (the `what_now` action, Y on both), for a menu that has a second thing to do.
const EXTRA := "extra"
## A fourth one (X, or Shift).
const OTHER := "other"
## The camera: the pad's right stick, or dragging with the mouse.
const LOOK := "look"
const KEYS := {PICK: "Enter", BACK: "Esc", EXTRA: "Y", OTHER: "Shift", LOOK: "Drag mouse"}
const PADS := {PICK: JOY_BUTTON_A, BACK: JOY_BUTTON_B, EXTRA: JOY_BUTTON_Y, OTHER: JOY_BUTTON_X}
## The round buttons and their colours, by the letter on them; every other button is drawn as a key.
const FACES := {"A": Color(0.36, 0.78, 0.36), "B": Color(0.9, 0.32, 0.28), "X": Color(0.25, 0.5, 0.92), "Y": Color(0.93, 0.7, 0.16)}
## A pad lettered the Nintendo way (Nintendo, 8BitDo) has black buttons; these colour the letters.
const NINTENDO_BLACK := Color(0.09, 0.085, 0.11)
const NINTENDO_LETTERS := {"A": Color(0.42, 0.86, 0.4), "B": Color(1.0, 0.34, 0.3), "X": Color(1.0, 0.52, 0.76), "Y": Color(0.76, 0.62, 1.0)}
const FONT_SIZE := 34

## Whether the pad was the last thing touched. GameMenu, an autoload, passes every event to `note`.
static var on_pad := false
static var _known := false

var _hints: Array = []
var _shown_pad := false
var _shown_nintendo := false


## One button or key.
class Cap extends Control:
	var what: String
	var pad: bool
	var word: String

	## `named` is what is written on it, for a button that isn't one of the menus' own (`cap_for`).
	func _init(hint: String, as_pad: bool, named := "") -> void:
		what = hint
		pad = as_pad
		word = named
		if word == "":
			word = GameSettings.pad_button_name(PADS[what]) if pad and PADS.has(what) else String(KEYS.get(what, "") if not pad else "")
		var wide := 50.0
		if word != "" and not _round():
			wide = maxf(wide, UIStyle.menu_font().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 30.0)
		elif what == SIDES:
			wide = 84.0
		custom_minimum_size = Vector2(wide, 50)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _round() -> bool:
		return pad and FACES.has(word)

	func _draw() -> void:
		var ink := Color(0.08, 0.08, 0.15)
		var middle := size * 0.5
		if _round():
			if GameSettings.nintendo_letters():  # a grey rim, or black is lost on a dark menu
				draw_circle(middle, 25.0, Color(0.5, 0.49, 0.56), true, -1.0, true)
				draw_circle(middle, 22.5, NINTENDO_BLACK, true, -1.0, true)
				_word(word, NINTENDO_LETTERS[word])
				return
			draw_circle(middle, 25.0, ink, true, -1.0, true)
			draw_circle(middle, 22.0, FACES[word], true, -1.0, true)
			_word(word, Color.WHITE)
			return
		if pad and what == LOOK:  # a stick, with the ways it goes
			draw_circle(middle, 25.0, ink, true, -1.0, true)
			draw_circle(middle, 15.0, Color(0.95, 0.95, 0.98), true, -1.0, true)
			_word("R", ink, 22)
			for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				var tip := middle + way * 23.0
				var side := way.orthogonal() * 4.5
				draw_colored_polygon(PackedVector2Array([tip, tip - way * 5.5 + side, tip - way * 5.5 - side]), Color(0.95, 0.95, 0.98))
			return
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.95, 0.95, 0.98)
		box.border_color = ink
		box.set_border_width_all(3)
		box.border_width_bottom = 7
		box.set_corner_radius_all(9)
		draw_style_box(box, Rect2(Vector2.ZERO, size))
		if what == SIDES:
			for side: float in [-1.0, 1.0]:
				var tip := middle + Vector2(side * 28.0, -2.0)
				draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-side * 18.0, -11.0), tip + Vector2(-side * 18.0, 11.0)]), ink)
		else:
			_word(word, ink)

	func _word(text: String, colour: Color, tall := 28) -> void:
		var font := UIStyle.menu_font()
		var up := font.get_ascent(tall) - font.get_descent(tall)
		draw_string(font, Vector2(0, size.y * 0.5 + up * 0.5 - 2.0), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, tall, colour)


static func note(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		on_pad = true
		_known = true
	elif event is InputEventKey:
		on_pad = false
		_known = true


## The pad is gone: back to not knowing what is in use.
static func forget() -> void:
	on_pad = false
	_known = false


## Before anything is touched, a pad that's plugged in is taken to be the one in use.
static func using_pad() -> bool:
	return on_pad if _known else not Input.get_connected_joypads().is_empty()


## `text` with every {action} ({run_toggle}, {fart}) as the key or button for whatever is being played on.
static func fill(text: String) -> String:
	if not text.contains("{"):
		return text
	var out := text
	for m in RegEx.create_from_string("\\{(\\w+)\\}").search_all(text):
		var action := StringName(m.get_string(1))
		GameSettings.ensure()
		if InputMap.has_action(action):
			out = out.replace(m.get_string(), GameSettings.binding_name(action, using_pad()).get_slice(" / ", 0))
	return out


## The picture of the button or key that does `action` now, remapped or not: the first one listed for it.
static func cap_for(action: StringName, pad: bool) -> Cap:
	return Cap.new(action, pad, GameSettings.binding_name(action, pad).get_slice(" / ", 0))


func _init() -> void:
	add_theme_constant_override("separation", 14)
	alignment = BoxContainer.ALIGNMENT_END
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Sits at the bottom right, ending at `right`: clear of the gas gauge at the left and of the edge a TV may cut off.
func at_foot(right := 1850.0) -> void:
	position = Vector2(60, 966)
	size = Vector2(right - 60.0, 50)


func show_hints(hints: Array) -> void:
	if hints == _hints and _shown_pad == using_pad() and _shown_nintendo == GameSettings.nintendo_letters():
		return
	_hints = hints
	_build()


func _process(_delta: float) -> void:
	if _shown_pad != using_pad() or _shown_nintendo != GameSettings.nintendo_letters():
		_build()


func _build() -> void:
	_shown_pad = using_pad()
	_shown_nintendo = GameSettings.nintendo_letters()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	for hint: Array in _hints:
		if get_child_count() > 0:
			var gap := Control.new()
			gap.custom_minimum_size.x = 18
			add_child(gap)
		add_child(Cap.new(hint[0], _shown_pad))
		var word := UIStyle.menu_font_on(UIStyle.label(hint[1], FONT_SIZE))
		word.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1, 0.9))
		word.add_theme_constant_override("outline_size", 8)
		add_child(word)
