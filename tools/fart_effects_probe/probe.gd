extends Node
## A fart in The Divide's grass: does the ring go down and come up, does the light bend, and is there none of either on Low?
##   godot --headless --path . res://tools/fart_effects_probe/probe.tscn
##   xvfb-run -a godot --rendering-method forward_plus --resolution 1280x720 --path . res://tools/fart_effects_probe/probe.tscn -- --out=<dir> [--size=2.2] [--yaw=<degrees>] [--tilt=<degrees>] [--dist=<m>]

var _town: Node3D
var _fails := 0


func _ok(good: bool, what: String) -> void:
	_fails += 0 if good else 1
	print("%s  %s" % ["PASS" if good else "FAIL", what])


func _arg(name_: String, other: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name_):
			return a.get_slice("=", 1)
	return other


## The middle of the thickest grass within reach of where he starts.
func _meadow(grass: TownGrass) -> Vector2:
	var best := Vector2.ZERO
	var most := -1
	for i in range(0, grass.roots.size(), 97):
		var at := Vector2(grass.roots[i].x, grass.roots[i].z)
		var n := 0
		for k in range(0, grass.roots.size(), 11):
			n += int(at.distance_squared_to(Vector2(grass.roots[k].x, grass.roots[k].z)) < 64.0)
		if n > most:
			most = n
			best = at
	return best


func _ready() -> void:
	var out := _arg("out", "")
	get_viewport().disable_3d = out != ""   # drawn only for a picture; the cloud's own small viewports go on
	var size := float(_arg("size", "1"))
	GameState.towns["divide"] = {"heard": {"dv_arrive": 1}}
	_town = (load("res://scenes/grey/the_divide.tscn") as PackedScene).instantiate()
	add_child(_town)
	while _town.get("grass") == null or _town.get("folk") == null or not (_town.get("folk") as TownFolk).settled:
		await get_tree().process_frame
	for i in 20:
		await get_tree().process_frame
	var tier := Quality.tier
	Quality.tier = Quality.Tier.MAX
	var grass: TownGrass = _town.grass
	grass.remember = true
	grass.set_density(Quality.grass())
	var start := Vector2(_town.pip.position.x, _town.pip.position.z)
	grass.tick(start, 30000000)
	var at := _meadow(grass)
	print("meadow %s, %d tufts" % [at, grass.roots.size()])
	_town.put_pip(at)
	grass.tick(at, 30000000)
	_town.set_process(false)
	_town.set_physics_process(false)
	(_town.get("folk") as Node).set_process(false)
	_town.set("_yaw", deg_to_rad(float(_arg("yaw", "20"))))
	_town.set("_pitch", deg_to_rad(float(_arg("tilt", "26"))))
	_town.set("_dist", float(_arg("dist", "9")))
	_town.call("_follow", 1.0, true)
	var folk: TownFolk = _town.folk
	var cloud: FluidFartCloud = folk.get("_cloud")
	var ripple: FartRipple = cloud.get("_ripple")
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
		await _snap(out, "before")
	_ok(not ripple.visible, "the ripple is hidden until one goes off")
	folk.puff(size)
	_ok(ripple.playing() and grass.blasts.size() == 1, "one fart: the light bends and the grass hears of it")
	var t := 0.0
	for want: float in [0.1, 0.25, 0.5, 1.0, 1.6, 2.6, 3.6, 4.6, 5.4, 7.0].filter(func(w: float) -> bool: return w <= float(_arg("until", "7"))):
		while t < want:
			t += get_process_delta_time()
			grass.tick(at)
			await get_tree().process_frame
		if out != "":
			await _snap(out, "t%03d" % int(want * 100.0))
	while t < TownGrass.FART_OVER_S + 0.5:
		t += get_process_delta_time()
		await get_tree().process_frame
	grass.tick(at)
	_ok(not ripple.playing() and not ripple.visible, "the light is straight again after %.1f s" % FartRipple.LIFE)
	_ok(grass.blasts.is_empty(), "and the grass is up")
	Quality.tier = Quality.Tier.LOW
	folk.puff()
	_ok(not ripple.playing() and grass.blasts.is_empty(), "neither on Low")
	Quality.tier = tier
	print("FART EFFECTS %s" % ("PASS" if _fails == 0 else "FAIL"))
	RenderingServer.force_sync()
	get_tree().quit(1 if _fails > 0 else 0)


func _snap(out: String, name_: String) -> void:
	get_viewport().disable_3d = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().disable_3d = true
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, name_], 0.9)
