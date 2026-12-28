extends "res://scripts/towns/the_divide.gd"
## Farting at the murk from either bank frees the gate, whoever is stood by. One case a run (bank 0 or 1, then who):
##   godot --headless --fixed-fps 60 --path . res://scratch/divide_round2/murk.tscn -- 0 duchess
var _fails := 0


func _raise() -> void:
	await super()
	_go.call_deferred()


func _say(ok: bool, what: String) -> void:
	_fails += 0 if ok else 1
	print("PASS " if ok else "FAIL ", what)


func _go() -> void:
	await _settle()
	folk.quick = OS.get_cmdline_user_args().size() < 3
	folk.hurry()
	var pick := OS.get_cmdline_user_args()
	for i in [int(pick[0])]:
		var h := _hinges[i]
		for who: String in [String(pick[1])]:
			ground.freed = false
			quest.done = false
			quest.held = true
			quest.drained = true
			quest.flooded = true
			folk.talking = false
			var foot: Vector2 = h["foot"] - (h["dir"] as Vector2) * 3.0
			put_pip(foot)
			print("cousins at ", folk.who("duchess")["pos"], folk.who("archduke")["pos"], " pip ", foot)
			var n: Dictionary = folk.who("tolliver" if who == "none" else who)
			var by: Vector2 = foot - (h["dir"] as Vector2) * 1.5
			if who != "none":
				n["pos"] = Vector3(by.x, pip.position.y, by.y)
			(n["body"] as Node3D).position = n["pos"]
			n["busy"] = true
			Input.action_press("fart")
			await get_tree().physics_frame
			await get_tree().physics_frame
			Input.action_release("fart")
			for f in 9000:
				await get_tree().physics_frame
				if not folk.quick and f % 40 == 39:
					Input.action_press("interact")
					await get_tree().physics_frame
					Input.action_release("interact")
				if quest.done:
					break
			print("  heard ", folk.heard.keys(), " talking ", folk.talking)
			_say(quest.done, "bank %d with the %s stood by: bridge down" % [i, who])
			while folk.talking:
				await get_tree().physics_frame
	print("PASS all" if _fails == 0 else "FAIL %d" % _fails)
	get_tree().quit()
