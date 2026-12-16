extends SceneTree
## Render a creature GLB from several sides, with the passes bake.py needs to paint its texture from the paintings.
## godot --path <any project> --rendering-method gl_compatibility -s render_views.gd -- <model.glb> <out_dir> [--size 1024] [--views 0:12,60:12,...]
## A view is yaw:pitch in degrees; yaw 0 looks at the model's front (+Z), pitch lifts the camera. Per view <out_dir>/v<i>_*.png:
## color (lit like render_glb.gd), depth (white = near, black background: the FLUX depth guide),
## uva (R,G = U high/low byte, B = V high byte), uvb (R = V low byte, G = how squarely the surface faces the camera, B = 1 on the model).
## --skin <png> swaps the base colour texture first (to preview a bake); --color-only skips the bake passes.
## A Compatibility SubViewport writes unshaded colour straight out with no sRGB step, so the UV bytes come out exact.
const PASS_SHADER := """
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform int pass_id = 0;
uniform float near_d = 1.0;
uniform float far_d = 2.0;
void fragment() {
	vec2 uv = clamp(UV, 0.0, 1.0) * 65535.0;
	vec2 hi = floor(uv / 256.0);
	vec2 lo = uv - hi * 256.0;
	vec3 c;
	if (pass_id == 0) { c = vec3(hi.x, lo.x, hi.y) / 255.0; }
	else if (pass_id == 1) { c = vec3(lo.y / 255.0, clamp(NORMAL.z, 0.0, 1.0), 1.0); }
	else { float d = 1.0 - clamp((length(VERTEX) - near_d) / (far_d - near_d), 0.0, 1.0); c = vec3(0.08 + 0.92 * d); }
	ALBEDO = c;
}
"""

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var size := 1024
	if args.has("--size"): size = int(args[args.find("--size") + 1])
	var views := "0:12,60:12,120:12,180:12,240:12,300:12,0:60"
	if args.has("--views"): views = args[args.find("--views") + 1]
	var out: String = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	var sv := SubViewport.new()
	sv.size = Vector2i(size, size)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var gltf := GLTFDocument.new()
	var st := GLTFState.new()
	if gltf.append_from_file(args[0], st) != OK:
		push_error("cannot load " + args[0]); quit(1); return
	var model := gltf.generate_scene(st)
	sv.add_child(model)
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	var box := AABB()
	var first := true
	for n in meshes:
		var m := n as MeshInstance3D
		var b := m.get_aabb()   # mesh-local box: global_transform is empty before the tree is live, and the skinned bind box is what framed well
		box = b if first else box.merge(b)
		first = false
	var c := box.get_center()
	var r := maxf(maxf(box.size.y, box.size.x), box.size.z) * 0.5
	var dist := r * 3.9
	var cam := Camera3D.new()
	cam.fov = 30.0
	sv.add_child(cam)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.7, 0.7)
	var we := WorldEnvironment.new()
	we.environment = env
	sv.add_child(we)
	var sun := DirectionalLight3D.new()
	sv.add_child(sun)
	if args.has("--skin"):
		var tex := ImageTexture.create_from_image(Image.load_from_file(args[args.find("--skin") + 1]))
		for n in meshes:
			var mi := n as MeshInstance3D
			for k in mi.mesh.get_surface_count():
				var src := mi.mesh.surface_get_material(k)
				if src is BaseMaterial3D:
					var mat := (src as BaseMaterial3D).duplicate() as BaseMaterial3D
					mat.albedo_texture = tex
					mi.set_surface_override_material(k, mat)
	var color_only := args.has("--color-only")
	var originals: Array = []
	for n in meshes: originals.append((n as MeshInstance3D).material_override)
	var sh := Shader.new()
	sh.code = PASS_SHADER
	var mats: Array[ShaderMaterial] = []
	for p in 3:
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("pass_id", p)
		mat.set_shader_parameter("near_d", dist - box.size.length() * 0.5)
		mat.set_shader_parameter("far_d", dist + box.size.length() * 0.5)
		mats.append(mat)
	var i := 0
	for v in views.split(","):
		var yaw := deg_to_rad(float(v.split(":")[0]))
		var pitch := deg_to_rad(float(v.split(":")[1]))
		var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
		cam.look_at_from_position(c + dir * dist, c, Vector3.UP if absf(pitch) < 1.4 else Vector3.FORWARD)
		# light from over the camera's shoulder, so the side being painted is lit
		sun.look_at_from_position(Vector3.ZERO, -dir.rotated(Vector3.UP, 0.6) + Vector3(0, -0.8, 0))
		sun.visible = true
		env.background_color = Color(0.82, 0.86, 0.78)
		for k in meshes.size(): (meshes[k] as MeshInstance3D).material_override = originals[k]
		for f in 6: await process_frame
		sv.get_texture().get_image().save_png("%s/v%d_color.png" % [out, i])
		if color_only:
			i += 1
			continue
		sun.visible = false
		env.background_color = Color.BLACK
		for p in 3:
			for n in meshes: (n as MeshInstance3D).material_override = mats[p]
			for f in 4: await process_frame
			sv.get_texture().get_image().save_png("%s/v%d_%s.png" % [out, i, ["uva", "uvb", "depth"][p]])
		i += 1
	quit()
