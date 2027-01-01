extends Node
## The lamp test (THE-444): PASS or FAIL lines. With `-- --pics=<dir>` under xvfb, pictures as well.
##   godot --headless --fixed-fps 60 --path . res://scratch/lamp_wood/check.tscn

var _bad := 0
var wild: Node3D
var lamps: LampClearing
var _dir := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			_dir = a.trim_prefix("--pics=")
	wild = (load("res://scenes/grey/wilds.tscn") as PackedScene).instantiate()
	add_child(wild)
	while not wild.has_node("LampClearing"):
		await get_tree().process_frame
	lamps = wild.get_node("LampClearing")
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	if not good:
		_bad += 1
	print("%s  %s" % ["PASS" if good else "FAIL", what])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		if i % 10 == 0:
			wild.lay_round(Vector2(wild.pip.position.x, wild.pip.position.z), 4)


func _stand(off: Vector2, facing: Vector2) -> void:
	var p := LampClearing.AT + off
	wild.place_pip(Vector3(p.x, wild.ground.height(p), p.y), atan2(facing.x, facing.y))
	await _frames(3)


func _where() -> Array:
	return lamps.carriers.map(func(c: Dictionary) -> Vector2: return c["at"])


func _shot(named: String) -> void:
	if _dir == "":
		return
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, named])


func _run() -> void:
	# coming in at the way in, looking north at all three
	await _stand(LampClearing.ENTRY, Vector2(0, -1))
	_ok(lamps.inside, "the clearing knows he is there (pip %s, ground %.1f)" % [wild.pip.position, wild.ground.height(LampClearing.AT)])
	var flat := LampClearing.HOMES.map(func(h: Vector2) -> float: return wild.ground.height(LampClearing.AT + h))
	_ok(flat.max() - flat.min() < 0.5, "the ground is flat: %s" % [flat])
	await _stand(Vector2(0, 4), Vector2(0, -1))
	var was := _where()
	await _frames(120)
	_ok(_where() == was, "none of them moves while he faces all three")
	await _shot("1_facing")
	_stand_facing(Vector2(0, 1))
	was = _where()
	await _frames(180)
	var moved := range(3).map(func(i: int) -> float: return (_where()[i] as Vector2).distance_to(was[i]))
	_ok(moved.min() > 1.5, "with his back turned all three creep up: %s m in 3 s" % [moved])
	await _shot("2_creeping")
	# a walk from the way in, through the gap, is not stopped by a trunk
	await _stand(LampClearing.ENTRY + Vector2(0, 7), Vector2(0, -1))
	for i in 150:
		wild.pip.walk(Vector2(0, -1), 6.9, 1.0 / 60.0)
		await get_tree().physics_frame
	_ok(wild.pip.position.z < LampClearing.AT.y + LampClearing.RADIUS - 2.0, "he can walk in by the gap: at %s" % wild.pip.position)
	# one close behind, and a fart
	lamps.reset()
	await _stand(Vector2(0, 0), Vector2(0, -1))
	lamps.carriers[0]["at"] = LampClearing.AT + Vector2(0.1, 1.6)
	lamps.carriers[1]["at"] = LampClearing.AT + Vector2(0.0, -6.0)
	await _frames(2)
	await _shot("3_behind")
	lamps.let_fart(1.0)
	await _shot("4_fart")
	await _frames(90)
	_ok(lamps.carriers[0]["done"] and not lamps.carriers[1]["done"], "a fart cleans the one behind and not the one in front")
	await _shot("5_cleaned")
	# one in front is out of its reach
	lamps.reset()
	lamps.carriers[0]["at"] = LampClearing.AT + Vector2(0.0, -1.4)
	await lamps.let_fart(1.0)
	_ok(not lamps.carriers[0]["done"], "it does nothing to one in front")
	# all three
	lamps.reset()
	for i in 3:
		lamps.carriers[i]["at"] = LampClearing.AT + Vector2(0.4 * (i - 1), 1.5)
	await lamps.let_fart(1.0)
	_ok(lamps.carriers.all(func(c: Dictionary) -> bool: return c["done"]), "three at once, all cleaned")
	# touched
	lamps.reset()
	await _stand(Vector2(0, 0), Vector2(0, -1))
	lamps.carriers[0]["at"] = LampClearing.AT + Vector2(0.0, 1.0)
	await _frames(40)
	_ok(lamps.caught == 1, "a touch is noticed")
	await _shot("6_black")
	await _frames(140)
	var back := Vector2(wild.pip.position.x, wild.pip.position.z)
	_ok(back.distance_to(LampClearing.AT + LampClearing.ENTRY) < 0.5 and _where()[0] == LampClearing.AT + LampClearing.HOMES[0], "he is back at the way in and they are back at theirs: %s" % back)
	print("PASS all" if _bad == 0 else "FAIL %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)


func _stand_facing(way: Vector2) -> void:
	wild.pip.look.rotation.y = atan2(way.x, way.y)
