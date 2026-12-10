class_name Crate
extends MoveProp
## A crate Pip can push and pull (hold grab beside it), or a puffball his farts blow along (`fart_push`).
## It slides only where its whole footprint stays walkable, so walls, gates, ditches and other crates stop it.

enum Look { CRATE, PUFFBALL }

@export var look := Look.CRATE
## Pip can take hold of it.
@export var grabbable := true
## How freely it moves when held (1 = at Pip's grab speed; less is heavier).
@export var drag := 1.0
## How far a fart blows it, in Pip-heights per unit of fart power (0 = farts don't move it). It must be within
## `fart_reach` Pip-heights of him.
@export var fart_push := 0.0
@export var fart_reach := 1.6

## Pip is holding it (PipMoves): it doesn't block him then, so he can stay right against it.
var held := false
var _wobble := 0.0
var _blow := Vector2.ZERO


func blocks(point: Vector2) -> bool:
	return not held and super.blocks(point)


## Moves it by `step` if its footprint lands somewhere free. False if something's in the way.
func try_move(step: Vector2) -> bool:
	var was := solid
	solid = false  # don't block ourselves
	var to := global_position + step
	var half := size * 0.5
	var ok := true
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2.ZERO, Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
		var p := to + c * half
		if screen != null and not screen.is_walkable(p):
			ok = false
			break
	solid = was
	if ok:
		global_position = to
		_wobble = 1.0
	return ok


## Ground distance from a point (Pip's feet) to its nearest edge, in Pip-heights.
func ground_gap(point: Vector2) -> float:
	var r := Rect2(global_position - size * 0.5, size)
	var nearest := Vector2(clampf(point.x, r.position.x, r.end.x), clampf(point.y, r.position.y, r.end.y))
	var d := point - nearest
	d.y /= pip.vertical_factor if pip else 0.6
	return d.length() / ph()


func _on_fart(at: Vector2, power: float) -> void:
	if fart_push <= 0.0 or ground_distance(at) > fart_reach:
		return
	var away := global_position - at
	away.y /= 0.6
	if away.length() < 1.0:
		away = Vector2.RIGHT
	away = away.normalized()
	away.y *= 0.6
	_blow = away * fart_push * power * ph()


func _process(delta: float) -> void:
	super._process(delta)
	if _blow.length() > 0.5:
		# Rolls along, slowing, in small steps so it stops at the first thing in its way.
		var step := _blow * minf(delta * 3.0, 1.0)
		if not try_move(step):
			_blow = Vector2.ZERO
		else:
			_blow -= step
	_wobble = move_toward(_wobble, 0.0, delta * 3.0)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.x * 0.9  # how tall it stands
	ground_ellipse(Vector2(0, size.y * 0.15), w * 0.62, Color(0, 0, 0, 0.28))
	var jiggle := sin(Time.get_ticks_msec() * 0.03) * 3.0 * _wobble
	if look == Look.PUFFBALL:
		var c := Vector2(jiggle, -h * 0.5)
		draw_circle(c, w * 0.52, Color(0.86, 0.84, 0.74))
		draw_circle(c + Vector2(-w * 0.12, -w * 0.14), w * 0.3, Color(0.95, 0.94, 0.88))
		for i in 14:
			var a := TAU * i / 14.0
			draw_circle(c + Vector2(cos(a), sin(a)) * w * 0.5, w * 0.08, Color(0.93, 0.92, 0.84))
		draw_arc(c, w * 0.52, 0.0, TAU, 40, Color(0.35, 0.32, 0.25), 3.0)
		return
	# A wooden crate: front face and a lid seen from above.
	var top := Rect2(Vector2(-w * 0.5 + jiggle, -h - size.y * 0.5), Vector2(w, size.y))
	var front := Rect2(Vector2(-w * 0.5 + jiggle, -h + size.y * 0.5), Vector2(w, h - size.y * 0.5 + size.y * 0.15))
	draw_rect(front, Color(0.55, 0.38, 0.22))
	draw_rect(top, Color(0.7, 0.52, 0.32))
	for r: Rect2 in [front, top]:
		draw_rect(r, Color(0.25, 0.16, 0.08), false, 4.0)
	draw_line(front.position, front.end, Color(0.32, 0.21, 0.11), 5.0)
	draw_line(Vector2(front.position.x, front.end.y), Vector2(front.end.x, front.position.y), Color(0.32, 0.21, 0.11), 5.0)
	if held:
		label("held", Vector2(jiggle, -h - size.y - 14), Color(1, 0.9, 0.5), 24)
