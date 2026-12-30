extends "res://scripts/towns/the_divide.gd"
## Can he get from where Tad's scene leaves him to the handle in the mud? The step in the harbour bottom at z 188, tried all along, straight and slanting.
##   godot --headless --fixed-fps 60 --path . res://scratch/divide_round2/mudway.tscn
func _raise() -> void:
	await super()
	_go.call_deferred()

func _go() -> void:
	await _settle()
	set_physics_process(false)
	quest.drained = true
	set_tide("low", true)
	await _settle()
	for i in 5: await get_tree().physics_frame
	# stood on the mud first: dropped in from above he would sail over the step at a walk
	for back: bool in [false, true]:
		for slant: float in [0.0, 0.6, -0.6]:
			var row := ""
			for k in range(0, 34):
				var x := 88.0 + k
				var z := 190.0 if back else 186.4
				if ground.water_at(Vector2(x, z)) >= TownGround.WET and not ground.soft(Vector2(x, z)):
					row += "~"
					continue
				pip.put(Vector3(x, ground.height(Vector2(x, z)) + 0.05, z))
				for i in 30:
					await get_tree().physics_frame
					step(Vector2.ZERO, 1.0 / 60.0)
				for i in 700:
					if i % 6 == 0:
						await get_tree().physics_frame
					if (pip.position.z < 187.0) if back else (pip.position.z > 189.2): break
					step(Vector2(slant, -1.0 if back else 1.0), 1.0 / 60.0)
				row += "+" if ((pip.position.z < 187.2) if back else (pip.position.z > 188.9)) else "x"
			print("SEAM %s slant %.1f, x 88 to 121: %s" % ["north" if back else "south", slant, row])
	for x in [93, 97, 101, 105, 109, 113]:
		var row := ""
		for z in range(180, 196):
			row += "%6.2f" % ground.height(Vector2(x, z))
		print("SEAM ground at x %d, z 180 on: %s  level %.2f" % [x, row, ground.level])
	pip.put(Vector3(104.9, 0.2, 170.5))
	for i in 5400:
		if i % 6 == 0: await get_tree().physics_frame
		var d := DivideQuest.MUD_SPOT - Vector2(pip.position.x, pip.position.z)
		if d.length() < 2.4: break
		step(d.normalized(), 1.0/60.0)
	print("STRAIGHT from Tad's scene, 90 s: ends ", pip.position.snapped(Vector3.ONE*0.1), " %.1f m short, water %.2f" % [(DivideQuest.MUD_SPOT - Vector2(pip.position.x, pip.position.z)).length(), ground.water_at(Vector2(pip.position.x, pip.position.z))])
	get_tree().quit()
