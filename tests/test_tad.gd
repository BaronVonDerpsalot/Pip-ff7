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
	tad.winking = true
	check(_face(tad) == "wink", "he can't wink")
	tad.after_clog = true
	check(_face(tad) == "after_wink" and tad._sling.visible, "winking after the Clog, he has lost his scar or his sling")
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
