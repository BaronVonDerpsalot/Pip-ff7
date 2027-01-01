extends Node
## The Strand's fixes: ramp aboard, gangplank in a moving tide, the barge's ends, and doors he can reach.
var s: Node
var bad := 0

func _ok(g: bool, what: String) -> void:
	if not g:
		bad += 1
	print("%s  %s" % ["PASS" if g else "FAIL", what])

func _walk(trail: PackedVector3Array, frames_max := 2400) -> int:
	var pip: TownWalker = s.get("pip")
	var k := 1
	var frames := 0
	var jumps := 0
	var prev := pip.position
	while k < trail.size() and frames < frames_max:
		var to := Vector2(trail[k].x - pip.position.x, trail[k].z - pip.position.z)
		if to.length() < 0.4:
			k += 1
			continue
		s.step(to, 1.0 / 60.0)
		await get_tree().physics_frame
		frames += 1
		if Vector2(pip.position.x - prev.x, pip.position.z - prev.z).length() > 0.4:
			jumps += 1
		prev = pip.position
	return k * 100 + jumps

func _stand(at: Vector3) -> void:
	s.put_pip(Vector2(at.x, at.z), at.y)
	(s.get("pip") as TownWalker).put(at + Vector3.UP * 0.2)
	for i in 5:
		await get_tree().physics_frame

func _ready() -> void:
	GameState.reset()
	SaveGame.autosave_enabled = false
	s = (load("res://scenes/grey/strand.tscn") as PackedScene).instantiate()
	add_child(s)
	while s.get("guide") == null:
		await get_tree().process_frame
	s.set("_auto", true)
	var barge: StrandBarge = s.get("barge")
	var pip: TownWalker = s.get("pip")
	var folk: TownFolk = s.get("folk")
	folk.talking = false
	for mode: String in ["settled", "rising", "falling"]:
		s.set_tide("high" if mode == "falling" else "low", true)
		var trail: PackedVector3Array = barge.climb()
		await _stand(trail[0])
		if mode != "settled":
			s.set_tide("high" if mode == "rising" else "low")
		var got: int = await _walk(trail)
		_ok(got == trail.size() * 100, "gangplank, tide %s: reached %d of %d, %d jumps" % [mode, got / 100, trail.size(), got % 100])
	s.set_tide("low", true)
	barge.set_afloat(true)
	for i in 5:
		await get_tree().physics_frame
	for t: String in ["low", "mid", "high"]:
		s.set_tide(t, true)
		for i in 10:
			await get_tree().physics_frame
		var trail: PackedVector3Array = barge.up_the_ramp()
		await _stand(trail[0])
		var got: int = await _walk(trail)
		_ok(got == trail.size() * 100 and s.aboard(), "ramp, %s tide: reached %d of %d, aboard %s, at %s" % [t, got / 100, trail.size(), s.aboard(), pip.position])
		trail.reverse()
		got = await _walk(trail)
		_ok(got == trail.size() * 100, "and back down: %d of %d at %s" % [got / 100, trail.size(), pip.position])
	# on the front end of the deck he can't get outside the hull
	s.set_tide("low", true)
	var worst := 0.0
	for side: float in [-1.0, 1.0]:
		for z: float in [-17.5, -15.0, 16.0]:
			await _stand(barge.transform * Vector3(side * 1.0, StrandBarge.DECK, z))
			for d: Vector3 in [Vector3(side, 0, -1.0 if z < 0.0 else 1.0), Vector3(side, 0, 0)]:
				var w: Vector3 = barge.transform.basis * d
				for i in 240:
					s.step(Vector2(w.x, w.z), 1.0 / 60.0)
					await get_tree().physics_frame
					var p: Vector3 = barge.transform.affine_inverse() * pip.position
					if absf(p.z) > 18.0:
						worst = maxf(worst, absf(p.x) - (4.1 if p.z < 0.0 else 4.0))
	_ok(worst <= 0.15, "the ends keep him inside the hull: %.2f m over" % worst)
	# doors: from the nearest dry, walkable spot in front of each, a knock is offered
	var ground: TownGround = s.get("ground")
	var reach := 0
	var old := 0
	var doors: Array = (s.get("_houses") as PlankHouses).doors
	var ground_doors := 0
	for d: Dictionary in doors:
		var at: Vector3 = d["at"]
		var out: Vector2 = d["out"]
		if at.y - ground.stand(Vector2(at.x, at.z) + out * (float(d.get("porch", 0.0)) + 0.6), at.y) > 1.3:
			continue
		ground_doors += 1
		var found := false
		for k in 40:
			var p := Vector2(at.x, at.z) + out * (0.2 + k * 0.1)
			if ground.can_walk(p):
				found = not folk.door_near(Vector3(p.x, ground.stand(p, at.y), p.y)).is_empty()
				if Vector2(at.x, at.z).distance_to(p) < TownFolk.KNOCK:
					old += 1
				break
		reach += int(found)
	_ok(reach > ground_doors * 0.85, "%d of %d ground floor doors can be knocked on (it was %d)" % [reach, ground_doors, old])
	print("PASS all" if bad == 0 else "FAIL %d" % bad)
	get_tree().quit()
