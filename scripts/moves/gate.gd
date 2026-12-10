class_name Gate
extends MoveProp
## Something across the path that stops Pip until it's opened: a wooden gate (a Plate opens it) or brambles
## (a GasLamp's flame burns them away).

enum Look { GATE, BRAMBLES }

@export var look := Look.GATE
@export var open := false

var _open_k := 0.0


func set_open(on: bool) -> void:
	open = on
	solid = not on


func _ready() -> void:
	super._ready()
	solid = not open
	_open_k = 1.0 if open else 0.0


func _process(delta: float) -> void:
	super._process(delta)
	_open_k = move_toward(_open_k, 1.0 if open else 0.0, delta * 1.5)
	queue_redraw()


func _draw() -> void:
	var r := Rect2(-size * 0.5, size)
	var tall := size.x * 2.2
	if look == Look.BRAMBLES:
		if _open_k >= 1.0:
			draw_rect(r, Color(0.15, 0.13, 0.1, 0.5))  # a scorched patch
			return
		var burn := _open_k
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in 26:
			var base := Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y))
			var stalk := tall * rng.randf_range(0.35, 0.8) * (1.0 - burn)
			var tip := base + Vector2(rng.randf_range(-30, 30), -stalk)
			var col := Color(0.2, 0.32, 0.16).lerp(Color(0.1, 0.07, 0.05), burn)
			draw_line(base, tip, col, 7.0)
			draw_line(base.lerp(tip, 0.5), base.lerp(tip, 0.5) + Vector2(18, -14), col, 4.0)
			if burn > 0.0:
				draw_circle(tip, 9.0 * (1.0 - burn) + 3.0, Color(1.0, 0.55, 0.15, 1.0 - burn))
		return
	# A gate: a row of pointed pickets across the path, which sink into the ground as it opens.
	var height := ph() * 0.75 * (1.0 - _open_k)
	var n := 9
	for i in n:
		var y := r.position.y + r.size.y * (i + 0.5) / n
		var w := size.x * 0.6
		if height > 2.0:
			var pts := PackedVector2Array([Vector2(-w * 0.5, y), Vector2(w * 0.5, y), Vector2(w * 0.5, y - height), Vector2(0, y - height - w * 0.6), Vector2(-w * 0.5, y - height)])
			draw_colored_polygon(pts, Color(0.62, 0.46, 0.27))
			draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.3, 0.2, 0.1), 3.0)
		else:
			draw_rect(Rect2(Vector2(-w * 0.5, y - 4), Vector2(w, 8)), Color(0.3, 0.22, 0.14))
	if height > 2.0:
		draw_line(Vector2(0, r.position.y - height * 0.6), Vector2(0, r.end.y - height * 0.6), Color(0.45, 0.32, 0.18), 8.0)
