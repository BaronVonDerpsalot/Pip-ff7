class_name MurkFightHud
extends Control
## The murk fight's picture over the world: an energy bar over everyone in the ring (at the screen's edge, with an arrow, for
## those out of sight who need Pip), and the tune at the top with its three verses. Flat, on its own layer, so the tilt shift
## leaves it alone.

const INK := Color(0.08, 0.06, 0.16)
const FULL := Color(0.55, 0.9, 0.35)
const LOW := Color(1.0, 0.66, 0.2)
const GONE := Color(0.62, 0.36, 0.86)
const BAR := Vector2(92, 15)
const SONG := Vector2(620, 26)
const TOP := 70.0
const EDGE := 74.0          ## how far in from the screen's edge an arrow sits
const SHOUT_S := 3.0
const HINT_FARTS := 4       ## the button is named until he has let this many off

var _fight: MurkFight
var _host: Node3D
var _t := 0.0
var _shout := ""
var _under := ""
var _shout_t := 0.0
var _farts_at := 0
var _window: BattleWindow


func setup(fight: MurkFight, host: Node3D) -> void:
	_fight = fight
	_host = host
	_farts_at = int(host.get("farts_let"))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# the tune's window, behind everything this draws
	var wide := SONG.x + 68.0
	_window = BattleWindow.make(Vector2.ZERO, Vector2(wide, 186.0))
	_window.show_behind_parent = true
	add_child(_window)


func shout(text: String, under := "") -> void:
	_shout = text
	_under = under
	_shout_t = SHOUT_S


func _process(delta: float) -> void:
	_t += delta
	if visible:
		_shout_t = maxf(_shout_t - delta, 0.0)
		_window.position = Vector2((size.x - _window.size.x) * 0.5, TOP - 44.0)
		queue_redraw()


func _draw() -> void:
	var rules := _fight.rules
	var cam: Camera3D = _host.get("_cam")
	if rules == null or cam == null:
		return
	var pip: Node3D = _host.get("_pip")
	var me := Vector2(pip.position.x, pip.position.z) - Cinema3D.MURK_AT
	for i in rules.spots.size():
		if _fight.there(i):
			_draw_person(rules, cam, i, rules.spots[i].distance_to(me) <= MurkFightRules.REACH)
	_draw_pip(cam, pip)
	_draw_song(rules)
	var font := UIStyle.menu_font()
	if _shout_t > 0.0:
		var a := minf(_shout_t / 0.4, 1.0)
		_words(font, _shout, Vector2(size.x * 0.5, 262), 62, Color(1.0, 0.93, 0.6, a))
		_words(font, _under, Vector2(size.x * 0.5, 312), 34, Color(1, 1, 1, a))
	elif int(_host.get("farts_let")) - _farts_at < HINT_FARTS:
		_words(font, "%s: let one off to wake whoever is in the ring" % GameSettings.binding_name(&"fart", ButtonHints.on_pad),
				Vector2(size.x * 0.5, 250), 34, Color.WHITE)


## A gold pointer over Pip: he is small from up here, it is dark, and he spends the fight in a cloud of his own making.
func _draw_pip(cam: Camera3D, pip: Node3D) -> void:
	var head := pip.global_position + Vector3(0, 2.1, 0)
	if cam.is_position_behind(head):
		return
	var tip := cam.unproject_position(head) + Vector2(0, -6.0 - 7.0 * absf(sin(_t * 5.0)))
	for part: Array in [[INK, 7.0], [Color(1.0, 0.82, 0.3), 0.0]]:
		var grow: float = part[1]
		draw_colored_polygon(PackedVector2Array([tip + Vector2(0, grow * 1.5), tip + Vector2(-24.0 - grow, -30.0 - grow),
				tip + Vector2(24.0 + grow, -30.0 - grow)]), part[0])


func _draw_person(rules: MurkFightRules, cam: Camera3D, i: int, reached: bool) -> void:
	var e: float = rules.energy[i]
	var hunted := rules.blobs.any(func(b: Dictionary) -> bool: return b["who"] == i)
	var head := _fight.head_of(i)
	var behind := cam.is_position_behind(head)
	var at := cam.unproject_position(head)
	var room := Rect2(Vector2(EDGE, 150.0), size - Vector2(EDGE * 2.0, 150.0 + EDGE))
	var blink := 0.5 + 0.5 * sin(_t * 9.0)
	if behind or not room.has_point(at):
		if e >= MurkFightRules.DROWSY and not hunted:
			return
		var mid := size * 0.5
		var way := (at - mid) * (-1.0 if behind else 1.0)
		if way.length() < 1.0:
			way = Vector2.DOWN
		var k := minf(room.size.x * 0.5 / maxf(absf(way.x), 0.01), room.size.y * 0.5 / maxf(absf(way.y), 0.01))
		at = room.get_center() + way * k
		var out := way.normalized()
		var tip := at + out * 58.0
		var side := out.orthogonal() * 15.0
		draw_colored_polygon(PackedVector2Array([tip + out * 6.0, tip - out * 24.0 + side * 1.4, tip - out * 24.0 - side * 1.4]), INK)
		draw_colored_polygon(PackedVector2Array([tip, tip - out * 19.0 + side, tip - out * 19.0 - side]), GONE if e <= 0.0 or hunted else LOW)
	var bar := Rect2(at - BAR * 0.5, BAR)
	if hunted:
		draw_rect(bar.grow(7.0 + blink * 5.0), Color(GONE, 0.95))
	elif reached:
		draw_rect(bar.grow(7.0), Color(0.85, 1.0, 0.6, 0.95))
	draw_rect(bar.grow(4.0), INK)
	if e > 0.0:
		var col := LOW.lerp(FULL, clampf((e - 0.3) / 0.35, 0.0, 1.0))
		if e < MurkFightRules.DROWSY:
			col = col.lerp(Color(1.0, 0.25, 0.2), blink)
		draw_rect(Rect2(bar.position, Vector2(BAR.x * e, BAR.y)), col)
	var font := UIStyle.menu_font()
	if e <= 0.0:
		draw_rect(bar, GONE.darkened(0.35))
		_words(font, "Zzz", at + Vector2(0, -14.0 - blink * 5.0), 34, Color(0.86, 0.72, 1.0))
	elif hunted:
		_words(font, "!", at + Vector2(0, -16.0), 52, Color(0.93, 0.78, 1.0))


func _draw_song(rules: MurkFightRules) -> void:
	var font := UIStyle.menu_font()
	var from := Vector2((size.x - SONG.x) * 0.5, TOP + 40.0)
	var up := rules.awake()
	var fine := up >= rules.need()
	_words(font, "Keep the music going!", Vector2(size.x * 0.5, from.y - 20.0), 38, Color(1.0, 0.93, 0.6))
	var gap := 10.0
	var one := (SONG.x - gap * (MurkFightRules.VERSES - 1)) / MurkFightRules.VERSES
	for v in MurkFightRules.VERSES:
		var box := Rect2(from + Vector2(v * (one + gap), 0), Vector2(one, SONG.y))
		draw_rect(box.grow(4.0), INK)
		draw_rect(box, Color(0.25, 0.22, 0.36))
		var k := clampf(rules.song - v, 0.0, 1.0)
		var col := Color(1.0, 0.8, 0.35) if fine or k >= 1.0 else Color(0.66, 0.5, 0.75)
		draw_rect(Rect2(box.position, Vector2(one * k, SONG.y)), col)
	var text := "%d of %d awake" % [up, rules.spots.size()]
	if not fine:
		text += ", the tune needs %d" % rules.need()
	_words(font, text, Vector2(size.x * 0.5, from.y + SONG.y + 40.0), 32, Color.WHITE if fine else Color(1.0, 0.7, 0.55))


## Words centred on `at` (their foot line), with an ink edge.
func _words(font: Font, text: String, at: Vector2, font_size: int, colour: Color) -> void:
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pos := at - Vector2(wide * 0.5, 0)
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 10, Color(INK, colour.a))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)
