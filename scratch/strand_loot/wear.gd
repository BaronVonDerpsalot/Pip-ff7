extends "res://scripts/towns/strand_road.gd"
## Pip in each thing he can find, from the front. Run with -- --check, as look.gd.
func _check(_only := "") -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/loot_wear")
	await _settle()
	put_pip(Vector2(46, 24))
	(_hint.get_parent() as CanvasLayer).visible = false
	for f: Array in FINDS:
		var item: String = f[0]
		GameState.add_item(item)
		PipWear.trying = {PipWear.place_of(item): item}
		for i in 3:
			await get_tree().physics_frame
		set_process(false)
		var front: Vector3 = pip.look.global_basis.z.normalized()
		cam.position = pip.position + front * 2.6 + Vector3.UP * 1.3 + pip.look.global_basis.x.normalized() * 0.7
		cam.look_at(pip.position + Vector3.UP * 0.75, Vector3.UP)
		await _snap("/tmp/loot_wear", item)
		set_process(true)
	get_tree().quit()
