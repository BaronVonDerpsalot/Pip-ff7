extends Node3D
## One nebula pool to paddle in, by night and by day: the test of how the paint on Pip's feet looks (docs/plans/tidesend-wilds.md, "Wonders").
## It stands by itself and nothing in the story leads to it. Debug menu (F1), Minigames and fights, "Nebula pool".
##   Talk: night or day. Run: the camera close, or as far off as in the game. Fart, held: how long the pool takes the graphics card.
##   godot --path . res://scenes/grey/nebula_pool.tscn -- --measure            the same, printed and kept in user://nebula_gpu.txt
##   ... -- --film=<dir> [--time=day] [--at=pool|walk|close|feet|game] [--only=40,90] [--plain] [--bare] [--run] [--spin] [--png]   still frames of him going through it, for pictures

const SKY := preload("res://scripts/towns/tidesend_sky.gdshader")
const PAINT := preload("res://assets/houses/tidesend/ground_paint_base.png")
const MILKY_WAY := preload("res://assets/sky/milky_way.png")
const SHORE := preload("res://scripts/wonders/nebula_shore.gdshader")
const REACH := 11.0           ## metres from the middle that hold the pool
const LAND := 26.0            ## and how far he may walk
const DEEP := 0.19
const RUN := 6.9
const WALK := 3.45
const WADE := 2.4
const SUN := Vector3(-0.50, 0.50, -0.70)
const CLOSE := 4.2
const TURN := 2.5             ## seconds from night to day

var _pip := Node3D.new()
var _model: Node3D
var _anim: AnimationPlayer
var _cam := Camera3D.new()
var _env := Environment.new()
var _sun := DirectionalLight3D.new()
var _sky := ShaderMaterial.new()
var _land := ShaderMaterial.new()
var _pool: NebulaPool
var _feet: NebulaFeet
var _words := Label.new()
var _toons: Array[ShaderMaterial] = []
var _night := 1.0
var _want := 1.0
var _near := true
var _dist := CLOSE
var _yaw := 0.55
var _pitch := 0.33
var _focus := Vector3.ZERO
var _gait := ""
var _last_step := Vector2.INF
var _auto := false
var _held := 0.0
var _result := ""


func _ready() -> void:
	_build_sky()
	_build_land()
	_pool = NebulaPool.make(REACH, shore)
	add_child(_pool)
	_build_pip()
	_feet = NebulaFeet.on(_model, self)
	_feet.height = height
	_feet.in_pool = func(at: Vector2) -> bool: return shore(at) > 0.0
	_build_words()
	Quality.fit(get_viewport(), _env, _sun)
	_set_night(1.0)
	_follow(1.0, true)
	for a in OS.get_cmdline_user_args():
		if a == "--measure":
			_measure.call_deferred(true)
		elif a.begins_with("--film="):
			_film.call_deferred(a.trim_prefix("--film="))


func _exit_tree() -> void:
	Quality.unfit(_sun)


## Metres in from the pool's edge, below 0 on dry land.
func shore(at: Vector2) -> float:
	var a := at.angle()
	return 6.4 * (1.0 + 0.17 * sin(a * 2.0 + 0.6) + 0.10 * sin(a * 3.0 - 1.1) + 0.035 * sin(a * 7.0)) - at.length()


func height(at: Vector2) -> float:
	var out := -shore(at)
	if out < 0.0:
		return -DEEP * smoothstep(0.0, 1.3, -out)
	return 0.05 * smoothstep(0.0, 0.35, out) + 0.45 * smoothstep(2.0, 16.0, out) * (0.6 + 0.4 * sin(at.x * 0.35 + 1.0) * cos(at.y * 0.28))


func _build_sky() -> void:
	_sun.look_at_from_position(SUN * 50.0, Vector3.ZERO, Vector3.UP)
	_sun.shadow_enabled = true
	add_child(_sun)
	_sky.shader = SKY
	_sky.set_shader_parameter("sky_paint", PAINT)
	_sky.set_shader_parameter("sun_way", SUN)
	_sky.set_shader_parameter("milky_way", MILKY_WAY)
	_env.sky = Sky.new()
	_env.sky.sky_material = _sky
	_env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	_env.background_mode = Environment.BG_SKY
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)


func _build_land() -> void:
	_land.shader = SHORE
	_land.set_shader_parameter("clouds", PAINT)
	_land.set_shader_parameter("sun_way", SUN)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const CELL := 0.4
	var n := int((LAND + 30.0) / CELL)
	for x in range(-n, n + 1):
		for z in range(-n, n + 1):
			var at := Vector2(x, z) * CELL
			var h := height(at) + 2.5 * smoothstep(LAND, LAND + 26.0, at.length())
			st.set_uv(Vector2(-shore(at), 0.0))
			st.set_normal(Vector3(height(at - Vector2(0.2, 0)) - height(at + Vector2(0.2, 0)), 0.4, height(at - Vector2(0, 0.2)) - height(at + Vector2(0, 0.2))).normalized())
			st.add_vertex(Vector3(at.x, h, at.y))
	var wide := n * 2 + 1
	for x in n * 2:
		for z in n * 2:
			var i := x * wide + z
			for k: int in [i, i + wide, i + wide + 1, i, i + wide + 1, i + 1]:
				st.add_index(k)
	_show(st.commit(), Transform3D.IDENTITY)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var stone := SphereMesh.new()
	stone.radial_segments = 9
	stone.rings = 5
	for i in 34:
		var a := rng.randf() * TAU
		var far := rng.randf_range(0.5, 1.3) if i < 12 else rng.randf_range(6.0, 24.0)
		var way := Vector2.from_angle(a)
		var edge := 4.0
		while shore(way * edge) > 0.0:
			edge += 0.1
		var at := way * (edge + far)
		var big := rng.randf_range(0.16, 0.42) if i < 12 else rng.randf_range(0.6, 2.6)
		var turned := Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))) * Basis.from_scale(Vector3(1.3, rng.randf_range(0.6, 1.0), 1.0) * big)
		var mi := _show(stone, Transform3D(turned, Vector3(at.x, height(at) + big * 0.1, at.y)))
		mi.set_instance_shader_parameter("out_by", far)
		mi.set_meta("stone", Vector3(at.x, at.y, big * 0.6))


func _show(mesh: Mesh, at: Transform3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.transform = at
	mi.material_override = _land
	add_child(mi)
	return mi


func _build_pip() -> void:
	add_child(_pip)
	_pip.scale = Vector3.ONE * KartPip.SIZE
	_model = PipLive3D.MODEL.instantiate() as Node3D
	_pip.add_child(_model)
	_model.position.y = -0.12
	var dresser := PipLive3D.new()
	dresser._dress(_model)
	_toons = dresser._toon_mats.duplicate()
	dresser.free()
	PipHat.dress(_model)
	_anim = _model.get_node("AnimationPlayer") as AnimationPlayer
	PipLoops.learn(_anim)
	_anim.play("pip_idle")
	_pip.position = Vector3(8.6, 0, 5.6)
	_pip.rotation.y = -2.3
	_cam.fov = 46.0
	_cam.far = 400.0
	_cam.near = 0.08
	add_child(_cam)
	_cam.make_current()


func _build_words() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_words.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 24)
	_words.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.add_theme_font_size_override("font_size", 24)
	_words.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_words.add_theme_constant_override("outline_size", 8)
	layer.add_child(_words)


func _set_night(n: float) -> void:
	_night = n
	_pool.set_night(n, SUN)
	_feet.set_night(n, SUN)
	_land.set_shader_parameter("night", n)
	for mix: Array in [["haze", Color(0.93, 0.89, 0.77), Color(0.020, 0.026, 0.055)], ["sky_low", Color(0.80, 0.86, 0.80), Color(0.018, 0.024, 0.060)],
			["sky_high", Color(0.47, 0.67, 0.73), Color(0.006, 0.008, 0.026)], ["cloud_lit", Color(1.0, 0.965, 0.88), Color(0.03, 0.035, 0.07)],
			["cloud_shade", Color(0.79, 0.80, 0.80), Color(0.015, 0.018, 0.04)], ["swamp_near", Color(0.66, 0.70, 0.57), Color(0.004, 0.006, 0.012)],
			["swamp_far", Color(0.80, 0.81, 0.69), Color(0.010, 0.014, 0.030)]]:
		var dark: Color = (mix[2] as Color).linear_to_srgb()
		_sky.set_shader_parameter(mix[0], (mix[1] as Color).lerp(dark, n))
	_sky.set_shader_parameter("stars", smoothstep(0.5, 1.0, n))
	_sun.light_energy = lerpf(0.6, 0.0, n)
	_sun.visible = n < 0.99
	for m in _toons:
		m.set_shader_parameter("light_dir", -SUN)
		m.set_shader_parameter("ambient_mix", n)
		m.set_shader_parameter("ambient_tint", Color(0.34, 0.38, 0.56))


func _physics_process(delta: float) -> void:
	if _auto:
		return
	if Input.is_action_just_pressed("talk"):
		_want = 1.0 - _want
	if Input.is_action_just_pressed("run_toggle"):
		_near = not _near
	_held = _held + delta if Input.is_action_pressed("fart") else 0.0
	if _held > 1.0:
		_held = -1e6
		_measure(false)
		return
	_step(Input.get_vector("move_left", "move_right", "move_up", "move_down").rotated(-_yaw), delta)


func _step(dir: Vector2, delta: float, pace := RUN) -> void:
	var at := Vector2(_pip.position.x, _pip.position.z)
	var deep := shore(at)
	var speed := 0.0
	if dir.length() > 0.15:
		speed = (WADE if deep > 0.3 else pace) * minf(1.0, dir.length())
		var to := at + dir.normalized() * speed * delta
		for mi in get_children():
			if mi.has_meta("stone"):
				var s: Vector3 = mi.get_meta("stone")
				var off := to - Vector2(s.x, s.y)
				if off.length() < s.z + 0.25:
					to = Vector2(s.x, s.y) + off.normalized() * (s.z + 0.25)
		at = to.limit_length(LAND)
		_pip.rotation.y = lerp_angle(_pip.rotation.y, atan2(dir.x, dir.y), minf(1.0, delta * 12.0))
	_pip.position = Vector3(at.x, lerpf(_pip.position.y, height(at), minf(1.0, delta * 16.0)), at.y)
	var gait: Array = PipLoops.gait(speed / KartPip.SIZE, speed > WALK * 1.2) if speed > 0.0 else ["pip_idle", 1.0]
	if gait[0] != _gait:
		_gait = gait[0]
		_anim.play(_gait)
	_anim.speed_scale = gait[1]
	if deep > 0.1:
		_feet.dip(-height(at))
		if _last_step == Vector2.INF or at.distance_to(_last_step) > 0.5:
			_pool.splash(at, 1.0 if speed > 0.0 else 0.6)
			_last_step = at
	else:
		_last_step = Vector2.INF


func _process(delta: float) -> void:
	if _night != _want:
		_set_night(move_toward(_night, _want, delta / TURN))
	if not _auto:
		_follow(delta)
	_words.text = _result if _result != "" else "Talk: %s    ·    Run: camera %s    ·    Hold Fart: time it%s" % ["day" if _want > 0.5 else "night",
			"as in the game" if _near else "close", "" if _feet.wet() > 0.0 else "\nHave a paddle."]


func _follow(delta: float, now := false) -> void:
	var stick := Input.get_vector("camera_left", "camera_right", "camera_up", "camera_down")
	_yaw = wrapf(_yaw - stick.x * 2.2 * delta, -PI, PI)
	_pitch = clampf(_pitch + stick.y * 0.9 * delta, 0.08, 1.1)
	var want := _pip.position + Vector3(0, 0.55 if _near else 1.0, 0)
	_focus = want if now else _focus.lerp(want, minf(1.0, delta * 7.0))
	_dist = lerpf(_dist, CLOSE if _near else ViewPrefs.camera_distance(), 1.0 if now else minf(1.0, delta * 3.0))
	_look_from(_focus + Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch)) * _dist, _focus)


func _look_from(from: Vector3, to: Vector3) -> void:
	from.y = maxf(from.y, height(Vector2(from.x, from.z)) + 0.15)
	_cam.look_at_from_position(from, to, Vector3.UP)


# --- how long it takes the graphics card -------------------------------------------------------------------------------------

## The worst view there is of it: low over the water, with nothing else in the picture. Each part is timed there and then hidden and timed again.
func _measure(then_quit: bool) -> void:
	_auto = true
	var was := [Engine.max_fps, DisplayServer.window_get_vsync_mode(), _want, _pip.position]
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var port := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(port, true)
	var lines: Array[String] = ["%s, %s, %s, 3D scale %d%%, quality %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method(),
			get_viewport().get_visible_rect().size, roundi(get_viewport().scaling_3d_scale * 100.0), Quality.NAMES[Quality.current()]]]
	for n: float in [1.0, 0.0]:
		_want = n
		_set_night(n)
		_pip.position = Vector3(1.6, height(Vector2(1.6, 0.6)), 0.6)
		_feet.dip(DEEP)
		_look_from(Vector3(5.6, 0.75, 2.6), Vector3(-3.0, -0.6, -1.0))
		var got := {}
		for what: String in ["all", "no pool", "no feet"]:
			_pool.visible = what != "no pool"
			_feet.visible = what != "no feet"
			_result = "Timing it: %s, %s" % ["night" if n > 0.5 else "day", what]
			await _frames(0.6)
			got[what] = await _gpu(port, 2.5)
		_pool.visible = true
		_feet.visible = true
		lines.append("%s: %.2f ms in all, the pool %.2f, feet and trail %.2f" % ["Night" if n > 0.5 else "Day", got["all"], got["all"] - got["no pool"], got["all"] - got["no feet"]])
	RenderingServer.viewport_set_measure_render_time(port, false)
	Engine.max_fps = was[0]
	DisplayServer.window_set_vsync_mode(was[1])
	_want = was[2]
	_pip.position = was[3]
	_result = "\n".join(lines)
	print("NEBULA GPU\n", _result)
	var f := FileAccess.open("user://nebula_gpu.txt", FileAccess.WRITE)
	f.store_string(_result)
	f.close()
	if then_quit:
		get_tree().quit()
		return
	_auto = false
	await get_tree().create_timer(15.0).timeout
	_result = ""


func _frames(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## The middle of all the frames' times, in milliseconds: one hiccup doesn't count.
func _gpu(port: RID, seconds: float) -> float:
	var all: Array[float] = []
	var till := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < till or all.size() < 5:
		await get_tree().process_frame
		all.append(RenderingServer.viewport_get_measured_render_time_gpu(port))
	all.sort()
	return all[all.size() >> 1]


# --- pictures ----------------------------------------------------------------------------------------------------------------

## Him going through the pool and off up the bank, a frame at a time at 30 a second whatever the machine. Run with --fixed-fps 30.
func _film(dir: String) -> void:
	_auto = true
	_words.visible = false
	var at := "walk"
	var pace := WALK
	var spin := 0.0035
	var png := false
	var only := PackedInt32Array()
	for a in OS.get_cmdline_user_args():
		if a == "--time=day":
			_want = 0.0
			_set_night(0.0)
		if a == "--plain":                 # no glitter, to tell its flashing from what merely goes past
			(_pool.material_override as ShaderMaterial).set_shader_parameter("glitter", 0.0)
			_pool.flashes.position.y = -50.0
		if a == "--bare":                  # the land all one grey, so that only the pool is counted
			var grey := StandardMaterial3D.new()
			grey.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			grey.albedo_color = Color(0.4, 0.4, 0.4)
			for mi in get_children():
				if mi is MeshInstance3D and (mi as MeshInstance3D).material_override == _land:
					(mi as MeshInstance3D).material_override = grey
		if a == "--run":
			pace = RUN
		if a == "--spin":                  # the camera stick held right over, the fastest the picture ever turns
			spin = 2.2 / 30.0
		if a == "--png":                   # for tools/flash_check.py
			png = true
		if a.begins_with("--at="):
			at = a.trim_prefix("--at=")
		if a.begins_with("--only="):       # these frames alone are kept, and the rest aren't drawn
			for f in a.trim_prefix("--only=").split(","):
				only.append(int(f))
	DirAccess.make_dir_recursive_absolute(dir)
	_near = at != "game"
	var path: Array[Vector2] = [Vector2(7.2, 4.4), Vector2(2.5, 1.4), Vector2(0.5, 3.6), Vector2(1.6, 9.0), Vector2(4.5, 11.5), Vector2(9.0, 11.0), Vector2(11.0, 7.5), Vector2(9.0, 5.0)]
	_pip.position = Vector3(path[0].x, height(path[0]), path[0].y)
	var leg := 1
	var last := only[-1] if not only.is_empty() else 480
	_yaw = 0.9
	_pitch = {"pool": 0.20, "close": 0.16, "feet": 0.16, "game": 0.33}.get(at, 0.24)
	_follow(1.0, true)
	for f in last + 1:
		var here := Vector2(_pip.position.x, _pip.position.z)
		if leg < path.size() and here.distance_to(path[leg]) < 0.3:
			leg += 1
		_step((path[leg] - here).normalized() if leg < path.size() else Vector2.ZERO, 1.0 / 30.0, pace)
		_yaw += spin
		_follow(1.0 / 30.0)
		if at == "pool":
			_look_from(Vector3(8.5, 1.3, 5.0), Vector3(0, 0, 0))
		elif at == "close":
			_look_from(_pip.position + Vector3(sin(_yaw) * 1.5, 0.5, cos(_yaw) * 1.5), _pip.position + Vector3(0, 0.22, 0))
		elif at == "feet":
			_look_from(_pip.position + Vector3(sin(_yaw) * 0.85, 0.30, cos(_yaw) * 0.85), _pip.position + Vector3(0, 0.13, 0))
		var keep := only.is_empty() or only.has(f)
		RenderingServer.render_loop_enabled = keep
		await get_tree().process_frame
		if keep:
			await RenderingServer.frame_post_draw
			var shot := get_viewport().get_texture().get_image()
			if png:
				shot.save_png("%s/%04d.png" % [dir, f])
			else:
				shot.save_jpg("%s/%04d.jpg" % [dir, f], 0.93)
	get_tree().quit()
