class_name MarshLifeFish
extends Node2D
## Fish in a screen's water (part of MarshLife): dark shapes gliding just under the surface and turning back
## at the banks, rings when one rises, and now and then one jumps clear with a splash. Drawn in the painting,
## under the characters and the shapes that hide them.

var life: MarshLife

## Each fish: pos, heading (radians), speed (px/s at Pip's size 1), length (px), wag (phase), turn (rad/s).
var _fish: Array[Dictionary] = []
## Rings on the water: x, y, age (s), size.
var _rings: Array[Vector4] = []
## Jumps: from, to, t (0..1), length.
var _jumps: Array[Dictionary] = []
## Drops of a splash: pos, velocity, age.
var _drops: Array[Dictionary] = []
var _next_rise := 2.0
var _next_jump := 6.0


func _ready() -> void:
	# About one fish per pond-sized patch of water, up to fish_count.
	var wet := 0
	for c in life.water_cells:
		wet += c
	for i in clampi(roundi(wet / 1200.0), 1 if wet > 150 else 0, life.fish_count):
		var p := life.random_point(life.water_cells)
		if p == Vector2.INF:
			break
		_fish.append({
			"pos": p, "heading": randf() * TAU, "speed": randf_range(14.0, 30.0),
			"length": randf_range(36.0, 54.0), "wag": randf() * TAU, "turn": 0.0,
		})


## A ring on the water at p, as from a fish rising or a swallow dipping.
func ring(p: Vector2, big := 1.0) -> void:
	_rings.append(Vector4(p.x, p.y, 0.0, big))


func _process(delta: float) -> void:
	for f in _fish:
		var k := life.scale_at(f.pos.y)
		f.turn = lerpf(f.turn, randf_range(-1.2, 1.2), delta * 0.8)
		f.heading += f.turn * delta
		var step: Vector2 = Vector2.from_angle(f.heading) * f.speed * k * delta
		# Seen from above at a slant, so ground distances shrink up the screen.
		step.y *= 0.55
		var ahead: Vector2 = f.pos + step.normalized() * f.length * k
		if not life.is_water(ahead):
			f.heading += PI * randf_range(0.6, 1.0) * signf(randf() - 0.5)
		else:
			f.pos += step
		f.wag += delta * (5.0 + f.speed * 0.15)
	_next_rise -= delta
	if _next_rise <= 0.0 and not _fish.is_empty():
		_next_rise = randf_range(2.5, 7.0)
		var f: Dictionary = _fish.pick_random()
		ring(f.pos + Vector2.from_angle(f.heading) * f.length * 0.4 * life.scale_at(f.pos.y) * Vector2(1, 0.55))
	_next_jump -= delta
	if _next_jump <= 0.0 and not _fish.is_empty():
		_next_jump = randf_range(9.0, 22.0)
		_jump(_fish.pick_random())
	for i in range(_rings.size() - 1, -1, -1):
		_rings[i].z += delta
		if _rings[i].z > 2.4:
			_rings.remove_at(i)
	for i in range(_jumps.size() - 1, -1, -1):
		var j := _jumps[i]
		j.t += delta / 0.75
		if j.t >= 1.0:
			_splash(j.to, 1.3)
			_jumps.remove_at(i)
	for i in range(_drops.size() - 1, -1, -1):
		var d := _drops[i]
		d.age += delta
		var vel: Vector2 = d.vel
		vel.y += 900.0 * delta
		d.vel = vel
		d.pos += vel * delta
		if d.age > 0.6:
			_drops.remove_at(i)
	queue_redraw()


func _jump(f: Dictionary) -> void:
	var k := life.scale_at(f.pos.y)
	var dir := Vector2.from_angle(f.heading) * Vector2(1, 0.55)
	var to: Vector2 = f.pos + dir.normalized() * 70.0 * k
	if not life.is_water(to):
		to = f.pos - dir.normalized() * 70.0 * k
		if not life.is_water(to):
			return
	_jumps.append({"from": f.pos, "to": to, "t": 0.0, "length": f.length * k})
	_splash(f.pos, 0.8)


func _splash(p: Vector2, big: float) -> void:
	ring(p, big)
	ring(p, big * 0.6)
	var k := life.scale_at(p.y)
	for i in 7:
		var a := randf_range(-PI * 0.9, -PI * 0.1)
		_drops.append({"pos": p, "vel": Vector2.from_angle(a) * randf_range(80.0, 200.0) * k * big, "age": 0.0})


func _draw() -> void:
	var night := life.darkness()
	for f in _fish:
		var k := life.scale_at(f.pos.y)
		# A shade of the water itself, darker: a fish seen through it rather than drawn on it.
		var water := life.colour_at(f.pos)
		var tint := Color(water.r * 0.25, water.g * 0.27, water.b * 0.3, 0.6 * (1.0 - 0.5 * night))
		_draw_fish(f.pos, f.heading, f.length * k, f.wag, tint, 0.55)
	for j in _jumps:
		var t: float = j.t
		var ground: Vector2 = j.from.lerp(j.to, t)
		var lift: float = sin(PI * t) * j.length * 1.6
		var tangent := Vector2(j.to.x - j.from.x, -cos(PI * t) * j.length * 1.6 * PI * 0.5)
		var silver := Color(0.86, 0.88, 0.84, 0.95).lerp(Color(0.35, 0.38, 0.42, 0.95), night * 0.7)
		_draw_fish(ground - Vector2(0, lift), tangent.angle(), j.length, t * 20.0, silver, 1.0)
	for r in _rings:
		var age := r.z / 2.4
		var k := life.scale_at(r.y) * r.w
		var radius := lerpf(4.0, 46.0, sqrt(age)) * k
		var a := (1.0 - age) * 0.55
		draw_set_transform(Vector2(r.x, r.y), 0.0, Vector2(1.0, 0.42))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(1, 1, 1, a), maxf(2.0, 2.6 * k), true)
		if age > 0.15:
			draw_arc(Vector2.ZERO, radius * 0.6, 0.0, TAU, 32, Color(1, 1, 1, a * 0.6), maxf(1.5, 2.0 * k), true)
	draw_set_transform(Vector2.ZERO)
	for d in _drops:
		draw_circle(d.pos, 2.4, Color(1, 1, 1, 0.8 * (1.0 - d.age / 0.6)))


## A small fish shape: a tapered body and a forked tail that wags, flattened by `squash` for the slanted view.
func _draw_fish(at: Vector2, heading: float, length: float, wag: float, colour: Color, squash: float) -> void:
	var fwd := Vector2.from_angle(heading)
	var side := fwd.orthogonal()
	var bend := sin(wag) * 0.35
	var pts := PackedVector2Array()
	# Down one side from the nose to the tail root, back up the other.
	var profile := [0.0, 0.16, 0.22, 0.2, 0.14, 0.07]
	for i in profile.size():
		var u := float(i) / (profile.size() - 1)
		var along := 0.5 - u * 0.82
		var w: float = profile[i] * (1.0 - bend * u * 0.2)
		var p := fwd * along * length + side * (w * length + bend * u * u * length * 0.3)
		pts.append(p)
	for i in range(profile.size() - 1, -1, -1):
		var u := float(i) / (profile.size() - 1)
		var along := 0.5 - u * 0.82
		var w: float = profile[i]
		var p := fwd * along * length - side * (w * length - bend * u * u * length * 0.3)
		pts.append(p)
	var root := fwd * (-0.32) * length + side * bend * length * 0.3
	var tail_dir := (fwd.rotated(bend * 1.4)) * -1.0
	var tail := PackedVector2Array([
		root,
		root + tail_dir * length * 0.22 + tail_dir.orthogonal() * length * 0.13,
		root + tail_dir * length * 0.14,
		root + tail_dir * length * 0.22 - tail_dir.orthogonal() * length * 0.13,
	])
	draw_colored_polygon(_placed(pts, at, squash), colour)
	draw_colored_polygon(_placed(tail, at, squash), colour)


func _placed(shape: PackedVector2Array, at: Vector2, squash: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in shape:
		out.append(at + Vector2(p.x, p.y * squash))
	return out
