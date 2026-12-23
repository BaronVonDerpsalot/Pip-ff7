class_name RopePanel
extends PanelContainer
## The corner of the screen while Pip has the rope (RopeWalk): how many Pips are out, a little rope that hangs as low as the real
## one over the wet, and one line saying what is wrong.

const SAY := {
	"": "Nice and steady. Walk to the steps.",
	"stop": "It's sagging! Keep walking!",
	"run": "{run_toggle} Walk, don't run!",
	"puddle": "Out of the puddle!",
	"back": "Keep it tight! Away from the stall!",
	"loose": "Catch the end of the rope! Run!",
	"home": "The rope's end is back at the stall.",
	"tight": "Hang on!",
}

var _words := Label.new()
var _hint: WorldPrompt
var _bar := RopeBar.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.09, 0.08, 0.2, 0.78)
	back.set_corner_radius_all(10)
	back.set_content_margin_all(12)
	add_theme_stylebox_override("panel", back)
	var col := VBoxContainer.new()
	add_child(col)
	_words.add_theme_font_size_override("font_size", 30)
	_words.add_theme_color_override("font_color", Color("ffe9a8"))
	_words.add_theme_color_override("font_outline_color", Color.BLACK)
	_words.add_theme_constant_override("outline_size", 6)
	col.add_child(_words)
	_bar.custom_minimum_size = Vector2(380, 74)
	col.add_child(_bar)
	var letters := Label.new()
	letters.add_theme_font_size_override("font_size", 24)
	letters.add_theme_color_override("font_color", Color("fff1d0"))
	letters.add_theme_color_override("font_outline_color", Color.BLACK)
	letters.add_theme_constant_override("outline_size", 5)
	_hint = WorldPrompt.new(letters, false)
	col.add_child(_hint)


## `count` Pips of `most` are out (-1 while he hasn't got hold of it), it has sagged `dip` of the way, and `why`.
func tell(count: int, most: int, dip: float, why: String) -> void:
	_words.text = "The rope got away" if count < 0 and why == "loose" else ("Take the rope" if count < 0 else "%d of %d Pips" % [count, most])
	_bar.visible = count >= 0
	_bar.dip = dip
	_bar.queue_redraw()
	_hint.say(String(SAY.get(why, "")))
	reset_size()


class RopeBar extends Control:
	const POST := Color("8a5f3c")
	const WET := Color("5f97a8")
	var dip := 0.0

	func _draw() -> void:
		var wet := size.y - 12.0
		draw_rect(Rect2(0, wet, size.x, 12), WET)
		for x: float in [10.0, size.x - 10.0]:
			draw_line(Vector2(x, 4), Vector2(x, wet), POST, 9.0)
		var line := PackedVector2Array()
		for i in 25:
			var f := i / 24.0
			line.append(Vector2(lerpf(10.0, size.x - 10.0, f), 14.0 + (4.0 + dip * (wet - 16.0)) * 4.0 * f * (1.0 - f)))
		draw_polyline(line, Color("2a1a10"), 11.0, true)
		draw_polyline(line, Color("e2c88f").lerp(Color("ff6a4d"), smoothstep(0.45, 0.9, dip)), 6.0, true)
