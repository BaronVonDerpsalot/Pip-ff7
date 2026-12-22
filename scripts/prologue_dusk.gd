class_name PrologueDusk
extends Node3D
## Evening comes down on the Prologue's overworld once Pip has seen the lights (LPR-38, the user's idea): the sun goes,
## the sky turns from gold to violet, the camera sinks behind him to look up the valley, and Wickwater's lanterns come
## out in the gap between the mountains. `fall` plays it, `settle` puts it there at once (a save made after it).
## Wickwater itself opens the next morning (FirstSight's card), so everything past the gate stays in daylight.

const SECONDS := 9.0
## Where the camera ends up, against PrologueOverworld's own: lower, and looking further up.
const CAMERA_FROM := Vector3(0.0, 3.3, 10.4)
const CAMERA_AT := Vector3(0.0, 3.0, -9.0)
## [sun angle, sun colour, sun energy, ambient, its energy, haze, haze from, haze to, sky tint, Pip's own shade, water's shine]
const DAY := [Vector3(-30.0, -52.0, 0.0), Color(1.0, 0.86, 0.66), 1.15, Color(0.62, 0.66, 0.80), 0.55,
		Color(0.98, 0.84, 0.66), 40.0, 170.0, Color(1.0, 0.94, 0.86), Color.WHITE, 1.0]
const GOLD := [Vector3(-14.0, -78.0, 0.0), Color(1.0, 0.62, 0.36), 1.05, Color(0.60, 0.54, 0.70), 0.52,
		Color(1.0, 0.66, 0.44), 34.0, 170.0, Color(1.0, 0.74, 0.62), Color(1.0, 0.90, 0.84), 0.8]
const DUSK := [Vector3(-7.0, -96.0, 0.0), Color(0.80, 0.50, 0.62), 0.42, Color(0.42, 0.42, 0.72), 0.56,
		Color(0.62, 0.42, 0.58), 30.0, 190.0, Color(0.40, 0.36, 0.62), Color(0.68, 0.64, 0.84), 0.5]
const LANTERN := Color(1.0, 0.70, 0.30)

var _world: PrologueOverworld
var _k := 0.0
var _from: Vector3
var _at: Vector3
var _fills: Array[ShaderMaterial] = []
var _glows: Array[MeshInstance3D] = []
var _glow_mats: Array[StandardMaterial3D] = []
var _haze: StandardMaterial3D
var _lamps: Array[OmniLight3D] = []
var _t := 0.0
var _tween: Tween


func setup(world: PrologueOverworld) -> void:
	_world = world
	_from = world.camera_offset
	_at = world.camera_aim
	for i in 6:  # three groups, then the same three for the slopes, which the trees there would cut in half
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.billboard_keep_scale = true
		mat.disable_fog = true
		mat.no_depth_test = i >= 3
		mat.albedo_texture = Firefly3D.bright()
		_glow_mats.append(mat)
	_hang_lanterns()
	visible = false


## Every light Wickwater shows him: the lanterns at the gate and round the square, windows, a festival string across the
## roofs, and a few more on the hillsides above, so the gap in the mountains glows from the far end of the valley.
func _hang_lanterns() -> void:
	var gate := PrologueOverworld.GATE_Z
	var gx := _world.road_x(gate)
	for side: float in [-1.0, 1.0]:
		_lantern(gx + side * 2.6, gate + 1.2, 2.3, 1.0)
		_lantern(gx + side * 5.0, -73.0, 2.3, 0.8)
		_lantern(gx + side * 5.0, -79.0, 2.3, 0.8)
		for i in 5:  # the string, sagging between the gate's posts and the tower
			var along := (i + 0.5) / 5.0
			_lantern(gx + side * lerpf(3.6, 0.8, along), lerpf(gate, -86.0, along), lerpf(6.0, 12.5, along) - sin(along * PI) * 1.4, 0.6)
	for at: Vector4 in [Vector4(-8.2, -73.0, 2.6, 0.7), Vector4(-8.6, -74.6, 4.6, 0.6), Vector4(8.2, -74.2, 2.8, 0.7), Vector4(8.8, -75.6, 5.0, 0.6),
			Vector4(-8.8, -81.0, 3.4, 0.7), Vector4(-9.0, -81.0, 6.2, 0.6), Vector4(9.0, -82.0, 3.0, 0.7), Vector4(0.0, -86.0, 14.6, 1.3), Vector4(0.0, -85.4, 8.0, 0.8)]:
		_lantern(gx + at.x, at.y, at.z, at.w)
	# Lantern paths that wind down the mountains to the mouth of the pass: these are what he sees from the far end.
	for side: float in [-1.0, 1.0]:
		for i in 13:
			var up := i / 12.0
			var z := lerpf(-50.0, -20.0, up)
			var out := 5.0 + 13.0 * up + 4.0 * sin(up * 10.0 + side)
			_lantern(_world.road_x(z) + side * (_world.valley_half(z) + out), z, 11.0, lerpf(0.34, 0.24, up), 3)
	# The whole village's glow in the haze behind them.
	_haze = StandardMaterial3D.new()
	_haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_haze.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_haze.disable_fog = true
	_haze.albedo_texture = FireflyFollower.glow_texture()
	var wide := QuadMesh.new()
	wide.size = Vector2(62.0, 46.0)
	var back := MeshInstance3D.new()
	back.mesh = wide
	back.material_override = _haze
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	back.position = Vector3(gx, 9.0, -90.0)
	add_child(back)
	for z: float in [gate - 1.0, -80.0]:
		var lamp := OmniLight3D.new()
		lamp.light_color = LANTERN
		lamp.omni_range = 20.0
		lamp.light_energy = 0.0
		lamp.position = _world._on_ground(gx, z) + Vector3(0.0, 4.5, 1.0)
		add_child(lamp)
		_lamps.append(lamp)


func _lantern(x: float, z: float, up: float, size: float, from_mat := 0) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var glow := MeshInstance3D.new()
	glow.mesh = quad
	glow.material_override = _glow_mats[from_mat + _glows.size() % 3]
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.position = Vector3(x, _world.ground_height(x, z) + up, z)
	add_child(glow)
	_glows.append(glow)


func fall() -> void:
	if _tween != null or _k >= 1.0:
		return
	_tween = create_tween()
	_tween.tween_method(show_at, 0.0, 1.0, SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func settle() -> void:
	if _tween != null:
		_tween.kill()
	show_at(1.0)


## How far the evening has come: 0 the afternoon, 1 dusk with every lantern lit.
func show_at(k: float) -> void:
	if k > 0.0 and _k <= 0.0:
		Sfx.loop(self, "night_crickets", -18.0)
	_k = k
	visible = k > 0.0
	var a: Array = DAY if k < 0.5 else GOLD
	var b: Array = GOLD if k < 0.5 else DUSK
	var f := k * 2.0 if k < 0.5 else k * 2.0 - 1.0
	var now: Array = []
	for i in a.size():
		now.append(lerp(a[i], b[i], f))
	_world.set_light(now[0], now[1], now[2], now[3], now[4], now[5], now[6], now[7], now[8])
	if _world.water_mat != null:
		_world.water_mat.set_shader_parameter("sheen", (now[5] as Color).lerp(Color.WHITE, 0.4) * float(now[10]))
	if _fills.is_empty():
		_find_fills()
	for fill in _fills:
		fill.set_shader_parameter("base_colour", now[9])
	var down := smoothstep(0.1, 1.0, k)
	_world.camera_offset = _from.lerp(CAMERA_FROM, down)
	_world.camera_aim = _at.lerp(CAMERA_AT, down)
	_world.camera_clear = lerpf(3.0, 1.8, down)
	_haze.albedo_color = Color(1.0, 0.55, 0.24, 0.8 * smoothstep(0.4, 1.0, k))
	for lamp in _lamps:
		lamp.light_energy = 3.0 * smoothstep(0.5, 1.0, k)


func _find_fills() -> void:
	for mi: MeshInstance3D in _world._pip.find_children("*", "MeshInstance3D", true, false):
		for i in mi.get_surface_override_material_count():
			var mat := mi.get_surface_override_material(i) as ShaderMaterial
			if mat != null and not mat.get_shader_parameter("flat_tone"):
				_fills.append(mat)


## The lanterns come out one group after another, waver, and look as big far off as they need to be seen.
func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	for i in _glow_mats.size():
		var group := i % 3
		var lit := smoothstep(0.35 + group * 0.15, 0.6 + group * 0.15, _k)
		_glow_mats[i].albedo_color = Color(1.0, 0.86, 0.66, lit * (0.88 + 0.12 * sin(_t * (2.1 + i * 0.7) + i * 2.0)))
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for glow in _glows:
		glow.scale = Vector3.ONE * clampf(cam.global_position.distance_to(glow.global_position) * 0.085, 1.4, 10.0)
