class_name WildAir
extends MultiMeshInstance3D
## What is in the air of the country between the districts, in the colours of whoever is nearest: petals or down by day, little lights after dark. A dandelion clock that
## Pip brushes past lets its seeds go (THE-486). One draw call, and the card moves all of it (wild_air.gdshader).

const LOOK := preload("res://scripts/towns/wild_air.gdshader")
const MANY := 640
const BURSTS := 6           ## clocks that can be letting go at once,
const SEEDS := 26           ## seeds to each,
const NEAR := 1.7           ## how close he must go by,
const AGAIN := 40.0         ## and seconds before a clock has more to give
const CELL := 8.0
## By country: its two colours by day, what shines at night, how much is in the air, and how much of it is down and not petals.
const AIRS := {
	"divide": [Color("ffd35c"), Color("fff1c4"), Color("ffc24d"), 0.5, 1.0],
	"strand_road": [Color("fff6e0"), Color("ffdbe6"), Color("d8ff7a"), 0.55, 1.0],
	"strand": [Color("fff3dc"), Color("ffc9d2"), Color("8fe6ff"), 0.6, 1.0],
	"reach": [Color("ffb3cb"), Color("fff0f2"), Color("ffc0dc"), 1.0, 0.0],
	"cypress": [Color("c9a6ff"), Color("9ff0dc"), Color("86ffe0"), 0.9, 1.0],
	"sluice": [Color("ff7a52"), Color("ffc24a"), Color("ff9a40"), 0.7, 0.0],
	"quay": [Color("c3d8ff"), Color("ffffff"), Color("a9c4ff"), 0.6, 1.0],
	"sunken": [Color("aef0e8"), Color("ffc3cd"), Color("5ef0e0"), 0.7, 1.0],
	"market": [Color("ff5d6c"), Color("ffc53d"), Color("ffb050"), 0.9, 0.0],
	"plain": [Color("fffdf2"), Color("fff3cf"), Color("d4ff70"), 0.45, 1.0],
}

var town: Node3D
var _country: WildCountry
var _clocks := {}           ## square -> [[where, when it last let go]]
var _paint := ShaderMaterial.new()
var _clock := 0.0
var _next := 0
var _look := 0.0
var _now: Array = []


func _init(for_town: Node3D, country: WildCountry, clocks: Array) -> void:
	town = for_town
	_country = country
	name = "WildAir"
	for at: Vector3 in clocks:
		(_clocks.get_or_add(Vector2i((Vector2(at.x, at.z) / CELL).floor()), []) as Array).append([at, -AGAIN])
	var rng := RandomNumberGenerator.new()
	rng.seed = 486
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = MANY + BURSTS * SEEDS
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_color(i, Color(i % 2, 0, 0) if i < MANY else Color(0, 1, -1))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	multimesh = mm
	_paint.shader = LOOK
	_paint.render_priority = 2
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-4000, -100, -4000), Vector3(8000, 300, 8000))   # it is wherever he is


func tick(delta: float) -> void:
	_clock += delta
	var him: Vector3 = (town.get("pip") as Node3D).position
	var p := Vector2(him.x, him.z)
	_look -= delta
	if _look <= 0.0:
		_look = 0.4
		_blow(p)
	var square := Vector2i((p / CELL).floor())
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for c: Array in _clocks.get(square + Vector2i(dx, dz), []):
				var at: Vector3 = c[0]
				if _clock - float(c[1]) > AGAIN and Vector2(at.x, at.z).distance_to(p) < NEAR and absf(at.y - him.y) < 4.0:
					c[1] = _clock
					_let_go(at)
	_paint.set_shader_parameter("clock", _clock)
	_paint.set_shader_parameter("him", him)
	_paint.set_shader_parameter("night", float(town.get("night")))


## The mixture where he is, come to slowly.
func _blow(p: Vector2) -> void:
	var s := _country.shares(p)
	var left := 1.0
	var mix := [Color(0, 0, 0), Color(0, 0, 0), Color(0, 0, 0), 0.0, 0.0]
	var add := func(of: Array, much: float) -> void:
		for k in 5:
			mix[k] += of[k] * much
	for i in s.size():
		if s[i] > 0.0:
			add.call(AIRS[_country.ids[i]], s[i])
			left -= s[i]
	add.call(AIRS["plain"], maxf(left, 0.0))
	if _now.is_empty():
		_now = mix
	for k in 5:
		_now[k] = lerp(_now[k], mix[k], 0.2)
	var names := ["one", "two", "glow", "thick", "seedy"]
	for k in 5:
		_paint.set_shader_parameter(names[k], (1.0 if float(_now[k]) > 0.5 else 0.0) if k == 4 else _now[k])


func _let_go(at: Vector3) -> void:
	for i in SEEDS:
		var n := MANY + _next * SEEDS + i
		multimesh.set_instance_transform(n, Transform3D(Basis.IDENTITY, at))
		multimesh.set_instance_color(n, Color(0, 1, _clock / 1000.0))
	_next = (_next + 1) % BURSTS
