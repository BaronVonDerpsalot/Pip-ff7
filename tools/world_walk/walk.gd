extends Node
## Pip walking at the camera, 16 frames a loop (8 a step). args: out=<dir> n=33 layout=street|forest|open pass=colour|depth
const MODEL := preload("res://assets/pip/live3d/pip_live.glb")
const BODY := preload("res://assets/pip/live3d/pip_live_pip_base_belly.png")
const BROW := preload("res://assets/pip/live3d/pip_live_pip texture.png")
const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const CYC := 16
var depth_mat := ShaderMaterial.new()
var is_depth := false
func _ready() -> void:
	var o := {}
	for a in OS.get_cmdline_user_args(): o[a.get_slice("=",0)] = a.get_slice("=",1)
	is_depth = o["pass"] == "depth"
	var sh := Shader.new()
	sh.code = "shader_type spatial; render_mode unshaded, cull_back; varying float d; void vertex(){ d = -(MODELVIEW_MATRIX * vec4(VERTEX,1.0)).z; } void fragment(){ float v = clamp((1.0/d - 1.0/60.0)/(1.0/5.2 - 1.0/60.0),0.0,1.0); v = pow(v,0.7); ALBEDO = pow(vec3(v), vec3(2.2)); }"
	depth_mat.shader = sh
	var port := SubViewport.new()
	port.size = Vector2i(1024, 576); port.own_world_3d = true; port.msaa_3d = Viewport.MSAA_4X
	port.transparent_bg = not is_depth
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(port)
	if is_depth:
		var air := WorldEnvironment.new(); air.environment = Environment.new()
		air.environment.background_mode = Environment.BG_COLOR; air.environment.background_color = Color.BLACK
		port.add_child(air)
	var cam := Camera3D.new(); cam.fov = 42.0; port.add_child(cam)
	cam.position = Vector3(0, 1.7, 8.0); cam.look_at(Vector3(0, 2.45, 0))
	var pip := MODEL.instantiate() as Node3D; port.add_child(pip)
	dress(pip)
	var anim := pip.get_node("AnimationPlayer") as AnimationPlayer
	PipLoops.learn(anim, false); anim.play("pip_walk"); anim.pause()
	var sk := pip.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var world := Node3D.new(); port.add_child(world)
	if is_depth: build(world, o["layout"])
	var hulls: Array = []
	for mi: MeshInstance3D in pip.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i)
			if m and m.next_pass: hulls.append(m.next_pass)
	var foot := -1
	for b in sk.get_bone_count():
		if sk.get_bone_name(b).to_lower().contains("foot") and foot < 0: foot = b
	var stride := 2.64
	for f in int(o.get("n", "33")):
		var ph := fmod(float(f) / CYC, 1.0)
		anim.seek(ph * anim.current_animation_length, true)
		pip.position.x = 0.0
		world.position.z = -stride * float(f) / CYC
		for h in hulls: h.set_shader_parameter("seed", float((f / 2) % 8))
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if f < CYC: print("foot ", f, " ", (sk.global_transform * sk.get_bone_global_pose(foot)).origin)
		port.get_texture().get_image().save_png("%s/%03d.png" % [o["out"], f])
	get_tree().quit()

func add(world: Node3D, mesh: Mesh, at: Vector3, rot := 0.0) -> void:
	var m := MeshInstance3D.new(); m.mesh = mesh; m.material_override = depth_mat; world.add_child(m); m.position = at; m.rotation.y = rot

func box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new(); b.size = s; return b

func build(w: Node3D, layout: String) -> void:
	var r := RandomNumberGenerator.new(); r.seed = 7
	var g := PlaneMesh.new(); g.size = Vector2(400, 400); g.subdivide_depth = 200; g.subdivide_width = 40
	add(w, g, Vector3.ZERO)
	if layout == "street":
		for side in [-1, 1]:
			var z := 16.0
			while z > -60.0:
				var d := r.randf_range(5, 8); var h := r.randf_range(9, 17); var x: float = side * r.randf_range(10.4, 11.2)
				add(w, box(Vector3(12, h, d - 0.3)), Vector3(x, h / 2, z - d / 2))
				add(w, box(Vector3(1.4, 0.25, d - 1.0)), Vector3(x - side * 6.6, r.randf_range(4.2, 5.2), z - d / 2))
				z -= d
	elif layout == "forest":
		for i in 90:
			var c := CylinderMesh.new(); var rad := r.randf_range(0.25, 0.7); c.top_radius = rad * 0.7; c.bottom_radius = rad; c.height = 24
			var side := 1.0 if i % 2 == 0 else -1.0
			add(w, c, Vector3(side * r.randf_range(3.2, 16.0), 12, 14.0 - i * 0.75))
			var s := SphereMesh.new(); var q := r.randf_range(0.4, 1.0); s.radius = q; s.height = q * 1.5
			add(w, s, Vector3(side * r.randf_range(2.9, 9.0), 0.1, 14.0 - i * 0.75 + 0.4))
	else:
		for i in 60:
			var s := SphereMesh.new(); var q := r.randf_range(0.2, 0.7); s.radius = q; s.height = q * 1.6
			var side := 1.0 if i % 2 == 0 else -1.0
			add(w, s, Vector3(side * r.randf_range(2.6, 14.0), 0.0, 14.0 - i * 1.1))

func dress(pip: Node3D) -> void:
	var hull := ShaderMaterial.new(); hull.shader = HULL; hull.set_shader_parameter("thickness", 0.022)
	for mi: MeshInstance3D in pip.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			if is_depth: mi.set_surface_override_material(i, depth_mat); continue
			var src := mi.mesh.surface_get_material(i); var mat := ShaderMaterial.new(); mat.shader = TOON
			var called := src.resource_name if src else ""
			if called.begins_with("pip_eye"):
				mat.set_shader_parameter("use_texture", false); mat.set_shader_parameter("flat_tone", true)
				mat.set_shader_parameter("base_colour", (src as BaseMaterial3D).albedo_color)
			elif called == "pip_brow": mat.set_shader_parameter("base_tex", BROW)
			else:
				mat.set_shader_parameter("base_tex", BODY); mat.next_pass = hull
			mi.set_surface_override_material(i, mat)
