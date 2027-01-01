extends "res://scratch/swamp_wood/check.gd"
## A real fight in the wood, opened by a touch, for a picture (`-- --pics=<dir>`, under xvfb).


func _run() -> void:
	wood.quick = false
	for big in [false, true]:
		var c: LampCarrier = wood.carriers.filter(func(o: LampCarrier) -> bool: return o.big == big)[0]
		await _stand(c.at + Vector2(1.0, 0), Vector2(1, 0))
		wood._touched(c)
		await get_tree().create_timer(6.0).timeout
		await _shot("fight_%s" % ("old" if big else "one"))
		break
	get_tree().quit()
