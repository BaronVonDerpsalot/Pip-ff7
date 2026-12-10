class_name MarshLifeAir
extends Node2D
## Birds (part of MarshLife): small flocks crossing the sky high up, flapping and gliding, and now and then a
## swallow skimming low over the water, dipping to touch it. Fewer at dusk and in rain, none at night.

var life: MarshLife

## Each flock: pos, vel, birds (Array of {offset, phase, rate, size}), alive (s).
var _flocks: Array[Dictionary] = []
## The swallow, when one is out: pos, vel, t, dips (seconds to next dip).
var _swallow := {}
var _next_flock := 1.5
var _next_swallow := 8.0
var _ink := Color(0.13, 0.12, 0.13, 0.85)


func _process(delta: float) -> void:
	var night := life.darkness()
	var rain := life.rain_now()
	var keen := (1.0 - smoothstep(0.55, 0.85, night)) * (1.0 - 0.7 * rain)
	_next_flock -= delta * keen
	if _next_flock <= 0.0:
		_next_flock = randf_range(life.bird_every.x, life.bird_every.y)
		var flock := _new_flock()
		if not flock.is_empty():
			_flocks.append(flock)
	_next_swallow -= delta * keen
	if _next_swallow <= 0.0 and _swallow.is_empty():
		_next_swallow = randf_range(14.0, 30.0)
		_swallow = _new_swallow()
	for i in range(_flocks.size() - 1, -1, -1):
		var f := _flocks[i]
		f.alive += delta
		# A slow rise and fall as they go.
		var vel: Vector2 = f.vel
		vel.y = sin(f.alive * 0.4 + f.seed) * 6.0
		f.pos += vel * delta
		for b: Dictionary in f.birds:
			b.phase += delta * b.rate * (1.0 if _flapping(f, b) else 0.0)
		if f.pos.x < -300.0 or f.pos.x > life.size.x + 300.0:
			_flocks.remove_at(i)
	if not _swallow.is_empty():
		_fly_swallow(delta)
	queue_redraw()


func _new_flock() -> Dictionary:
	var right := randf() < 0.5
	var top := life.size.y * 0.04
	# Only at a height where the painting has sky; none (a screen with no sky) means no flock.
	var y := -1.0
	for i in 20:
		var try_y := randf_range(top, maxf(top + 10.0, life.horizon * 0.8))
		if life.sky_row(try_y) > 0.15:
			y = try_y
			break
	if y < 0.0:
		return {}
	# Higher up the sky reads as nearer overhead, so a touch bigger; near the horizon, small and far.
	var near := 1.0 - y / maxf(life.horizon, 1.0)
	var bird_size := lerpf(8.0, 15.0, near)
	var speed := lerpf(55.0, 95.0, near) * randf_range(0.85, 1.15)
	var flock := {
		"pos": Vector2(-120.0 if right else life.size.x + 120.0, y),
		"vel": Vector2(speed if right else -speed, 0.0),
		"birds": [], "alive": 0.0, "seed": randf() * TAU,
	}
	var count := randi_range(2, 7)
	var v_shape := count >= 4 and randf() < 0.6
	for i in count:
		var offset: Vector2
		if v_shape:
			# A loose V, its point leading.
			var arm := (i + 1) / 2
			var sgn := 1.0 if i % 2 == 0 else -1.0
			offset = Vector2(-arm * bird_size * 3.2 * (1.0 if right else -1.0), sgn * arm * bird_size * 1.8)
		else:
			offset = Vector2(randf_range(-1.0, 1.0), randf_range(-0.6, 0.6)) * bird_size * 7.0
		offset += Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * bird_size * 0.6
		flock.birds.append({
			"offset": offset, "phase": randf() * TAU, "rate": randf_range(9.0, 12.0),
			"size": bird_size * randf_range(0.85, 1.15), "seed": randf() * 10.0,
		})
	return flock


## Birds flap for a while and glide for a while, each in its own rhythm.
func _flapping(f: Dictionary, b: Dictionary) -> bool:
	return sin(f.alive * 0.9 + b.seed) > -0.35


func _new_swallow() -> Dictionary:
	var p := life.random_point(life.water_cells)
	if p == Vector2.INF:
		return {}
	var right := randf() < 0.5
	return {
		"pos": Vector2(-60.0 if right else life.size.x + 60.0, p.y - 120.0),
		"target_y": p.y, "dir": 1.0 if right else -1.0, "t": 0.0, "dip": randf_range(0.8, 1.6), "phase": 0.0,
	}


func _fly_swallow(delta: float) -> void:
	var s := _swallow
	s.t += delta
	s.phase += delta * 14.0
	var k := life.scale_at(s.target_y)
	var speed := 340.0 * k
	var p: Vector2 = s.pos
	p.x += s.dir * speed * delta
	# Swoops: down to just over the water, up, and down again.
	var skim: float = s.target_y - 14.0 * k
	var target: float = skim - absf(sin(s.t * 1.7)) * 70.0 * k
	p.y = lerpf(p.y, target, delta * 3.0)
	s.pos = p
	s.dip -= delta
	if s.dip <= 0.0:
		s.dip = randf_range(0.9, 1.8)
		var touch := Vector2(p.x, s.target_y)
		if life.is_water(touch) and life.get_node_or_null("../MarshLifeFish") != null:
			(life.get_node("../MarshLifeFish") as MarshLifeFish).ring(touch, 0.6)
	if p.x < -100.0 or p.x > life.size.x + 100.0:
		_swallow = {}


func _draw() -> void:
	var night := life.darkness()
	# Birds against a dusk sky are silhouettes; against day they are a soft ink.
	var ink := _ink.lerp(Color(0.05, 0.05, 0.08, 0.9), night)
	for f in _flocks:
		for b: Dictionary in f.birds:
			var at: Vector2 = f.pos + b.offset + Vector2(0, sin(f.alive * 2.0 + b.seed) * b.size * 0.3)
			# Seen only against open sky: they fade in and out at its edges, never in front of reeds or trees.
			var in_sky := smoothstep(0.55, 1.0, life.sky_at(at))
			if in_sky <= 0.0:
				continue
			var flap: float = sin(b.phase) if _flapping(f, b) else 0.25
			_draw_bird(at, b.size, flap, Color(ink, ink.a * in_sky), f.vel.x > 0.0)
	if not _swallow.is_empty():
		var k := life.scale_at(_swallow.target_y)
		_draw_bird(_swallow.pos, 9.0 * k, sin(_swallow.phase), ink, _swallow.dir > 0.0, true)


## A bird seen from below or the side: two bent wings, the tips rising and falling with `flap` (-1 .. 1).
func _draw_bird(at: Vector2, s: float, flap: float, ink: Color, _going_right: bool, swallow := false) -> void:
	var tip_y := -flap * s * 0.7
	var elbow_y := -flap * s * 0.2 - s * 0.12
	var pts := PackedVector2Array([
		at + Vector2(-s, tip_y),
		at + Vector2(-s * 0.45, elbow_y),
		at + Vector2(0, s * 0.08),
		at + Vector2(s * 0.45, elbow_y),
		at + Vector2(s, tip_y),
	])
	var width := clampf(s * 0.22, 1.2, 3.0)
	draw_polyline(pts, ink, width, true)
	draw_circle(at + Vector2(0, s * 0.06), width * 0.75, ink)
	if swallow:
		# A forked tail trailing behind.
		var back := Vector2(-1.0 if _going_right else 1.0, 0.0)
		draw_line(at, at + back * s * 0.7 + Vector2(0, s * 0.15), ink, width * 0.7, true)
		draw_line(at, at + back * s * 0.7 - Vector2(0, s * 0.05), ink, width * 0.7, true)
