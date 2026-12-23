class_name RapWords
extends Control
## A rap one word at a time, as the speed-reading apps do it: every word sits with its reading letter on the same spot, so
## the eye never moves. The words land on the beat, the rhyme on the last beat of the bar. What she gave him is bigger and
## in colour, and the line so far is written small underneath.

signal landed(word: String)   # one of hers

const BEATS := 4.0
const RHYME := 3.0            # the beat the last word falls on
const SIZE := 150
const COLOURS: Array[Color] = [Color("ff6fa8"), Color("ffc24a"), Color("5fd0ff"), Color("9be36a")]

var _line: PackedStringArray = []
var _times: Array[float] = []
var _at := -1
var _pop := 0.0
var _hers := 0
var _colour := COLOURS[0]
var _font: Font


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_font = UIStyle.menu_font()


## Starts a line. `beat` counts from its first beat in `follow`.
func start(line: String) -> void:
	_line = line.split(" ", false)
	_times = times(_line)
	_at = -1


func blank() -> void:
	_line = []
	_at = -1
	queue_redraw()


## When each word comes, in beats: longer words get longer, and the last lands on the rhyme.
static func times(line: PackedStringArray) -> Array[float]:
	var out: Array[float] = []
	var total := 0.0
	for i in line.size() - 1:
		total += _weight(line[i])
	var so_far := 0.0
	for i in line.size():
		out.append(RHYME if i == line.size() - 1 and i > 0 else so_far / maxf(total, 0.01) * RHYME)
		so_far += _weight(line[i])
	return out


static func _weight(word: String) -> float:
	var sounds := 0
	var was := false
	for c in word.to_lower():
		var vowel := c in "aeiouy"
		if vowel and not was:
			sounds += 1
		was = vowel
	var stop := 0.5 if word[-1] in ".,?!:;\"" else 0.0
	return 0.6 + 0.4 * maxi(sounds, 1) + stop


## Is it one she gave him? They come in capitals.
static func hers(word: String) -> bool:
	var plain := ""
	for c in word:
		if c.to_lower() != c.to_upper():
			plain += c
	return plain.length() > 1 and plain == plain.to_upper()


func follow(beat: float, delta: float) -> void:
	_pop = move_toward(_pop, 0.0, delta * 6.0)
	var now := -1
	for i in _times.size():
		if beat >= _times[i]:
			now = i
	if now != _at and now >= 0:
		for i in range(_at + 1, now + 1):
			if hers(_line[i]) and not (i > 0 and hers(_line[i - 1])):
				_hers += 1
				_colour = COLOURS[_hers % COLOURS.size()]
				landed.emit(_line[i])
		_at = now
		_pop = 1.0
	queue_redraw()


## The letter the eye should rest on: a little left of the middle.
static func reading_letter(word: String) -> int:
	return clampi((word.length() + 2) / 4, 0, maxi(word.length() - 1, 0))


func _draw() -> void:
	if _line.is_empty():
		return
	var mid := Vector2(size.x * 0.5, size.y * 0.76)
	var box := Rect2(mid.x - 620, mid.y - 125, 1240, 190)
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.09, 0.06, 0.1, 0.82)
	plate.set_corner_radius_all(26)
	draw_style_box(plate, box)
	for y: float in [box.position.y + 6, box.end.y - 24]:   # the marks that hold the eye
		draw_rect(Rect2(mid.x - 3, y, 6, 18), Color("fff1d0", 0.7))
	if _at < 0:
		return
	var word := _line[_at]
	var big := hers(word)
	var px := int(SIZE * ((1.12 if big else 0.86) + 0.1 * _pop * (2.0 if big else 1.0)))
	while px > 40 and _wide(word, px) > box.size.x * 0.62:
		px -= 6
	var key := reading_letter(word)
	var x := mid.x - _wide(word.left(key), px) - _wide(word[key], px) / 2.0
	var y := mid.y + px * 0.2
	draw_string_outline(_font, Vector2(x, y), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 22, KitForms.INK)
	draw_string(_font, Vector2(x, y), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, _colour if big else Color("fff8e6"))
	if not big:
		draw_string(_font, Vector2(x + _wide(word.left(key), px), y), word[key], HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color("ff5a4d"))
	var so_far := " ".join(_line.slice(0, _at + 1))
	var left := mid.x - _wide(" ".join(_line), 34) / 2.0
	draw_string_outline(_font, Vector2(left, box.end.y + 52), so_far, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 10, KitForms.INK)
	draw_string(_font, Vector2(left, box.end.y + 52), so_far, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("fff1d0"))


func _wide(text: String, px: int) -> float:
	return _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
