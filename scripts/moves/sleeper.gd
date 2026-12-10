class_name Sleeper
extends MoveProp
## A guard dozing by the path (placeholder: a sleepy toad-ish lump). He hears Pip's noise (PipMoves.noise_radius:
## creeping is quiet, walking and running loud, a landing louder) and any fart. Heard for long enough, he wakes,
## shouts, and Pip is sent back to `checkpoint`. Sneaking past (creep, C) gets by.

## Where Pip is sent back to when he's caught (the scene's space).
@export var checkpoint := Vector2.ZERO
## How fast he wakes while he can hear Pip (1 = in one second), and dozes off again when he can't.
@export var wake_rate := 1.6
@export var settle_rate := 0.8

var alert := 0.0
var _awake_for := 0.0


func _ready() -> void:
	super._ready()
	size = Vector2(120, 60)


func heard() -> bool:
	if pip == null:
		return false
	var m := moves()
	var noise: float = m.noise_radius() if m != null else PipMoves.NOISE.get(pip.gait, 0.0)
	return noise > 0.0 and ground_distance(pip.global_position) < noise


func _on_fart(at: Vector2, power: float) -> void:
	if ground_distance(at) < 3.0 + power * 3.0:
		alert = 1.0


func _process(delta: float) -> void:
	super._process(delta)
	if _awake_for > 0.0:
		_awake_for -= delta
		if _awake_for <= 0.0:
			alert = 0.0
		queue_redraw()
		return
	var m := moves()
	if pip != null and (m == null or m.enabled):
		alert = clampf(alert + (wake_rate if heard() else -settle_rate) * delta, 0.0, 1.0)
	if alert >= 1.0:
		_catch()
	queue_redraw()


func _catch() -> void:
	_awake_for = 1.6
	var m := moves()
	if m != null:
		m.release()
	pip.talking = true
	await get_tree().create_timer(0.8).timeout
	pip.arrive_at(checkpoint, Vector2.RIGHT)
	pip.talking = false


func _draw() -> void:
	var h := ph()
	var awake := _awake_for > 0.0
	# Hearing ring: how far a sound must reach him. Fills redder as he stirs.
	var ring := Color(1, 1, 1, 0.25).lerp(Color(1, 0.35, 0.2, 0.7), alert)
	ground_ellipse(Vector2.ZERO, h * 1.0, Color(0, 0, 0, 0.3))
	# Body: a round lump with a pale belly and heavy lids.
	var body := Vector2(0, -h * 0.32)
	draw_circle(body, h * 0.42, Color(0.42, 0.5, 0.3))
	draw_circle(body + Vector2(0, h * 0.12), h * 0.28, Color(0.75, 0.72, 0.55))
	for side in [-1.0, 1.0]:
		var eye := body + Vector2(side * h * 0.18, -h * 0.3)
		draw_circle(eye, h * 0.1, Color(0.42, 0.5, 0.3))
		if awake:
			draw_circle(eye, h * 0.07, Color.WHITE)
			draw_circle(eye, h * 0.035, Color.BLACK)
		else:
			draw_line(eye - Vector2(h * 0.06, 0), eye + Vector2(h * 0.06, 0), Color(0.15, 0.15, 0.1), 4.0)
	if awake:
		label("HEY!", body + Vector2(0, -h * 0.65), Color(1, 0.4, 0.3), 46)
	else:
		var t := fmod(Time.get_ticks_msec() * 0.001, 2.0)
		label("z", body + Vector2(h * 0.3 + t * 20, -h * 0.5 - t * 30), Color(1, 1, 1, 1.0 - t * 0.5), 28)
		if alert > 0.05:
			label("?" if alert < 0.6 else "!?", body + Vector2(0, -h * 0.7), ring, 40)
	# The ring on the ground, drawn last so it reads over the path.
	var m := moves()
	if m != null and m.enabled:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, pip.vertical_factor if pip else 0.6))
		draw_arc(Vector2.ZERO, h * 2.0, 0.0, TAU, 64, ring, 4.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
