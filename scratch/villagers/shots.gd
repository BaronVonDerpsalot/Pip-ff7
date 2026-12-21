extends "res://scripts/lantern_market_3d.gd"
## Scratch (THE-229): runs the villagers' day for a while with Pip in a square, then shoots the busiest line, a group,
## and each shop window. godot --rendering-driver vulkan --path . res://scratch/villagers/shots.tscn -- --out=/tmp/vs [--pipscale=0.26]

var _out := "/tmp/vs"


func _run_flags(args: PackedStringArray) -> void:
	for a in args:
		if a.begins_with("--out="): _out = a.substr(6)
		if a.begins_with("--pipscale="): _pip_scale_override = float(a.substr(11))
		if a == "--scaleshot": _scaleshot = true
	_go.call_deferred()


var _pip_scale_override := 0.0


var _manual := false
var _scaleshot := false


func _process(delta: float) -> void:
	if _manual:
		return
	super(delta)


## Camera by hand: `from` and `at` in world space, held for the shot.
func _vs_cam(from: Vector3, at: Vector3, fov := 40.0) -> void:
	_manual = true
	_cam.fov = fov
	_cam.position = from
	_cam.look_at(at, Vector3.UP)


func _vs_shoot(name_: String) -> void:
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name_])
	print("SHOT ", name_)


func _vs_place(at: Vector2, face: Vector2) -> void:
	_pip.position = Vector3(at.x, _ground_y(at.x, at.y), at.y)
	_pip.rotation.y = atan2(face.x, face.y)
	_cam_yaw = atan2(-face.x, -face.y)
	_cam_pitch = deg_to_rad(24.0)
	_cam.position = Vector3.ZERO
	_cam_focus = Vector3.INF


func _ready_all(timeout_s := 240.0) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < timeout_s * 1000.0:
		_update_stream()
		var all := true
		for id in _chunks:
			if _chunks[id]["state"] != "ready":
				all = false
		if all and _chunks.size() > 0:
			return
		await get_tree().process_frame


func _longest() -> Array:
	var best: Array = ["", 0]
	for k: String in _routines._queues:
		var l: int = (_routines._queues[k]["line"] as Array).size()
		if l > best[1]:
			best = [k, l]
	return best


func _go() -> void:
	await get_tree().process_frame
	_skip_story_triggers()
	DirAccess.make_dir_recursive_absolute(_out)
	await get_tree().create_timer(1.0).timeout
	if _pip_scale_override > 0.0:
		_pip.scale = Vector3.ONE * _pip_scale_override
	for c in get_children():
		if c is CanvasLayer: c.visible = false
	var sqc: Vector2 = squares["A"]["c"]
	_vs_place(sqc + Vector2(0, 6), Vector2(0, -1))
	_update_stream(true)
	await _ready_all()
	for i in 30:
		await get_tree().process_frame
	_routines._bind()
	var pipxz := Vector2(_pip.position.x, _pip.position.z)
	var qshot := false
	var gshot := false
	for i in (0 if _scaleshot else 2500):
		_routines.tick(0.1, pipxz, false)
		if not qshot and _longest()[1] >= 3:
			qshot = true
			var q: Dictionary = _routines._queues[_longest()[0]]
			var f: Vector2 = q["front"]
			var qd: Vector2 = q["dir"]
			var qk: Vector2 = f + qd * 1.8
			_vs_place(f + qd * 5.5, -qd)
			await _ready_all()
			_routines.show_markers = false
			_routines.tick(0.0, f, false)
			var qg := _ground_y(qk.x, qk.y)
			_vs_cam(Vector3(qk.x + qd.x * 7.0 + qd.y * 3.0, qg + 4.0, qk.y + qd.y * 7.0 - qd.x * 3.0), Vector3(qk.x, qg + 0.8, qk.y), 40.0)
			await _vs_shoot("queue")
			_manual = false
			print("QUEUE ", q["line"].size())
			_vs_place(sqc + Vector2(0, 6), Vector2(0, -1))
			pipxz = Vector2(_pip.position.x, _pip.position.z)
		if not gshot:
			for g: Dictionary in _routines._groups:
				if (g["members"] as Array).size() >= 4 and g["kind"] == "huddle":
					gshot = true
					var at: Vector2 = g["pos"]
					_vs_place(at + Vector2(0, 5.0), Vector2(0, -1))
					await _ready_all()
					_routines.show_markers = false
					var gg := _ground_y(at.x, at.y)
					_vs_cam(Vector3(at.x, gg + 3.6, at.y + 6.0), Vector3(at.x, gg + 0.8, at.y), 40.0)
					await _vs_shoot("group")
					_manual = false
					_vs_place(sqc + Vector2(0, 6), Vector2(0, -1))
					break
		if qshot and gshot:
			break
	_manual = true
	_routines.show_markers = false
	var cand: Array = []
	for n: Dictionary in _active_npcs:
		if _scaleshot and String(n.get("who", "")) == "villager" and n.get("node") != null and not n.get("inside", false) and n.has("slot"):
			cand.append(n)
	cand.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["pos"] as Vector3).distance_to(Vector3(sqc.x, 0, sqc.y)) < (b["pos"] as Vector3).distance_to(Vector3(sqc.x, 0, sqc.y)))
	for n: Dictionary in cand.slice(0, 1):
		if true:
			var np: Vector3 = n["pos"]
			var xz := Vector2(np.x, np.z)
			_vs_place(xz + Vector2(1.3, 0.3), Vector2(0, 1))
			(n["node"] as Node3D).rotation.y = 0.0
			_vs_cam(Vector3(np.x + 0.6, _ground_y(np.x, np.z) + 1.3, np.z + 5.2), Vector3(np.x + 0.6, _ground_y(np.x, np.z) + 0.65, np.z), 32.0)
			await _vs_shoot("scale_%s" % ("old" if _pip_scale_override > 0.25 else "new"))
			get_tree().quit()
			return
	var keepers: Array = []
	for n: Dictionary in _active_npcs:
		if String(n.get("who", "")) == "shopkeeper":
			keepers.append(n)
	print("SHOPKEEPERS ", keepers.size())
	var i := 0
	for n: Dictionary in keepers:
		var st: Vector3 = n["stand"]
		var kp: Vector3 = n["pos"]
		var out := Vector2(st.x - kp.x, st.z - kp.z).normalized()
		_vs_place(Vector2(st.x, st.z) + out * 6.0, -out)
		await _ready_all()
		for t in 80:
			_routines.tick(0.1, Vector2(st.x, st.z), false)
		var kp3 := Vector3(kp.x, kp.y + 1.3, kp.z)
		_vs_cam(kp3 + Vector3(out.x, 0.0, out.y) * 5.0 + Vector3(0, 0.6, 0), kp3, 38.0)
		await _vs_shoot("shop%d" % i)
		i += 1
		if i >= 3: break
	get_tree().quit()
