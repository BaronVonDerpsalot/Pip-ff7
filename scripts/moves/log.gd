class_name FallenLog
extends MoveProp
## A fallen log across the path: it stops Pip walking, but it's low, so he hops over it (PipMoves).


func _ready() -> void:
	super._ready()
	low = true


func _draw() -> void:
	var r := Rect2(-size * 0.5, size)
	var thick := size.x
	draw_rect(Rect2(r.position + Vector2(0, -thick * 0.5), Vector2(thick, r.size.y)), Color(0.4, 0.28, 0.16))
	draw_rect(Rect2(r.position + Vector2(0, -thick * 0.5), Vector2(thick, r.size.y)), Color(0.2, 0.13, 0.07), false, 4.0)
	for i in 6:
		var y := r.position.y + r.size.y * (i + 0.5) / 6.0 - thick * 0.5
		draw_line(Vector2(r.position.x + 8, y), Vector2(r.end.x - 8, y + 12), Color(0.28, 0.19, 0.1), 3.0)
	# The cut end, nearest the camera.
	draw_set_transform(Vector2(0, r.end.y - thick * 0.5), 0.0, Vector2(1.0, 0.55))
	draw_circle(Vector2.ZERO, thick * 0.5, Color(0.72, 0.58, 0.38))
	draw_arc(Vector2.ZERO, thick * 0.3, 0.0, TAU, 24, Color(0.5, 0.36, 0.2), 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
