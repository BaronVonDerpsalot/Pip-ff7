extends SceneTree
## Pictures of grip.py's hand, open and closed round a bar: godot --path <empty project> -s grip.gd -- <grip.glb> <out_dir>
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var sv := SubViewport.new()
	sv.size = Vector2i(500, 500); sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var st := GLTFState.new(); var doc := GLTFDocument.new()
	doc.append_from_file(args[0], st)
	var body := doc.generate_scene(st); sv.add_child(body)
	for p in body.find_children("*", "AnimationPlayer", true, false): p.queue_free()
	var sk: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.82, 0.86, 0.78)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(0.7, 0.7, 0.7)
	sv.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-40, -30, 0); sv.add_child(sun)
	var cam := Camera3D.new(); cam.fov = 25; cam.near = 0.01; sv.add_child(cam)
	for f in 3: await process_frame
	var knuckle := sk.find_bone("Fingers")
	var pose := sk.global_transform * sk.get_bone_global_pose(knuckle)
	var x := pose.basis.x.normalized(); var y := pose.basis.y.normalized(); var z := pose.basis.z.normalized()
	var bar := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.014; c.bottom_radius = 0.014; c.height = 0.26
	bar.mesh = c; var m := StandardMaterial3D.new(); m.albedo_color = Color(0.6, 0.63, 0.68); bar.material_override = m
	sv.add_child(bar)
	bar.global_transform = Transform3D(Basis(y, x, -z), pose.origin + z * 0.026 + y * 0.004)
	var i := 0
	for shut in [0.0, 1.0]:
		for b: Array in [["Fingers", Vector3(1, 0, 0), 1.25], ["FingerTips", Vector3(1, 0, 0), 1.45], ["Thumb", Vector3(0.75, 0, 0.65), 0.9]]:
			var k := sk.find_bone(b[0])
			sk.set_bone_pose_rotation(k, sk.get_bone_rest(k).basis.get_rotation_quaternion() * Quaternion((b[1] as Vector3).normalized(), float(b[2]) * shut))
		bar.visible = shut > 0.0
		for from: Vector3 in [z + x * 0.5, x + z * 0.25, -z * 0.6 + x]:
			cam.look_at_from_position(pose.origin + from.normalized() * 0.55, pose.origin, Vector3.UP)
			for f in 4: await process_frame
			sv.get_texture().get_image().save_png("%s/grip_%d.png" % [args[1], i]); i += 1
	quit()
