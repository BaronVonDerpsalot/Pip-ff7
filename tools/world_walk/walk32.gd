extends Node
## The real Pip at 1920x1080, 32 frames a loop, on nothing. args: out=<dir> a=0 b=32 pass=colour|normal [light=right]
const MODEL := preload("res://assets/pip/live3d/pip_live.glb")
const BODY := preload("res://assets/pip/live3d/pip_live_pip_base_belly.png")
const BROW := preload("res://assets/pip/live3d/pip_live_pip texture.png")
const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const CYC := 32
var depth_mat := ShaderMaterial.new()
var is_depth := false
var from_right := false
func _ready() -> void:
	var o := {}
	for a in OS.get_cmdline_user_args(): o[a.get_slice("=",0)] = a.get_slice("=",1)
	is_depth = o["pass"] == "normal"
	from_right = o.get("light", "") == "right"
	var sh := Shader.new()
	sh.code = "shader_type spatial; render_mode unshaded, cull_back; void fragment(){ ALBEDO = pow(NORMAL*0.5+0.5, vec3(2.2)); }"
	depth_mat.shader = sh
	var port := SubViewport.new()
	port.size = Vector2i(1920, 1080); port.own_world_3d = true; port.msaa_3d = Viewport.MSAA_4X
	port.transparent_bg = true
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(port)
	var cam := Camera3D.new(); cam.fov = 42.0; port.add_child(cam)
	cam.position = Vector3(0, 1.7, 8.0); cam.look_at(Vector3(0, 2.45, 0))
	var pip := MODEL.instantiate() as Node3D; port.add_child(pip)
	dress(pip)
	var anim := pip.get_node("AnimationPlayer") as AnimationPlayer
	PipLoops.learn(anim, false); anim.play("pip_walk"); anim.pause()
	var sk := pip.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var world := Node3D.new(); port.add_child(world)
	
	var hulls: Array = []
	for mi: MeshInstance3D in pip.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i)
			if m and m.next_pass: hulls.append(m.next_pass)
	var foot := -1
	for b in sk.get_bone_count():
		if sk.get_bone_name(b).to_lower().contains("foot") and foot < 0: foot = b
	var stride := 2.64
	for f in range(int(o["a"]), int(o["b"])):
		var ph := fmod(float(f) / CYC, 1.0)
		anim.seek(ph * anim.current_animation_length, true)
		pip.position.x = 0.0
		world.position.z = -stride * float(f) / CYC
		for h in hulls: h.set_shader_parameter("seed", float((f / 4) % 8))
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		port.get_texture().get_image().save_png("%s/%03d.png" % [o["out"], f])
	get_tree().quit()

func dress(pip: Node3D) -> void:
	var hull := ShaderMaterial.new(); hull.shader = HULL; hull.set_shader_parameter("thickness", 0.022)
	for mi: MeshInstance3D in pip.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			if is_depth: mi.set_surface_override_material(i, depth_mat); continue
			var src := mi.mesh.surface_get_material(i); var mat := ShaderMaterial.new(); mat.shader = TOON
			if from_right: mat.set_shader_parameter("light_dir", Vector3(-0.378, -0.620, -0.688))
			var called := src.resource_name if src else ""
			if called.begins_with("pip_eye"):
				mat.set_shader_parameter("use_texture", false); mat.set_shader_parameter("flat_tone", true)
				mat.set_shader_parameter("base_colour", (src as BaseMaterial3D).albedo_color)
			elif called == "pip_brow": mat.set_shader_parameter("base_tex", BROW)
			else:
				mat.set_shader_parameter("base_tex", BODY); mat.next_pass = hull
			mi.set_surface_override_material(i, mat)
