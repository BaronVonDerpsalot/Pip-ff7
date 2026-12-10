class_name GasLamp
extends MoveProp
## A swamp-gas lamp: a little flame in a cage on a post. A fart near it goes up in a WHOOMPH, and the fireball
## rolls along the ground to `burns` (brambles, a Gate) and burns them away. A weak fart (a toot, with the fart
## system on) only makes the flame flare.

@export var burns: NodePath
## How close Pip must fart, in Pip-heights, and how strong it must be.
@export var reach := 1.8
@export var needs_power := 0.5

var _flare := 0.0
var _ball := -1.0  # 0..1 along the way to the brambles while a fireball rolls; -1 when none
var _said := ""
var _said_for := 0.0


func _ready() -> void:
	super._ready()
	size = Vector2(50, 30)


func _on_fart(at: Vector2, power: float) -> void:
	if ground_distance(at) > reach:
		return
	if power < needs_power:
		_flare = 0.5
		_say("fzzt... too weak")
		return
	_flare = 1.0
	_say("WHOOMPH!")
	var target := get_node_or_null(burns) as Gate
	if target != null and not target.open:
		_ball = 0.0


func _say(text: String) -> void:
	_said = text
	_said_for = 1.4


func _process(delta: float) -> void:
	super._process(delta)
	_flare = move_toward(_flare, 0.0, delta * 1.2)
	_said_for = maxf(_said_for - delta, 0.0)
	if _ball >= 0.0:
		_ball += delta * 1.3
		if _ball >= 1.0:
			_ball = -1.0
			var target := get_node_or_null(burns) as Gate
			if target:
				target.set_open(true)
	queue_redraw()


func _draw() -> void:
	var h := ph()
	ground_ellipse(Vector2.ZERO, h * 0.2, Color(0, 0, 0, 0.3))
	draw_line(Vector2.ZERO, Vector2(0, -h * 0.9), Color(0.3, 0.22, 0.14), 10.0)
	var cage := Vector2(0, -h * 1.0)
	var t := Time.get_ticks_msec() * 0.001
	var flame := h * (0.09 + 0.02 * sin(t * 13.0) + _flare * 0.45)
	draw_circle(cage, flame * 1.6, Color(1.0, 0.7, 0.3, 0.18 + _flare * 0.3))
	draw_circle(cage, flame, Color(0.55, 0.9, 0.55) if _flare < 0.3 else Color(1.0, 0.62, 0.2))
	draw_circle(cage, flame * 0.5, Color(1, 1, 0.8))
	draw_arc(cage, h * 0.13, 0.0, TAU, 20, Color(0.2, 0.18, 0.15), 4.0)
	if _ball >= 0.0:
		var target := get_node_or_null(burns) as Node2D
		if target:
			var p := Vector2(0, -h * 0.3).lerp(to_local(target.global_position) + Vector2(0, -h * 0.3), _ball)
			draw_circle(p, h * 0.22, Color(1.0, 0.5, 0.15, 0.85))
			draw_circle(p, h * 0.12, Color(1.0, 0.9, 0.5))
	if _said_for > 0.0:
		label(_said, Vector2(0, -h * 1.45), Color(1, 0.8, 0.4), 36)
