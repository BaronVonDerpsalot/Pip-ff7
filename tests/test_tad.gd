extends SmokeTest
## Tad Fairweather himself (THE-362): his faces, his sling, and sitting down.


func _tad() -> Tad:
	var tad := Tad.new()
	add_child(tad)
	return tad


func _face(tad: Tad) -> String:
	var tex := tad._body_mats[0].get_shader_parameter("base_tex") as Texture2D
	return tex.resource_path.get_file().get_basename()


func test_only_the_clog_leaves_its_mark() -> void:
	var tad := _tad()
	var own := _face(tad)
	check(not tad._sling.visible, "he has the sling on before the Clog")
	check(tad._scarf != null and tad._scarf.visible, "the end of his scarf isn't hanging down his front")
	tad.winking = true
	check(_face(tad) == "wink", "he can't wink")
	tad.after_clog = true
	check(_face(tad) == "after_wink" and tad._sling.visible, "winking after the Clog, he has lost his scar or his sling")
	check(not tad._scarf.visible, "his scarf is his sling, and still hanging down his front")
	tad.winking = false
	check(_face(tad) == "after", "his eye stays shut after the Clog")
	tad.after_clog = false
	check(_face(tad) == own and not tad._sling.visible, "his own face doesn't come back")
	tad.free()


func test_he_sits_on_his_hips_and_stands_on_his_feet() -> void:
	var tad := _tad()
	var hips := tad._skeleton.find_bone("Hips")
	var feet := tad._body.position.y
	for seat: Tad.Seat in [Tad.Seat.CHAIR, Tad.Seat.PLANE]:
		tad.sit(seat)
		tad._process(0.1)
		var knee := tad._skeleton.global_transform * tad._skeleton.get_bone_global_pose(tad._skeleton.find_bone("LeftLeg")).origin
		var hip := tad._skeleton.global_transform * tad._skeleton.get_bone_global_pose(hips).origin
		check(absf(hip.y) < 0.25, "sitting, his hips are %.2f from where he was put" % hip.y)
		check(knee.z - hip.z > 0.2, "sitting, his knees aren't in front of him")
	tad.sit(Tad.Seat.NONE)
	tad._process(0.1)
	check(is_equal_approx(tad._body.position.y, feet), "he doesn't stand up again")
	tad.free()


## Once she has gone over, her engine goes on by itself, getting fainter, and is only cleared away when nobody could hear it.
func test_the_engine_fades_and_is_never_cut() -> void:
	var sky := Node3D.new()
	add_child(sky)
	var plane := Node3D.new()
	sky.add_child(plane)
	var engine := AudioStreamPlayer3D.new()
	engine.stream = TadDay._wave(TadDay._drone())
	engine.volume_db = TadDay.ENGINE_DB
	plane.add_child(engine)
	engine.play()
	TadDay.fade_off(engine, sky, Vector3(-17, 1, -14))
	plane.free()
	await frames(3)
	check(is_instance_valid(engine) and engine.playing, "the engine stops when the plane goes")
	Engine.time_scale = 10.0
	await get_tree().create_timer(TadDay.RUMBLE * 0.5).timeout
	check(is_instance_valid(engine) and engine.volume_db < TadDay.ENGINE_DB and engine.volume_db > -30.0, "half way through it isn't a faint rumble")
	await get_tree().create_timer(TadDay.RUMBLE * 0.6).timeout
	Engine.time_scale = 1.0
	await frames(2)
	check(not is_instance_valid(engine), "the engine is never cleared away")
	sky.free()
