class_name CombatHpBar
extends Control
## A name and a health bar, drawn by hand: green, then amber under half, red under a fifth. The bar slides down
## to a new value rather than jumping, so a hit reads. Both combat spikes use it.

@export var title := "Pip"
@export var show_numbers := true
var max_value := 100.0
## What the bar shows now (slides toward `value`).
var shown := 100.0
var value := 100.0:
	set(v):
		value = clampf(v, 0.0, max_value)

var _font: Font


func _ready() -> void:
	_font = ThemeDB.fallback_font
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(420, 78)


func setup(name_text: String, max_hp: float, now: float) -> void:
	title = name_text
	max_value = max_hp
	value = now
	shown = now
	queue_redraw()


func _process(delta: float) -> void:
	if not is_equal_approx(shown, value):
		shown = move_toward(shown, value, max_value * 0.6 * delta)
		queue_redraw()


func _draw() -> void:
	var w := size.x
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.98, 0.96, 0.9, 0.92))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.16, 0.1, 0.09), false, 3.0)
	draw_string(_font, Vector2(16, 32), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.16, 0.1, 0.09))
	var bar := Rect2(Vector2(70, 44), Vector2(w - 90, 18))
	draw_string(_font, Vector2(16, 60), "HP", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.55, 0.3, 0.1))
	draw_rect(bar, Color(0.3, 0.26, 0.24))
	var f := shown / maxf(max_value, 1.0)
	var col := Color(0.35, 0.78, 0.32) if f > 0.5 else (Color(0.95, 0.72, 0.2) if f > 0.2 else Color(0.9, 0.25, 0.2))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * f, bar.size.y)), col)
	draw_rect(bar, Color(0.16, 0.1, 0.09), false, 2.0)
	if show_numbers:
		var text := "%d / %d" % [ceili(shown), int(max_value)]
		draw_string(_font, Vector2(0, 32), text, HORIZONTAL_ALIGNMENT_RIGHT, w - 20, 22, Color(0.16, 0.1, 0.09))
