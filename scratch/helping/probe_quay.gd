extends "res://scripts/towns/quay.gd"
## Which way the houses lean, and what is free (scratch).
func _check(_only := "") -> void:
	await _settle()
	for node in _tipsy:
		var p: Vector3 = node.get_meta("plumb")
		var up := node.basis.y
		print("%s %s at (%.1f, %.1f) turn %.2f tips towards (%.2f, %.2f) front (%.2f, %.2f)" % [node.get_meta("model"), "", node.position.x, node.position.z, p.y, up.x, up.z, sin(p.y), cos(p.y)])
	for p: Vector2 in [Vector2(262, 100), Vector2(268, 106), Vector2(258, 96), Vector2(252, 100), Vector2(178, 164), Vector2(170, 152), Vector2(112, 182), Vector2(66, 184), Vector2(50, 150), Vector2(130, 112), Vector2(276, 150), Vector2(262, 112)]:
		print(p, " h %.2f house %d walk %s soft %s space %s" % [ground.height(p), ground.house_at(p, 1.8), ground.can_walk(p), ground.soft(p), ground.space_at(p)])
	get_tree().quit()
