extends "res://scripts/towns/strand.gd"
## Heights along the beach, and where he can stand (scratch).
func _check(_only := "") -> void:
	await _settle()
	print("levels ", TownGround.LEVELS)
	for x: float in [30, 36, 196, 206, 214, 220, 226, 230, 234, 322, 328, 334]:
		var out := PackedStringArray()
		for z in range(88, 200, 8):
			out.append("%d:%.2f" % [z, ground.height(Vector2(x, z))])
		print(x, "  ", "  ".join(out))
	for t: String in TIDES:
		set_tide(t, true)
		await _settle()
		for x: float in [214, 222, 226, 230, 330]:
			var z := 92.0
			while ground.can_walk(Vector2(x, z)) and z < 199.0: z += 0.25
			print("%s x%d: walks to z %.1f, height %.2f, level %.2f" % [t, x, z, ground.height(Vector2(x, z)), ground.level])
	for p: Vector2 in [Vector2(216, 112), Vector2(212, 114), Vector2(330, 98), Vector2(326, 96), Vector2(332, 92), Vector2(226, 138)]:
		print(p, " h ", ground.height(p), " house ", ground.house_at(p, 1.6), " walk ", ground.can_walk(p))
	get_tree().quit()
