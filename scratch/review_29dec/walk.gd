extends "res://scripts/towns/the_divide.gd"
## Walks Pip from the causeway onto the grass by Posy's cart and says where he got to.
func _raise() -> void:
	await super()
	_go.call_deferred()


func _go() -> void:
	await _settle()
	for from: Vector2 in [Vector2(27.4, 220.7), Vector2(26.0, 224.0), Vector2(29.7, 216.4)]:
		var to := from + Vector2(8.0, 4.0)
		put_pip(from)
		for i in 10:
			await get_tree().physics_frame
		for i in 240:
			var d := to - Vector2(pip.position.x, pip.position.z)
			if d.length() < 0.5:
				break
			pip.velocity = Vector3(d.normalized().x, -2.0, d.normalized().y) * Vector3(4, 1, 4)
			pip.move_and_slide()
			await get_tree().physics_frame
		print("from ", from, " wanted ", to, " got to ", Vector2(pip.position.x, pip.position.z), " y ", pip.position.y)
	get_tree().quit()
