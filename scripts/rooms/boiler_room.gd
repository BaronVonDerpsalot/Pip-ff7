extends Room3D
## Under the steam baths: the boiler has gone out, the water's cold and the frogs in it are not happy. Nothing lights a
## boiler like gas. Three farts at the firebox and the bath is a jacuzzi.

const BOILER := Vector3(2.35, 0, -1.7)
const BATH := Vector3(-1.75, 0, -0.75)
const BATH_WIDE := 1.75
const FLAG := "room_boiler_lit"
const NEAR := 2.1

var _lit := 0               # how far on it is: 3 is roaring
var _fire: Array[MeshInstance3D] = []
var _fire_light: OmniLight3D
var _needle: Node3D
var _boiler: Node3D
var _water: MeshInstance3D
var _bubbles: CPUParticles3D
var _steam: CPUParticles3D
var _frogs: Array[KitCreature] = []
var _in := false
var _shake := 0.0


func _init() -> void:
	ambient = Color(0.5, 0.58, 0.68)
	ambient_strength = 0.6
	backdrop = Color(0.05, 0.06, 0.08)


func _furnish() -> void:
	shell(Color("8fa39c"), Color("5f6f6c"), Color("8d8378"))
	_build_boiler()
	_build_bath()
	model("res://assets/new_models/barrel.glb", 0.95, Vector3(3.45, 0, 0.6))
	model("res://assets/new_models/crate.glb", 0.7, Vector3(-3.5, 0, 1.7), 12.0)
	hide_lost(Vector3(3.6, 0, -0.15), -40.0, 1.0)
	lamp(Vector3(-1.8, 2.7, -1.2), Color(0.72, 0.86, 1.0), 1.5, 5.5, true)
	_fire_light = lamp(BOILER + Vector3(-0.1, 0.75, 1.5), Color(1.0, 0.5, 0.18), 0.0, 5.5)
	for i in 2:
		var a := -0.75 if i == 0 else 0.55
		var frog := creature("frog", "" if i == 0 else "toad_grump", 0.95, BATH + Vector3(sin(a) * 1.35, 0.1, -cos(a) * 1.0), rad_to_deg(-a) * 0.7, "sit")
		_frogs.append(frog)
	spots.append({"at": BOILER + Vector3(0, 0, 1.3), "r": 1.0, "words": "read the plate", "call": _read_plate})
	spots.append({"at": BATH + Vector3(0.9, 0, 1.9), "r": 1.15, "words": func() -> String: return "get in" if _lit >= 3 else "ask the frogs what's wrong", "call": _at_bath})
	if GameState.get_flag(FLAG):
		_lit = 3
		_warm()


func _build_boiler() -> void:
	var copper := KitForms.paint(Color("c9743f"), INK_LINE)
	var dark := KitForms.paint(Color("7d4527"), INK_LINE)
	var iron := KitForms.paint(Color("3c4248"), INK_LINE)
	var brass := KitForms.paint(Color("e0b04c"), INK_LINE)
	_boiler = Node3D.new()
	_boiler.position = BOILER
	add_child(_boiler)
	var fixed := Node3D.new()
	KitForms.tube(fixed, 1.05, 1.0, 0.35, iron, Vector3.ZERO, Vector3.ZERO, 24)
	KitForms.tube(fixed, 0.92, 0.92, 1.55, copper, Vector3(0, 0.35, 0), Vector3.ZERO, 28)
	KitForms.ball(fixed, 0.92, copper, Vector3(0, 1.9, 0), Vector3(1, 0.55, 1))
	for y: float in [0.45, 1.15, 1.85]:
		KitForms.ring(fixed, 0.88, 0.99, dark, Vector3(0, y, 0))
	for i in 14:   # rivets
		var a := TAU * i / 14.0
		KitForms.ball(fixed, 0.035, brass, Vector3(sin(a) * 0.95, 1.72, cos(a) * 0.95))
	KitForms.tube(fixed, 0.2, 0.2, 1.3, iron, Vector3(0, 2.3, 0))
	KitForms.ring(fixed, 0.18, 0.27, brass, Vector3(0, 2.45, 0))
	# the firebox, open at the front
	box(Vector3(0.86, 0.74, 0.2), iron, Vector3(0, 0.34, 0.86), 0.0, fixed)
	box(Vector3(0.62, 0.5, 0.06), KitForms.paint(Color("150d0c"), 0.0), Vector3(0, 0.46, 0.95), 0.0, fixed)
	var door := box(Vector3(0.08, 0.6, 0.62), iron, Vector3(0.5, 0.42, 1.24), 16.0, fixed)
	door.name = "Door"
	# the gauge
	KitForms.tube(fixed, 0.27, 0.27, 0.1, brass, Vector3(0, 1.5, 0.9), Vector3(PI / 2.0, 0, 0), 24)
	KitForms.tube(fixed, 0.21, 0.21, 0.03, KitForms.paint(Color("fbf3dc"), 0.0), Vector3(0, 1.5, 1.0), Vector3(PI / 2.0, 0, 0), 24)
	var whole := MeshInstance3D.new()
	whole.mesh = KitForms.baked(fixed)
	_boiler.add_child(whole)
	_needle = Node3D.new()
	_needle.position = Vector3(0, 1.5, 1.05)
	_boiler.add_child(_needle)
	box(Vector3(0.035, 0.17, 0.02), KitForms.paint(Color("c4342b"), 0.0), Vector3.ZERO, 0.0, _needle)
	_needle.rotation.z = 2.0
	for i in 3:
		var flame := KitForms.tube(_boiler, 0.13, 0.0, 0.42, KitForms.paint(Color("ffb03a") if i != 1 else Color("ff7a2c"), 0.0, 1.6),
				Vector3((i - 1) * 0.17, 0.5, 0.99), Vector3.ZERO, 9)
		flame.scale = Vector3.ZERO
		_fire.append(flame)
	blockers.append({"c": Vector2(BOILER.x, BOILER.z), "r": 1.0})
	# pipes along the wall and down to the bath
	var z := -size.y / 2.0 + 0.32
	for y: float in [2.35, 2.62]:
		KitForms.tube(_set, 0.08, 0.08, 4.6, copper, Vector3(1.9, y, z), Vector3(0, 0, PI / 2.0))
		for x: float in [1.2, -0.4, -2.0]:
			KitForms.tube(_set, 0.12, 0.12, 0.14, brass, Vector3(x, y, z), Vector3(0, 0, PI / 2.0))
	KitForms.ball(_set, 0.12, brass, Vector3(-2.7, 2.35, z))
	KitForms.tube(_set, 0.08, 0.08, 1.7, copper, Vector3(-2.7, 0.7, z))


func _build_bath() -> void:
	var stone := KitForms.paint(Color("c9c3b4"), INK_LINE)
	var tile := KitForms.paint(Color("6fb3ae"), 0.0)
	var n := 20
	for i in n:   # a round stone tub, block by block
		var a := TAU * i / n
		var paint := stone if i % 2 == 0 else KitForms.paint(Color("b9b3a6"), INK_LINE)
		box(Vector3(TAU * BATH_WIDE / n * 0.98, 0.52, 0.3), paint, BATH + Vector3(sin(a), 0, cos(a)) * BATH_WIDE, rad_to_deg(a))
	KitForms.tube(_set, BATH_WIDE, BATH_WIDE, 0.04, tile, BATH, Vector3.ZERO, 32)
	var skin := StandardMaterial3D.new()
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.albedo_color = Color(0.36, 0.56, 0.68, 0.78)
	_water = KitForms.tube(self, BATH_WIDE - 0.12, BATH_WIDE - 0.12, 0.02, skin, BATH + Vector3(0, 0.36, 0), Vector3.ZERO, 32)
	blockers.append({"c": Vector2(BATH.x, BATH.z), "r": BATH_WIDE + 0.12})
	_bubbles = bits(BATH + Vector3(0, 0.38, 0), Color(0.93, 0.98, 1.0), 90, 0.7, 0.07, true)
	_bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_bubbles.emission_sphere_radius = BATH_WIDE - 0.35
	_bubbles.direction = Vector3.UP
	_bubbles.spread = 10.0
	_bubbles.initial_velocity_min = 0.15
	_bubbles.initial_velocity_max = 0.5
	_bubbles.gravity = Vector3.ZERO
	_bubbles.emitting = false
	_steam = bits(BATH + Vector3(0, 0.6, 0), Color(0.95, 0.96, 1.0, 0.16), 22, 4.0, 0.34, true)
	_steam.color_ramp.set_color(0, Color(0.95, 0.96, 1.0, 0.13))
	_steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_steam.emission_sphere_radius = BATH_WIDE - 0.4
	_steam.direction = Vector3.UP
	_steam.spread = 12.0
	_steam.initial_velocity_min = 0.25
	_steam.initial_velocity_max = 0.6
	_steam.gravity = Vector3.ZERO
	_steam.emitting = false


## Everything as it is once it's roaring.
func _warm() -> void:
	_bubbles.emitting = true
	_steam.emitting = true
	for frog in _frogs:
		frog.play_clip("sit_clap")


func _read_plate() -> void:
	say("boiler_plate_lit" if _lit >= 3 else "boiler_plate")


func _at_bath() -> void:
	if _lit < 3:
		say("boiler_cold")
		return
	captive = true
	_in = true
	put(BATH + Vector3(0.05, -0.14, 0.62), 0.0)
	clip("pip_idle")
	play("res://assets/audio/skim/plop.ogg")
	burst(BATH + Vector3(0, 0.45, 0.45), Color(0.85, 0.95, 1.0), 40, 3.2)
	shot = {"at": BATH + Vector3(0.7, 2.9, 5.6), "look": BATH + Vector3(0, 0.5, 0.0), "fov": 34.0}
	_face.flash(&"happy", 4.0)
	if not GameState.get_flag("room_bath_had"):
		GameState.set_flag("room_bath_had", true)
		await wait(1.0)
		await say("boiler_in_bath")


func _press(action: StringName) -> void:
	if action == &"fart":
		let_fart()
	elif action in [&"talk", &"cancel"]:
		_in = false
		stand()
		put(BATH + Vector3(0.9, 0, 2.15), 0.0)
		shot = {}
		captive = false


func _farted() -> void:
	if _in:
		burst(pip.position + Vector3(0, 0.45, 0), Color(0.85, 0.98, 0.8), 60, 4.0, 0.08)
		await wait(0.5)
		float_word("ooh!", _frogs[farts % 2].position + Vector3(0, 1.3, 0))
		return
	if _lit >= 3:
		return
	if Vector2(pip.position.x - BOILER.x, pip.position.z - BOILER.z).length() > NEAR:
		await wait(0.5)
		float_word("not in HERE!" if farts % 2 == 0 else "waste of gas!", _frogs[farts % 2].position + Vector3(0, 1.3, 0))
		return
	_lit += 1
	busy = true
	puff(BOILER + Vector3(0, 0.75, 1.15), Color(1.0, 0.7, 0.3), 0.2 + 0.25 * _lit)
	play("whoomph.ogg", -12.0 + 5.0 * _lit, 1.3 - 0.18 * _lit)
	_shake = 0.25 * _lit
	if _lit < 3:
		await wait(1.1)
		await say("boiler_%d" % _lit)
		return
	burst(BOILER + Vector3(0, 0.8, 1.1), Color(1.0, 0.72, 0.25), 70, 6.0, 0.07)
	burst(BOILER + Vector3(0, 2.6, 0), Color(1.0, 0.85, 0.5), 50, 4.0, 0.06)
	GameState.set_flag(FLAG, true)
	await wait(0.9)
	burst(BATH + Vector3(0, 0.5, 0), Color(0.88, 0.97, 1.0), 90, 4.5, 0.08)
	_warm()
	await wait(1.4)
	await say("boiler_3")


func _step(delta: float) -> void:
	loop("bubbles.ogg", 0.5 if _lit >= 3 else 0.0)
	loop("fire.ogg", 0.16 * _lit)
	var heat := _lit / 3.0
	_shake = maxf(_shake - delta * 0.35, 0.02 if _lit >= 2 else 0.0)
	_boiler.position = BOILER + Vector3(sin(clock * 61.0), 0, sin(clock * 53.0)) * _shake * 0.09
	_needle.rotation.z = lerp_angle(_needle.rotation.z, lerpf(2.0, -2.0, heat) + sin(clock * 21.0) * 0.06 * heat, minf(1.0, delta * 4.0))
	for i in _fire.size():
		var big := heat * (0.85 + 0.25 * sin(clock * (11.0 + i * 3.0) + i))
		_fire[i].scale = _fire[i].scale.lerp(Vector3.ONE * big, minf(1.0, delta * 6.0))
	_fire_light.light_energy = heat * (2.7 + 0.35 * sin(clock * 13.0) + 0.2 * sin(clock * 29.0))
	var mat := _water.material_override as StandardMaterial3D
	mat.albedo_color = mat.albedo_color.lerp(Color(0.45, 0.82, 0.84, 0.72) if _lit >= 3 else Color(0.36, 0.56, 0.68, 0.78), delta)
	if _lit < 3:   # cold frogs shiver
		for i in _frogs.size():
			_frogs[i].rotation.z = sin(clock * 34.0 + i) * 0.02
	else:
		_water.position.y = BATH.y + 0.37 + sin(clock * 5.0) * 0.008
	if _in and not busy:
		pip.position.y = -0.14 + sin(clock * 2.2) * 0.03
		rester.pose.sit = move_toward(rester.pose.sit, 0.55, delta)
		hint("{fart}: more bubbles     {talk}: get out")
