class_name BattleSwirl
extends Node2D
## A purple spiral that turns over a hypnotised fighter's head (battle depth, a trial). Drawn on twos, like the
## lines boil, so it reads as drawn rather than spun by a computer.

## Spiral radius in pixels, and how many turns it makes.
@export var radius := 46.0
@export var turns := 3.0
@export var colour := Color(0.72, 0.42, 1.0)

var _time := 0.0


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	rotation = -floorf(_time * 12.0) / 12.0 * 4.0
	queue_redraw()


func _draw() -> void:
	var points := PackedVector2Array()
	var steps := 90
	for i in steps + 1:
		var k := float(i) / steps
		var a := k * turns * TAU
		points.append(Vector2(cos(a), sin(a) * 0.55) * radius * k)
	draw_polyline(points, Color(0.1, 0.03, 0.15, 0.9), 9.0, true)
	draw_polyline(points, colour, 5.0, true)
