class_name Windmill
extends MoveProp
## A little reed windmill by a channel. A fart near it spins the sails, and while they turn the drawbridge over
## `ditch` stays down. A stronger fart (with the fart system on) keeps it down longer. When it rises, anyone
## on it gets a dunking and climbs out on the windmill's side (`back_to`).

@export var ditch: NodePath
@export var back_to := Vector2.ZERO
@export var reach := 2.0
## Seconds the bridge stays down after an ordinary fart (power 0.7); it scales with power.
@export var down_for := 4.0

var _spin := 0.0  # sail turn speed, turns per second
var _angle := 0.0
var _down_left := 0.0


func _ready() -> void:
	super._ready()
	size = Vector2(80, 40)


func _on_fart(at: Vector2, power: float) -> void:
	if ground_distance(at) > reach:
		return
	_spin = 1.5 + power
	_down_left = down_for * power / MoveProp.PLAIN_FART


func _process(delta: float) -> void:
	super._process(delta)
	var d := get_node_or_null(ditch) as Ditch
	_down_left = maxf(_down_left - delta, 0.0)
	_spin = move_toward(_spin, 0.0 if _down_left <= 0.0 else 0.6, delta * 0.8)
	_angle += _spin * TAU * delta
	if d:
		var was_down := d.bridge >= 0.98
		d.bridge = move_toward(d.bridge, 1.0 if _down_left > 0.0 else 0.0, delta * 1.6)
		if was_down and d.bridge < 0.98 and pip != null and d.contains(pip.global_position):
			var m := moves()
			if m != null and not m.airborne:
				m.plop(back_to)
	queue_redraw()


func _draw() -> void:
	var h := ph()
	ground_ellipse(Vector2.ZERO, h * 0.3, Color(0, 0, 0, 0.3))
	var top := Vector2(0, -h * 1.5)
	draw_colored_polygon(PackedVector2Array([Vector2(-h * 0.22, 0), Vector2(h * 0.22, 0), Vector2(h * 0.1, top.y), Vector2(-h * 0.1, top.y)]), Color(0.55, 0.45, 0.3))
	for i in 4:
		var a := _angle + TAU * i / 4.0
		var tip := top + Vector2(cos(a), sin(a)) * h * 0.75
		var side := Vector2(-sin(a), cos(a)) * h * 0.1
		draw_colored_polygon(PackedVector2Array([top, tip, tip + side, top + side * 0.3]), Color(0.86, 0.82, 0.68))
		draw_line(top, tip, Color(0.35, 0.25, 0.15), 4.0)
	draw_circle(top, h * 0.06, Color(0.3, 0.2, 0.12))
	if _down_left > 0.0:
		label("%d" % ceili(_down_left), top + Vector2(0, -h * 0.9), Color(1, 0.95, 0.6), 40)
