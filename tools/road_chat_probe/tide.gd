extends Node
## Pip and Firefly in Tidesend itself (scripts/towns/tide_chat.gd): stands him all over one place and says which of its chats could come up there, and
## which never could. Then one is left to play.
##   godot --headless --path . res://tools/road_chat_probe/tide.tscn -- --in=reach              PASS or FAIL
##   xvfb-run -a godot --fixed-fps 60 --path . res://tools/road_chat_probe/tide.tscn -- --in=reach --pics=<dir>   and two pictures of them talking

const SPOTS := 260

## A conversation in each place, and the chats it sets off (lines/tide_chat/story.txt).
const STORY := {"divide": ["dv_anand", ["tev_humble"]], "strand": ["st_duchess", ["tev_nobodys"]], "quay": ["qy_peel", ["tev_knee"]]}

var _id := "reach"
var _pics := ""
var _bad := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--in="):
			_id = a.trim_prefix("--in=")
		if a.begins_with("--pics="):
			_pics = a.trim_prefix("--pics=")
	RenderingServer.render_loop_enabled = _pics == ""   # drawing is slow in the cloud: on again for the picture. Needs --fixed-fps 60
	GameState.reset()
	GameState.towns["tidesend"] = {"at": _id}
	GameState.towns["quay"] = {"heard": {"qy_arrive": 1}}   # or somebody is talking already
	GameState.towns["divide"] = {"heard": {"dv_arrive_sight": 1, "dv_arrive": 1, "dv_arrive_quarrel": 1, "dv_arrive_after": 1, "dv_tolliver": 1, "dv_tad_flypast": 1}}
	var all: Node3D = (load("res://scenes/grey/tidesend.tscn") as PackedScene).instantiate()
	add_child(all)
	all.set_physics_process(false)   # nothing next door need be built
	var town: Node3D = all.get("here")
	while not bool(town.get("built")):
		await get_tree().process_frame
	var tide := TideChat.new(all)
	all.add_child(tide)
	await _frames(3)
	if _pics != "":
		await _picture(town, tide)
		get_tree().quit()
		return
	var said := await _look_round(town, tide)
	_say(said.size() > 15, "%d chats could come up here" % said.size())
	var never := RoadChat.chats().filter(func(c: Dictionary) -> bool: return (c["at"] as Array).has(_id) and not said.has(c["id"]) or String(c["id"]).begins_with("tsd_") and _id == "strand" and not said.has(c["id"]))
	never = never.filter(func(c: Dictionary) -> bool: return (c["when"] as Array).is_empty() and (c["light"] as Array).is_empty() and not (c["near"] as Array).any(func(n: String) -> bool: return n.begins_with("tide_") or n.begins_with("song_")))
	_say(never.is_empty(), "all of its own can: not %s" % [never.map(func(c: Dictionary) -> String: return c["id"])])
	await _play(town, tide)
	await _songs(tide)
	if STORY.has(_id):
		await _news(town, tide)
	get_tree().quit(1 if _bad > 0 else 0)


func _look_round(town: Node3D, tide: TideChat) -> Dictionary:
	var ground: TownGround = town.get("ground")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var said := {}
	var names := {}
	var things := {}
	var took := PackedInt32Array()
	var spots: Array[Vector2] = []
	for i in SPOTS:
		var at := Vector2(rng.randf(), rng.randf()) * ground.size
		if not ground.ways.is_empty() and i % 5 != 0:
			var line: PackedVector2Array = ground.ways[i % ground.ways.size()]["line"]
			var k := rng.randi_range(1, line.size() - 1)
			at = line[k - 1].lerp(line[k], rng.randf())
		if ground.can_walk(at):
			spots.append(at)
	spots.append_array(_beside(town, ground))
	for at in spots:
		(town.get("pip") as Node3D).position = Vector3(at.x, ground.stand(at), at.y)
		tide._pip = town.get("pip")
		var from := Time.get_ticks_usec()
		var place := tide.place_name(town)
		var near := tide.things_near()
		took.append(Time.get_ticks_usec() - from)
		names[place] = true
		for n in near:
			things[n] = int(things.get(n, 0)) + 1
		for c in RoadChat.ready_now(place, near, tide.light_now()):
			said[c["id"]] = true
	print("  places: ", names.keys().map(func(p: String) -> String: return p.get_slice("|", 0)))
	print("  things: ", things)
	took.sort()
	print("  a look round takes %.2f ms, the slowest %.2f" % [took[took.size() / 2] / 1000.0, took[-1] / 1000.0])
	return said


## One spot he can walk to beside each kind of thing that stands here.
func _beside(town: Node3D, ground: TownGround) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var done := {}
	var stand: Array = []
	if town.get("_houses") != null:
		for n: Node in (town.get("_houses") as Node).get_children():
			if n is Node3D and n.has_meta("model"):
				var reach := TideChat.reach_of(town.get("_houses"), n)
				stand.append([TideChat.kind_of(n.get_meta("model")), Vector2(n.position.x, n.position.z), reach * 0.95])
	if town.get("growth") != null:
		var growth: WildGrowth = town.get("growth")
		for square: Vector2i in growth._stands:
			for kind: String in growth._stands[square]:
				var all: PackedFloat32Array = growth._stands[square][kind][0]
				if all.size() >= 12:
					stand.append([TideChat.grown(kind), (Vector2(square) + Vector2(0.5, 0.5)) * WildGrowth.SQUARE + Vector2(all[3], all[11]), TideChat.GROWN * 0.6])
	for s in stand:
		for turn in 16:
			var at: Vector2 = s[1] + Vector2.from_angle(turn * TAU / 16.0) * float(s[2])
			if not done.has(s[0]) and ground.can_walk(at):
				done[s[0]] = true
				out.append(at)
	return out


## The music is there to be talked about, and its rests are too.
func _songs(tide: TideChat) -> void:
	var music := Music.ensure(self)
	music.play_pool(["res://assets/music/lotis/track.json"])
	while music.track_path.get_base_dir().get_file() != "lotis":
		await get_tree().process_frame
	var on := tide.chat._hearing()
	music.resting = true
	var off := tide.chat._hearing()
	music.resting = false
	_say(on == ["music", "new_song"] and off == ["no_music"], "the music: %s, then %s" % [on, off])


## A talk he has just had gives the two of them something to say.
func _news(town: Node3D, tide: TideChat) -> void:
	var folk := TideChat.folk_of(town)
	await _wait(5.0)   # it has looked at how the story stands
	folk.quick = true
	await folk.play(STORY[_id][0])
	folk.quick = false
	town.quest.keep()   # as the end of a talk does; not while `quick`
	var t := 0.0
	while t < 60.0 and not (tide.talking() and (STORY[_id][1] as Array).has(tide.chat._chat["id"])):
		t += get_process_delta_time()
		await get_tree().process_frame
	_say(t < 60.0, "%.0f s after %s they talk about it" % [t, STORY[_id][0]])


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Left alone on a street with her, he hears a whole chat.
func _play(town: Node3D, tide: TideChat) -> void:
	var ground: TownGround = town.get("ground")
	if not ground.ways.is_empty():
		var line: PackedVector2Array = ground.ways[0]["line"]
		town.call("put_pip", line[0].lerp(line[1], 0.5) if line.size() == 2 else line[line.size() / 2])
	await _frames(20)
	tide.chat._since = 100.0
	tide.chat._quiet = 10.0
	var t := 0.0
	while not tide.talking() and t < 20.0:
		t += get_process_delta_time()
		await get_tree().process_frame
	_say(tide.talking(), "they talk, %.1f s in" % t)
	if not tide.talking():
		var folk := TideChat.folk_of(town)
		if folk != null:
			print("  somebody is talking %s: %s" % [folk.talking, folk.said])
		print("  at ease %s, she is about %s, a stranger %s" % [town.call("at_ease"), TideChat.firefly_of(town).visible, tide.someone_speaks(town)])
		return
	var id: String = tide.chat._chat["id"]
	for line in 2:
		while tide.talking() and tide.chat._line < line:
			await get_tree().process_frame
		await _frames(25)
		print("  %s: %s" % [id, tide.chat._label.text])


func _picture(town: Node3D, tide: TideChat) -> void:
	var ground: TownGround = town.get("ground")
	if not ground.ways.is_empty():
		var line: PackedVector2Array = ground.ways[0]["line"]
		town.call("put_pip", line[line.size() / 2])
	await _frames(90)
	tide.chat._since = 100.0
	tide.chat._quiet = 10.0
	while not tide.talking():
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(_pics)
	for line in 2:
		while tide.talking() and tide.chat._line < line:
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		await _frames(5)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [_pics, _id, line])
		RenderingServer.render_loop_enabled = false


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _say(good: bool, what: String) -> void:
	print("PASS  " if good else "FAIL  ", _id, ": ", what)
	_bad += 0 if good else 1
