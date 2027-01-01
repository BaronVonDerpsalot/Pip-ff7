extends "res://scripts/towns/the_divide.gd"
## The glimpse for the user's nod (THE-462): children in The Divide's nebula pool, and Pip joining in. Rough: their dance is worked out here.
##   xvfb-run ... --fixed-fps 24 scratch/nebula_divide/clip.tscn -- --out=<dir> [--night] [--from=0 --to=240] [--only=30,120]

const POOL := Vector2(162, 118)
const KIDS: Array[Dictionary] = [
	{"creature": "frog", "height": 0.8, "skin": "spawnbury", "bright": 1.1}, {"creature": "mouse_child", "height": 0.82},
	{"creature": "frog", "height": 0.68, "hue": 0.03, "rich": 1.5, "bright": 1.2}, {"creature": "tadpole", "height": 0.62}, {"creature": "frog_slim", "height": 0.9, "hue": 0.1, "rich": 1.5, "bright": 1.2}]
const HOPS: Array[float] = [4.6, 6.0]       ## when Pip jumps; they all do it after him
var _pools: NebulaPools
var _kids: Array[Dictionary] = []


func _raise() -> void:
	RenderingServer.render_loop_enabled = false   # only the frames that are kept are drawn
	await super()
	_pools = NebulaPools.new(self)
	add_child(_pools)
	_go.call_deferred()


func _arg(key: String, or_else := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.trim_prefix("--%s=" % key)
	return or_else


func _go() -> void:
	var out := _arg("out", "/tmp/clip")
	DirAccess.make_dir_recursive_absolute(out)
	await _settle()
	_auto = true
	held = true
	folk.hurry()
	folk.cinematic = true
	for i in KIDS.size():
		var spot := POOL + Vector2.from_angle(i * TAU / 5.0 - 0.2) * (1.9 + 0.3 * (i % 2))
		var n := folk.person("splasher_%d" % i, KIDS[i], [{"at": Vector3(spot.x, ground.height(spot), spot.y), "turn": atan2(POOL.x - spot.x, POOL.y - spot.y), "clip": "cheer" if i % 2 else "dance_arms"}])
		_kids.append({"n": n, "spot": spot, "hop": 9.0, "next": 0.3 + i * 0.37})
	if OS.get_cmdline_user_args().has("--night"):
		TownDusk.of(self).turn("night")
	for i in 30:
		await get_tree().process_frame
	set_process(false)
	set_physics_process(false)
	for c: CanvasLayer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if c.layer >= 0:
			c.visible = false
	folk._line.visible = false
	var only := _arg("only").split(",", false)
	var from := int(_arg("from", "0"))
	var to := int(_arg("to", "264"))
	var path: Array[Vector2] = [Vector2(154.5, 123.5), Vector2(161.9, 117.9), Vector2(167.0, 122.5), Vector2(171.0, 124.5)]
	var at := path[0]
	var hop := 9.0
	const DT := 1.0 / 24.0
	for f in to + 1:
		var t := f * DT
		# him: in, two hops with them, and out the far side
		var goal := path[1] if t < 7.4 else path[2] if at.distance_to(path[2]) > 0.3 and at.distance_to(path[3]) > 4.0 else path[3]
		var deep := ground.nebula_at(at)
		var speed := 0.0
		if at.distance_to(goal) > 0.12 and t > 0.8:
			speed = 2.4 if deep > 0.1 else 5.0
			var way := (goal - at).normalized()
			at += way * speed * DT
			pip.look.rotation.y = lerp_angle(pip.look.rotation.y, atan2(way.x, way.y), 0.4)
		elif t > 3.0:
			pip.look.rotation.y = lerp_angle(pip.look.rotation.y, 0.7, 0.15)
		for h in HOPS:
			if absf(t - h) < DT * 0.5:
				hop = 0.0
				for i in _kids.size():
					_kids[i]["next"] = t + 0.28 * (i + 1)
		hop += DT
		pip.position = Vector3(at.x, ground.stand(at) + _up(hop, 0.55), at.y)
		if hop >= 0.5 and hop - DT < 0.5:
			_pools.splash(at, 1.6)
		var gait: Array = PipLoops.gait(speed / KartPip.SIZE, speed > 4.0) if speed > 0.0 else ["pip_idle", 1.0]
		if gait[0] != _gait:
			_gait = gait[0]
			PipLoops.play(_anim, _gait)
		_anim.speed_scale = gait[1]
		for k in _kids:
			var body := (k["n"]["body"] as Node3D)
			if t >= float(k["next"]):
				k["hop"] = 0.0
				k["next"] = t + 1.9 if t < 3.6 else 1e9 if t < 7.0 else t + 2.3
			k["hop"] += DT
			var spot: Vector2 = k["spot"]
			body.position.y = ground.height(spot) + _up(k["hop"], 0.4)
			if k["hop"] >= 0.5 and k["hop"] - DT < 0.5:
				_pools.splash(spot, 0.8)
			if t > 2.6:
				k["n"]["turn"] = lerp_angle(k["n"]["turn"], atan2(at.x - spot.x, at.y - spot.y), 0.1)
		folk.tick(DT, cam, pip.position)
		var ease_ := smoothstep(0.0, 11.0, t)
		var eye := Vector2(POOL.x + lerpf(3.4, 5.4, ease_), POOL.y + lerpf(7.0, 6.2, ease_))
		cam.position = Vector3(eye.x, ground.stand(POOL) + 2.9, eye.y)
		cam.look_at(Vector3(lerpf(POOL.x, at.x, 0.35), ground.stand(POOL) + 0.5, lerpf(POOL.y, at.y, 0.35)))
		var keep := f >= from and (only.is_empty() or only.has(str(f)))
		RenderingServer.render_loop_enabled = keep
		await get_tree().process_frame
		if keep:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%04d.png" % [out, f])
	get_tree().quit()


## How high a hop has got, `t` seconds in: half a second of it.
func _up(t: float, high: float) -> float:
	return high * 4.0 * (t / 0.5) * (1.0 - t / 0.5) if t < 0.5 else 0.0
