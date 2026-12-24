class_name RapWords
extends Control
## A rap one word at a time, as the speed-reading apps do it: every word sits with its reading letter on the same spot, so
## the eye never moves. The words land on the beat, the rhyme on the last beat of the bar. What she gave him is bigger and
## in colour, and the line so far is written small underneath.

signal landed(word: String)   # one of hers
signal ticked(beat: float, strong: bool, sound: String)   # a syllable, and what Pip makes of it

const BEATS := 4.0
const RHYME := 3.0            # the beat the last word falls on
const SIZE := 150
const COLOURS: Array[Color] = [Color("ff6fa8"), Color("ffc24a"), Color("5fd0ff"), Color("9be36a")]

var _line: PackedStringArray = []
var _times: Array[float] = []
var _ticks: Array[Vector2] = []
var _ticked := 0
var _sounds: Array[String] = []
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
	var marked := line.split(" ", false)
	_times = times(marked)
	_line = plain(line).split(" ", false)
	_ticks = ticks(marked, _times)
	_sounds = []
	for word in marked:
		_sounds.append_array(RapVoice.sounds(word))
	_at = -1
	_ticked = 0


func blank() -> void:
	_line = []
	_times = []
	_ticks = []
	_at = -1
	queue_redraw()


## The line without the marks that say where its beats fall.
static func plain(line: String) -> String:
	return line.replace("*", "")


## When each word comes, in beats. A line with a * on four of its words has one on each beat, the words between them spread
## by their syllables, and what comes before the first is a run-up into the bar (so before 0). Any other line starts on the
## first beat, longer words get longer, and the last lands on the rhyme.
static func times(line: PackedStringArray) -> Array[float]:
	var beats: Array[int] = []
	for i in line.size():
		if line[i].contains("*"):
			beats.append(i)
	if beats.size() == int(BEATS) and beats[-1] == line.size() - 1:
		return _marked(line, beats)
	var out: Array[float] = []
	var total := 0.0
	for i in line.size() - 1:
		total += _weight(line[i])
	var so_far := 0.0
	for i in line.size():
		out.append(RHYME if i == line.size() - 1 and i > 0 else so_far / maxf(total, 0.01) * RHYME)
		so_far += _weight(line[i])
	return out


static func _marked(line: PackedStringArray, beats: Array[int]) -> Array[float]:
	var out: Array[float] = []
	var run_up := 0
	for i in beats[0]:
		run_up += syllables(line[i])
	var each := minf(1.0 / 3.0, 0.9 / maxi(run_up, 1))
	var at := -each * run_up
	for i in beats[0]:
		out.append(at)
		at += each * syllables(line[i])
	for b in beats.size() - 1:
		var total := 0
		for i in range(beats[b], beats[b + 1]):
			total += syllables(line[i])
		var so_far := 0
		for i in range(beats[b], beats[b + 1]):
			out.append(b + float(so_far) / total)
			so_far += syllables(line[i])
	out.append(RHYME)
	return out


## When each syllable comes: x its beat, y 1 on a stressed one.
static func ticks(line: PackedStringArray, at: Array[float]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in line.size():
		var n := syllables(line[i])
		var room := (at[i + 1] - at[i]) / n if i + 1 < line.size() else 1.0 / 3.0
		for k in n:
			out.append(Vector2(at[i] + k * room, 1.0 if k == 0 and line[i].contains("*") else 0.0))
	return out


static func syllables(word: String) -> int:
	var letters := ""
	for c in word.to_lower().replace("'s", ""):
		if c >= "a" and c <= "z":
			letters += c
	letters = letters.replace("some", "sum")
	if letters.length() > 2 and (letters.ends_with("e") and not letters.ends_with("le") or letters.ends_with("ed") and letters[-3] not in "td"):
		letters = letters.trim_suffix("d").trim_suffix("e")
	var sounds := 0
	var was := false
	for c in letters:
		var vowel := c in "aeiouy"
		if vowel and not was:
			sounds += 1
		was = vowel
	return maxi(sounds, 1)


static func _weight(word: String) -> float:
	return 0.6 + 0.4 * syllables(word) + (0.5 if word[-1] in ".,?!:;\"" else 0.0)


## Is it one she gave him? They come in capitals.
static func hers(word: String) -> bool:
	var plain := ""
	for c in word:
		if c.to_lower() != c.to_upper():
			plain += c
	return plain.length() > 1 and plain == plain.to_upper()


## `ahead` is how many beats early a syllable must be told of, so that its sound is out of the speakers on time.
func follow(beat: float, delta: float, ahead := 0.0) -> void:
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
	var last := _ticked
	while _ticked < _ticks.size() and beat + ahead >= _ticks[_ticked].x:
		_ticked += 1
	if _ticked > last:   # on a slow frame, only the newest
		ticked.emit(_ticks[_ticked - 1].x, _ticks[_ticked - 1].y > 0.0, _sounds[_ticked - 1])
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
