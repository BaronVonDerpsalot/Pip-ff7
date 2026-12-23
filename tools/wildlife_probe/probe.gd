extends Node
## The small wildlife (THE-316): is it there in each place, do birds go up when Pip runs at them, what does it cost, and is it off on
## Low. Prints ok / FAIL lines, and draw calls when there's a display.
##   godot --headless --fixed-fps 30 --path . res://tools/wildlife_probe/probe.tscn -- place=marsh
##   xvfb-run -a godot --rendering-method gl_compatibility --fixed-fps 15 --resolution 960x540 --path . res://tools/wildlife_probe/probe.tscn -- place=marsh out=<dir>
## place: marsh, pool, landing, road, dusk (the road's end), town, lake, night (the town after dark).

const PLACES := {
	"marsh": "res://scenes/screens/m1_arrival_morning_01.tscn", "pool": "res://scenes/screens/m1_lilypad_pool_morning_01.tscn",
	"landing": "res://scenes/marsh_arrival_3d.tscn", "road": "res://scenes/prologue_overworld.tscn", "dusk": "res://scenes/prologue_overworld.tscn",
	"town": "res://scenes/wickwater_3d.tscn", "lake": "res://scenes/wickwater_3d.tscn", "night": "res://scenes/wickwater_3d.tscn"}

var _place := "marsh"
var _out := ""
var _failed := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("place="):
			_place = a.trim_prefix("place=")
		elif a.begins_with("out="):
			_out = a.trim_prefix("out=")
	if _out != "":
		DirAccess.make_dir_recursive_absolute(_out)
	_go.call_deferred()


func _check(good: bool, what: String) -> void:
	print("%s %s: %s" % ["ok  " if good else "FAIL", _place, what])
	_failed += 0 if good else 1


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _snap(called: String) -> int:
	if _out == "":
		return 0
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [_out, _place, called], 0.9)
	var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	RenderingServer.render_loop_enabled = false
	return draws


func _go() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null   # so the change of scene leaves the probe be
	ViewPrefs.set_marsh_3d(true, false)
	Quality.ensure()
	Quality.tier = Quality.Tier.MAX
	GameState.set_flag("lm_welcomed")
	GameState.set_flag(FireflyFollower.FLAG)
	RenderingServer.render_loop_enabled = false
	get_tree().change_scene_to_file(PLACES[_place])
	await _secs(0.5)
	var scene := get_tree().current_scene
	var town: bool = "wickwater" in scene.scene_file_path
	if town:
		scene._skip_story_triggers()
		if _place == "lake":
			_stand(scene, Vector2(394.0, -22.0))
		if _place == "night":
			scene._apply_light("night")
		var limit := 0
		while not scene.ground_cover_ready(Vector2(scene._pip.position.x, scene._pip.position.z)) and limit < 1500:
			limit += 1
			await get_tree().process_frame
	elif _place == "dusk":
		scene.dusk.settle()
		_stand(scene, Vector2(scene.road_x(-40.0), -40.0))
	await _secs(1.5)
	var life := scene.find_child("SmallWildlife", true, false) as SmallWildlife
	_check(life != null, "the wildlife is there")
	if life == null:
		get_tree().quit(1)
		return
	await _secs(6.0)
	var evening: bool = _place in ["dusk", "night"]
	_check(life._birds.visible or evening, "birds")
	_check(life._butterflies.visible != evening, "butterflies by day only")
	_check(life._fireflies.visible == evening, "fireflies after dusk only")
	if _place not in ["town", "night", "dusk"]:   # no water there
		_check(life._dragonflies.visible != evening, "dragonflies by day only")
		_check(life.rises > 0, "fish rise (%d)" % life.rises)
	var with_ := await _snap("life")
	life.visible = false
	life.process_mode = Node.PROCESS_MODE_DISABLED
	var without := await _snap("without")
	life.visible = true
	life.process_mode = Node.PROCESS_MODE_INHERIT
	if _out != "":
		print("draws %s: %d without, %d with" % [_place, without, with_])
	if _out != "" and not evening:
		await _close_ups(scene, life)
	if not evening:
		await _chase(scene, life)
	Quality.tier = Quality.Tier.LOW
	await _secs(0.2)
	_check(not life.visible, "off on Low")
	Quality.tier = Quality.Tier.MAX
	var t0 := Time.get_ticks_usec()
	for i in 200:
		life._process(1.0 / 60.0)
	print("cost %s: %.3f ms a frame here" % [_place, (Time.get_ticks_usec() - t0) / 200000.0])
	print("done %s, %d failed" % [_place, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


## One of each from near by.
func _close_ups(scene: Node, life: SmallWildlife) -> void:
	var was := get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	cam.fov = 40.0
	scene.add_child(cam)
	var at := {}
	for d in life._hover:
		if float(d["size"]) > 0.9:
			at["dragonfly"] = [d["at"], 1.5]
			life.ring((d["home"] as Vector3), 1.8, 0.75)
			life._start_leap((d["home"] as Vector3) + Vector3(0.0, 0.0, -1.0))
			await _secs(0.4)
			at["ring"] = [d["home"], 3.6]
	for f in life._flocks:
		if not (f["birds"] as Array).is_empty():
			at["bird"] = [f["birds"][0]["at"], 2.4]
	for b in life._flutter:
		if float(b["size"]) > 0.9:
			at["butterfly"] = [b["at"], 1.5]
	cam.make_current()
	get_tree().paused = true
	for id: String in at:
		cam.look_at_from_position(at[id][0] + Vector3(0.35, 0.6, 1.0) * float(at[id][1]), at[id][0])
		await _snap(id)
	get_tree().paused = false
	if was != null:
		was.make_current()
	cam.queue_free()


func _stand(scene: Node, at: Vector2) -> void:
	var y: float = scene._ground_y(at.x, at.y) if scene.has_method(&"_ground_y") else scene.ground_height(at.x, at.y)
	scene._pip.position = Vector3(at.x, y, at.y)


## Stands Pip a run away from the nearest flock on the ground and lets him come on, by saying where he is.
func _chase(_scene: Node, life: SmallWildlife) -> void:
	var flock := {}
	for tries in 60:
		for f in life._flocks:
			if int(f["state"]) == SmallWildlife.PERCHED and not (f["birds"] as Array).is_empty():
				flock = f
		if not flock.is_empty():
			break
		await _secs(0.5)
	_check(not flock.is_empty(), "a flock on the ground")
	if flock.is_empty():
		return
	var at: Vector2 = flock["at"]
	var real := life.pip_at
	var real_run := life.running
	var from := Vector2(real.call().x, real.call().z)
	var way := (from - at).normalized()
	var far := [12.0]
	life.pip_at = func() -> Vector3: return Vector3(at.x + way.x * far[0], 0.0, at.y + way.y * far[0])
	life.running = func() -> bool: return false
	far[0] = 5.0
	await _secs(0.4)
	_check(int(flock["state"]) == SmallWildlife.PERCHED, "they put up with him walking by")
	life.running = func() -> bool: return true
	await _secs(0.4)
	_check(int(flock["state"]) == SmallWildlife.AWAY, "and go up when he runs at them")
	life.pip_at = real
	life.running = real_run
	await _secs(0.35)
	await _snap("up")
