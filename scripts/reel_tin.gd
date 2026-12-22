class_name ReelTin
extends Node2D
## A flat tin film reel, sealed with string and wax, drawn in code: what Pip hands over at the end (Ending).


func _draw() -> void:
	draw_circle(Vector2(8, 12), 132, Color(0, 0, 0, 0.35))
	draw_circle(Vector2.ZERO, 130, Color(0.55, 0.58, 0.62))
	draw_circle(Vector2.ZERO, 116, Color(0.74, 0.76, 0.78))
	draw_arc(Vector2.ZERO, 92, 0.0, TAU, 64, Color(0.55, 0.58, 0.62), 5.0, true)
	draw_line(Vector2(-130, 0), Vector2(130, 0), Color(0.62, 0.45, 0.25), 9.0, true)
	draw_line(Vector2(0, -130), Vector2(0, 130), Color(0.62, 0.45, 0.25), 9.0, true)
	draw_circle(Vector2.ZERO, 34, Color(0.68, 0.14, 0.16))
	draw_circle(Vector2(-4, -4), 22, Color(0.8, 0.22, 0.2))
