extends "res://scripts/towns/the_divide.gd"
## The second batch of 28 Dec notes: the toll counter leaves the way into town open, among other things.
##   godot --headless --fixed-fps 60 --path . res://scratch/divide_round2/probe.tscn
var _fails := 0


func _raise() -> void:
	await super()
	_go.call_deferred()


func _say(ok: bool, what: String) -> void:
	_fails += 0 if ok else 1
	print("PASS " if ok else "FAIL ", what)


## Walks to `to` in a straight line, as a player pushes: true if he gets within a metre and a half.
func _walk_to(to: Vector2) -> bool:
	for i in 900:
		var at := Vector2(pip.position.x, pip.position.z)
		if at.distance_to(to) < 1.5:
			return true
		await get_tree().physics_frame
		step((to - at).normalized(), 1.0 / 60.0)
	print("  stopped at ", Vector2(pip.position.x, pip.position.z), " making for ", to)
	return false


func _go() -> void:
	await _settle()
	set_physics_process(false)
	print("tolliver ", folk.who("tolliver")["pos"], " counter ", folk._counter, " way ", folk._counter_way)
	var line: PackedVector2Array = ground.way("w0")["line"]
	put_pip(line[line.size() / 2])
	var ok := true
	for i in range(line.size() / 2, line.size(), 4):
		ok = ok and await _walk_to(line[i])
	ok = ok and await _walk_to(line[-1])
	var w1: PackedVector2Array = ground.way("w1")["line"]
	ok = ok and await _walk_to(Vector2(52, 186))
	_say(ok, "down the causeway and into town")
	print("PASS all" if _fails == 0 else "FAIL %d" % _fails)
	get_tree().quit()
