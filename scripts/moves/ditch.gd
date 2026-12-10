class_name Ditch
extends MoveProp
## A strip of water across the path. Pip can't walk into it; he can jump over it (it's low), and lands in it
## if he jumps short (PipMoves plops him back). A Windmill can lower a bridge over part of it.

## The bridge's span over the ditch, top and bottom in screen y (both 0 = no bridge).
@export var bridge_top := 0.0
@export var bridge_bottom := 0.0
## How far down the bridge is, 0 (raised) to 1 (down and walkable).
var bridge := 0.0:
	set(v):
		bridge = v
		queue_redraw()


func _ready() -> void:
	super._ready()
	low = true


func blocks(point: Vector2) -> bool:
	if bridge >= 0.98 and point.y > bridge_top and point.y < bridge_bottom:
		return false
	return super.blocks(point)


func _draw() -> void:
	var r := Rect2(-size * 0.5, size)
	# Muddy banks, then water, with a few ripples.
	draw_rect(r.grow_individual(14, 0, 14, 0), Color(0.33, 0.27, 0.18))
	draw_rect(r, Color(0.24, 0.38, 0.42))
	var t := Time.get_ticks_msec() * 0.001
	for i in 8:
		var y := r.position.y + r.size.y * (i + 0.5) / 8.0
		var x := r.position.x + r.size.x * (0.3 + 0.4 * sin(t * 0.7 + i * 1.7) * 0.5 + 0.2)
		draw_line(Vector2(x - 18, y), Vector2(x + 18, y), Color(0.6, 0.75, 0.78, 0.5), 3.0)
	if bridge_bottom > bridge_top:
		var top := bridge_top - global_position.y
		var bottom := bridge_bottom - global_position.y
		# Drawn swinging down from the far (left) bank: its length along x grows with `bridge`.
		var length := (r.size.x + 28) * bridge
		var plank := Rect2(Vector2(r.position.x - 14, top), Vector2(length, bottom - top))
		draw_rect(plank, Color(0.62, 0.46, 0.28))
		var n := int(length / 34.0)
		for i in n:
			var x := plank.position.x + i * 34.0
			draw_line(Vector2(x, top), Vector2(x, bottom), Color(0.36, 0.24, 0.12), 3.0)
		draw_rect(plank, Color(0.3, 0.2, 0.1), false, 4.0)


func _process(delta: float) -> void:
	super._process(delta)
	queue_redraw()  # the ripples drift
