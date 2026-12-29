extends SmokeTest
## Washing gives when Pip walks into it (TownWashing): it lies over him on the side he pushes it to, swings when he is through, and settles.


func test_he_walks_through_a_sheet() -> void:
	var w := TownWashing.new()
	var heard := [0]
	w.brushed.connect(func(_at: Vector3, _how: float) -> void: heard[0] += 1)
	var c := _hang(w, 2.2, 1.6)
	var most := 0.0
	var worst := 0.0
	var steps := 0
	for i in 120:   # from -3 m to 3 m at 3 m a second, square on
		w.tick(1.0 / 60.0, Vector3(0.2, 0, -3.0 + i * 0.05))
		most = maxf(most, c["a"])
		worst = minf(worst, c["a"])
	check(most > 0.35, "it hardly moved: %.2f" % most)
	check(most < 1.36 and worst > -1.36, "it went over the rope")
	check(heard[0] >= 1 and heard[0] <= 2, "he brushed it %d times in one go" % heard[0])
	while w.moving() > 0 and steps < 1200:
		w.tick(1.0 / 60.0, Vector3(0, 0, 9))
		steps += 1
	check(steps > 30 and steps < 900, "it settled in %d frames" % steps)
	check(c["a"] == 0.0, "it doesn't hang straight again")


func test_one_hung_over_his_head_stays_still_but_a_fart_moves_it() -> void:
	var w := TownWashing.new()
	var c := _hang(w, 3.2, 1.6)
	for i in 120:
		w.tick(1.0 / 60.0, Vector3(0, 0, -3.0 + i * 0.05))
	check(w.moving() == 0 and c["a"] == 0.0, "it moved, and he never reached it")
	w.gust(Vector3(0, 0.5, -1.0))
	w.tick(1.0 / 60.0, Vector3(0, 0, -1.0))
	check(c["a"] > 0.0, "the fart blew it the wrong way, or not at all")


func test_he_can_stop_under_it() -> void:
	var w := TownWashing.new()
	var c := _hang(w, 2.2, 1.6)
	for i in 60:
		w.tick(1.0 / 60.0, Vector3(0, 0, -1.0 + minf(i * 0.05, 1.0)))
	var rest: float = c["a"]
	for i in 240:
		w.tick(1.0 / 60.0, Vector3(0, 0, 0))
	var still: float = c["a"]
	w.tick(1.0 / 60.0, Vector3(0, 0, 0))
	check(rest > 0.1 and still > 0.1 and absf(float(c["a"]) - still) < 0.01, "it doesn't lie still over him: %.2f, %.2f, %.2f" % [rest, still, c["a"]])


func test_it_never_goes_through_him() -> void:
	for up: float in [1.7, 2.2, 2.6]:
		for way: float in [1.0, -1.0]:
			var w := TownWashing.new()
			var c := _hang(w, up, 1.6)
			var z := -2.0
			var deep := 0.0
			while z < 2.5:   # on by 25 cm at a walk, then he stands there for four seconds
				for i in 270:
					if i < 30:
						z += 0.25 / 30.0
					w.tick(1.0 / 60.0, Vector3(0, 0, z * way))
					for k in 41:   # down the cloth: how far inside him is it?
						var at := Vector2(sin(c["a"]), -cos(c["a"])) * 1.6 * k / 40.0 + Vector2(-z * way, up)
						deep = maxf(deep, minf(TownWashing.ROUND - absf(at.x), TownWashing.TALL - at.y))
			check(deep < 0.06, "%.2f m of cloth inside him, hung at %.1f, going %.0f" % [deep, up, way])


func test_the_wind_leaves_it_alone_while_it_lies_on_him() -> void:
	var w := TownWashing.new()
	var c := _hang(w, 2.2, 1.6)
	for i in 120:
		w.tick(1.0 / 60.0, Vector3(0, 0, -1.0 + minf(i * 0.05, 1.0)))
	check(c["lain"] == 1.0, "a gust can still blow it through him")
	for i in 900:
		w.tick(1.0 / 60.0, Vector3(0, 0, 9))
	check(w.moving() == 0 and c["lain"] == 0.0, "the wind never came back")


## One sheet 2 m wide across the x axis, its rope `up` metres over the ground.
func _hang(w: TownWashing, up: float, long: float) -> Dictionary:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.instance_count = 1
	var buffer := PackedFloat32Array([2, 0, 0, 0, 0, long, 0, up, 0, 0, 1, 0, 1, 1, 1, 1, 0, 0.5, 1, 0])
	mm.buffer = buffer
	w.add(mm, buffer)
	return w.lines[0]["cards"][0]
