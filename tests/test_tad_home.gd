extends SmokeTest
## Tad's plane and the inside of his boat (THE-362): a rooster can walk between everything in there, two can sit in the plane, the
## propeller turns and she can tip her wings, and "the shelf" follows the story.

const ROOSTER := 0.50                  ## metres from his middle to his side: Tad is about 1 m across his wings, and 2 m to the top of his comb
const TALL := 2.05


func test_there_is_room_to_walk_about() -> void:
	var home := _home()
	var things := _corners(home)
	check(things.size() > 5000, "only %d corners to bump into" % things.size())
	for way: Array in TadHome.WALKS:
		var a: Vector3 = TadHome.SPOTS[way[0]]
		var b: Vector3 = TadHome.SPOTS[way[1]]
		var near := INF
		var at := Vector3.ZERO
		for p in things:
			var d := Geometry3D.get_closest_point_to_segment(Vector3(p.x, 0, p.z), a, b).distance_to(Vector3(p.x, 0, p.z))
			if d < near:
				near = d
				at = p
		check(near > ROOSTER, "from %s to %s he passes %.2f m from something at %s" % [way[0], way[1], near, at])
	for spot: String in TadHome.SPOTS:
		check(TadHome.WALKS.any(func(w: Array) -> bool: return w.has(spot)), "nobody can get to %s" % spot)
	home.free()


func _home() -> TadHome:
	var home := TadHome.new()
	add_child(home)
	home.make_bed(TadHome.Bed.MADE)
	return home


## Every place on the plane and the furniture that is as high as a rooster. Boards are cut up, so a long one counts all the way along.
func _corners(home: TadHome) -> PackedVector3Array:
	var out: PackedVector3Array = []
	for m: MeshInstance3D in home.find_children("fill", "MeshInstance3D", true, false):
		if m.get_parent().name == "BoatHull" or not m.is_visible_in_tree():
			continue
		var to := home.global_transform.affine_inverse() * m.global_transform
		var faces := m.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			for e in 3:
				var a := to * faces[i + e]
				var b := to * faces[i + (e + 1) % 3]
				var n := maxi(1, ceili(a.distance_to(b) / 0.25))
				for k in n:
					var p := a.lerp(b, k / float(n))
					if p.y > 0.12 and p.y < TALL:
						out.append(p)
	return out


func test_two_can_sit_in_the_plane() -> void:
	var plane := TadPlane.new()
	add_child(plane)
	check(TadPlane.FRONT.distance_to(TadPlane.BACK) > 0.8, "they are on each other's laps")
	for seat: Vector3 in [TadPlane.FRONT, TadPlane.BACK]:
		var from := seat + Vector3.UP * 3.0
		var faces := (plane.body.get_child(0).get_child(0) as MeshInstance3D).mesh.get_faces()
		for off: Vector3 in [Vector3.ZERO, Vector3(0.2, 0, 0), Vector3(-0.2, 0, 0)]:
			for i in range(0, faces.size(), 3):
				var hit: Variant = Geometry3D.segment_intersects_triangle(from + off, seat + off + Vector3.UP * 0.05, faces[i], faces[i + 1], faces[i + 2])
				check(hit == null, "something is in the way of the seat at %s: %s" % [seat, hit])
	plane.free()


func test_the_propeller_turns_and_the_wings_tip() -> void:
	var plane := TadPlane.new()
	add_child(plane)
	plane.set_process(false)
	plane.step(0.1)
	check(plane.propeller.rotation.z == 0.0 and not plane._blur.visible, "the propeller turns by itself")
	plane.revs = TadPlane.IDLE
	for i in 60:
		plane.step(1.0 / 60.0)
	check(plane.turning > 5.0 and not plane._blur.visible, "ticking over at %.1f" % plane.turning)
	plane.revs = TadPlane.FULL
	for i in 240:
		plane.step(1.0 / 60.0)
	check(plane._blur.visible, "flat out, and the blades can still be counted")
	plane.parked = false
	var tip := func() -> Vector3: return plane.body.transform * Vector3(2.8, 2.5, 0.9)
	plane.step(0.0)
	var level: float = tip.call().y
	plane.roll = 0.5
	plane.step(0.0)
	check(tip.call().y < level - 1.0, "her left wing should drop")
	plane.roll = -0.5
	plane.step(0.0)
	check(tip.call().y > level + 1.0, "and come up again")
	plane.roll = 0.0
	plane.pitch = 0.3
	plane.step(0.0)
	check((plane.body.transform * Vector3(0, TadPlane.AXIS, 1.8)).y > TadPlane.AXIS + 0.3, "her nose should lift")
	plane.tip_wings()
	plane.free()


func test_the_shelf_follows_the_story() -> void:
	var kept := GameState.to_dict()
	GameState.reset()
	check(KartGarage.shelf_so_far() == TadHome.Bed.NONE, "a bed before he has been measured for it")
	GameState.set_flag(KartGarage.MEASURED)
	check(KartGarage.shelf_so_far() == TadHome.Bed.SHEET, "nothing under the sheet")
	GameState.set_flag(KartGarage.BED)
	check(KartGarage.shelf_so_far() == TadHome.Bed.MADE, "he has lost his bed")
	GameState.from_dict(kept)


func test_night_and_day() -> void:
	var home := _home()
	check(not home.dark and home.lamp == 0.0, "it starts at night")
	home.night(true)
	home.lamp = TadHome.LOW
	home._process(0.1)
	check(home._light.visible and home._flame.visible, "his lamp is off")
	home.make_bed(TadHome.Bed.BARE)
	check(home._made.visible and not home._blanket.visible, "the blanket is still on the bed")
	home.night(false)
	check(not home._light.visible, "the lamp burns all day")
	home.free()


func test_her_name_lies_on_the_paint() -> void:
	var plane := TadPlane.new()
	add_child(plane)
	var skin := (plane.body.get_child(0).get_child(0) as MeshInstance3D).mesh.get_faces()
	for side: float in [-1.0, 1.0]:
		for k in 5:
			var p := TadPlane._on_board(side, TadPlane.NAME_AT - 0.44 + k * 0.22, 0.5)
			var out := Vector3(side * 0.951, -0.309, 0.0)
			var near := INF
			for i in range(0, skin.size(), 3):
				var hit: Variant = Geometry3D.segment_intersects_triangle(p + out * 0.1, p - out * 0.1, skin[i], skin[i + 1], skin[i + 2])
				if hit != null:
					near = minf(near, (p - (hit as Vector3)).dot(out))
			check(near > 0.001 and near < 0.02, "at %s her name is %.3f m off the paint" % [p, near])
	plane.free()
