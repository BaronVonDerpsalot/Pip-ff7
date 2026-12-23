extends Node
## What asking "is something standing here?" costs in Wickwater, and whether BlockerGrid still gives the answer that looking at every
## blocker gives, while Pip walks and the villagers move (THE-314). Headless.
##   godot --headless --path . res://scratch/perf/free_cost.tscn -- --nocap --no-crash-log
const Grid := preload("res://scripts/blocker_grid.gd")
const ROUTE: Array[Vector2] = [Vector2(0, 40), Vector2(0, 110), Vector2(-42, 200), Vector2(40, 190)]


func _ready() -> void:
	var w := (load("res://scenes/wickwater_3d.tscn") as PackedScene).instantiate()
	add_child(w)
	w.set("debug_frozen", true)
	w.call("_skip_story_triggers")
	var pip: Node3D = w.get("_pip")
	pip.position = Vector3(0, 0, 40)
	await get_tree().create_timer(10.0).timeout
	var asked := 0
	var wrong := 0
	var took := 0
	var was := 0
	var blocked := 0
	var at := ROUTE[0]
	var leg := 1
	while leg < ROUTE.size():
		await get_tree().process_frame
		at = at.move_toward(ROUTE[leg], 8.0 * minf(get_process_delta_time(), 0.1))
		if at == ROUTE[leg]:
			leg += 1
		pip.position = Vector3(at.x, w.call("_ground_y", at.x, at.y), at.y)
		var all: Array = w.get("_active_blockers")
		for i in 8:
			var p := at + Vector2.from_angle(randf() * TAU) * randf() * 30.0
			var npcs: Array = w.get("_active_npcs")
			if i % 2 == 0 and not npcs.is_empty():   # half of them right by a villager
				var n: Vector3 = npcs[randi() % npcs.size()]["pos"]
				p = Vector2(n.x, n.z) + Vector2.from_angle(randf() * TAU) * randf() * 0.8
			var margin := 0.4 * int(i % 3 == 0)
			var from := p + Vector2.from_angle(randf() * TAU) * 0.1 if i % 4 == 1 else Vector2.INF
			var t0 := Time.get_ticks_usec()
			var now: bool = w.call("_blocked", p, margin, {}, from)
			var t1 := Time.get_ticks_usec()
			var then := Grid.any_at(all, p, margin, {}, from)
			was += Time.get_ticks_usec() - t1
			took += t1 - t0
			asked += 1
			wrong += int(now != then)
			blocked += int(then)
	print("FREE %d asked, %d blocked, %d answered differently; %.0f us now, %.0f us looking at all %d" % [asked, blocked, wrong, float(took) / asked, float(was) / asked, (w.get("_active_blockers") as Array).size()])
	get_tree().quit()
