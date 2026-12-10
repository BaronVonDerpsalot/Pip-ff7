class_name MarshLifeFireflies
extends Node2D
## Fireflies (part of MarshLife): they gather over the reeds and grass as the light goes, each drifting about
## its own spot and blinking in its own slow rhythm, with now and then a few nearby blinking together. Nothing
## shows by day; they fade in from golden evening and are brightest at night. Rain keeps them down.

var life: MarshLife

## Each firefly: home, drift seeds, period (s), offset (s), size.
var _flies: Array[Dictionary] = []
var _glow: Texture2D
var _t := 0.0
## A ripple of blinks that spreads from one firefly to its neighbours: centre, time since it began.
var _wave := Vector3(0, 0, 99.0)


func _ready() -> void:
	# Their own light: above the ShaderLab's time-of-day grade (ScreenFX.OVER_EVERYTHING), which would darken them.
	z_as_relative = false
	z_index = ScreenFX.OVER_EVERYTHING + 10
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.18, Color(1, 1, 1, 0.55))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	_glow = tex
	for i in life.firefly_count:
		var p := life.random_point(life.plant_cells)
		if p == Vector2.INF:
			p = Vector2(randf() * life.size.x, randf_range(life.horizon, life.size.y))
		# Hovering above the plants, not on them.
		p.y -= randf_range(10.0, 60.0) * life.scale_at(p.y)
		_flies.append({
			"home": p, "a": randf() * 100.0, "b": randf() * 100.0, "period": randf_range(2.5, 5.5),
			"offset": randf() * 6.0, "size": randf_range(0.8, 1.2),
		})


func _process(delta: float) -> void:
	_t += delta
	_wave.z += delta
	if _wave.z > 6.0 and not _flies.is_empty() and randf() < delta * 0.25:
		var f: Dictionary = _flies.pick_random()
		_wave = Vector3(f.home.x, f.home.y, 0.0)
	queue_redraw()


func _draw() -> void:
	var night := life.darkness()
	var amount := smoothstep(0.3, 0.8, night) * (1.0 - 0.8 * life.rain_now())
	if amount <= 0.01:
		return
	var wind := life.wind_now()
	for f in _flies:
		var k := life.scale_at(f.home.y)
		var t: float = _t
		var drift := Vector2(
			sin(t * 0.31 + f.a) * 28.0 + sin(t * 0.73 + f.b) * 12.0 + sin(t * 0.2 + f.a) * wind * 20.0,
			sin(t * 0.27 + f.b) * 14.0 + cos(t * 0.61 + f.a) * 8.0)
		var at: Vector2 = f.home + drift * k
		# A slow blink: a quick rise, a hold and a long fade, then dark for a while.
		var phase: float = fmod(t + f.offset, f.period) / f.period
		var blink := smoothstep(0.0, 0.08, phase) * (1.0 - smoothstep(0.12, 0.42, phase))
		# The wave sets off neighbours together as it passes them.
		var dist := Vector2(_wave.x, _wave.y).distance_to(f.home)
		var wave_at := dist / 220.0
		blink = maxf(blink, exp(-pow((_wave.z - wave_at) * 5.0, 2.0)) * (1.0 if dist < 500.0 else 0.0))
		var dim := 0.12 + 0.88 * blink
		var size: float = 34.0 * k * f.size * (0.7 + 0.5 * blink)
		var glow := Color(0.72, 1.0, 0.35, 0.75 * dim * amount)
		draw_texture_rect(_glow, Rect2(at - Vector2(size, size) * 0.5, Vector2(size, size)), false, glow)
		draw_circle(at, maxf(1.2, 2.2 * k), Color(1.0, 1.0, 0.75, dim * amount))
