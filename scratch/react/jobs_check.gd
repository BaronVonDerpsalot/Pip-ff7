extends "res://scripts/lantern_market_3d.gd"
## Scratch (THE-311): somebody at work is said hello to and gets on with it afterwards; somebody on a bench gets up. Also what the arms cost.
## godot --headless --fixed-fps 20 --path . res://scratch/react/jobs_check.tscn

func _run_flags(_args: PackedStringArray) -> void:
	_go.call_deferred()

func _go() -> void:
	await get_tree().process_frame
	_skip_story_triggers()
	await _wait_ready(["A"], 200.0)
	_blockers = []
	_prop_word("bench", Vector2(-6, 9), Vector2.ZERO, 30.0, 5)
	for b: Dictionary in _blockers: standing_blockers.append(b)
	_refresh_active()
	_pip.position = Vector3(2, 0, 6)
	_routines._pip_seen = Vector2(2, 6)
	_routines._bind()
	for job: String in ["count", "bench"]:
		var s: Dictionary = {}
		for o: Dictionary in _routines.states:
			NpcJobs.stop(o); _routines._leave_attraction(o); o["phase"] = "wait"; o["t"] = 999.0
			if NpcJobs.able(o) and not o["story"] and not o["inside"] and o["n"].get("sq", "") == "A": s = o
		for k in 400:
			s["pos"] = Vector2(-3, 6) + Vector2.from_angle(k * 2.4) * (0.6 * sqrt(k))
			if _routines.free_at(s["pos"]) and NpcJobs.begin(_routines, s, job, Vector2(30, 30)): break
		if not s.has("job"):
			print("  at it: NOTHING for ", job, " ", s["pos"])
			continue
		s["phase"] = "work"
		var t := 0.0
		while s["job"]["stage"] == "go" and t < 40.0:
			await get_tree().process_frame; t += 0.05
		await get_tree().create_timer(1.5).timeout
		print(job, " at it: stage ", s["job"]["stage"], " held ", s.has("held"), " seat ", s.get("seat", {}).get("k"), " y ", s["node"].position.y)
		_pip.position = Vector3(s["pos"].x + 1.5, 0, s["pos"].y)
		s["n"]["hello"] = 1
		_react.hello(s["n"])
		await get_tree().create_timer(0.7).timeout
		print("  reacting ", s["n"].has("reacting"), " down ", s.get("held", {}).has("down"), " seat ", s.has("seat"), " job ", s.has("job"), " y ", s["node"].position.y)
		t = 0.0
		while s["n"].has("reacting") and t < 20.0:
			await get_tree().process_frame; t += 0.05
		await get_tree().create_timer(0.5).timeout
		print("  after ", t, " s: phase ", s["phase"], " held ", s.has("held"), " down ", s.get("held", {}).has("down"), " job ", s.has("job"), " free ", _routines.free_at(s["pos"]))
		if s.has("pose"):
			var t0 := Time.get_ticks_usec()
			for i in 500: (s["pose"] as NpcPose)._process_modification()
			print("  arms cost us ", (Time.get_ticks_usec() - t0) / 500.0)
	get_tree().quit()
