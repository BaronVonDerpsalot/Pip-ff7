extends "res://scripts/towns/strand_road.gd"
## Pictures of the trees by stretch and of some finds, with what each view costs. Run with -- --check (no foes):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-method gl_compatibility --rendering-driver opengl3 --fixed-fps 60 --path . res://scratch/strand_loot/look.tscn -- --check
const OUT := "/tmp/loot_shots"
func _at(way: String, d: float) -> Array:
	var line: PackedVector2Array = ground.way(way)["line"]
	for i in line.size() - 1:
		var l := line[i].distance_to(line[i + 1])
		if d <= l and Rect2(Vector2.ZERO, ground.size).has_point(line[i]):
			return [line[i].lerp(line[i + 1], d / l), (line[i + 1] - line[i]).normalized()]
		if Rect2(Vector2.ZERO, ground.size).has_point(line[i]):
			d -= l
	return [line[-1], Vector2.DOWN]
func _check(_only := "") -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	RenderingServer.render_loop_enabled = false
	await _settle()
	var shots: Array = []
	for s: Array in [["1_kept", "w0", 30.0], ["2_oaks", "w0", 130.0], ["3_toll", "w0", 222.0], ["4_shore", "w0", 318.0], ["5_deep", "w1", 30.0], ["6_hill", "w1", 140.0]]:
		var a := _at(s[1], s[2])
		shots.append([s[0], a[0], a[1]])
	for n: String in ["paper_boat", "bird_nest", "flower_crown", "tin_crown", "lampshade", "daisy_chain"]:
		var p: Vector2 = FINDS.filter(func(f: Array) -> bool: return f[0] == n)[0][1]
		var back := Vector2(0, 3.2) if p.y < 20 else Vector2(-3.2, 1.0)
		shots.append(["f_" + n, p + back, -back.normalized()])
	for s: Array in shots:
		put_pip(s[1])
		await _look_at(OUT, s[0], s[2])
		print("COST %s %d tris %d draws" % [s[0], Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()
