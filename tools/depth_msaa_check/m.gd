extends Node3D
## Does the depth texture a transparent shader reads survive MSAA in this renderer and driver (THE-240)? A tiny project of its own:
##   godot --path tools/depth_msaa_check --resolution 320x240
## "raw near" must not be 000000 with MSAA on (rows starting 1 and 2). lavapipe fails this; see docs/recipes/renderer.md.
func _ready() -> void:
	var cam := Camera3D.new(); add_child(cam); cam.position=Vector3(0,3,0); cam.far=300.0; cam.near=0.5
	var pm := PlaneMesh.new(); pm.size=Vector2(400,400)
	var g := MeshInstance3D.new(); g.mesh=pm; add_child(g)
	var sm := StandardMaterial3D.new(); sm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; sm.albedo_color=Color(0.5,0.3,0.1); g.material_override=sm
	var src := FileAccess.get_file_as_string("res://fog.gdshader")
	var tails := {"final":"", "factor":"ALBEDO=vec3(fog_factor);", "raw":"ALBEDO=vec3(raw_depth);", "alpha":"ALBEDO=vec3(fog_color.a);", "screen":"ALBEDO=original.rgb;","none":"ALPHA=0.0;"}
	var grad := Gradient.new(); grad.colors=PackedColorArray([Color(0.776,0.863,0.94,0),Color(0.776,0.863,0.94,1)])
	var gt := GradientTexture1D.new(); gt.gradient=grad
	var q := QuadMesh.new(); q.size=Vector2(2,2)
	var qi := MeshInstance3D.new(); qi.mesh=q; qi.extra_cull_margin=16384.0; qi.position=Vector3(0,0,-1); cam.add_child(qi)
	for ms in [0,1,2]:
		get_viewport().msaa_3d=ms
		for k: String in tails:
			var s := Shader.new(); s.code=src.replace("ALBEDO = final_color;","ALBEDO = final_color;"+tails[k])
			var m := ShaderMaterial.new(); m.shader=s; m.render_priority=100
			for p in {"gradient":gt,"fog_amount":0.55,"fog_near":8.0,"fog_far":125.0}.keys(): m.set_shader_parameter(p,{"gradient":gt,"fog_amount":0.55,"fog_near":8.0,"fog_far":125.0}[p])
			qi.material_override=m
			for i in 4: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			var w := im.get_width(); var h := im.get_height()
			print("%d %-7s near %s mid %s far %s" % [ms,k,im.get_pixel(w/2,h-3).to_html(false),im.get_pixel(w/2,int(h*0.56)).to_html(false),im.get_pixel(w/2,int(h*0.51)).to_html(false)])
	get_tree().quit()
