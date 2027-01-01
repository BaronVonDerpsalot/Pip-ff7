extends "res://scripts/towns/the_divide.gd"
## Pictures of The Divide's puddles (THE-453), from Pip's own camera, drawing only what is kept.
##   xvfb-run ... --fixed-fps 60 scratch/puddles/views.tscn -- --out=<dir> [--n=0,3] [--late] [--light=dusk|night]
## --n: which of the ordinary ones. --late: he walks past the late one, a picture every 0.25 s.

var _out := "/tmp/puddles"


func _raise() -> void:
	RenderingServer.render_loop_enabled = false   # only the frames that are kept are drawn
	await super()
	_go.call_deferred()


func _arg(key: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.trim_prefix("--%s=" % key)
	return ""


func _go() -> void:
	if _arg("out") != "":
		_out = _arg("out")
	DirAccess.make_dir_recursive_absolute(_out)
	await _settle()
	if folk != null:
		folk.hurry()
	if _arg("light") != "":
		var d := TownDusk.new(self)
		add_child(d)
		d.turn(_arg("light"))
	var pud := get_node("TownPuddles") as TownPuddles
	for i in pud.spots.size():
		print("SPOT %d %s %s y %.2f" % [i, pud.spots[i]["at"], pud.spots[i]["r"], pud.spots[i]["y"]])
	print("LATE %s flat %s lane %.2f house %d" % [pud.late_spot, pud.flat(pud.late_spot["at"], 1.9), ground.lane_at(pud.late_spot["at"]), ground.house_at(pud.late_spot["at"], 1.9)])
	set_physics_process(false)
	await get_tree().physics_frame
	for q: Dictionary in pud.spots + [pud.late_spot]:
		var worst := Vector2(9, -9)
		for k in 17:
			var p: Vector2 = q["at"] + (Vector2.from_angle(k * TAU / 8.0) * (q["r"] as Vector2) * (0.0 if k == 16 else 0.5 if k > 7 else 1.0)).rotated(q["turn"])
			var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, float(q["y"]) + 1.0, p.y), Vector3(p.x, -3, p.y), 1)
			var hit := get_world_3d().direct_space_state.intersect_ray(ray)
			var d: float = (hit["position"] as Vector3).y - ground.stand(p) if not hit.is_empty() else -5.0
			worst = Vector2(minf(worst.x, d), maxf(worst.y, d))
		print("SPOTRAY %s floor over stand() %.3f to %.3f" % [q["at"], worst.x, worst.y])
	for mi in pud.get_children():
		if mi is MeshInstance3D:
			print("SPOTMESH %s vis %s" % [(mi as MeshInstance3D).get_aabb(), (mi as MeshInstance3D).is_visible_in_tree()])
	for n in _arg("n").split(",", false):
		var s := pud.spots[int(n)]
		var on := Vector2.from_angle(s["turn"])
		for k in 4:   # from each way round, Pip stood at the far edge of it
			var way := on.rotated(k * PI * 0.5)
			_stand(s["at"] + way * (float(s["r"].x if k % 2 == 0 else s["r"].y) + 0.3), way.rotated(2.0))
			_eye_on(s["at"] + way * 0.8, way, 6.5)
			for i in 20:
				await get_tree().process_frame
			await _keep_shot("p%s_%d" % [n, k])
	if OS.get_cmdline_user_args().has("--cost"):   # what is drawn with the switch on and off, stood by the late one, and the script's own time
		var at: Vector2 = pud.late_spot["at"]
		_stand(at + Vector2(2.6, 0.5), Vector2(1, 0))
		_eye_on(at, Vector2(1, 0.2), 7.0)
		for on in [false, true]:
			TownEffects.switch("puddles", on)
			for i in 70:
				await get_tree().process_frame
			RenderingServer.render_loop_enabled = true
			for i in 4:
				await RenderingServer.frame_post_draw
			var of := [get_viewport().get_viewport_rid(), pud.late._port.get_viewport_rid()]
			var out := []
			for v: RID in of:
				for kind in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
					out.append([RenderingServer.viewport_get_render_info(v, kind, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
							RenderingServer.viewport_get_render_info(v, kind, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)])
			RenderingServer.render_loop_enabled = false
			var t := Time.get_ticks_usec()
			for i in 200:
				pud._process(0.016)
			print("SPOTCOST puddles %s: town [draws, triangles] seen %s shadow %s; late Pip %s %s; script %.3f ms a frame" % [on, out[0], out[1], out[2], out[3], (Time.get_ticks_usec() - t) / 200000.0])
	if OS.get_cmdline_user_args().has("--test"):
		var at: Vector2 = pud.late_spot["at"]
		_stand(at + Vector2(20, 0), Vector2(1, 0))
		_eye_on(at, Vector2(1, 0), 9.0, 50.0)
		await _keep_shot("t0_far")
		_stand(at + Vector2(3, 0), Vector2(1, 0))
		_eye_on(at, Vector2(1, 0), 9.0, 50.0)
		await get_tree().process_frame
		await _keep_shot("t1_near")
		for mi in pud.get_children():
			if mi is MeshInstance3D:
				(mi as MeshInstance3D).material_override = null
		await _keep_shot("t2_plain")
	if OS.get_cmdline_user_args().has("--late"):
		await _walk_by(pud)
	get_tree().quit()


## From `back` metres behind `at`, looking along `way`, as high as Pip's camera stands.
func _eye_on(at: Vector2, way: Vector2, back: float, pitch := 18.0) -> void:
	var d := way.normalized()
	var aim := Vector3(at.x, ground.stand(at) + 0.5, at.y)
	set_process(false)
	cam.position = aim + Vector3(-d.x * cos(deg_to_rad(pitch)), sin(deg_to_rad(pitch)), -d.y * cos(deg_to_rad(pitch))) * back
	cam.look_at(aim)


func _stand(at: Vector2, way: Vector2) -> void:
	put_pip(at)
	pip.look.rotation.y = atan2(way.x, way.y)


func _walk_by(pud: TownPuddles) -> void:
	var s := pud.late_spot
	var on := Vector2.from_angle(float(_arg("way")))
	var side := on.orthogonal()
	# he runs through it, away from the camera, and stops on the far side
	var from: Vector2 = s["at"] - on * 3.5
	_stand(from, on)
	_eye_on(s["at"] + on * 1.0, on, 7.0)
	_anim.play("pip_run")
	for f in 181:
		var p := from + on * minf(f / 60.0 * 3.6, 6.3)
		if f == 105:
			_anim.play("pip_idle")
			pip.look.rotation.y = atan2(side.x, side.y)
		pip.position = Vector3(p.x, ground.stand(p), p.y)
		if f % 20 == 0:
			print("SPOTLATE on %s in %s" % [pud.late.on, not pud.under(p).is_empty()])
		if f % 20 == 0 and DisplayServer.get_name() != "headless":
			await _keep_shot("late%02d" % (f / 20))
		await get_tree().process_frame


func _keep_shot(named: String) -> void:
	for c: CanvasLayer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if c.layer >= 0:
			c.visible = false
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, named])
	RenderingServer.render_loop_enabled = false
