extends Node3D
## Only the night sky and a sheet of Tidesend's water, for tuning them in seconds (THE-429).
## xvfb-run -a godot --path . --rendering-method forward_plus res://scratch/night_sky/dome.tscn -- --out=<dir> [plain] [low] [haze] [veiled] [film]
const PAINT := "sky_paint"
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out := "/tmp/dome"
	for a in args: if a.begins_with("--out="): out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = Vector2i(1280, 720)
	var night: Dictionary = TownDusk.LOOKS["night"]
	var paint: Texture2D = load("res://scripts/towns/tidesend_town.gd").PAINT
	var dome := ShaderMaterial.new()
	dome.shader = load("res://scripts/towns/tidesend_sky.gdshader" if args.has("plain") else "res://scripts/look3d_sky_anime.gdshader")
	var n := NoiseTexture2D.new(); n.noise = FastNoiseLite.new(); (n.noise as FastNoiseLite).frequency = 0.02; (n.noise as FastNoiseLite).fractal_octaves = 4; n.seamless = true; n.width = 256; n.height = 256
	await n.changed
	dome.set_shader_parameter("cloud_hor_tex", n); dome.set_shader_parameter("pale_below", true)
	dome.set_shader_parameter("sun_size", 0.012); dome.set_shader_parameter("sun_glow_size", 0.25)
	var water := ShaderMaterial.new(); water.shader = load("res://scripts/towns/tidesend_water.gdshader")
	for m: ShaderMaterial in [dome, water]:
		for k: String in night: m.set_shader_parameter(k, night[k])
		m.set_shader_parameter("sky_paint", paint)
		m.set_shader_parameter("milky_way", load("res://assets/sky/milky_way.png"))
		if args.has("low"): m.set_shader_parameter("star_depth", 0.0)
	for k: String in TownDusk.TEA: water.set_shader_parameter(k, Color((TownDusk.TEA[k] as Color) * 0.3, 1.0))
	var we := WorldEnvironment.new(); we.environment = Environment.new(); we.environment.background_mode = Environment.BG_SKY
	we.environment.sky = Sky.new(); we.environment.sky.sky_material = dome; we.environment.sky.radiance_size = Sky.RADIANCE_SIZE_32
	we.environment.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-34, 40, 0); add_child(sun)
	var sea := MeshInstance3D.new(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector3 in [Vector3(-400, 0, -400), Vector3(400, 0, -400), Vector3(400, 0, 400), Vector3(-400, 0, -400), Vector3(400, 0, 400), Vector3(-400, 0, 400)]:
		st.set_uv(Vector2(50, -3)); st.add_vertex(v)
	sea.mesh = st.commit(); sea.material_override = water; add_child(sea)
	var cam := Camera3D.new(); cam.fov = 46; cam.position = Vector3(0, 3, 0); add_child(cam); cam.make_current()
	if args.has("haze"):   # with a town's haze and paper over it
		var air := Look3DAtmosphere.new(); air.anime_sky = false; air.toon_water = false; air.clear_sky = 0.0 if args.has("veiled") else 1.0
		we.environment.fog_light_color = night["haze"]; add_child(air)
	if args.has("film"):   # with --fixed-fps 20: nine seconds, looking up and round, with two shooting stars
		for f in 180:
			var t := smoothstep(20.0, 130.0, f)
			cam.rotation_degrees = Vector3(lerpf(2.0, 26.0, t), lerpf(-14.0, -44.0, t), 0)
			for k in 2:
				var from: int = [70, 134][k]
				if f >= from and f <= from + 22:
					for m: ShaderMaterial in [dome, water]:
						m.set_shader_parameter("shoot_from", (Basis.from_euler(Vector3([0.52, 0.72][k], [-0.35, -0.95][k], 0)) * Vector3.FORWARD)); m.set_shader_parameter("shoot_to", (Basis.from_euler(Vector3([0.30, 0.42][k], [-0.78, -0.55][k], 0)) * Vector3.FORWARD))
						m.set_shader_parameter("shoot", (f - from) / 22.0 if f < from + 22 else -1.0)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/f%03d.jpg" % [out, f], 0.93)
		get_tree().quit(); return
	var shots := {"rest": Vector3(-12, 0, 0), "up": Vector3(16, -30, 0), "high": Vector3(45, -30, 0), "back": Vector3(24, -140, 0)}
	for s: String in shots:
		cam.rotation_degrees = shots[s]
		if s == "back":
			for m: ShaderMaterial in [dome, water]:
				m.set_shader_parameter("shoot_from", (cam.basis * Vector3(-0.3, 0.3, -1)).normalized()); m.set_shader_parameter("shoot_to", (cam.basis * Vector3(0.1, 0.1, -1)).normalized()); m.set_shader_parameter("shoot", 0.55)
		for i in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, s])
	get_tree().quit()
