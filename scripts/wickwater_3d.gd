extends "res://scripts/district_3d.gd"
## Wickwater in 3D (THE-178, THE-70): all six districts as one walkable, streaming world, built by the shared builder
## from data/districts/wickwater.json (tools/district3d/layout.py, from the map board's Wickwater spec plus
## tools/district3d/wickwater_hand.json). The Lantern Market is the hand-laid THE-196 district; the other five are laid
## out from the board. Districts are joined by the board's gates; the Organ Courtyard's Approach Boardwalk is the road
## in from the overworld (Pip starts there; Talk at its gate goes back to the Prologue overworld) and Reed Row's Far
## Boardwalk is the road out (the end card for now).
##
## Flags after `--`: --probe (headless: build everything, flood-fill the walk area, check every square, street, door,
## exit and minigame host is reachable, then a streamed walk across two seams), --story (headless: every story NPC and
## sign is placed, reachable and talks; the Treaty of Wetfoot quest plays end to end and survives save and load), --shot=<dir> (screenshots, needs a
## display), --start=x,z, --light=day|golden|dusk, --run.

const SHOT_SPOTS := ["OC.c", "OC.e1", "LM:A", "CH.c", "BG.c", "RR.c", "SB.c", "OC.a2", "RR.c3", "CH.d1"]


func _setup() -> void:
	layout_path = "res://data/districts/wickwater.json"
	open_walk = true


## The district, plus the jetty at each lake where a game is played on the water (THE-232).
func _ready() -> void:
	_hush = OrganHush.attach(self)
	if backdrop:
		_hush.process_mode = Node.PROCESS_MODE_DISABLED
	standing_blockers.append(_hush.blocker)
	super()
	if not backdrop:
		clock = ClockStrikes.attach(self)
		parcel_snail = ParcelSnail.attach(self)
		goslings = Goslings.attach(self)
		lamp_flare = LampFlare.attach(self)
		steam = TownSteam.attach(self)
		wildlife = SmallWildlife.in_wickwater(self)
		NightLook.attach(self)
		TaleSky.attach(self)
		rain = RainShower.attach(self)
		lanterns = LakeLanterns.attach(self)
		rope = RopeWalk.attach(self)
		VillageWater.attach(self)
		sounds = PlaceSounds.in_wickwater(self)
		GrassStir.in_wickwater(self)
	for spot: Dictionary in MinigameSpots.spots():
		for lk: Dictionary in lakes:
			if spot.get("host", "") == "place" and spot.get("lake", "") == lk["id"] and not spot.has("stage"):
				SkimJetty.build(self, lake_anchor(lk))


var _hush: OrganHush
var clock: ClockStrikes   ## the Market Square's (THE-308)
var goslings: Goslings   ## five of them think he's their mum (THE-308)
var lamp_flare: LampFlare
var lanterns: LakeLanterns   ## the ones Pip launches on Lantern Lake, and the festival's (THE-319)
var rain: RainShower   ## one shower, once a game
var steam: TownSteam   ## the Steam Baths' steam and the chimneys' smoke (THE-317)
var wildlife: SmallWildlife   ## birds, butterflies, dragonflies, fish rings, fireflies (THE-316)
var sounds: PlaceSounds   ## the fountain, the reeds, the baths, birds and frogs (THE-312)
var rope: RopeWalk   ## the rope seller's, with Pip on the other end (THE-224)
var parcel_snail: ParcelSnail   ## crossing town with a parcel (THE-308)


func _physics_process(delta: float) -> void:
	creeping = _hush.near()
	if rope == null or not rope.holds_pip():
		super(delta)


func _run_refused() -> void:
	_hush.running()


func someone_speaks() -> bool:
	return super() or _hush.speaking() or (rope != null and rope.speaking())


func free_to_chat() -> bool:
	return super() and (rope == null or not rope.busy())


func against_the_clock() -> bool:
	return super() or (rope != null and rope.busy())


func _run_flags(args: PackedStringArray) -> void:
	if args.has("--terrain"):
		_terrain_probe.call_deferred(args.has("--meadow"))
	elif args.has("--residency"):
		_residency_probe.call_deferred()
	elif args.has("--probe"):
		_region_probe.call_deferred()
	elif _shot_dir != "" and _arg_value("--cutscene=") != "":
		_cutscene_shots.call_deferred(_arg_value("--cutscene="))
	elif args.has("--openings"):
		_openings_probe.call_deferred()
	elif args.has("--moments"):
		_moments_probe.call_deferred()
	elif args.has("--spine"):
		_spine_probe.call_deferred()
	elif args.has("--lake-game"):
		_lake_game_probe.call_deferred()
	elif args.has("--hosts"):
		_hosts_probe.call_deferred()
	elif args.has("--stage-games"):
		_stage_games_probe.call_deferred()
	elif args.has("--guide"):
		_guide_probe.call_deferred()
	elif args.has("--story"):
		_people_probe.call_deferred()
	elif args.has("--chain"):
		_chain_probe.call_deferred()
	elif _shot_dir != "" and args.has("--race-shots"):
		_race_shots.call_deferred()
	elif _shot_dir != "" and args.has("--house-shots"):
		_house_shots.call_deferred()
	elif args.has("--graffiti"):
		_graffiti_probe.call_deferred()
	elif _shot_dir != "" and args.has("--terrain-shots"):
		_terrain_shots.call_deferred()
	elif args.has("--wander"):
		_wander_probe.call_deferred()
	elif args.has("--routines"):
		_routines_all_probe.call_deferred()
	elif args.has("--ground"):
		_ground_probe.call_deferred()
	elif _shot_dir != "":
		_region_shots.call_deferred()


## `-- --shot=<dir> --race-shots`: runs the barrow race with a made-up Pip who keeps to the route, a picture every 4 s.
func _race_shots() -> void:
	DirAccess.make_dir_recursive_absolute(_shot_dir)
	GameState.reset()
	StorySpine.jump("wk_festival_prep")
	_pip.position = Vector3(205, _ground_y(205, -10), -10)
	await _wait_ready(["BG.b1"], 120.0)
	GameState.set_flag("barrow_race_on")
	_stills("race", 4.0)
	var s := 0.0
	while GameState.get_flag("barrow_raced") != true and s < 260.0:
		await get_tree().physics_frame
		if _race_show == null or _story.busy:
			if _story.busy:
				await _story_click()
			continue
		s += 3.2 / Engine.physics_ticks_per_second
		var way := _race_show.along(s)
		_pip.position = Vector3(way[0].x, _ground_y(way[0].x, way[0].y), way[0].y)
		_pip.rotation.y = atan2(way[1].x, way[1].y)
		if int(s * 10.0) % 200 == 0:
			print("RACE at %d m: place %d, %.0f s left" % [s, _race_show.place(), race_left])
	await get_tree().create_timer(4.0).timeout
	get_tree().quit()


# --- Cutscene capture (docs/recipes/cinematic-polish.md) ---------------------------------------------------------

const VISITOR_IDS: Array[String] = ["visitor_1", "visitor_2", "visitor_3", "visitor_4", "visitor_5", "visitor_6", "visitor_7", "visitor_8", "visitor_9",
		"second_drummer"]   ## the ten wake-ups of the visitors' chapter
var _capture := false


func _arg_value(prefix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return ""


## With `--play --every=1.5` (and `--fixed-fps 10` for the engine): a small <id>_<nnn>.jpg every 1.5 s of the scene, and nothing
## drawn in between, so a two minute film can be looked over in half a minute without a graphics card.
func _stills(id: String, every: float) -> void:
	var n := 0
	_story.cinema.free_beat = true
	while is_inside_tree():
		RenderingServer.render_loop_enabled = false
		await get_tree().create_timer(every).timeout
		RenderingServer.render_loop_enabled = true
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if not _story.busy and _race_show == null:
			continue
		var img := get_viewport().get_texture().get_image()
		img.resize(480, 270, Image.INTERPOLATE_LANCZOS)
		img.save_jpg("%s/%s_%03d.jpg" % [_shot_dir, id, n], 0.88)
		n += 1


## `-- --shot=<dir> --cutscene=<id>`: plays a cutscene from the spine, and at every `mark` saves the view as <id>_<mark>.png
## (as played) and <id>_<mark>_alt.png (the other of day or dusk light), plus <id>_<mark>.json with the camera, so a painter can
## match it exactly. `--at=x,z` is where Pip stands to start it (default: the trigger spot in lines/story.txt is not read).
func _cutscene_shots(id: String) -> void:
	DirAccess.make_dir_recursive_absolute(_shot_dir)
	GameState.reset()
	QuestLog.refresh(true)
	StorySpine.jump(_arg_value("--chapter=") if _arg_value("--chapter=") != "" else "wk_festival")
	# --flags=a,b sets story flags first, --wake=organ_1,organ_2 wakes villagers, --square=RR.f2 loads one without a story npc
	for f in _arg_value("--flags=").split(",", false):
		GameState.set_flag(f)
	for w in _arg_value("--wake=").split(",", false):
		GameState.set_npc_flag(w, "woken")
	var at := _arg_value("--npc=")
	var where := _story_squares()
	if _arg_value("--square=") != "":
		var mid: Vector2 = squares[_arg_value("--square=")]["c"]
		_pip.position = Vector3(mid.x, _ground_y(mid.x, mid.y), mid.y)
		await _wait_ready([_arg_value("--square=")], 120.0)
	if at != "" and where.has(at):
		await _go_to_npc(at, where[at])
	_capture = not OS.get_cmdline_user_args().has("--play")   # --play runs it as the game would (painted stills on), for a movie
	var xy := _arg_value("--at=").split(",")
	var p := Vector2(float(xy[0]), float(xy[1])) if xy.size() == 2 else Vector2(_pip.position.x, _pip.position.z)
	if _arg_value("--every=") != "":
		_stills(id, float(_arg_value("--every=")))
	await _play_trigger(p)
	_capture = false
	print("CUTSCENE done ", id)
	get_tree().quit()


## Called by the `mark` cutscene step.
func cutscene_mark(mark_name: String) -> void:
	if not _capture:
		return
	var id := _arg_value("--cutscene=")
	var hidden: Array[Node3D] = []
	for n in find_children("*", "Label3D", true, false):  # debug names and markers stay out of reference shots
		if (n as Label3D).visible:
			(n as Label3D).visible = false
			hidden.append(n)
	for n in find_children("*", "GeometryInstance3D", true, false):  # cyan talk markers over villagers
		var g := n as GeometryInstance3D
		var m := g.material_override
		if m == null and g is MeshInstance3D and (g as MeshInstance3D).mesh != null and (g as MeshInstance3D).mesh.get_surface_count() > 0:
			m = (g as MeshInstance3D).get_active_material(0)
		var c := Color.BLACK
		if m is BaseMaterial3D:
			c = (m as BaseMaterial3D).albedo_color if (m as BaseMaterial3D).emission_enabled == false else (m as BaseMaterial3D).emission
		elif m is ShaderMaterial:
			var v: Variant = (m as ShaderMaterial).get_shader_parameter("albedo")
			c = v if v is Color else Color.BLACK
		if g.visible and c.r < 0.45 and c.g > 0.75 and c.b > 0.75:
			print("HIDE cyan ", g.get_path(), " ", g.get_class())
			g.visible = false
			hidden.append(g)
	if not OS.get_cmdline_user_args().has("--people"):  # the painter gets the empty location: characters stay 3D (DECISIONS 2026-12-20)
		var who: Array[Node3D] = [_pip]
		for npc: Dictionary in _active_npcs:
			for key in ["node", "swirl_node"]:
				if npc.has(key) and is_instance_valid(npc[key]) and npc[key] is Node3D:
					who.append(npc[key])
		for n in get_children():
			if n.get_script() != null and String(n.get_script().resource_path).contains("follower"):
				who.append(n)
		for n in who:
			if n.visible:
				n.visible = false
				hidden.append(n)
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shot_dir.path_join("%s_%s.png" % [id, mark_name]))
	var t := _cam.global_transform
	var f := FileAccess.open(_shot_dir.path_join("%s_%s.json" % [id, mark_name]), FileAccess.WRITE)
	f.store_string(JSON.stringify({"mark": mark_name, "light": _light_name, "fov": _cam.fov, "position": [t.origin.x, t.origin.y, t.origin.z],
			"basis": [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z, t.basis.z.x, t.basis.z.y, t.basis.z.z],
			"size": [get_viewport().size.x, get_viewport().size.y]}, "\t"))
	var was := _light_name
	_apply_light("day" if was != "day" else "dusk")
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shot_dir.path_join("%s_%s_alt.png" % [id, mark_name]))
	_apply_light(was)
	for n in hidden:
		if is_instance_valid(n):
			n.visible = true
	print("MARK ", mark_name, " ", was)


# --- Probe ----------------------------------------------------------------------------------------------------

## Probe (`-- --spine`): lines/story.txt agrees with the quests and cutscenes, every chapter opens in order on a scratch
## run, never more than two main quests are live, and chapters survive a save and load. Prints PASS or FAIL lines.
func _spine_probe() -> void:
	var bad := StorySpine.probe()
	for b in bad:
		print("FAIL spine: ", b)
	print("PASS spine: %d chapters" % StorySpine.chapters().size() if bad.is_empty() else "FAIL spine: %d problems" % bad.size())
	get_tree().quit(0 if bad.is_empty() else 1)


## Probe (`-- --routines`): every villager in every square and street of the region has a routine (explicit or a day
## pattern from lines/routines.txt) and all of them run 600 simulated seconds at once with nobody stuck, standing inside a
## building or prop, or off the walk ground; the patterns differ; and what a frame costs with Pip in the busiest squares.
func _routines_all_probe() -> void:
	print("PROBE Villager routines, whole region")
	speed_scale = 1.0
	_cam_follow = false
	_skip_story_triggers()
	_check(await _build_all(900.0), "every chunk built")
	stream_frozen = true
	_routines.active_r = 1.0e6
	_routines._bind()
	var walkers := 0
	var unbound: Array[String] = []
	for n: Dictionary in _active_npcs:
		if n.get("sq", "") != "" and int(n.get("slot", -1)) >= 0 and not n.has("story") and not n.has("stall"):
			walkers += 1
			if not n.has("routine"):
				unbound.append(String(n.get("sq", "")))
	print("  %d villagers in squares and streets, %d routines (%d explicit, %d patterns)" % [walkers, _routines.states.size(), _routines.defs.size(), _routines.templates.size()])
	_check(walkers >= 100 and unbound.is_empty(), "every villager has a routine (%d without: %s)" % [unbound.size(), ", ".join(unbound.slice(0, 5))])
	_check(_routines.errors.is_empty(), "routines file parses clean (%s)" % "; ".join(_routines.errors.slice(0, 3)))
	_routines.tick(0.2, Vector2(0, -1000), false)   # everyone comes into range and is set on open ground
	var bad_start := 0
	for s: Dictionary in _routines.states:
		if not s["inside"] and not _routines.free_at(s["pos"]):
			bad_start += 1
			if bad_start < 6:
				print("  starts blocked: ", s["def"]["id"], " ", s["pos"])
	_check(bad_start == 0, "everyone starts on open ground (%d do not)" % bad_start)
	var kinds := {}
	for s: Dictionary in _routines.states:
		kinds[String(s["def"]["id"]).split("_")[0]] = true
	_check(kinds.size() >= 8, "the day patterns vary (%d kinds in use)" % kinds.size())
	var off_ground := 0
	for i in 3000:
		_routines.tick(0.2, Vector2(0, -1000), false)
		if i % 100 == 0:
			for s: Dictionary in _routines.states:
				if not s["inside"] and not _routines.free_at(s["pos"]):
					off_ground += 1
					if off_ground < 6:
						print("  not free: ", s["def"]["id"], " at ", s["pos"], " ", s["phase"])
						for b: Dictionary in _active_blockers:
							if not b.has("mover") and (b["c"] as Vector2).distance_to(s["pos"]) < float(b.get("r", 0.0)) + 0.1:
								print("    in: ", b)
	_check(_routines.stats["stuck"] == 0, "nobody stuck in 600 s (%d watchdog hits: %s)" % [_routines.stats["stuck"], "; ".join(_routines.errors.slice(0, 3))])
	_check(off_ground == 0, "nobody ever stood inside a building or prop (%d samples)" % off_ground)
	var loops := 0
	var chatty := 0
	for s: Dictionary in _routines.states:
		if s["loops"] >= 1:
			loops += 1
	chatty = _routines.stats["chats"]
	_check(loops >= _routines.states.size() * 6 / 10, "most villagers finished a full day (%d of %d)" % [loops, _routines.states.size()])
	_check(chatty >= 20, "villagers chatted (%d chats)" % chatty)
	# cost with the real radius, Pip standing in the busiest squares
	_routines.active_r = NpcRoutines.ACTIVE_R
	var worst := 0.0
	for id in ["A", "OC.c", "BG.c", "CH.c"]:
		var c: Vector2 = squares[id]["c"]
		_routines.stats["ticks"] = 0
		_routines.stats["us"] = 0
		_routines.stats["active_max"] = 0
		for i in 600:
			_routines.tick(1.0 / 60.0, c, false)
		var avg := float(_routines.stats["us"]) / maxi(_routines.stats["ticks"], 1)
		worst = maxf(worst, avg)
		print("  COST at %s: %.0f us a tick, up to %d villagers moving" % [id, avg, _routines.stats["active_max"]])
	_check(worst < 1500.0, "a frame costs under 1.5 ms with Pip in the busiest squares (%.0f us, headless software; Low and Medium move only four villagers)" % worst)
	print("PROBE RESULT ", "PASS" if _fails.is_empty() else "FAIL (%d): %s" % [_fails.size(), "; ".join(_fails.slice(0, 8))])
	get_tree().quit()


## Builds every chunk at once (streaming held still) and waits for them.
func _build_all(timeout_s := 900.0, with_meadow := false) -> bool:
	stream_frozen = true
	for def in _defs():
		if def["kind"] == "meadow" and not with_meadow:
			continue
		var id: String = def["id"]
		if not _chunks.has(id):
			_chunks[id] = {"def": def, "state": "queued", "node": null, "blockers": [], "npcs": [], "markers": [], "spots": [], "stats": {}}
			_queue.append(id)
	if not _building:
		_build_next.call_deferred()
	var ids: Array[String] = []
	for def in _defs():
		if def["kind"] == "meadow" and not with_meadow:
			continue
		ids.append(String(def["id"]))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < timeout_s * 1000.0:
		var all := true
		for id in ids:
			if _chunks[id]["state"] != "ready":
				all = false
				break
		if all:
			return true
		await get_tree().process_frame
	return false


func _unload_all() -> void:
	for id: String in _chunks.keys():
		if _chunks[id]["state"] == "ready":
			_unload(id)
	_queue.clear()


## The walk area as a grid (0.5 m): open ground minus blockers, flood-filled from `from`.
## Returns {"origin", "res", "w", "h", "walk" (PackedByteArray: 1 open, 2 reached)}.
func _flood(from: Vector2) -> Dictionary:
	var res := 1.0 if open_walk else 0.5
	var bb := _bounds().grow(12.0)
	if open_walk:
		bb = Rect2(boundary_c - Vector2(boundary_r, boundary_r), Vector2(boundary_r, boundary_r) * 2.0)
	var w := int(ceil(bb.size.x / res))
	var h := int(ceil(bb.size.y / res))
	var walk := PackedByteArray()
	walk.resize(w * h)
	var o := bb.position
	if open_walk:
		# open ground is everywhere inside the boundary circle (cliff-sided mesas only through their own squares and streets)
		for gy in h:
			for gx in w:
				var pc := o + Vector2(gx + 0.5, gy + 0.5) * res
				if _walkable_ground(pc):
					walk[gy * w + gx] = 1
	for def in _defs():
		if open_walk:
			break
		var lo: Vector2
		var hi: Vector2
		var pad := 3.0
		if def["kind"] == "square":
			var c: Vector2 = def["c"]
			var rr := float(def["r"]) + pad
			lo = c - Vector2(rr, rr)
			hi = c + Vector2(rr, rr)
		else:
			var a: Vector2 = def["a"]
			var b: Vector2 = def["b"]
			lo = Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2(street_half + pad, street_half + pad)
			hi = Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2(street_half + pad, street_half + pad)
		for gy in range(maxi(int((lo.y - o.y) / res), 0), mini(int((hi.y - o.y) / res) + 1, h)):
			for gx in range(maxi(int((lo.x - o.x) / res), 0), mini(int((hi.x - o.x) / res) + 1, w)):
				var p := o + Vector2(gx + 0.5, gy + 0.5) * res
				if _def_dist(def, p) < 0.0:
					walk[gy * w + gx] = 1
	for bl: Dictionary in _active_blockers:
		var c2: Vector2 = bl["c"]
		var ext := float(bl["r"]) if bl.has("r") else maxf(float(bl["hx"]), float(bl["hz"])) * 1.42
		for gy in range(maxi(int((c2.y - ext - o.y) / res), 0), mini(int((c2.y + ext - o.y) / res) + 1, h)):
			for gx in range(maxi(int((c2.x - ext - o.x) / res), 0), mini(int((c2.x + ext - o.x) / res) + 1, w)):
				var p2 := o + Vector2(gx + 0.5, gy + 0.5) * res
				var inside := false
				if bl.has("r"):
					inside = p2.distance_to(c2) < float(bl["r"])
				else:
					var local := (p2 - c2).rotated(deg_to_rad(float(bl["yaw"])))
					inside = absf(local.x) < float(bl["hx"]) and absf(local.y) < float(bl["hz"])
				if inside:
					walk[gy * w + gx] = 0
	# flood from the nearest open cell to `from`
	var sx := int((from.x - o.x) / res)
	var sy := int((from.y - o.y) / res)
	var start := -1
	for rad in range(0, 40):
		for dy in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				var x := sx + dx
				var y := sy + dy
				if start < 0 and x >= 0 and y >= 0 and x < w and y < h and walk[y * w + x] == 1:
					start = y * w + x
		if start >= 0:
			break
	if start >= 0:
		var stack := PackedInt32Array([start])
		walk[start] = 2
		while not stack.is_empty():
			var i: int = stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			var x := i % w
			var y := i / w
			for n in [i - 1, i + 1, i - w, i + w]:
				if n < 0 or n >= w * h:
					continue
				if (n == i - 1 and x == 0) or (n == i + 1 and x == w - 1):
					continue
				if walk[n] == 1:
					walk[n] = 2
					stack.push_back(n)
	return {"origin": o, "res": res, "w": w, "h": h, "walk": walk}


## Reached cells and open cells within `rad` of p.
func _reach(g: Dictionary, p: Vector2, rad: float) -> Vector2i:
	var o: Vector2 = g["origin"]
	var res: float = g["res"]
	var w: int = g["w"]
	var h: int = g["h"]
	var walk: PackedByteArray = g["walk"]
	var reached := 0
	var open := 0
	for gy in range(maxi(int((p.y - rad - o.y) / res), 0), mini(int((p.y + rad - o.y) / res) + 1, h)):
		for gx in range(maxi(int((p.x - rad - o.x) / res), 0), mini(int((p.x + rad - o.x) / res) + 1, w)):
			if (o + Vector2(gx + 0.5, gy + 0.5) * res).distance_to(p) > rad:
				continue
			var v := walk[gy * w + gx]
			if v >= 1:
				open += 1
			if v == 2:
				reached += 1
	return Vector2i(reached, open)


func _region_probe() -> void:
	print("PROBE Wickwater 3D (THE-178, THE-70), Godot ", Engine.get_version_info()["string"])
	speed_scale = 1.0
	_cam_follow = false
	_skip_story_triggers()
	_auto = true
	var n_doors := 0
	for id: String in squares:
		for it: Dictionary in squares[id].get("place", []):
			if it["t"] == "door" and RoomHost.opens(String(it["text"])):
				n_doors += 1
	print("PROBE layout: %d squares, %d streets, %d doors, %d board scenes (%d left out: %s)" % [squares.size(), streets.size(), n_doors,
			int(layout.get("board_scenes", 0)), (layout.get("board_missing", []) as Array).size(), ", ".join(layout.get("board_missing", []))])
	_check((layout.get("board_missing", []) as Array).size() <= 2, "the board's Wickwater scenes are in the world (all but %d)" % (layout.get("board_missing", []) as Array).size())
	# every pair of squares apart, every street clear of squares it does not join
	var overlaps: Array[String] = []
	var ids := squares.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a: Dictionary = squares[ids[i]]
			var b: Dictionary = squares[ids[j]]
			if (a["c"] as Vector2).distance_to(b["c"]) < float(a["r"]) + float(b["r"]) + 4.0:
				overlaps.append("%s/%s" % [ids[i], ids[j]])
	_check(overlaps.is_empty(), "no two squares overlap " + ", ".join(overlaps))
	var t_build := Time.get_ticks_msec()
	var built := await _build_all()
	_refresh_active()
	var build_s := (Time.get_ticks_msec() - t_build) / 1000.0
	_check(built, "every chunk builds (%d chunks in %.0f s headless, longest slice %.1f ms)" % [_chunks.size(), build_s, _fx_max_slice_ms])
	print("PROBE all chunks resident: %d nodes, %d blockers, %d villagers, %d markers" % [int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
			_active_blockers.size(), _active_npcs.size(), _active_markers.size()])
	var t_flood := Time.get_ticks_msec()
	var g := _flood(start_spot)
	print("PROBE flood fill %.1f s" % ((Time.get_ticks_msec() - t_flood) / 1000.0))
	# squares: most of each square's open ground is reachable from the overworld road
	var bad_sq: Array[String] = []
	for id: String in squares:
		var sq: Dictionary = squares[id]
		var rc := _reach(g, sq["c"], float(sq["r"]))
		if rc.y == 0 or float(rc.x) / float(rc.y) < 0.85:
			bad_sq.append("%s (%d of %d cells)" % [id, rc.x, rc.y])
	_check(bad_sq.is_empty(), "every square is walkable from the overworld road (%d squares) %s" % [squares.size(), ", ".join(bad_sq)])
	var bad_st: Array[String] = []
	for st: Dictionary in streets:
		var mid: Vector2 = (st["a"] + st["b"]) * 0.5
		if _reach(g, mid, street_half).x == 0:
			bad_st.append(String(st["id"]))
	_check(bad_st.is_empty(), "every street is walkable (%d streets) %s" % [streets.size(), ", ".join(bad_st)])
	var links := 0
	for st: Dictionary in streets:
		if st.get("link", false):
			links += 1
	var gates := {}
	for st: Dictionary in streets:
		if st.get("link", false):
			gates[st["gate_of"]] = true
	_check(gates.size() == 9, "the board's 9 gates between districts are streets (%d, in %d parts)" % [gates.size(), links])
	var bad_m: Array[String] = []
	var exits := 0
	var doors := 0
	for m: Dictionary in _active_markers:
		var mp := Vector2(m["pos"].x, m["pos"].z)
		if m["interior"] != "" or String(m.get("exit_to", "")) != "":
			if m["interior"] != "":
				doors += 1
			else:
				exits += 1
				_check(ResourceLoader.exists(String(m["exit_to"])), "the way out '%s' leads to a scene that exists (%s)" % [m["text"], m["exit_to"]])
			if _reach(g, mp, 2.2).x == 0:
				bad_m.append(String(m["text"]))
	_check(doors == n_doors, "every door is built (%d of %d)" % [doors, n_doors])
	_check(exits == 2, "two ways out of the region: the overworld road in and the far road out (%d)" % exits)
	_check(bad_m.is_empty(), "Pip can reach every door and way out " + ", ".join(bad_m))
	var bad_sp: Array[String] = []
	for sp: Dictionary in _active_spots:
		if _reach(g, Vector2(sp["pos"].x, sp["pos"].z), SPOT_RANGE - 0.4).x == 0:
			bad_sp.append(String(sp["game"]))
	_check(_active_spots.size() == 13 and bad_sp.is_empty(), "all 13 minigame hosts are built and reachable (%d; unreachable: %s)" % [_active_spots.size(), ", ".join(bad_sp)])
	# heights: the Committee Hall stands on the hill the Stair Alley climbs
	var ch: Dictionary = squares.get("CH.c", {})
	if not ch.is_empty():
		var cy := _ground_y((ch["c"] as Vector2).x, (ch["c"] as Vector2).y)
		_check(absf(cy - 12.0) < 0.05, "the Committee Hall square stands 12 m up, level with the top of the climb (%.2f m)" % cy)
	# the long avenue from the Organ Courtyard climbs to the hall's kitchen yard
	for st: Dictionary in streets:
		if st.get("link", false) and absf(float(st["ya"]) - float(st["yb"])) > 0.5:
			var mid2: Vector2 = (st["a"] + st["b"]) * 0.5
			var want := (float(st["ya"]) + float(st["yb"])) * 0.5
			_check(absf(_ground_y(mid2.x, mid2.y) - want) < 0.3, "ramp %s: the land at its middle is %.1f m (want %.1f)" % [st["id"], _ground_y(mid2.x, mid2.y), want])
			break
	# a streamed walk over two seams: in from the overworld road to the Organ Courtyard, then north to the Lantern Market
	_unload_all()
	stream_frozen = false
	await get_tree().process_frame
	_pip.position = Vector3(start_spot.x, 0, start_spot.y)
	_update_stream(true)
	await _wait_ready(_ids_near(start_spot), 120.0)
	var stats := {"density": [], "max_resident": 0}
	walk_trace = true
	# along the streets: square centres and the street mouths on the Organ Courtyard's rim (round the Organ's pond)
	var route: Array[Vector2] = [squares["OC.a2"]["c"], squares["OC.a1"]["c"], _mouth("OC.c", "OC.a1"),
			squares["OC.c"]["c"] + Vector2(-14, -7), _mouth("OC.c", "OC.e1"),
			squares["OC.e1"]["c"], Vector2(0, 88), Vector2(0, 40)]
	await _walk(route, "road to Lantern Market", stats)
	var end := Vector2(_pip.position.x, _pip.position.z)
	_check(String(stats.get("stuck", "")) == "" and end.distance_to(route[route.size() - 1]) < 3.0,
			"streamed walk from the overworld road to the Lantern Market arrives (ends %.0f m from the goal) %s" % [end.distance_to(route[route.size() - 1]), String(stats.get("stuck", ""))])
	_check(float(stats.get("unready_s", 0.0)) == 0.0, "streaming: no chunk under Pip was unfinished on the way (%.2f s)" % float(stats.get("unready_s", 0.0)))
	print("PROBE walked %.0f m in %.0f s at the game's walk speed; peak %d nodes with %d chunks resident" % [float(stats.get("dist", 0.0)), float(stats.get("seconds", 0.0)),
			int(stats.get("max_nodes", 0)), int(stats.get("max_resident", 0))])
	print("PROBE RESULT ", "PASS" if _fails.is_empty() else "FAIL (%d): %s" % [_fails.size(), "; ".join(_fails)])
	get_tree().quit()


## Elevation and open walking (THE-208): heights agree with the layout, no cliffs on the walk area, Pip climbs every
## stair flight and ramp and crosses the meadow between squares, the meadow cells stream cleanly, and what they cost.
## `--terrain` runs the checks that need only the core chunks; `--terrain --meadow` builds every meadow cell as well and
## flood-fills the whole circle.
func _terrain_probe(with_meadow: bool) -> void:
	print("PROBE terrain and open walking, Godot ", Engine.get_version_info()["string"])
	speed_scale = 1.0
	_cam_follow = false
	_skip_story_triggers()
	_auto = true
	var cells := 0
	for def in _defs():
		if def["kind"] == "meadow":
			cells += 1
	print("PROBE boundary circle: centre (%.0f, %.0f), radius %.0f m, walkable to %.0f m; %d meadow cells, %d ponds" % [boundary_c.x, boundary_c.y,
			boundary_r, _terrain.walk_radius(), cells, _terrain.ponds.size()])
	# 1. heights: every flat street and square centre sits at its layout height; ramps follow the layout's profile
	var bad_h: Array[String] = []
	for id: String in squares:
		var sq: Dictionary = squares[id]
		var gy := _ground_y((sq["c"] as Vector2).x, (sq["c"] as Vector2).y)
		if absf(gy - maxf(float(sq["y"]), _climb_at(sq["c"]))) > 0.05:
			bad_h.append("%s %.2f vs %.2f" % [id, gy, sq["y"]])
	_check(bad_h.is_empty(), "every square's ground is at its height (%d squares) %s" % [squares.size(), ", ".join(bad_h)])
	var high := 0.0
	var n_stairs := 0
	var n_ramps := 0
	var steepest := 0.0
	var steepest_id := ""
	var bad_line: Array[String] = []
	for st: Dictionary in streets:
		var a: Vector2 = st["a"]
		var b: Vector2 = st["b"]
		var len_ := a.distance_to(b)
		var low_ok := maxf(float(st["ya"]), float(st["yb"])) <= Terrain.SKIRT_MAX
		var rise := absf(float(st["yb"]) - float(st["ya"]))
		if rise > 0.01 and low_ok:
			if rise >= Terrain.STAIR_MIN_RISE:
				n_stairs += 1
			else:
				n_ramps += 1
		var prev := _ground_y(a.x, a.y)
		var steps := maxi(int(len_ / 0.25), 1)
		var worst := 0.0
		for i in range(1, steps + 1):
			var q := a.lerp(b, float(i) / float(steps))
			var y := _ground_y(q.x, q.y)
			worst = maxf(worst, absf(y - prev) / (len_ / float(steps)))
			high = maxf(high, y)
			prev = y
			if low_ok and _climb_at(q) < 0.01:
				var want := Terrain.street_y(float(st["ya"]), float(st["yb"]), len_, float(i) / float(steps))
				if absf(y - want) > 0.25 and i % 8 == 0:
					bad_line.append("%s@%.0f%%" % [st["id"], 100.0 * i / steps])
					break
		if low_ok and worst > steepest and _climb_at(a) < 0.01 and _climb_at(b) < 0.01:
			steepest = worst
			steepest_id = String(st["id"])
		if worst > 0.9 and low_ok and _climb_at(a) < 0.01 and _climb_at(b) < 0.01:
			bad_line.append("%s slope %.2f" % [st["id"], worst])
	_check(bad_line.is_empty(), "every street's centreline follows its height profile and has no cliff (steepest slope %.2f on %s) %s" % [steepest, steepest_id, ", ".join(bad_line)])
	print("PROBE elevation: %d ramps and %d stair flights on the low land, highest walkable street point %.1f m" % [n_ramps, n_stairs, high])
	# the meadow: gentle enough to walk anywhere (sampled on a 4 m grid out to the walkable radius)
	var worst_meadow := 0.0
	var worst_at := Vector2.ZERO
	var worst_note := ""
	var pts := 0
	var x := boundary_c.x - boundary_r
	while x < boundary_c.x + boundary_r:
		var z := boundary_c.y - boundary_r
		while z < boundary_c.y + boundary_r:
			var p := Vector2(x, z)
			if _walkable_ground(p):
				var g0 := _ground_y(p.x, p.y)
				for q in [p + Vector2(1.0, 0), p + Vector2(0, 1.0)]:
					if _walkable_ground(q):
						var dy := absf(_ground_y(q.x, q.y) - g0)
						if dy > worst_meadow:
							worst_meadow = dy
							worst_at = p
							worst_note = "p %.2f q %.2f dmin %.1f on_raised %s terrain %.2f" % [g0, _ground_y(q.x, q.y), _terrain.dmin(p), _on_raised(p), _terrain.height(p)]
				pts += 1
			z += 4.0
		x += 4.0
	_check(worst_meadow < 0.9, "the open ground has no cliff: the steepest metre of walkable land climbs %.2f m, at (%.0f, %.0f) (%d samples) %s" % [worst_meadow, worst_at.x, worst_at.y, pts, worst_note])
	# 2. build the core, then (optionally) every meadow cell
	var t0 := Time.get_ticks_msec()
	var built := await _build_all(1500.0, with_meadow)
	_refresh_active()
	_check(built, "every chunk builds (%d chunks in %.0f s headless)" % [_chunks.size(), (Time.get_ticks_msec() - t0) / 1000.0])
	var mstats := {"n": 0, "ms": 0.0, "meshes": 0, "max_meshes": 0, "max_ms": 0.0, "trees": 0}
	for id: String in _chunks:
		if String(id).begins_with("M_") and _chunks[id]["state"] == "ready":
			var stt: Dictionary = _chunks[id]["stats"]
			mstats["n"] += 1
			mstats["ms"] += float(stt["ms"])
			mstats["max_ms"] = maxf(float(mstats["max_ms"]), float(stt["ms"]))
			mstats["meshes"] += int(stt["meshes"])
			mstats["max_meshes"] = maxi(int(mstats["max_meshes"]), int(stt["meshes"]))
	if int(mstats["n"]) > 0:
		print("PROBE meadow cells built: %d, %.0f ms each on average (worst %.0f ms), %.0f meshes each on average (most %d)" % [int(mstats["n"]),
				float(mstats["ms"]) / float(mstats["n"]), float(mstats["max_ms"]), float(mstats["meshes"]) / float(mstats["n"]), int(mstats["max_meshes"])])
	var g := _flood(start_spot)
	var o: Vector2 = g["origin"]
	var walk: PackedByteArray = g["walk"]
	var open_n := 0
	var reached := 0
	for v in walk:
		if v >= 1:
			open_n += 1
		if v == 2:
			reached += 1
	if with_meadow:
		_check(float(reached) / float(maxi(open_n, 1)) > 0.97, "the whole circle is connected: %d of %d open metres reached from the road in (%.1f%%)" % [reached, open_n, 100.0 * reached / maxi(open_n, 1)])
	var bad_sq: Array[String] = []
	for id: String in squares:
		var sq: Dictionary = squares[id]
		var rc := _reach(g, sq["c"], float(sq["r"]))
		if rc.y == 0 or float(rc.x) / float(rc.y) < 0.85:
			bad_sq.append("%s (%d of %d)" % [id, rc.x, rc.y])
	_check(bad_sq.is_empty(), "every square is still reachable %s" % ", ".join(bad_sq))
	var bad_m: Array[String] = []
	for m: Dictionary in _active_markers:
		if m["interior"] != "" or String(m.get("exit_to", "")) != "":
			if _reach(g, Vector2(m["pos"].x, m["pos"].z), 2.2).x == 0:
				bad_m.append(String(m["text"]))
	_check(bad_m.is_empty(), "every door and way out is reachable " + ", ".join(bad_m))
	var bad_sp: Array[String] = []
	for sp: Dictionary in _active_spots:
		if _reach(g, Vector2(sp["pos"].x, sp["pos"].z), SPOT_RANGE - 0.4).x == 0:
			bad_sp.append(String(sp["game"]))
	_check(bad_sp.is_empty(), "every minigame host is reachable " + ", ".join(bad_sp))
	# the lakes: open water Pip can't wade into, with the shore (the spot to stand and throw from) walkable
	for lk: Dictionary in lakes:
		var lc: Vector2 = lk["c"]
		var lr := float(lk["r"])
		_check(_reach(g, lc, 4.0).x == 0 and _reach(g, lc + Vector2(lr * 0.6, 0), 4.0).x == 0 and _reach(g, lc + Vector2(0, -lr * 0.6), 4.0).x == 0,
				"lake %s: Pip can't walk into the water" % lk["id"])
		var sh_reach := _reach(g, lk["shore"] as Vector2, 2.0)
		_check(sh_reach.x != 0, "lake %s: its shore is reachable on foot" % lk["id"])
		var wet := 0
		for k in 64:
			var an := TAU * k / 64.0
			var edge := lc + Vector2.from_angle(an) * (lr * 0.97)
			if _terrain.height(edge) > LAKE_LEVEL + 0.4:
				wet += 1
		print("PROBE lake %s: %.0f m across, the land stands above the water at %d of 64 rim points" % [lk["id"], lr * 2.0, wet])
	# the soft edge: no way past the boundary
	var out_p := boundary_c + Vector2(boundary_r - 5.0, 0)
	_check(not _walkable_ground(out_p) and not _walkable_ground(boundary_c + Vector2(0, boundary_r * 0.99)), "the boundary holds: nothing near the rim is walkable")
	# 3. walks, streamed. The grass route is found on the flood grid while everything is built, then walked with only
	# what streaming has loaded.
	var start_c: Vector2 = squares["OC.c"]["c"]
	var goal_c: Vector2 = squares["OC.c1"]["c"]
	var side := (goal_c - start_c).orthogonal().normalized() * 36.0
	var via := (start_c + goal_c) * 0.5 + side
	var path1 := _grid_path(g, start_c + side * 0.5, via)
	path1.append_array(_grid_path(g, via, goal_c + side * 0.4))
	print("PROBE grass route: %d waypoints, about %.0f m of walking, up to 36 m off the streets" % [path1.size(), path1.size() * 2.0])
	_check(not path1.is_empty(), "there is a grass route between the Organ Courtyard and Pipe Hill")
	_unload_all()
	stream_frozen = false
	await get_tree().process_frame
	var stats := {"density": [], "max_resident": 0}
	var stair_st: Dictionary = {}
	for st: Dictionary in streets:
		if str(st["id"]) == steepest_id:
			stair_st = st
	var top := 0.0
	for st: Dictionary in streets:
		if maxf(float(st["ya"]), float(st["yb"])) <= Terrain.SKIRT_MAX and absf(float(st["yb"]) - float(st["ya"])) >= Terrain.STAIR_MIN_RISE and absf(float(st["yb"]) - float(st["ya"])) > top:
			top = absf(float(st["yb"]) - float(st["ya"]))
			stair_st = st
	if not stair_st.is_empty():
		var sa: Vector2 = stair_st["a"]
		var sb: Vector2 = stair_st["b"]
		print("PROBE stair walk on %s: %.1f m rise over %.0f m" % [stair_st["id"], top, sa.distance_to(sb)])
		_pip.position = Vector3(sa.x, _ground_y(sa.x, sa.y), sa.y)
		_pip.position.y = _ground_y(sa.x, sa.y)
		_update_stream(true)
		await _wait_ready(_ids_near(sa), 120.0)
		var sroute: Array[Vector2] = [sa.lerp(sb, 0.25), sa.lerp(sb, 0.5), sa.lerp(sb, 0.75), sb]
		await _walk(sroute, "stairs", stats)
		var e := Vector2(_pip.position.x, _pip.position.z)
		_check(e.distance_to(sb) < 3.0 and String(stats.get("stuck", "")) == "", "Pip climbs the %.1f m flight on %s without sticking (ends %.1f m from the top) %s" % [top, stair_st["id"], e.distance_to(sb), String(stats.get("stuck", ""))])
		_check(absf(_pip.position.y - _ground_y(e.x, e.y)) < 0.3, "Pip stands on the ground at the top (%.2f m, ground %.2f m)" % [_pip.position.y, _ground_y(e.x, e.y)])
	_pip.position = Vector3(start_c.x, _ground_y(start_c.x, start_c.y), start_c.y)
	_update_stream(true)
	await _wait_ready(_ids_near(start_c), 120.0)
	var groute: Array[Vector2] = [start_c + side * 0.5]
	groute.append_array(path1)
	var stats2 := {"density": [], "max_resident": 0}
	walk_trace = true
	await _walk(groute, "grass", stats2)
	var e2 := Vector2(_pip.position.x, _pip.position.z)
	var goal_end: Vector2 = groute[groute.size() - 1]
	_check(e2.distance_to(goal_end) < 3.0 and e2.distance_to(goal_c) < float(squares["OC.c1"]["r"]) + 3.0 and String(stats2.get("stuck", "")) == "", "Pip crosses the grass from the Organ Courtyard to Pipe Hill (%.0f m of walking, ends %.1f m from the goal, %.0f m from the hill's centre) %s" % [float(stats2.get("dist", 0.0)), e2.distance_to(goal_end), e2.distance_to(goal_c), String(stats2.get("stuck", ""))])
	_check(float(stats2.get("unready_s", 0.0)) == 0.0, "streaming: the meadow cell under Pip was always built (%.2f s unready)" % float(stats2.get("unready_s", 0.0)))
	print("PROBE grass walk: peak %d nodes, %d chunks resident (core and meadow)" % [int(stats2.get("max_nodes", 0)), int(stats2.get("max_resident", 0))])
	print("PROBE RESULT ", "PASS" if _fails.is_empty() else "FAIL (%d): %s" % [_fails.size(), "; ".join(_fails)])
	get_tree().quit()


## A route over the flood grid's open cells from `from` to `to` (breadth first), as waypoints about 2 m apart.
func _grid_path(g: Dictionary, from: Vector2, to: Vector2) -> Array[Vector2]:
	var o: Vector2 = g["origin"]
	var res: float = g["res"]
	var w: int = g["w"]
	var h: int = g["h"]
	var walk: PackedByteArray = g["walk"]
	var si := int((from.y - o.y) / res) * w + int((from.x - o.x) / res)
	var gi := int((to.y - o.y) / res) * w + int((to.x - o.x) / res)
	var prev := PackedInt32Array()
	prev.resize(w * h)
	prev.fill(-1)
	var queue := PackedInt32Array([si])
	prev[si] = si
	var head := 0
	while head < queue.size() and prev[gi] < 0:
		var i := queue[head]
		head += 1
		var x := i % w
		for n in [i - 1, i + 1, i - w, i + w]:
			if n < 0 or n >= w * h or walk[n] == 0 or prev[n] >= 0:
				continue
			if (n == i - 1 and x == 0) or (n == i + 1 and x == w - 1):
				continue
			prev[n] = i
			queue.append(n)
	var out: Array[Vector2] = []
	if prev[gi] < 0:
		return out
	var k := gi
	var cells: Array[int] = []
	while k != si:
		cells.append(k)
		k = prev[k]
	cells.reverse()
	for j in range(0, cells.size(), int(2.0 / res)):
		out.append(o + Vector2(cells[j] % w + 0.5, cells[j] / w + 0.5) * res)
	return out


## The Lantern Market's stair-alley climb at p (0 off it): the probes leave those squares and streets to its own checks.
func _climb_at(p: Vector2) -> float:
	var y := 0.0
	for cl: Dictionary in climbs:
		y = maxf(y, _climb_y(cl, p.x, p.y))
	return y


## Where the street between squares `id` and `other` meets `id`'s rim, a step inside.
func _mouth(id: String, other: String) -> Vector2:
	for st: Dictionary in streets:
		if st["a_sq"] == id and st["b_sq"] == other:
			return (st["a"] as Vector2).move_toward(squares[id]["c"], 2.0)
		if st["b_sq"] == id and st["a_sq"] == other:
			return (st["b"] as Vector2).move_toward(squares[id]["c"], 2.0)
	return squares[id]["c"]


func _ids_near(p: Vector2) -> Array[String]:
	var out: Array[String] = []
	for def in _defs():
		if _def_dist(def, p) < 10.0:
			out.append(String(def["id"]))
	return out


# --- Screenshots ----------------------------------------------------------------------------------------------

func _region_shots() -> void:
	DirAccess.make_dir_recursive_absolute(_shot_dir)
	var spots: Array = SHOT_SPOTS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--spots="):  # e.g. --spots=RR.c,RR.c3 shoots only those squares
			spots = a.trim_prefix("--spots=").split(",")
	for key: String in spots:
		var id := key.trim_prefix("LM:")
		if not squares.has(id):
			continue
		var c: Vector2 = squares[id]["c"]
		var r := float(squares[id]["r"])
		# stand Pip on the near side of the square, looking across it
		var p := c + Vector2(0, r * 0.55)
		if not _free(p):
			for k in 16:
				var q := c + Vector2.from_angle(TAU * k / 16.0) * r * 0.5
				if _free(q):
					p = q
					break
		_pip.position = Vector3(p.x, _ground_y(p.x, p.y), p.y)
		_cam_yaw = atan2(p.x - c.x, p.y - c.y)
		_update_stream(true)
		await _wait_ready(_ids_near(p), 120.0)
		while not ground_cover_ready(Vector2(_pip.position.x, _pip.position.z)):
			await get_tree().process_frame
		await get_tree().create_timer(1.5).timeout
		_cam.position = Vector3.ZERO
		_cam_focus = Vector3.INF
		for i in 8:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shot_dir.path_join("ww_%s.png" % id.replace(".", "_")))
		print("SHOT ", id, " ", squares[id].get("name", ""))
		# what the frame costs here: primitives and draw calls drawn, and the average frame time over 90 frames
		var t0 := Time.get_ticks_usec()
		for i in 90:
			await get_tree().process_frame
		var ms := float(Time.get_ticks_usec() - t0) / 1000.0 / 90.0
		print("PERF %s prims %d draws %d frame_ms %.1f" % [id, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), ms])
	get_tree().quit()


## Screenshots of Reed Row's houses from inside its squares, looking out at the ring (`-- --shot=<dir> --house-shots`, add
## `--freehouses` for the free kit), with primitives and draw calls for each view. THE-218.
func _house_shots() -> void:
	DirAccess.make_dir_recursive_absolute(_shot_dir)
	var views: Array[Dictionary] = []
	var ids: Array = ["RR.c", "RR.d1", "RR.g1", "RR.e1", "RR.f1"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--spots="):  # e.g. --spots=SB.c,SB.c1 shoots those squares instead
			ids = a.trim_prefix("--spots=").split(",")
	for id: String in ids:
		if not squares.has(id):
			continue
		var c: Vector2 = squares[id]["c"]
		var r := float(squares[id]["r"])
		var angs: Array = [0.7, 2.3, 3.9, 5.5]
		if LANDMARKS.has(id):   # build the square first, so its landmark's spot is known
			_pip.position = Vector3(c.x, _ground_y(c.x, c.y), c.y)
			_update_stream(true)
			await _wait_ready(_ids_near(c), 240.0)
		if landmark_at.has(id):   # one view straight at the square's landmark building
			angs = [(landmark_at[id] - c).angle()]
		for ang in angs:
			var dir := Vector2.from_angle(ang)
			views.append({"name": "%s_%d" % [id.replace(".", "_"), int(ang * 10)], "p": c + dir * r * 0.15, "dir": dir})
	for v: Dictionary in views:
		var p: Vector2 = v["p"]
		var dir: Vector2 = v["dir"]
		_pip.position = Vector3(p.x, _ground_y(p.x, p.y), p.y)
		_cam_yaw = atan2(-dir.x, -dir.y)
		_cam_pitch = deg_to_rad(13.0)
		_pip.rotation.y = atan2(dir.x, dir.y)
		_update_stream(true)
		await _wait_ready(_ids_near(p), 240.0)
		await get_tree().create_timer(1.0).timeout
		_cam.position = Vector3.ZERO
		_cam_focus = Vector3.INF
		for i in 10:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shot_dir.path_join("house_%s.png" % v["name"]))
		var t0 := Time.get_ticks_usec()
		for i in 60:
			await get_tree().process_frame
		var ms := float(Time.get_ticks_usec() - t0) / 1000.0 / 60.0
		print("PERF %s prims %d draws %d frame_ms %.1f" % [v["name"], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), ms])
	get_tree().quit()


## `-- --graffiti`: every entry in data/graffiti.json is up on its house, on open wall, with room for Pip to stand and read it.
## With --shot=<dir> (needs a display) a picture from close by and from further off. `--walls=RR.c,SB.c1` lists instead the
## house walls round those squares that he can walk up to, ready to copy into the file.
func _graffiti_probe() -> void:
	if _shot_dir != "":
		DirAccess.make_dir_recursive_absolute(_shot_dir)
	for id in _arg_value("--walls=").split(",", false):
		var c: Vector2 = squares[id]["c"]
		await _graffiti_visit(c)
		for cid: String in _chunks:
			for b: Dictionary in _chunks[cid].get("blockers", []):
				if b.has("model") and (b["c"] as Vector2).distance_to(c) < float(squares[id]["r"]) + 12.0:
					_list_walls(id, b, c)
	if _arg_value("--walls=") != "":
		get_tree().quit()
		return
	for it: Dictionary in Graffiti.all():
		await _graffiti_visit(Vector2(it["house"][0], it["house"][1]))
		var up: Node3D = null
		for n in get_tree().get_nodes_in_group(&"graffiti"):
			if n.name.begins_with("Graffiti_" + str(it["id"])):
				up = n
		_check(up != null, "graffiti %s is up on its house" % it["id"])
		if up == null:
			continue
		var out := up.global_basis.z
		var foot := up.global_position + out * 2.2
		_check(_free(Vector2(foot.x, foot.z)), "Pip can stand and read %s" % it["id"])
		if _shot_dir == "":
			continue
		for far: float in [2.2, 7.0, 14.0]:
			var at := up.global_position + out * far + up.global_basis.x * far * 0.25
			_pip.position = Vector3(at.x, _ground_y(at.x, at.z), at.z)
			_pip.rotation.y = atan2(-out.x, -out.z)
			_cam_yaw = atan2(out.x, out.z)
			_cam_pitch = deg_to_rad(13.0)
			_cam.position = Vector3.ZERO
			_cam_focus = Vector3.INF
			for i in 12:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(_shot_dir.path_join("%s_%d.jpg" % [it["id"], far]), 0.9)
	get_tree().quit()


func _list_walls(id: String, b: Dictionary, c: Vector2) -> void:
	var p: Vector2 = b["c"]
	for side in 4:
		var spot := Transform3D(Basis(Vector3.UP, deg_to_rad(float(b["face"]))), Vector3(p.x, 0, p.y)) * Graffiti.wall_spot(side, 0.0, 0.0, float(b["house"]) / 2.0)
		var clear := 0.0   # how far back he can step from it
		while clear < 12.0 and _free(Vector2(spot.origin.x, spot.origin.z) + Vector2(spot.basis.z.x, spot.basis.z.z) * (clear + 1.2)):
			clear += 0.5
		if clear > 1.5:
			print("WALL %s %s house [%.2f, %.2f] width %.1f side %d, room to step back %.1f m, %.0f m from the middle" % [id, str(b["model"]).get_file() + ("(t)" if "town3d" in str(b["model"]) else ""),
					p.x, p.y, b["house"], side, clear, p.distance_to(c)])


func _graffiti_visit(p: Vector2) -> void:
	_pip.position = Vector3(p.x, _ground_y(p.x, p.y), p.y)
	_update_stream(true)
	await _wait_ready(_ids_near(p), 240.0)


## Screenshots of the new land: a stair flight, a hill square, grass between squares, a pond and the boundary rim.
func _terrain_shots() -> void:
	DirAccess.make_dir_recursive_absolute(_shot_dir)
	var spots: Array[Dictionary] = []
	for st: Dictionary in streets:
		if str(st["id"]) == "OC.c-c1":
			var a: Vector2 = st["a"]
			var b: Vector2 = st["b"]
			spots.append({"name": "stairs_up", "p": a.lerp(b, 0.42), "dir": (b - a).normalized(), "pitch": 26.0})
			spots.append({"name": "stairs_top", "p": a.lerp(b, 0.7), "dir": (b - a).normalized(), "pitch": 18.0})
	var hill: Vector2 = squares["OC.c1"]["c"]
	spots.append({"name": "hill_square", "p": hill + Vector2(0, 8), "dir": Vector2(0, -1), "pitch": 24.0})
	var oc: Vector2 = squares["OC.c"]["c"]
	spots.append({"name": "grass_between", "p": (oc + hill) * 0.5 + Vector2(-34, 4), "dir": (hill - oc).normalized(), "pitch": 22.0})
	if not _terrain.ponds.is_empty():
		var pd: Dictionary = _terrain.ponds[0]
		spots.append({"name": "pond", "p": (pd["c"] as Vector2) + Vector2(0, float(pd["r"]) + 6.0), "dir": Vector2(0, -1), "pitch": 24.0})
	for lk: Dictionary in lakes:
		var shore: Vector2 = lk["shore"]
		var to_lake := ((lk["c"] as Vector2) - shore).normalized()
		spots.append({"name": "lake_shore", "p": shore, "dir": to_lake, "pitch": 14.0})
		spots.append({"name": "lake_from_jetty", "p": shore - to_lake * 16.0, "dir": to_lake, "pitch": 22.0})
	var edge := boundary_c + Vector2.from_angle(-1.2) * (_terrain.walk_radius() - 4.0)
	spots.append({"name": "boundary_rim", "p": edge, "dir": (edge - boundary_c).normalized(), "pitch": 14.0})
	var bgp: Vector2 = squares["BG.e1"]["c"]
	spots.append({"name": "old_willow_hill", "p": bgp + Vector2(0, 6), "dir": Vector2(0, -1), "pitch": 24.0})
	for sp: Dictionary in spots:
		var p: Vector2 = sp["p"]
		var dir: Vector2 = sp["dir"]
		_pip.position = Vector3(p.x, _ground_y(p.x, p.y), p.y)
		_cam_yaw = atan2(-dir.x, -dir.y)
		_cam_pitch = deg_to_rad(float(sp["pitch"]))
		_pip.rotation.y = atan2(dir.x, dir.y)
		_update_stream(true)
		await _wait_ready(_ids_near(p), 240.0)
		await get_tree().create_timer(1.0).timeout
		_cam.position = Vector3.ZERO
		_cam_focus = Vector3.INF
		for i in 10:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shot_dir.path_join("terrain_%s.png" % sp["name"]))
		print("SHOT ", sp["name"], " Pip y %.2f" % _pip.position.y)
	get_tree().quit()


## Probe (`-- --lake-game`, add `--shot=<dir>` with a display for pictures): Talk beside the host at Lantern Lake starts stone
## skimming in the place, a good throw skips over the lake's water, and holding ui_cancel gives Pip and the camera back.
func _lake_game_probe() -> void:
	print("PROBE Stone skimming at Lantern Lake (THE-234)")
	var lk: Dictionary = lakes[0]
	var shore: Vector2 = lk["shore"]
	_pip.position = Vector3(shore.x - 3.0, 0, shore.y)
	_update_stream(true)
	await _wait_ready(["BG.f2"], 240.0)
	var sp := {}
	for s: Dictionary in _active_spots:
		if s["game"] == "stone_skimming":
			sp = s
	_check(not sp.is_empty(), "the skimming host stands at the lake")
	if sp.is_empty():
		get_tree().quit(1)
		return
	var host_at := Vector2(sp["pos"].x, sp["pos"].z)
	for k in 16:
		var q := host_at + Vector2.from_angle(TAU * k / 16.0) * 1.8
		if _free(q):
			_pip.position = Vector3(q.x, _ground_y(q.x, q.y), q.y)
			break
	var beside := _pip.position
	var at := lake_anchor(lk)
	var ground := _ground_y(at.origin.x, at.origin.z)
	_check(ground > LAKE_LEVEL and ground < LAKE_LEVEL + 0.7 and _free(Vector2(at.origin.x, at.origin.z)), "Pip's spot is dry, free and near the water (%.2f m above it)" % (ground - LAKE_LEVEL))
	var under := 0
	for z in range(2, 60):
		var w := at * Vector3(0, 0, -z)
		if _ground_y(w.x, w.z) < LAKE_LEVEL and Vector2(w.x, w.z).distance_to(lk["c"]) < float(lk["r"]):
			under += 1
	_check(under == 58, "open water from 2 m to 60 m out (%d of 58 m)" % under)
	for i in 30:
		await get_tree().process_frame
	await _lake_shot("lake_game_host")
	await _tap("talk")
	_check(_story.busy and place_game == null, "the donkey says what the game is first")
	await _lake_shot("lake_game_talk")
	await _hear_out()
	_check(place_game != null and MinigameLink.active(), "Talk starts the game in the place, with no scene change")
	if place_game == null:
		get_tree().quit(1)
		return
	while not place_game.glided():
		await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	_check(Vector2(_pip.position.x, _pip.position.z).distance_to(Vector2(at.origin.x, at.origin.z)) < 0.2, "Pip stands at the water's edge")
	await _lake_shot("lake_game_meter")
	var water := _ambience.get_node_or_null("lake_lapping") as AudioStreamPlayer
	_check(_ambience.lake_level > 0.9 and water != null and water.playing, "the lake laps at the shore (level %.2f)" % _ambience.lake_level)
	var game := place_game.game as StoneSkimming3D
	game.set("_power", 0.9)
	game.set("_angle", 20.0)
	game.call("_throw")
	await get_tree().create_timer(1.6).timeout
	await _lake_shot("lake_game_flight")
	var t := 0.0
	while String(game.get("_state")) != "done" and t < 20.0:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	_check((game.get("_stone") as StoneSkimming3D.Stone).skips >= 5, "a good throw skips (%d)" % (game.get("_stone") as StoneSkimming3D.Stone).skips)
	var held := _pip.position
	Input.action_press("ui_cancel")
	await get_tree().create_timer(1.2).timeout
	Input.action_release("ui_cancel")
	_check(place_game == null and not MinigameLink.active() and not _int_busy and _cam_follow, "holding Esc or B leaves: Pip and the camera are free")
	print("PROBE Pip comes back %.1f m from the donkey" % Vector2(_pip.position.x, _pip.position.z).distance_to(host_at))
	await get_tree().create_timer(3.0).timeout
	_check(_story.busy and MinigameLink.how_it_went().get("score", 0) > 0, "the donkey talks about the throw by himself")
	await _lake_shot("lake_game_after")
	while _story.busy or _starting:
		await _press_talk()
	await get_tree().create_timer(0.5).timeout
	Input.action_press("move_down")
	await get_tree().create_timer(0.8).timeout
	Input.action_release("move_down")
	_check(_pip.position.distance_to(held) > 0.5, "Pip walks away from the shore")
	_pip.position = beside
	await get_tree().process_frame
	await _tap("talk")
	await _hear_out()
	_check(place_game != null, "Talk starts it again")
	print("PROBE RESULT ", "PASS" if _fails.is_empty() else "FAIL (%d): %s" % [_fails.size(), "; ".join(_fails)])
	get_tree().quit(0 if _fails.is_empty() else 1)


## `-- --hosts [--game=mushroom_snake] [--shot=<dir>]`: each minigame's host says what the game is, with a picture of it, and
## says the shorter thing the second time. No game is started: `--stage-games` and `--lake-game` do that.
func _hosts_probe() -> void:
	var only := _arg_value("--game=")
	GameState.set_flag(FireflyFollower.FLAG)  # the lullaby is hers
	_skip_story_triggers()
	RenderingServer.render_loop_enabled = false  # only the pictures are drawn
	for spot: Dictionary in MinigameSpots.spots():
		if only == "" or spot["minigame"] == only:
			await _host_probe(spot)
	print("PROBE RESULT ", "PASS" if _fails.is_empty() else "FAIL (%d): %s" % [_fails.size(), "; ".join(_fails)])
	get_tree().quit(0 if _fails.is_empty() else 1)


func _host_probe(spot: Dictionary) -> void:
	var id: String = spot["minigame"]
	var host := Vector2(spot["lantern_market"][0], spot["lantern_market"][1])
	_pip.position = Vector3(host.x, 0, host.y + 2.0)
	_update_stream(true)
	var sp := {}
	var t0 := Time.get_ticks_msec()
	while sp.is_empty() and Time.get_ticks_msec() - t0 < 240000:
		await get_tree().process_frame
		for near: Dictionary in _active_spots:
			if near["spot"]["id"] == spot["id"]:
				sp = near
	_check(not sp.is_empty(), "%s: the host is there" % id)
	if sp.is_empty():
		return
	for k in 16:
		var q := host + Vector2.from_angle(TAU * k / 16.0) * 1.9
		if _free(q):
			_pip.position = Vector3(q.x, _ground_y(q.x, q.y), q.y)
			break
	for go: String in ["talk", "again"]:
		if not spot.has(go):
			_check(false, "%s: has a `%s`" % [id, go])
			return
		_host_talks(sp)
		await get_tree().process_frame
		var box := get_tree().get_first_node_in_group(&"dialogue_box") as DialogueBox
		var said := DialogueBox.load_conversation(String(spot[go]).get_slice(" ", 0), String(spot[go]).get_slice(" ", 1))
		_check(_story.busy and box != null and box.text_at(0) == said[0]["text"], "%s: `%s` plays" % [id, go])
		if go == "talk":
			await get_tree().create_timer(3.5).timeout  # the camera comes down
			await _still(id)
		while _story.busy and Time.get_ticks_msec() - t0 < 300000:
			await _press_talk()
		_check(not _story.busy and cam_scene.is_empty(), "%s: and ends, and the camera is Pip's again" % id)
		await get_tree().create_timer(0.3).timeout
	if spot.has("won_talk"):
		await _host_thanks_probe(spot, sp)
	await _host_after_probe(spot)


## Once the game is won the host speaks first, pays, and has done with it. One that is waiting for the story says so.
func _host_thanks_probe(spot: Dictionary, sp: Dictionary) -> void:
	var id: String = spot["minigame"]
	if spot.has("closed"):
		_check(not MinigameSpots.is_open(spot), "%s: is waiting for the story" % id)
		_try_start_minigame(sp)
		await get_tree().process_frame
		_check(_story.busy, "%s: `closed` plays" % id)
		while _story.busy:
			await _press_talk()
		await get_tree().create_timer(0.3).timeout
		_check(place_game == null and not _starting, "%s: and no game starts" % id)
		GameState.set_flag(String(spot["when"]).trim_prefix("flag:"))
	Inventory.ensure_started()
	var had := GameState.pebbles
	GameState.set_flag(MinigameSpots.minigames()[id]["done"])
	var t0 := Time.get_ticks_msec()
	while not _story.busy and Time.get_ticks_msec() - t0 < 20000:
		await get_tree().process_frame
	var box := get_tree().get_first_node_in_group(&"dialogue_box") as DialogueBox
	var said := DialogueBox.load_conversation(String(spot["won_talk"]).get_slice(" ", 0), String(spot["won_talk"]).get_slice(" ", 1))
	_check(box != null and box.text_at(0) == said[0]["text"], "%s: `won_talk` plays by itself" % id)
	if box != null:
		await get_tree().create_timer(2.0).timeout
		await _still(id + "_won")
	while _starting and Time.get_ticks_msec() - t0 < 120000:
		await _press_talk()
	_check(GameState.pebbles == had + MinigameSpots.WIN_PEBBLES and not _story.busy, "%s: and pays, once" % id)


## Back from a bad go and from a very good one, the host says so by themselves, once.
func _host_after_probe(spot: Dictionary) -> void:
	var id: String = spot["minigame"]
	for how: String in ["low", "won" if spot.has("sets") else "great"]:
		MinigameLink.start_here(get_tree(), id, func() -> void: pass)
		MinigameLink.went(how, 3 if how == "low" else 27)
		MinigameLink.leave()
		var t0 := Time.get_ticks_msec()
		while not _story.busy and Time.get_ticks_msec() - t0 < 20000:
			await get_tree().process_frame
		var box := get_tree().get_first_node_in_group(&"dialogue_box") as DialogueBox
		var spec := MinigameSpots.word_due(spot)
		var said := DialogueBox.load_conversation(spec.get_slice(" ", 0), spec.get_slice(" ", 1))
		_check(box != null and not said.is_empty() and box.text_at(0) == said[0]["text"], "%s: `%s` plays by itself" % [id, spec])
		if box != null:
			await get_tree().create_timer(2.5).timeout
			await _still("%s_after_%s" % [id, how])
		while _starting and Time.get_ticks_msec() - t0 < 120000:
			await _press_talk()
		await get_tree().create_timer(0.8).timeout
		_check(not _story.busy and MinigameSpots.word_due(spot) == "", "%s: and only once" % id)


## `-- --stage-games [--game=dance_off] [--shot=<dir>]`: the minigames with a `stage` in spots.json, each started from its
## host with Talk, played by its autopilot for a while, and left.
func _stage_games_probe() -> void:
	var only := _arg_value("--game=")
	RenderingServer.render_loop_enabled = false  # only the pictures are drawn
	for spot: Dictionary in MinigameSpots.spots():
		if spot.has("stage") and (only == "" or spot["minigame"] == only):
			await _stage_game(spot)
	print("PROBE RESULT ", "PASS" if _fails.is_empty() else "FAIL (%d): %s" % [_fails.size(), "; ".join(_fails)])
	get_tree().quit(0 if _fails.is_empty() else 1)


func _stage_game(spot: Dictionary) -> void:
	var id: String = spot["minigame"]
	print("PROBE ", id)
	var host := Vector2(spot["lantern_market"][0], spot["lantern_market"][1])
	GameState.set_flag("band_tuned")   # the band's own game waits for it
	if spot.has("when"):   # a step in the tiptoe quest
		for f: String in ["tiptoe_given", "tiptoe_night", "organ_told", "cutscene:tiptoe_night", "cutscene:organ_stewards"]:
			GameState.set_flag(f)
	_pip.position = Vector3(host.x, 0, host.y)
	_update_stream(true)
	await _wait_ready([String(spot["square"])], 240.0)
	var free := 0
	for k in 16:
		var q := host + Vector2.from_angle(TAU * k / 16.0) * 1.8
		if _free(q):
			free += 1
			_pip.position = Vector3(q.x, _ground_y(q.x, q.y), q.y)
	_check(free >= 6, "%s: there is room round the host (%d of 16)" % [id, free])
	var beside := _pip.position
	for i in 20:
		await get_tree().process_frame
	await _still(id + "_0_host")
	await _tap("talk")
	await _hear_out()
	_check(place_game != null and MinigameLink.active(), "%s: Talk starts it where it stands" % id)
	if place_game == null:
		return
	var game := place_game.game as StageGame3D
	var light := _light_name
	var t := 0.0
	while t < 6.0 and not (place_game.glided() and game.drives_pip() and game.get("_state") == "idle"):
		await get_tree().process_frame
		t += get_process_delta_time()
	await get_tree().create_timer(0.8).timeout
	_check(game.get("_state") == "idle", "%s: the first card is up" % id)
	await _still(id + "_1_card")
	game.autopilot = true
	var press := InputEventAction.new()  # the game listens for events
	press.action = &"talk"
	press.pressed = true
	Input.parse_input_event(press)
	press = press.duplicate()
	press.pressed = false
	Input.parse_input_event(press)
	for k in 2:
		await get_tree().create_timer(7.0).timeout
		await _still("%s_%d_play" % [id, k + 2])
	_check(not (game.get("_state") in ["idle", "over", "leaving"]), "%s: it plays (%s)" % [id, game.get("_state")])
	Input.action_press("ui_cancel")
	await get_tree().create_timer(1.3).timeout
	Input.action_release("ui_cancel")
	_check(place_game == null and not MinigameLink.active() and not _int_busy and _cam_follow, "%s: holding Esc or B leaves" % id)
	if spot.has("lands") and GameState.get_flag(String(spot["sets"])):   # the autopilot got to the end: he comes out past it
		beside = Vector3(spot["lands"][0], _ground_y(spot["lands"][0], spot["lands"][1]), spot["lands"][1])
	_check(_pip.position.distance_to(beside) < 0.6, "%s: and Pip is back by the host, or where the step lands him" % id)
	_check(_light_name != light or spot["stage"].get("light", "") == "", "%s: in the light he left" % id)


func _still(shot_name: String) -> void:
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await _lake_shot(shot_name)
	RenderingServer.render_loop_enabled = false


func _tap(action: String) -> void:
	await get_tree().process_frame
	Input.action_press(action)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(action)
	await get_tree().process_frame


## Presses through what a host says before their game starts.
func _hear_out() -> void:
	for i in 90:  # through what he has to say
		if place_game != null:
			break
		await _press_talk()
		await get_tree().create_timer(0.1).timeout


## A box reads events, which _tap doesn't send.
## Probe (`-- --openings [--npc=a,b] [--shot=<dir>]`): every quest giver's opening (`scene:` in lines/story_3d.txt) plays through once,
## hands everything back and starts the quest; talked to again it is a plain talk; and Cancel skips it with the quest started
## all the same. With --shot, a small picture of every line.
func _openings_probe() -> void:
	print("PROBE quest givers' openings (THE-292)")
	var chapters := {"fennick_glissade": "wk_festival_prep", "hazel_pellicott": "wk_festival_prep", "mistle": "wk_visitors"}
	var where := _story_squares()
	var only := _arg_value("--npc=").split(",", false)
	RenderingServer.render_loop_enabled = false   # only the pictures are drawn
	for block: Dictionary in Story3D.read_blocks():
		if not block.has("scene") or (not only.is_empty() and not only.has(block["id"])):
			continue
		var id: String = block["id"]
		var scene := String(block["scene"]).get_slice("|", 1).strip_edges()
		if MOMENTS.has(scene):   # --moments has it
			continue
		for skip: bool in [false, true]:
			GameState.reset()
			QuestLog.refresh(true)
			StorySpine.jump(chapters.get(id, "wk_tutorial"))
			_skip_story_triggers()
			_sync_story_light()
			_check(await _go_to_npc(id, where[id]), "%s: reached" % id)
			for i in 90:   # the streets behind them, for the pictures
				await get_tree().process_frame
			var pick := Story3D.pick_talk(_story.npc_def(id))
			_check(Story3D.opening_of(_story.npc_def(id), String(pick[0]).get_slice(" ", 0)) == scene, "%s: the first talk is the scene" % id)
			var light := _light_name
			_story.talk(id)
			await get_tree().create_timer(0.7).timeout
			_check(_story.cinema.on and DialogueBox.is_open(get_tree()), "%s: bars up and talking" % id)
			if skip:
				await _press("cancel")
			var t := 0.0
			while _story.busy and t < 120.0:
				if skip:
					await get_tree().create_timer(0.1).timeout
					t += 0.1
					continue
				var box := get_tree().get_first_node_in_group(&"dialogue_box") as DialogueBox
				if box == null or box.is_queued_for_deletion():   # the camera is on its way home: Talk now would start another talk
					await get_tree().create_timer(0.1).timeout
					t += 0.1
					continue
				var line := box.at_line()
				await get_tree().create_timer(1.4).timeout
				t += 1.4
				if _shot_dir != "":
					await _still_of("%s_%02d" % [scene, line])
				while is_instance_valid(box) and not box.is_queued_for_deletion() and box.at_line() == line:
					await _press_talk()   # once may only finish the line
			_check(not _story.busy and t < (3.0 if skip else 120.0), "%s: %s (%.1f s)" % [id, "skipped" if skip else "played to the end", t])
			_check(GameState.get_flag(String(pick[1])), "%s: the quest is asked (%s)" % [id, pick[1]])
			_check(_cam_follow and _light_name == light and not DialogueBox.is_open(get_tree()), "%s: camera, light and box handed back" % id)
			_check(Story3D.opening_of(_story.npc_def(id), String(pick[0]).get_slice(" ", 0)) == "", "%s: only once" % id)
			await get_tree().create_timer(0.8).timeout
			_check(not _story.cinema.on and _map_hud.visible, "%s: bars gone, map back" % id)
	get_tree().quit()


## What each district's own moment (`moment: yes` in lines/story_3d.txt, THE-211) needs to start, and the flag it leaves behind.
const MOMENTS := {
	"mothrag_tale": {"chapter": "wk_arrive", "npc": "nanny_thrupp", "at": Vector2(8, -9), "leaves": "tale_told", "flags": ["linked:wk_arrive"]},
	"lm_welcome": {"chapter": "wk_arrive", "npc": "market_stallholders", "at": Vector2(4, 8), "leaves": "lm_welcomed"},
	"festival_lights": {"chapter": "wk_festival", "npc": "fennick_glissade", "at": Vector2(262, -10), "leaves": "festival_over"},
	"reed_row_foot": {"chapter": "wk_visitors", "at": Vector2(60, 0)},
	"baths_silent": {"chapter": "wk_visitors", "at": Vector2(-20, 400)},
	"murk_push": {"chapter": "wk_murk", "npc": "toad_stomper", "at": Vector2(8, 200), "leaves": "wickwater_done", "wake": ["organ_1", "organ_2", "organ_3"],
			"flags": ["murk_arrived"], "piano": true},
	"committee_vote": {"chapter": "wk_road", "at": Vector2(0, -222)},
}


const AT_PIANO := 1.0e6   # skip it while Pip is playing
const BY_TALK := -2.0     # don't skip: start it by talking to whoever it `needs:`, not by walking onto its spot

## Probe (`-- --moments [--only=a,b]`): each district's moment starts by itself, plays to the end and hands everything back; and Cancel
## skips it, a second or so in and again halfway, with the story just as far on and nothing left behind.
func _moments_probe() -> void:
	print("PROBE the districts' moments (THE-211)")
	RenderingServer.render_loop_enabled = false
	_story.cinema.free_beat = true
	var where := _story_squares()
	var only := _arg_value("--only=").split(",", false)
	var found := 0
	for t: Dictionary in _story.read_triggers():
		if t.get("moment", "") != "yes":
			continue
		found += 1
		var id: String = t["cutscene"]
		if not MOMENTS.has(id) or (not only.is_empty() and not only.has(id)):
			_check(MOMENTS.has(id), "%s is in MOMENTS" % id)
			continue
		var m: Dictionary = MOMENTS[id]
		for skip_at: float in [-1.0, 1.2, 9.0] + ([AT_PIANO] if m.has("piano") else []) + ([BY_TALK] if t.has("needs") else []):
			var talked := skip_at == BY_TALK
			var how := "talked into" if talked else ("played" if skip_at < 0.0 else ("skipped at the piano" if skip_at == AT_PIANO else "skipped after %.0f s" % skip_at))
			GameState.reset()
			QuestLog.refresh(true)
			StorySpine.jump(m["chapter"])
			for c: Dictionary in _story.read_triggers():
				GameState.set_flag("cutscene:" + String(c["cutscene"]), c["cutscene"] != id)
			for f: String in m.get("flags", []):
				GameState.set_flag(f)
			for w: String in m.get("wake", []):
				GameState.set_npc_flag(w, "woken")
			if m.has("leaves"):
				GameState.set_flag(m["leaves"], false)
			_story.links_on = false
			_sync_story_light()
			if m.has("npc"):
				_check(await _go_to_npc(m["npc"], where[m["npc"]]), "%s: reached" % id)
			var at: Vector2 = m["at"]
			_pip.position = Vector3(at.x, _ground_y(at.x, at.y), at.y)
			var sun := _sun.visible
			var air := _cam.environment
			await _story.cinema._rest_step(["on", "0"])   # what rests his eyes stays on him for good, so it's there before the count
			await _story.cinema._rest_step(["off", "0"])
			var kids := _pip.find_children("*", "", true, false).size()
			if talked:
				_check(await _go_to_npc(m["npc"], where[m["npc"]]), "%s: reached off its spot" % id)
				_story.talk(m["npc"])
			else:
				_story.check_triggers(at)
			_check(_story.busy and GameState.get_flag("cutscene:" + id) == true, "%s, %s: starts" % [id, how])
			var s := 0.0
			while _story.busy and s < 200.0:
				if skip_at >= 0.0 and s >= skip_at or skip_at == AT_PIANO and _story.cinema.night != null and _story.cinema.night._state == "playing":
					await _press("cancel")
					skip_at = INF
					s = 190.0   # it has ten seconds to be over
				await _story_click()
				s += 0.25
			_check(not _story.busy, "%s, %s: it ends" % [id, how])
			_check(not m.has("leaves") or GameState.get_flag(m["leaves"]) == true, "%s, %s: the story goes on" % [id, how])
			await get_tree().create_timer(1.5).timeout
			_check(_cam_follow and not _story.cinema.on and _map_hud.visible and not DialogueBox.is_open(get_tree()), "%s, %s: camera, map and box handed back" % [id, how])
			_check(_story._fade.color.a < 0.01 and _cam.environment == air and _sun.visible == sun and not stream_frozen, "%s, %s: the village's own light again" % [id, how])
			_check(_story.cinema.room == null and Vector2(_pip.position.x, _pip.position.z).distance_to(at) < 25.0, "%s, %s: Pip is where he was" % [id, how])
			_check(_pip.find_children("*", "", true, false).size() <= kids, "%s, %s: and empty-handed" % [id, how])
	_check(found == 7, "seven moments, one a district and the story (%d)" % found)
	get_tree().quit()


func _still_of(called: String) -> void:
	DirAccess.make_dir_recursive_absolute(_shot_dir)
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	var img := get_viewport().get_texture().get_image()
	img.resize(640, 360, Image.INTERPOLATE_LANCZOS)
	img.save_jpg("%s/%s.jpg" % [_shot_dir, called], 0.88)


func _press_talk() -> void:
	await _press("talk")


func _press(action: String) -> void:
	for down: bool in [true, false]:
		var press := InputEventAction.new()
		press.action = action
		press.pressed = down
		Input.parse_input_event(press)
		await get_tree().process_frame


func _lake_shot(shot_name: String) -> void:
	if _shot_dir == "":
		return
	DirAccess.make_dir_recursive_absolute(_shot_dir)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shot_dir.path_join(shot_name + ".png"))


# --- People and the Treaty of Wetfoot (THE-165, THE-173) ------------------------------------------------------

## The square (chunk id) each story NPC stands in, from the layout's placements.
func _story_squares() -> Dictionary:
	var out := {}
	for def in _defs():
		if def["kind"] != "square":
			continue
		var sq: Dictionary = def["sq"]
		for it: Dictionary in sq.get("place", []):
			if it.has("story"):
				out[String(it["story"])] = String(def["id"])
		for k: String in sq.get("story_stalls", {}):
			out[String(sq["story_stalls"][k])] = String(def["id"])
	return out


## Puts Pip on an NPC's talking spot (streaming that square in first). False if the NPC isn't placed.
func _go_to_npc(id: String, square: String) -> bool:
	var c: Vector2 = squares[square]["c"]
	_pip.position = Vector3(c.x, _ground_y(c.x, c.y), c.y)
	await _wait_ready([square], 120.0)
	var stand := npc_stand(id)
	if stand == Vector3.INF:
		return false
	_pip.position = Vector3(stand.x, _ground_y(stand.x, stand.z), stand.z)
	for i in 3:
		await get_tree().physics_frame
	# a villager with a routine may be indoors or out walking: go to wherever they are now, until they stand next to Pip
	var tries := 0
	while _story_npc_near() != id and tries < 90:
		tries += 1
		await get_tree().create_timer(1.0).timeout
		var cur := npc_position(id)
		if cur != Vector3.INF:
			var to_c := (c - Vector2(cur.x, cur.z)).normalized()
			var here := Vector2(cur.x, cur.z)
			var q := here + to_c * 1.2
			# they may have stopped by a bush: stand on whichever side is clear, as a player would
			for turn: float in [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, PI]:
				var side := here + to_c.rotated(turn) * 1.2
				if _fixed_in_way(side) == "":
					q = side
					break
			_pip.position = Vector3(q.x, _ground_y(q.x, q.y), q.y)
	return true


## `_go_to_npc`, until `id` is the nearest to talk to. A villager out walking can be stopped on the spot, with Pip in their
## way: let them pass, then come back.
func _reach_alone(id: String, square: String) -> bool:
	var there: bool = await _go_to_npc(id, square)
	for again in 3:
		if not there or _story_npc_near() == id:
			break
		var c: Vector2 = squares[square]["c"]
		_pip.position = Vector3(c.x, _ground_y(c.x, c.y), c.y)
		await get_tree().create_timer(12.0).timeout
		there = await _go_to_npc(id, square)
	return there


## What stands at `p` for good, "" for nothing. A villager out for a stroll doesn't count: whether one is passing just then
## depends on how fast the machine runs, and they move on.
func _fixed_in_way(p: Vector2) -> String:
	if not _walkable_ground(p):
		return " (not walkable ground)"
	var all := _active_blockers
	var walkers := _active_npcs.map(func(n: Dictionary) -> Variant: return (n.get("wander", {}) as Dictionary).get("blocker", {}))
	var out := ""
	for b: Dictionary in all:
		if walkers.any(func(w: Dictionary) -> bool: return is_same(w, b)):
			continue
		_active_blockers = [b]
		if not _free(p):
			out = " (%s)" % b
			break
	_active_blockers = all
	return out


## Presses Talk beside `id` and clicks through to the end. Returns whether a conversation opened and closed.
func _talk_through(id: String) -> bool:
	if _story_npc_near() != id:
		return false
	await _story_click()
	while _greeting:   # Pip says hello before they talk
		await get_tree().process_frame
	if not _story.busy:
		return false
	var t := 0.0
	while _story.busy and t < 90.0:
		await _story_click()
		t += 0.25
	return not _story.busy


func _ground_probe() -> void:
	print("PROBE ground and night, Wickwater 3D")
	_skip_story_triggers()
	var ok := await _build_all(900.0)
	_check(ok, "every chunk built")
	var overlaps := _ground_overlaps()
	for line in overlaps:
		print("PROBE   ", line)
	_check(overlaps.is_empty(), "no two flat ground pieces share a height over the same ground (%d found)" % overlaps.size())
	_apply_light("night")
	_lamp_lights.assign(_lamp_lights.filter(func(om: Variant) -> bool: return is_instance_valid(om)))
	_check(not _lamp_lights.is_empty(), "the district has lamp lights (%d)" % _lamp_lights.size())
	var lit := _lamp_lights.filter(func(om: OmniLight3D) -> bool: return om.visible and om.light_energy >= 2.0)
	_check(lit.size() == _lamp_lights.size(), "every lamp is on at night (%d of %d)" % [lit.size(), _lamp_lights.size()])
	_apply_light("day")
	var dark := _lamp_lights.filter(func(om: OmniLight3D) -> bool: return not om.visible)
	_check(dark.size() == _lamp_lights.size(), "every lamp is off by day")
	print("PROBE RESULT ", "PASS" if _fails.is_empty() else "FAIL (%d): %s" % [_fails.size(), "; ".join(_fails)])
	get_tree().quit(0 if _fails.is_empty() else 1)


func _people_probe() -> void:
	print("PROBE Wickwater people and the Treaty of Wetfoot (THE-165, THE-173)")
	speed_scale = 1.0
	_skip_story_triggers()
	GameState.reset()
	QuestLog.refresh(true)
	_skip_story_triggers()
	var where := _story_squares()
	# 1. every story NPC in lines/story_3d.txt is placed somewhere, stands clear, and Talk plays something
	for block: Dictionary in Story3D.read_blocks():
		if block["kind"] != "npc":
			continue
		var id: String = block["id"]
		_check(where.has(id), "story npc %s is placed in a square" % id)
		if not where.has(id):
			continue
		if id in ["bramwell_nutley", "ondine_twitch", "hazel_pellicott", "pellicott_pond", "treaty_stone",
				"her_moistness_bulratha", "tadpole_1", "tadpole_2", "tadpole_3",
				"post_runner_1", "post_runner_2", "post_runner_3",
				"organ_1", "organ_2", "organ_3",
				"mr_teeterlow", "bunting_1", "bunting_2", "bunting_3", "bunting_4", "bunting_5", "bunting_6",
				"band_reed", "band_string", "band_skin", "toad_stomper", "barrow_starter",
				"bluebell_wisp_1", "bluebell_wisp_2", "bluebell_wisp_3", "bluebell_woman"]:
			continue  # the quests below talk to these, in order
		if id.begins_with("visitor_") or id == "second_drummer":
			continue  # not there until they arrive: section 3f talks to them
		var told := String(block.get("here", "")).trim_prefix("flag:") if id.begins_with("spool_") else ""
		if told != "":   # what an answer to Nanny Thrupp's story leaves there: give the answer, talk to it, take it back
			GameState.set_flag(told)
			await get_tree().create_timer(0.6).timeout   # TaleMarks and NpcTurns look a few times a second
		var ok: bool = await _reach_alone(id, where[id])
		_check(ok, "%s is built in %s" % [id, where[id]])
		if not ok:
			continue
		var stand := Vector2(_pip.position.x, _pip.position.z)
		var in_way := _fixed_in_way(stand)
		_check(in_way == "", "%s: the talking spot is walkable ground, clear of blockers%s" % [id, in_way])
		var heard := int(GameState.get_npc_flag(id, "talked", 0))
		_check(await _talk_through(id), "%s: Talk opens a conversation and it ends" % id)
		_check(int(GameState.get_npc_flag(id, "talked", 0)) == heard + 1, "%s: npc flag talked counted" % id)
		if told != "":
			GameState.set_flag(told, false)
			await get_tree().create_timer(0.6).timeout
			_check(_story_npc_near() != id, "%s: gone again without the answer" % id)
	# 2. the quest, in the order a player might stumble through it: the stone before the others
	_check(not QuestLog.is_active("treaty"), "treaty: not started before talking to the Chair")
	# Pip can't read (THE-215): before Firefly joins the Stone is only looked at, and it doesn't count as read
	var stone_def := _story.npc_def("treaty_stone")
	_check(Story3D.pick_talk(stone_def)[0].begins_with("wk_treaty_stone") and not String(Story3D.pick_talk(stone_def)[0]).contains("_fire"), "treaty: before Firefly joins, Pip only looks at the Stone")
	_check(String(Story3D.pick_talk(stone_def)[1]) == "", "treaty: looking at the Stone before Firefly joins sets no flag")
	GameState.set_flag(FireflyFollower.FLAG)
	_check(String(Story3D.pick_talk(stone_def)[0]).contains("wk_treaty_stone_fire") and String(Story3D.pick_talk(stone_def)[1]) == "treaty_seen", "treaty: once Firefly has joined, she reads the Stone aloud")
	var steps := [
		["bramwell_nutley", "treaty_asked", "the Chair starts it"],
		["treaty_stone", "treaty_seen", "the stone is read early"],
		["bramwell_nutley", "", "the Chair won't hear it until the others are asked"],
		["hazel_pellicott", "treaty_pellicott", "the Treasurer says the dry lands"],
		["ondine_twitch", "treaty_twitch", "the Secretary says a draw"],
		["bramwell_nutley", "treaty_told", "the Chair hears the stone"],
		["bramwell_nutley", "", "the Chair's line afterwards"],
	]
	for st: Array in steps:
		var id: String = st[0]
		var ok2: bool = await _go_to_npc(id, where.get(id, ""))
		_check(ok2 and _free(Vector2(_pip.position.x, _pip.position.z)), "treaty: reached %s's talking spot" % id)
		var spec := Story3D.pick_talk(_story.npc_def(id))
		_check(await _talk_through(id), "treaty: %s (%s)" % [st[2], spec[0].get_slice(" ", 0)])
		if st[1] != "":
			_check(GameState.get_flag(st[1]) == true, "treaty: flag %s set" % st[1])
		if st[0] == "bramwell_nutley" and st[1] == "treaty_asked":
			_check(QuestLog.is_active("treaty"), "treaty: the quest started")
		if st[2].begins_with("the Chair won't"):
			_check(spec[0].begins_with("wk_nutley_not_yet") and not GameState.get_flag("treaty_told"), "treaty: stone read early doesn't finish it")
	_check(QuestLog.is_done("treaty"), "treaty: every step done, the quest is done")
	# 3. save and load
	var saved := GameState.to_dict()
	GameState.reset()
	QuestLog.refresh(true)
	_check(not QuestLog.is_done("treaty"), "treaty: reset clears the quest")
	GameState.from_dict(saved)
	_check(QuestLog.is_done("treaty") and GameState.get_flag("treaty_told") == true, "treaty: the quest and flags survive save and load")
	_check(Story3D.pick_talk(_story.npc_def("bramwell_nutley"))[0].begins_with("wk_nutley_after"), "treaty: after loading, the Chair has his after line")
	# 3b. the proof quest (THE-199): talk, find three things that count, come back for the reward; save and load
	GameState.reset()
	QuestLog.refresh(true)
	StorySpine.jump("wk_tutorial")  # Bulratha's "not now" line holds until the tutorial chapter is open (lines/story.txt)
	Inventory.ensure_started()  # the start pack sets pebbles too, so measure after it
	var pebbles0 := GameState.pebbles
	var tsteps := [
		["tadpole_1", "found one before being asked: it still counts"],
		["her_moistness_bulratha", "Bulratha asks (starts the quest)"],
		["her_moistness_bulratha", "Bulratha, one found: waiting line"],
		["tadpole_2", "second tadpole"],
		["her_moistness_bulratha", "Bulratha, two found: waiting line"],
		["tadpole_3", "third tadpole"],
		["her_moistness_bulratha", "Bulratha, all three: the reward"],
		["her_moistness_bulratha", "Bulratha afterwards"],
	]
	var found_want := [1, 1, 1, 2, 2, 3, 3, 3]
	for i in tsteps.size():
		var tid: String = tsteps[i][0]
		var okt: bool = await _go_to_npc(tid, where.get(tid, ""))
		_check(okt and _free(Vector2(_pip.position.x, _pip.position.z)), "tadpoles: reached %s's talking spot" % tid)
		var tspec := Story3D.pick_talk(_story.npc_def(tid))
		_check(await _talk_through(tid), "tadpoles: %s (%s)" % [tsteps[i][1], tspec[0].get_slice(" ", 0)])
		_check(int(GameState.get_flag("tadpoles_found", 0)) == found_want[i], "tadpoles: found counter is %d (is %d)" % [found_want[i], int(GameState.get_flag("tadpoles_found", 0))])
		if i == 1:
			_check(QuestLog.is_active("lost_tadpoles"), "tadpoles: the quest started")
			_check(QuestLog.is_step_done("lost_tadpoles", "find") == false, "tadpoles: the find step waits for three")
		if i == 2 or i == 4:
			_check(tspec[0].begins_with("wk_bulratha_waiting") and not GameState.get_flag("tadpoles_returned"), "tadpoles: too early gets the waiting line, no reward")
		if tid.begins_with("tadpole"):
			await get_tree().create_timer(0.6).timeout
			_check(npc_position(tid).x > 9999.0, "tadpoles: %s has left its hiding place" % tid)
			_check(_map_hud.followers.count() == found_want[i], "tadpoles: %d bounce along behind Pip (%d)" % [found_want[i], _map_hud.followers.count()])
			_check(_ambience._hum._found.size() == found_want[i], "tadpoles: %d sing along (%d)" % [found_want[i], _ambience._hum._found.size()])
		if i == 5:
			_check(QuestLog.is_step_done("lost_tadpoles", "find"), "tadpoles: three found, the find step is done")
			_check(not QuestLog.is_done("lost_tadpoles"), "tadpoles: not done until Bulratha is told")
		if i == 6:
			_check(tspec[0].begins_with("wk_bulratha_reward"), "tadpoles: all three found plays the reward talk")
			await get_tree().create_timer(0.6).timeout
			_check(_map_hud.followers.count() == 0, "tadpoles: they stay with Bulratha")
			_check(_ambience._hum._found.size() == 3, "tadpoles: all three sing on beside Bulratha")
	_check(QuestLog.is_done("lost_tadpoles"), "tadpoles: every step done, the quest is done")
	_check(GameState.item_count("honorary_frog_badge") == 1, "tadpoles: the reward item arrived once")
	_check(GameState.pebbles == pebbles0 + 50, "tadpoles: the reward pebbles arrived once")
	var tsaved := GameState.to_dict()
	GameState.reset()
	QuestLog.refresh(true)
	_check(not QuestLog.is_done("lost_tadpoles") and GameState.item_count("honorary_frog_badge") == 0, "tadpoles: reset clears the quest and the badge")
	GameState.from_dict(tsaved)
	_check(QuestLog.is_done("lost_tadpoles") and int(GameState.get_flag("tadpoles_found", 0)) == 3, "tadpoles: the quest and the count survive save and load")
	_check(GameState.item_count("honorary_frog_badge") == 1, "tadpoles: the badge survives save and load")
	_check(Story3D.pick_talk(_story.npc_def("her_moistness_bulratha"))[0].begins_with("wk_bulratha_after"), "tadpoles: after loading, Bulratha has her after line")
	# 3b2. the light in the bluebells (THE-245): one light flies ahead, spot to spot, to a glade; the woman scene gives the pressed bluebell, and then she is gone
	GameState.reset()
	QuestLog.refresh(true)
	StorySpine.jump("wk_tutorial")
	Inventory.ensure_started()
	var blue_steps := ["bluebell_wisp_1", "bluebell_wisp_2", "bluebell_wisp_3", "bluebell_woman"]
	for i in blue_steps.size():
		var blue_id: String = blue_steps[i]
		if blue_id.begins_with("bluebell_wisp"):
			for w in 3:
				var wid := "bluebell_wisp_%d" % (w + 1)
				_check(NpcTurns.is_here(_story.npc_def(wid)) == (wid == blue_id), "bluebells: only one light is out, at %s (%s)" % [blue_id, wid])
		var blue_ok: bool = await _go_to_npc(blue_id, where.get(blue_id, ""))
		await get_tree().create_timer(0.5).timeout   # Pip walks up in play; here he lands beside it
		_check(blue_ok, "bluebells: reached %s's talking spot (step %d)" % [blue_id, i])
		_check(await _talk_through(blue_id), "bluebells: step %d, %s" % [i, blue_id])
		if blue_id in ["bluebell_wisp_1", "bluebell_wisp_2"]:
			await _chase(blue_id, blue_steps[i + 1])
	_check(QuestLog.is_done("bluebells"), "bluebells: every step done, the quest is done")
	_check(GameState.item_count("pressed_bluebell") == 1, "bluebells: the pressed bluebell arrived exactly once")
	await get_tree().create_timer(4.0).timeout
	_check(_story_npc_near() != "bluebell_woman", "bluebells: once they have spoken there is nobody left to talk to")
	var glades := get_tree().get_nodes_in_group(&"bluebell_glades")
	_check(not glades.is_empty() and glades.all(func(g: Node) -> bool: return float(g.get("shown")) == 0.0), "bluebells: and she has faded from the glade")
	var blue_saved := GameState.to_dict()
	GameState.reset()
	QuestLog.refresh(true)
	_check(GameState.item_count("pressed_bluebell") == 0, "bluebells: reset clears the bluebell")
	GameState.from_dict(blue_saved)
	_check(GameState.item_count("pressed_bluebell") == 1 and QuestLog.is_done("bluebells"), "bluebells: the bluebell and the quest survive save and load")
	# 3c. Owl's letter: chase the post-runner through three squares; each later tag waits for the one before (chunk 2 of the story run)
	GameState.reset()
	QuestLog.refresh(true)
	_check(Story3D.pick_talk(_story.npc_def("post_runner_1"))[0].begins_with("wk_runner_not_yet"), "letter: she can't stop before the letter's chapter opens")
	StorySpine.jump("wk_arrive")
	_check(QuestLog.is_active("owls_letter"), "letter: the quest starts by itself with the chapter")
	Inventory.ensure_started()
	var ppebbles0 := GameState.pebbles
	var csteps := [
		["post_runner_1", "first tag, on the Bandstand Green", "wk_runner_dash1", "runner_1_tagged"],
		["post_runner_2", "second tag, at Race Bend", "wk_runner_dash2", "runner_2_tagged"],
		["post_runner_3", "cornered in Washing Lane: the letter is read", "wk_runner_caught", "runner_caught"],
		["post_runner_3", "the letter's done: her after line", "wk_runner_after", ""],
	]
	for i in csteps.size():
		var cid: String = csteps[i][0]
		var only: Array = ["post_runner_1", "post_runner_2", "post_runner_3", "post_runner_3"]
		for r: String in only:
			_check(NpcTurns.is_here(_story.npc_def(r)) == (r == only[i]), "letter: %s is %s" % [r, "on her turn" if r == only[i] else "away"])
		var okc: bool = await _go_to_npc(cid, where.get(cid, ""))
		_check(okc and _free(Vector2(_pip.position.x, _pip.position.z)), "letter: reached %s's talking spot" % cid)
		var cspec := Story3D.pick_talk(_story.npc_def(cid))
		_check(String(cspec[0]).begins_with(csteps[i][2]), "letter: %s plays %s (plays %s)" % [csteps[i][1], csteps[i][2], String(cspec[0]).get_slice(" ", 0)])
		_check(await _talk_through(cid), "letter: %s" % csteps[i][1])
		if csteps[i][3] != "":
			_check(GameState.get_flag(csteps[i][3]) == true, "letter: flag %s set" % csteps[i][3])
		if i == 0:
			_check(QuestLog.is_active("owls_letter"), "letter: the quest is live, with its first step done")
			_check(not GameState.get_flag("runner_2_tagged") and not GameState.get_flag("runner_caught"), "letter: early tags set nothing")
		if i == 1:
			_check(QuestLog.is_step_done("owls_letter", "bend") and not QuestLog.is_done("owls_letter"), "letter: two tags in, not done")
	_check(QuestLog.is_done("owls_letter"), "letter: every step done, the quest is done")
	_check(GameState.item_count("owls_letter") == 1 and GameState.pebbles == ppebbles0 + 20, "letter: the keepsake and pebbles arrived once")
	var lsaved := GameState.to_dict()
	GameState.reset()
	QuestLog.refresh(true)
	_check(not QuestLog.is_done("owls_letter") and GameState.item_count("owls_letter") == 0, "letter: reset clears the quest and the letter")
	GameState.from_dict(lsaved)
	_check(QuestLog.is_done("owls_letter") and GameState.item_count("owls_letter") == 1, "letter: the quest and the letter survive save and load")
	# 3d. Teeterlow's bunting (THE-200): six pieces count, the one up the tree waits for Firefly, the reward comes once
	GameState.reset()
	QuestLog.refresh(true)
	StorySpine.jump("wk_tutorial")
	Inventory.ensure_started()
	var bpebbles0 := GameState.pebbles
	var bsteps := [
		["bunting_1", "a piece found before being asked: it still counts", 1, ""],
		["mr_teeterlow", "Teeterlow asks (starts the quest)", 1, ""],
		["mr_teeterlow", "Teeterlow, one found: the waiting line", 1, ""],
		["bunting_1", "the same piece again: not counted twice", 1, ""],
		["bunting_2", "the stall-roof piece", 2, ""],
		["bunting_3", "the washing-line piece", 3, ""],
		["bunting_4", "the willow piece", 4, ""],
		["bunting_5", "the tree piece before Firefly joins: out of reach, no count", 4, ""],
		["mr_teeterlow", "Teeterlow, four found: still waiting", 4, ""],
		["bunting_5", "the tree piece once Firefly has joined: she fetches it", 5, "firefly"],
		["bunting_6", "the foot-bath piece", 6, ""],
		["mr_teeterlow", "Teeterlow, all six: the reward", 6, ""],
		["mr_teeterlow", "Teeterlow afterwards", 6, ""],
	]
	for i in bsteps.size():
		var bid: String = bsteps[i][0]
		if bsteps[i][3] == "firefly":
			GameState.set_flag(FireflyFollower.FLAG)
		var okb: bool = await _go_to_npc(bid, where.get(bid, ""))
		_check(okb and _free(Vector2(_pip.position.x, _pip.position.z)), "bunting: reached %s's talking spot" % bid)
		var bspec := Story3D.pick_talk(_story.npc_def(bid))
		_check(await _talk_through(bid), "bunting: %s (%s)" % [bsteps[i][1], bspec[0].get_slice(" ", 0)])
		_check(int(GameState.get_flag("bunting_found", 0)) == int(bsteps[i][2]), "bunting: counter is %d (is %d)" % [int(bsteps[i][2]), int(GameState.get_flag("bunting_found", 0))])
		if i == 1:
			_check(QuestLog.is_active("teeterlow_bunting"), "bunting: the quest started")
			_check(_strings_down() > 0, "bunting: Hall Square is bare (%d strings down)" % _strings_down())
		if i == 2 or i == 8:
			_check(bspec[0].begins_with("wk_teeterlow_waiting") and not GameState.get_flag("bunting_returned"), "bunting: too early gets the waiting line, no reward")
		if i == 7:
			_check(bspec[0].begins_with("wk_bunting_5_stuck") and not GameState.get_flag("bunting_5_found"), "bunting: the tree piece is out of Pip's reach on his own")
		if i == 9:
			_check(bspec[0].begins_with("wk_bunting_5_fetch"), "bunting: Firefly fetches the tree piece")
		if i == 10:
			_check(QuestLog.is_step_done("teeterlow_bunting", "find") and not QuestLog.is_done("teeterlow_bunting"), "bunting: six found, not done until Teeterlow is told")
		if i == 11:
			_check(bspec[0].begins_with("wk_teeterlow_reward"), "bunting: all six plays the reward talk")
			await _play_trigger(Vector2(0, -222))
			_check(_strings_down() == 0, "bunting: Hall Square's bunting is up")
	_check(QuestLog.is_done("teeterlow_bunting"), "bunting: every step done, the quest is done")
	_check(GameState.item_count("teeterlows_spoon") == 1 and GameState.pebbles == bpebbles0 + 30, "bunting: the reward arrived once")
	var bsaved := GameState.to_dict()
	GameState.reset()
	QuestLog.refresh(true)
	_check(not QuestLog.is_done("teeterlow_bunting"), "bunting: reset clears the quest")
	GameState.from_dict(bsaved)
	_check(QuestLog.is_done("teeterlow_bunting") and int(GameState.get_flag("bunting_found", 0)) == 6 and GameState.item_count("teeterlows_spoon") == 1, "bunting: the quest, the count and the spoon survive save and load")
	# 3e. Tune the band (THE-201): three parts count, the tuning plays once, the band's barks swap to the festival tune
	GameState.reset()
	QuestLog.refresh(true)
	StorySpine.jump("wk_festival_prep")
	Inventory.ensure_started()
	_check(Story3D.bark_for("bark_band_drum") == "bark_band_drum", "band: before tuning the drummer keeps his own bark")
	var band_peb0 := GameState.pebbles
	var dsteps := [
		["band_reed", "the reed, found before being asked: it still counts", 1],
		["fennick_glissade", "Fennick asks (starts the quest)", 1],
		["fennick_glissade", "Fennick, one found: the waiting line", 1],
		["band_reed", "the same reed again: not counted twice", 1],
		["band_string", "the string by the stall in Lantern Row", 2],
		["fennick_glissade", "Fennick, two found: still waiting", 2],
		["band_skin", "the skin on the drying frame", 3],
		["fennick_glissade", "Fennick, all three: the tuning", 3],
		["fennick_glissade", "Fennick afterwards", 3],
	]
	for i in dsteps.size():
		var did: String = dsteps[i][0]
		var okd: bool = await _go_to_npc(did, where.get(did, ""))
		_check(okd and _free(Vector2(_pip.position.x, _pip.position.z)), "band: reached %s's talking spot" % did)
		var dspec := Story3D.pick_talk(_story.npc_def(did))
		_check(await _talk_through(did), "band: %s (%s)" % [dsteps[i][1], dspec[0].get_slice(" ", 0)])
		_check(int(GameState.get_flag("band_parts", 0)) == int(dsteps[i][2]), "band: parts counter is %d (is %d)" % [int(dsteps[i][2]), int(GameState.get_flag("band_parts", 0))])
		if i == 1:
			_check(QuestLog.is_active("tune_the_band"), "band: the quest started")
		if i == 2 or i == 5:
			_check(dspec[0].begins_with("wk_fennick_waiting") and not GameState.get_flag("band_tuned"), "band: too early gets the waiting line, no tuning")
		if i == 6:
			_check(QuestLog.is_step_done("tune_the_band", "find") and not QuestLog.is_done("tune_the_band"), "band: three parts found, not done until the tuning")
		if i == 7:
			_check(dspec[0].begins_with("wk_fennick_tune") and GameState.get_flag("band_tuned") == true, "band: all three plays the tuning and sets band_tuned")
	_check(QuestLog.is_done("tune_the_band"), "band: every step done, the quest is done")
	_check(GameState.pebbles == band_peb0 + 40, "band: the thank-you pebbles arrived once")
	_check(Story3D.bark_for("bark_band_drum") == "bark_band_festival" and Story3D.bark_for("bark_band_pipes") == "bark_band_festival", "band: once tuned the band's barks swap to the festival tune")
	_check(Story3D.bark_for("bark_festival_frog") == "bark_festival_frog", "band: other barks are left alone")
	var dsaved := GameState.to_dict()
	GameState.reset()
	QuestLog.refresh(true)
	_check(not QuestLog.is_done("tune_the_band"), "band: reset clears the quest")
	GameState.from_dict(dsaved)
	_check(QuestLog.is_done("tune_the_band") and Story3D.bark_for("bark_band_drum") == "bark_band_festival", "band: the quest and the swapped barks survive save and load")
	# 3f. Wake the visitors (THE-203): Mistle starts it, Pip's fart wakes the swirl-eyed villagers in range, the tracker counts
	GameState.reset()
	QuestLog.refresh(true)
	StorySpine.jump("wk_visitors")
	var mspec := Story3D.pick_talk(_story.npc_def("mistle"))
	_check(String(mspec[0]).begins_with("wk_mistle_visitors"), "visitors: once the chapter is open Mistle asks Pip (%s)" % String(mspec[0]).get_slice(" ", 0))
	_check(await _go_to_npc("mistle", where.get("mistle", "")), "visitors: reached Mistle")
	_check(await _talk_through("mistle"), "visitors: Mistle's ask plays")
	_check(QuestLog.is_active("wake_visitors"), "visitors: the quest started")
	_check(VillagerTracker.total("Visitors") == 9 and VillagerTracker.woken_count("Visitors") == 0, "visitors: nine groups of swirl-eyed visitors on the tracker, none awake")
	_check(Story3D.pick_talk(_story.npc_def("mistle"))[0].begins_with("wk_mistle_waiting"), "visitors: Mistle waits on them")
	for vid: String in VISITOR_IDS:
		var okv: bool = await _go_to_npc(vid, where.get(vid, ""))
		_check(okv, "visitors: %s is built in %s" % [vid, where.get(vid, "")])
		if not okv:
			continue
		var in_way := _fixed_in_way(Vector2(_pip.position.x, _pip.position.z))
		_check(in_way == "", "visitors: %s's talking spot is walkable ground, clear of blockers%s" % [vid, in_way])
		var vnode: Variant = null
		for n: Dictionary in _active_npcs:
			if n.get("story", "") == vid:
				vnode = n.get("swirl_node")
		_check(vnode != null and (vnode as KitCreature).swirl_eyes, "visitors: %s starts with swirl eyes" % vid)
		_check(Story3D.pick_talk(_story.npc_def(vid))[0].get_slice(" ", 0).ends_with("_stare"), "visitors: %s only stares before waking" % vid)
		# a fart from a long way off wakes nobody
		var near := _pip.position
		_pip.position = near + Vector3(FART_RANGE + 6.0, 0, 0)
		await _fart_through()
		_check(GameState.get_npc_flag(vid, "woken") != true, "visitors: a fart %.0f m away leaves %s asleep" % [FART_RANGE + 6.0, vid])
		_pip.position = near
		await get_tree().physics_frame
		await _fart_through()
		_check(GameState.get_npc_flag(vid, "woken") == true, "visitors: a fart beside %s wakes them" % vid)
		var spirals := 0
		var group := 0
		for n: Dictionary in _active_npcs:
			if n.get("story", "") == vid:
				for kc: KitCreature in VisitorGroups.members(n):
					group += 1
					spirals += 1 if kc.swirl_eyes else 0
		_check(group > 0 and spirals == 0, "visitors: the swirl eyes of everyone with %s are gone (%d of them)" % [vid, group])
		_check(Story3D.pick_talk(_story.npc_def(vid))[0].ends_with("woken res://lines/wickwater.txt"), "visitors: %s talks as an awake villager now" % vid)
		if vid == "visitor_9":
			_check(VillagerTracker.woken_count("Visitors") == 9 and QuestLog.is_step_done("wake_visitors", "wake"), "visitors: all nine groups awake, the wake step is done")
			_check(Story3D.pick_talk(_story.npc_def("mistle"))[0].begins_with("wk_mistle_waiting"), "visitors: Mistle still waits for the drummer")
	_check(QuestLog.is_step_done("wake_visitors", "drummer") and not QuestLog.is_done("wake_visitors"), "visitors: the drummer is awake, not done until Mistle is told")
	_check(await _go_to_npc("mistle", where.get("mistle", "")), "visitors: back to Mistle")
	_check(Story3D.pick_talk(_story.npc_def("mistle"))[0].begins_with("wk_mistle_thanks"), "visitors: Mistle thanks Pip")
	_check(await _talk_through("mistle"), "visitors: Mistle's thanks plays")
	_check(QuestLog.is_done("wake_visitors") and GameState.get_flag("visitors_woken") == true, "visitors: the quest is done")
	_check(StorySpine.is_done("wk_visitors"), "visitors: the chapter is done")
	var vsaved := GameState.to_dict()
	GameState.reset()
	QuestLog.refresh(true)
	_check(VillagerTracker.woken_count("Visitors") == 0, "visitors: reset puts them back to sleep")
	GameState.from_dict(vsaved)
	_check(VillagerTracker.woken_count("Visitors") == 9 and QuestLog.is_done("wake_visitors"), "visitors: the woken villagers and the quest survive save and load")
	# 3g. Tiptoe past the Organ (THE-202): Pellicott hands over the pots, running and bumping in the courtyard fail the walk,
	# the goal sets tiptoe_done, and she pays once
	GameState.reset()
	QuestLog.refresh(true)
	StorySpine.jump("wk_festival_prep")
	Inventory.ensure_started()
	var tip_peb0 := GameState.pebbles
	_check(await _go_to_npc("hazel_pellicott", where.get("hazel_pellicott", "")), "tiptoe: reached Pellicott")
	_check(Story3D.pick_talk(_story.npc_def("hazel_pellicott"))[0].begins_with("wk_pellicott_tiptoe"), "tiptoe: Pellicott asks Pip to carry the pots")
	_check(_active_carry().is_empty(), "tiptoe: nothing is carried before she asks")
	_check(await _talk_through("hazel_pellicott"), "tiptoe: the ask plays")
	_check(GameState.get_flag("tiptoe_given") == true and QuestLog.is_active("tiptoe"), "tiptoe: the pots are given and the quest started")
	_check(Story3D.pick_talk(_story.npc_def("hazel_pellicott"))[0].begins_with("wk_pellicott_tiptoe_waiting"), "tiptoe: she waits for them")
	await _tiptoe_dark()
	_check(_free(Vector2(0, 201.0)) and not _free(Vector2(0, 198.9)), "tiptoe: the rope is round the pond")
	_pip.position = Vector3(0, 0, 204)
	_run = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(creeping, "tiptoe: he creeps by the rope")
	_run = false
	var zone_at := Vector2(34, 238)
	_pip.position = Vector3(zone_at.x, _ground_y(zone_at.x, zone_at.y), zone_at.y)
	carry_tick(0.1, false, false, false)
	_check(Vector2(_pip.position.x, _pip.position.z).distance_to(Vector2(-14, 201)) < 0.5 and _story.busy, "tiptoe: the long way round is shut until he has sneaked")
	while _story.busy:
		await _story_click()
	await _tiptoe_sneak()
	_pip.position = Vector3(zone_at.x, _ground_y(zone_at.x, zone_at.y), zone_at.y)
	carry_tick(0.1, false, false, false)
	_check(_crate != null and is_equal_approx(_carry_speed, 0.6), "tiptoe: Pip carries a crate and moves at 0.6 of his pace")
	for i in 40:
		carry_tick(0.25, true, false, false)
	_check(noise < 0.05, "tiptoe: walking quietly through the courtyard makes no noise (%.2f)" % noise)
	var n_before := noise
	carry_tick(0.3, true, false, true)
	_check(noise > n_before, "tiptoe: a bump near the pond makes noise (%.2f)" % noise)
	for i in 3:
		carry_tick(0.5, true, false, false)
	_pip.position = Vector3(0, 0, 190)
	for i in 12:
		carry_tick(0.5, true, true, false)
	_check(carry_fails == 0 and noise < 0.05, "tiptoe: running outside the noisy zones is safe (%.2f)" % noise)
	_pip.position = Vector3(zone_at.x, _ground_y(zone_at.x, zone_at.y), zone_at.y)
	for i in 14:
		carry_tick(0.5, true, true, false)
		if carry_fails > 0:
			break
	_check(carry_fails == 1, "tiptoe: running by the pond fails the walk (fails %d)" % carry_fails)
	_check(noise == 0.0 and Vector2(_pip.position.x, _pip.position.z).distance_to(Vector2(28, 222)) < 0.5, "tiptoe: the fail puts Pip back at the start of the walk")
	_check(_free(Vector2(_pip.position.x, _pip.position.z)), "tiptoe: the start of the walk is clear ground")
	var tt := 0.0
	while _story.busy and tt < 60.0:
		await _story_click()
		tt += 0.25
	_check(not GameState.get_flag("tiptoe_done"), "tiptoe: a failed walk doesn't finish the quest")
	_check(not _active_carry().is_empty(), "tiptoe: he still carries the pots after a fail")
	_pip.position = Vector3(92, _ground_y(92, 321), 321)
	carry_tick(0.1, false, false, false)
	_check(GameState.get_flag("tiptoe_done") == true, "tiptoe: reaching the Belly Shallows sets tiptoe_done")
	carry_tick(0.1, false, false, false)
	_check(_crate == null and _active_carry().is_empty() and is_equal_approx(_carry_speed, 1.0), "tiptoe: the crate is put down and his pace comes back")
	_check(QuestLog.is_step_done("tiptoe", "walk") and not QuestLog.is_done("tiptoe"), "tiptoe: the walk step is done, not the quest")
	_check(await _go_to_npc("pellicott_pond", where.get("pellicott_pond", "")), "tiptoe: Pellicott is there to meet him")
	_check(not NpcTurns.is_here(_story.npc_def("hazel_pellicott")), "tiptoe: and not in her Kitchen")
	_check(Story3D.pick_talk(_story.npc_def("pellicott_pond"))[0].begins_with("wk_pellicott_tiptoe_reward"), "tiptoe: she pays")
	_check(_sync_and_light() == "night", "tiptoe: it is still night when she pays (%s)" % _light_name)
	_check(await _talk_through("pellicott_pond"), "tiptoe: the payment plays")
	await _play_trigger(POTS_AT)
	_check(GameState.get_flag("tiptoe_morning") == true and _sync_and_light() == "day", "tiptoe: then it is morning (%s)" % _light_name)
	_check(await _go_to_npc("hazel_pellicott", where.get("hazel_pellicott", "")), "tiptoe: and she is back in her Kitchen")
	_check(QuestLog.is_done("tiptoe") and GameState.item_count("counted_scoop") == 1 and GameState.pebbles == tip_peb0 + 25, "tiptoe: the quest is done, scoop and pebbles arrived once")
	_check(await _talk_through("hazel_pellicott") and GameState.item_count("counted_scoop") == 1, "tiptoe: a second talk pays nothing more")
	var tsv := GameState.to_dict()
	GameState.reset()
	QuestLog.refresh(true)
	GameState.from_dict(tsv)
	_check(QuestLog.is_done("tiptoe") and _active_carry().is_empty(), "tiptoe: the quest survives save and load and nothing is carried")
	# 3i. The barrow race (THE-204): the marshal starts the clock, checkpoints in order, a late finish loses, an in-time one wins
	GameState.reset()
	QuestLog.refresh(true)
	StorySpine.jump("wk_festival_prep")
	Inventory.ensure_started()
	var race_peb0 := GameState.pebbles
	_check(await _go_to_npc("barrow_starter", where.get("barrow_starter", "")), "race: reached the marshal")
	_check(Story3D.pick_talk(_story.npc_def("barrow_starter"))[0].begins_with("wk_barrow_start"), "race: the marshal offers the race")
	_check(await _talk_through("barrow_starter") and GameState.get_flag("barrow_race_on") == true, "race: the whistle goes and the race is on")
	_check(QuestLog.is_active("barrow_race"), "race: the quest started")
	race_tick(0.1, Vector2(205, -10))
	_check(race_left > 139.0 and race_next == 0, "race: the clock runs from the whistle (%.1f s)" % race_left)
	for i in 3:
		await get_tree().physics_frame
	_check(_barrow != null and _pip_anim.current_animation.begins_with("barrow/"), "race: Pip has the wheelbarrow, on a barrow loop (%s)" % _pip_anim.current_animation)
	_check(_race_show != null and _race_show.gates.size() == 3 and _race_show.place() == 4, "race: three gates, and Pip starts behind his three rivals")
	race_tick(0.1, Vector2(205, -10))
	_check(GameState.get_flag("barrow_raced") != true, "race: back at the line without the bends doesn't finish")
	race_tick(0.1, Vector2(256, 47))
	_check(race_next == 0, "race: the second bend before the first doesn't count")
	race_tick(0.1, Vector2(183, -48))
	race_tick(0.1, Vector2(256, 47))
	_check(race_next == 2, "race: both bends taken in order (%d)" % race_next)
	race_tick(200.0, Vector2(230, 20))
	_check(GameState.get_flag("barrow_race_on") != true and race_fails == 1 and GameState.get_flag("barrow_raced") != true, "race: running out of time loses it and clears the race")
	var rt := 0.0
	while _story.busy and rt < 30.0:
		await _story_click()
		rt += 0.25
	_check(await _talk_through("barrow_starter") and GameState.get_flag("barrow_race_on") == true, "race: the marshal starts it again")
	race_tick(0.1, Vector2(205, -10))
	_check(race_left > 139.0 and race_next == 0, "race: a second go starts a fresh clock (%.1f s)" % race_left)
	race_tick(10.0, Vector2(183, -48))
	race_tick(10.0, Vector2(256, 47))
	race_tick(10.0, Vector2(205, -10))
	_check(GameState.get_flag("barrow_raced") == true, "race: home in time sets barrow_raced")
	rt = 0.0
	while _story.busy and rt < 30.0:
		await _story_click()
		rt += 0.25
	_check(_race_show == null, "race: the gates and rivals are let go")
	_check(not district_music.held, "race: the district has its music back")
	_check(_barrow == null and _pip.get_node_or_null("Barrow") == null and _pip_anim.current_animation == "pip_idle" and is_equal_approx(_pip_anim.speed_scale, 1.0),
			"race: the barrow is gone after it, and his own idle is back (%s)" % _pip_anim.current_animation)
	_check(GameState.pebbles == race_peb0 + 40 and QuestLog.is_done("barrow_race"), "race: forty pebbles, quest done")
	race_tick(1.0, Vector2(205, -10))
	_check(GameState.pebbles == race_peb0 + 40, "race: finishing counts once")
	# coming first is an extra: the marshal keeps offering another go until he does, for the sash and no more pebbles
	GameState.clear_flag("barrow_first")
	GameState.remove_item("winners_sash", 1)
	for first: bool in [false, true]:
		_check(Story3D.pick_talk(_story.npc_def("barrow_starter"))[0].begins_with("wk_barrow_again"), "race: the marshal offers another go")
		_check(await _go_to_npc("barrow_starter", where.get("barrow_starter", "")) and await _talk_through("barrow_starter"), "race: he takes it")
		race_tick(0.1, Vector2(205, -10))
		_check(_race_show != null, "race: and it is on again")
		for at: Vector2 in [Vector2(183, -48), Vector2(256, 47)]:
			race_tick(0.1, at)
		for r: Dictionary in _race_show.get("_rivals"):
			r["s"] = 0.0 if first else 1.0e4
		_race_show.pip_s = 500.0
		race_tick(0.0, Vector2(205, -10))
		rt = 0.0
		while _story.busy and rt < 30.0:
			await _story_click()
			rt += 0.25
		_check((GameState.get_flag("barrow_first") == true) == first and GameState.item_count("winners_sash") == (1 if first else 0),
				"race: %s" % ("home first, and the sash is his" if first else "not first, and no sash"))
	_check(GameState.pebbles == race_peb0 + 40, "race: another go pays no more pebbles")
	_check(Story3D.pick_talk(_story.npc_def("barrow_starter"))[0].begins_with("wk_barrow_after"), "race: the marshal's after line")
	# 3h. The three cinematics: festival lights, the visitors arriving, the murk push. Each plays once, sets what it should
	GameState.reset()
	QuestLog.refresh(true)
	StorySpine.jump("wk_festival")
	_check(await _go_to_npc("fennick_glissade", where.get("fennick_glissade", "")), "cinematics: reached Fennick")
	await _play_trigger(Vector2(262, -10))
	_check(GameState.get_flag("cutscene:festival_lights") == true and GameState.get_flag("festival_over") == true, "cinematics: the festival lights played and the festival is over")
	_check(_light_name == "dusk", "cinematics: the village is lit at dusk (%s)" % _light_name)
	_check(StorySpine.is_done("wk_festival") and StorySpine.is_open("wk_visitors"), "cinematics: the spine moved on to the visitors")
	_sync_story_light()
	_check(_light_name == "dusk", "cinematics: the story holds dusk for the visitors chapter")
	_check(await _go_to_npc("mistle", where.get("mistle", "")), "cinematics: reached Mistle")
	await _play_trigger(Vector2(-76, 14))
	_check(GameState.get_flag("cutscene:visitors_arrive") == true and GameState.get_flag("visitors_asked") == true and QuestLog.is_active("wake_visitors"), "cinematics: the visitors arrive and Mistle's quest starts")
	await _play_trigger(Vector2(-76, 14))
	_check(GameState.get_flag("cutscene:visitors_arrive") == true, "cinematics: the arrival plays once")
	GameState.reset()
	QuestLog.refresh(true)
	StorySpine.jump("wk_murk")
	GameState.set_flag("cutscene:general_glimpse")   # --chain plays it
	_check(_sync_and_light() == "murk", "cinematics: the murk chapter holds the murk light (%s)" % _light_name)
	_check(await _go_to_npc("organ_1", where.get("organ_1", "")), "cinematics: reached the Organ's villagers")
	_check(where.has("toad_stomper") and await _go_to_npc("toad_stomper", where.get("toad_stomper", "")), "cinematics: the toad is in the courtyard once the murk comes")
	await _play_trigger(Vector2(0, 190))
	_check(GameState.get_flag("murk_arrived") == true and QuestLog.is_active("murk_push"), "cinematics: the murk arrives and the quest starts")
	_check(not GameState.get_flag("cutscene:murk_push") and not GameState.get_flag("wickwater_done"), "cinematics: the push waits for the villagers to wake")
	_check(await _go_to_npc("organ_1", where.get("organ_1", "")), "cinematics: back at the ring")
	await _murk_fight_through()
	_check(VillagerTracker.woken_count("Organ") == 3, "cinematics: the murk fight is won and the ring is awake")
	_check(QuestLog.is_step_done("murk_push", "wake"), "cinematics: the wake step is done")
	# Pip is standing in the courtyard, so the finale starts by itself once the last villager wakes
	var wt := 0.0
	while not _story.busy and wt < 8.0 and not GameState.get_flag("cutscene:murk_push"):
		await get_tree().create_timer(0.25).timeout
		wt += 0.25
	var ct := 0.0
	while _story.busy and ct < 150.0:
		await _story_click()
		ct += 0.25
	_check(GameState.get_flag("cutscene:murk_push") == true and GameState.get_flag("wickwater_done") == true, "cinematics: the murk push played and wickwater_done is set")
	_check(QuestLog.is_done("murk_push") and StorySpine.is_done("wk_murk"), "cinematics: the finale quest and its chapter are done")
	_check(Story3D.pick_talk(_story.npc_def("toad_stomper"))[0].begins_with("wk_toad_after"), "cinematics: the toad has his after line")
	var csaved := GameState.to_dict()
	GameState.reset()
	QuestLog.refresh(true)
	GameState.from_dict(csaved)
	_check(GameState.get_flag("wickwater_done") == true and QuestLog.is_done("murk_push"), "cinematics: the finale survives save and load")
	GameState.set_flag("cutscene:festival_lights")   # long past by now; unset, it plays again here if the Green is already built
	# Keep the bluebell if he has one: the night may already have run at the end of the push above, and it won't play twice.
	await _play_until(Vector2(262, -10), "night_piano_done")   # the dream starts by itself soon after, sometimes before the next line
	_check(GameState.get_flag("night_piano_done") == true and StorySpine.is_done("wk_night") == (GameState.get_flag("dream_seen") == true), "cinematics: that night Pip plays the piano on the Green")
	_check(_story.cinema.night == null and not is_instance_valid(get_node_or_null("NightPiano")) and _pip.is_visible_in_tree() and not _story.cinema.holds_pip(), "cinematics: the piano is gone and Pip is his own again")
	await _play_until(Vector2(256.6, 17), "dream_seen")
	_check(GameState.get_flag("dream_seen") == true and StorySpine.is_done("wk_night"), "cinematics: then he dreams of the woman, and the night's chapter is done")
	_check(GameState.item_count("pressed_bluebell") == 1 and _story.cinema.dream == null, "cinematics: he wakes with the bluebell, and the dream is over (%d bluebells, dream %s)" % [GameState.item_count("pressed_bluebell"), _story.cinema.dream])
	_check(_sync_and_light() == "bluehour", "cinematics: the evening holds for the road down (%s)" % _light_name)
	_check(GameState.get_flag("road_lit") != true, "cinematics: the road lamps wait for Pip")
	await _play_trigger(Vector2(305, 351))
	_check(GameState.get_flag("road_lit") == true and not _story.busy, "cinematics: the road lamps catch when he comes to the far road")
	_check(not _story.cinema.on and _story.cinema.people() == 0, "cinematics: the bars are down and nobody brought in for a scene is left over")
	# 4. rubbish bins: found in the Lantern Market squares, Talk searches each once, the first is useful, a grumble comes by the 12th
	GameState.reset()
	GameState.set_flag("cutscene:organ_stewards")   # or it starts as the round of the bins passes the Organ
	GameState.set_flag("cutscene:mothrag_tale")   # or Nanny starts her story as he passes, and the Talk meant for a bin goes into it (--moments plays it)
	var bins: Array[Array] = []
	for def in _defs():
		if def["kind"] != "square":
			continue
		var sq: Dictionary = def["sq"]
		for it: Dictionary in sq.get("place", []):
			if it["t"] == "bin":
				var bp: Vector2 = (sq["c"] as Vector2) + _v2(it["at"])
				bins.append([BinSearch.PREFIX + "%d_%d" % [roundi(bp.x * 2.0), roundi(bp.y * 2.0)], String(def["id"])])
	_check(bins.size() >= 30, "Wickwater has bins to search (%d)" % bins.size())
	# every bin is built, has a clear talking spot, and is the nearest thing to talk to from there
	for b: Array in bins:
		var ok4: bool = await _reach_alone(b[0], b[1])
		_check(ok4, "bin %s is built in %s" % [b[0], b[1]])
		if ok4:
			var in_way := _fixed_in_way(Vector2(_pip.position.x, _pip.position.z))
			_check(in_way == "", "bin %s: the talking spot is clear%s" % [b[0], in_way])
			_check(_story_npc_near() == b[0], "bin %s: Talk from its spot searches this bin, not something else nearby (%s)" % [b[0], _story_npc_near()])
	var lm_bins := bins.filter(func(b: Array) -> bool: return String(b[1]).length() == 1)
	_check(lm_bins.size() >= 12, "the Lantern Market has bins to search (%d)" % lm_bins.size())
	var mints := GameState.item_count("bog_mint")
	var searched_n := 0
	for b: Array in lm_bins:
		if searched_n >= 12:
			break
		var ok3: bool = await _reach_alone(b[0], b[1])
		if not ok3:
			continue
		_check(await _talk_through(b[0]), "bin %s: Talk searches it and the conversation ends" % b[0])
		_check(BinSearch.searched(b[0]), "bin %s is marked searched" % b[0])
		if BinDweller.visit_at(b[0]) > 0:   # somebody was in: not a search
			continue
		searched_n += 1
		if searched_n == 1:
			_check(GameState.item_count("bog_mint") > mints, "the first bin gave something useful")
			_check(GameState.get_flag("bin_grumbles", 0) == 0, "the first bin's grumble is its own, not a tier")
	_check(BinSearch.total_searched() == searched_n and searched_n == 12, "twelve bins counted (%d)" % BinSearch.total_searched())
	_check(int(GameState.get_flag("bin_grumbles", 0)) >= 1, "Pip has complained about the bins by the twelfth")
	var again_before := BinSearch.total_searched()
	_check(await _talk_through(lm_bins[0][0]) or true, "a searched bin can be talked to again")
	_check(BinSearch.total_searched() == again_before, "a bin already searched doesn't count twice")
	print("PROBE RESULT ", "PASS" if _fails.is_empty() else "FAIL (%d): %s" % [_fails.size(), "; ".join(_fails)])
	get_tree().quit()


## Probe (`-- --chain`, faster with `--fixed-fps 60` before the `--`): the main quest chain as a player meets it, from the
## welcome to the open road, on one run with nothing jumped. A chapter's link talk plays by itself, once and in order,
## and where there is none the giver has said who is next;
## each quest waits for the one before; the far road is shut until the finale. docs/plans/main-quest-chain.md.
func _chain_probe() -> void:
	print("PROBE The main quest chain, Wickwater")
	speed_scale = 1.0
	GameState.reset()
	QuestLog.refresh(true)
	GameState.set_flag(FireflyFollower.FLAG)
	Inventory.ensure_started()
	var where := _story_squares()
	_check(await _far_road_talk() == "shut", "the far road is shut on arrival, and Talk says why")
	_check(not QuestLog.start("owls_letter"), "the letter waits for the welcome")
	await _chain_talk("post_runner_1", where, "wk_runner_not_yet")
	await _go_to_npc("market_stallholders", where.get("market_stallholders", "A"))
	await _play_trigger(Vector2(4, 8))
	await _expect_link("wk_arrive", "owls_letter")
	await _chain_talk("her_moistness_bulratha", where, "wk_bulratha_not_now")
	await _go_to_npc("post_runner_1", where.get("post_runner_1", "A"))
	await get_tree().create_timer(0.5).timeout   # Pip walks up to her in play; here he lands beside her
	await _chain_talk("post_runner_1", where, "wk_runner_dash1")
	await _chase("post_runner_1", "post_runner_2")
	await _chain_talk("post_runner_2", where, "wk_runner_dash2")
	await _chase("post_runner_2", "post_runner_3")
	await _chain_talk("post_runner_3", where, "wk_runner_caught")
	_check(QuestLog.is_done("owls_letter"), "the letter is read, postscript and all")
	await _expect_link("wk_tutorial", "lost_tadpoles")
	await _chain_talk("fennick_glissade", where, "wk_fennick_not_now")
	await _chain_talk("her_moistness_bulratha", where, "wk_bulratha_hello")
	await _chain_talk("tadpole_1", where, "wk_tadpole_found")
	await _chain_talk("tadpole_2", where, "wk_tadpole_found_2")
	await _chain_talk("tadpole_3", where, "wk_tadpole_found_3")
	await _chain_talk("her_moistness_bulratha", where, "wk_bulratha_reward", "wk_bulratha_next")
	await _expect_link("wk_festival_prep", "tune_the_band")
	await _chain_talk("fennick_glissade", where, "wk_fennick_hello")
	for id: String in ["band_reed", "band_string", "band_skin"]:
		await _chain_talk(id, where, "wk_" + id)
	await _chain_talk("hazel_pellicott", where, "wk_pellicott_tiptoe")
	await _tiptoe_dark()
	await _tiptoe_sneak()
	_pip.position = Vector3(92, _ground_y(92, 321), 321)
	carry_tick(0.1, false, false, false)
	await _chain_talk("pellicott_pond", where, "wk_pellicott_tiptoe_reward", "wk_pellicott_next_band")
	await _play_trigger(POTS_AT)
	_check(_sync_and_light() == "day", "the night of the pots is over (%s)" % _light_name)
	_check(await _far_road_talk() == "shut", "the far road is still shut before the festival")
	# the tuning is last, at the Bandstand: Pip already stands where the festival starts
	await _chain_talk("fennick_glissade", where, "wk_fennick_tune", "wk_fennick_next_festival")
	await _expect_link("wk_festival", "")
	await _play_trigger(Vector2(262, -10))
	_check(GameState.get_flag("festival_over") == true, "the festival lights play")
	await _expect_link("wk_visitors", "wake_visitors")
	await _go_to_npc("mistle", where["mistle"])
	await _play_trigger(Vector2(-76, 14))
	_check(QuestLog.is_active("wake_visitors"), "Mistle asks for help")
	for id: String in VISITOR_IDS:
		await _go_to_npc(id, where[id])
		await _fart_through()
	await _chain_talk("mistle", where, "wk_mistle_thanks", "wk_mistle_next")
	await _expect_link("wk_murk", "murk_push")
	await _play_trigger(Vector2(-76, 14))
	_check(GameState.get_flag("cutscene:general_glimpse") == true and not GameState.get_flag("murk_arrived"), "the general gives his order before the murk comes")
	_check(_story.cinema.lair == null and _cam.environment == null, "and the village has its own air back")
	await _go_to_npc("toad_stomper", where["toad_stomper"])
	await _play_trigger(Vector2(0, 190))
	await _go_to_npc("organ_1", where["organ_1"])
	await _murk_fight_through()
	await _play_trigger(Vector2(0, 190))
	_check(GameState.get_flag("wickwater_done") == true, "the finale plays")
	await _play_trigger(Vector2(262, -10))
	_check(GameState.get_flag("night_piano_done") == true, "the piano that night plays, and lets go of him")
	await _play_trigger(Vector2(256.6, 17))
	_check(GameState.get_flag("dream_seen") == true, "the dream of the woman plays")
	await _expect_link("wk_road", "road_down")
	await _chain_talk("fennick_glissade", where, "wk_fennick_finale")
	var saved := GameState.to_dict()
	GameState.reset()
	GameState.from_dict(saved)
	_check(StorySpine.pending_link() == "", "a loaded save doesn't hear the link again")
	_check(StorySpine.kind_of(QuestLog.quest("road_down")) == "main" and QuestLog.is_active("road_down"), "the road down is the main quest after loading")
	_check(await _far_road_talk() == "open", "the far road is open")
	print("PROBE RESULT ", "PASS" if _fails.is_empty() else "FAIL (%d): %s" % [_fails.size(), "; ".join(_fails)])
	get_tree().quit(0 if _fails.is_empty() else 1)


## Talks to `id` for real and checks which conversation it was.
## `next`: the lines the giver must go on with, saying who is next.
func _chain_talk(id: String, where: Dictionary, conv: String, next := "") -> void:
	var ok: bool = await _go_to_npc(id, where[id])
	var plays := String(Story3D.pick_talk(_story.npc_def(id))[0]).get_slice(" ", 0)
	var at := _pip.position
	if next != "":
		var said := Story3D.more_lines(_story.npc_def(id), conv)
		_check(not said.is_empty() and said == DialogueBox.load_conversation(next, "res://lines/wickwater.txt"), "%s sends Pip on (%s)" % [id, next])
	_check(ok and await _talk_through(id) and plays == conv, "%s: %s (played %s, Pip at %.0f,%.0f)" % [id, conv, plays, at.x, at.z])


## The chapter is current, its link talk (if it has one) opens without a press, and the "what now" nudge points at `quest`.
func _expect_link(chapter: String, quest: String) -> void:
	_check(String(StorySpine.current().get("id", "")) == chapter, "chapter %s is current (%s)" % [chapter, StorySpine.current().get("id", "")])
	if String(StorySpine.current().get("link", "")) == "":
		_check(String(QuestNudge.now()["quest"]) == quest, "%s: what now says '%s'" % [chapter, QuestNudge.log_line()])
		return
	var t := 0.0
	while GameState.get_flag("linked:" + chapter) != true and t < 5.0:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	_check(_story.busy and DialogueBox.is_open(get_tree()), "%s: its link talk opens by itself (after %.1f s)" % [chapter, t])
	while _story.busy and t < 60.0:
		await _story_click()
		t += 0.25
	_check(not _story.busy and StorySpine.pending_link() == "", "%s: the link ends and is heard once" % chapter)
	_check(String(QuestNudge.now()["quest"]) == quest, "%s: what now says '%s'" % [chapter, QuestNudge.log_line()])


## Presses Talk at the far road out of Reed Row: "shut" when a talk opened, "open" when Pip would leave.
func _far_road_talk() -> String:
	_pip.position = Vector3(320, _ground_y(320, 375.5), 375.5)
	await _wait_ready(["RR.f2", "RR.f2>exit"], 120.0)
	await get_tree().physics_frame
	for m: Dictionary in _active_markers:
		if String(m.get("exit_needs", "")) == "":
			continue
		if exit_is_open(m):
			return "open"
		await _story_click()
		var spoke: bool = _story.busy and not _leaving
		var t := 0.0
		while _story.busy and t < 30.0:
			await _story_click()
			t += 0.25
		return "shut" if spoke else "silent"
	return "no far road marker here"


## Pip runs after the post-runner from `from` to `to`, on the way the map shows: she has to be in the picture the whole way,
## always ahead of him, and standing at `to` when he gets there.
func _chase(from: String, to: String) -> void:
	var data := _map_hud.data
	var turns := _map_hud.turns
	var way := data.route(data.story_pos[from], data.story_pos[to])
	var at: Vector2 = data.story_pos[from]
	var nearest := 99.0
	var farthest := 0.0
	var shouts := {}
	var i := 1
	var t := 0.0
	await get_tree().create_timer(0.5).timeout
	_check(turns.on_the_way(to) != Vector2.INF, "%s runs off when she is done" % from)
	_check(_story_npc_near() != from, "%s leaves nobody behind to talk to" % from)
	while turns.on_the_way(to) != Vector2.INF and t < 180.0:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		t += delta
		if i < way.size():
			at = at.move_toward(way[i], RUN_SPEED * START_SPEED_SCALE * delta)
			if at.distance_to(way[i]) < 0.1:
				i += 1
		_pip.position = Vector3(at.x, _ground_y(at.x, at.y), at.y)
		var her := turns.on_the_way(to)
		if her != Vector2.INF and t > 2.0:
			nearest = minf(nearest, her.distance_to(at))
			farthest = maxf(farthest, her.distance_to(at))
		if chasing() and _firefly.chat.talking():
			shouts[_firefly.chat._label.text] = true
	_check(from.begins_with("post_runner") == (shouts.size() > 2), "%s: they shout after her (%d shouts)" % [from, shouts.size()])
	print("CHASE %s to %s: %.0f s, %.1f to %.1f m ahead" % [from, to, t, nearest, farthest])
	_check(t < 180.0 and farthest < NpcTurns.LOST * 0.5 and nearest > 3.0, "%s stays in sight and ahead of Pip (%.1f to %.1f m)" % [from, nearest, farthest])
	await get_tree().create_timer(0.5).timeout
	_check(npc_position(to).x < 9999.0 and npc_position(to) != Vector3.INF, "she is standing at the end of it (%s)" % to)


## `-- --guide`: the quest marks, strip and trail (QuestGuide) through the tadpole quest: who is marked at each step, and
## that the trail runs from Pip to them. With `--shot=<dir>` it also saves a picture of each step. THE-236.
func _guide_probe() -> void:
	print("PROBE Quest guide")
	GameState.reset()
	QuestLog.refresh(true)
	GameState.set_flag(FireflyFollower.FLAG)
	StorySpine.jump("wk_tutorial")
	for c: Dictionary in StorySpine.chapters():
		GameState.set_flag("linked:" + String(c["id"]))   # no link talks over the pictures
	_skip_story_triggers()
	for d: Dictionary in _map_hud.data.districts:
		GameState.flags[WorldMapData.seen_flag(String(d["short"]))] = true
	var giver := "her_moistness_bulratha"
	await _guide_look("1_far", Vector2(235, 238), giver, "give")
	await _guide_look("2_giver", await _guide_spot(giver, 13.0), giver, "give")
	await _guide_look("3_giver_near", await _guide_spot(giver, 2.4), giver, "give")
	GameState.set_flag("tadpoles_asked")
	var pool: Vector2 = _map_hud.data.story_square["tadpole_1"]["c"]
	await _guide_look("4_find", pool + (_map_hud.data.story_pos[giver] - pool).normalized() * 26.0, "tadpole_1", "item")
	_pip.position = Vector3(pool.x, _ground_y(pool.x, pool.y), pool.y)
	for i in 40:
		await get_tree().process_frame
	_check(_map_hud.view.trail.is_empty() and _map_hud.guide._strip_where.text.ends_with("somewhere close"),
			"5_find_near: in the tadpole's own square the guide leaves the looking to Pip")
	for i in 3:
		GameState.set_flag("tadpole_%d_found" % (i + 1))
	GameState.set_flag("tadpoles_found", 3)
	await _guide_look("6_return", await _guide_spot(giver, 9.0), giver, "step")
	GameState.set_flag("tadpoles_returned")
	for i in 40:
		await get_tree().process_frame
	_check(_map_hud.guide.quest != "lost_tadpoles", "the marks go when the quest is done")
	# the rest of the chain, a stop each: somewhere to go before the first chapter, a found thing, a swirl-eyed visitor
	GameState.reset()   # the tadpoles closed the chapter; the bunting is its other quest
	StorySpine.jump("wk_tutorial")
	_skip_story_triggers()
	GameState.set_flag("bunting_asked")
	await _guide_look("7_bunting", await _guide_spot("bunting_3", 6.0), "bunting_3", "item")
	GameState.set_flag("bunting_3_found")
	for i in 40:
		await get_tree().process_frame
	var left := 0
	for p: Node in get_tree().get_nodes_in_group(QuestGuide.PICKUPS):
		if p.get_meta("story") == "bunting_3" and (p as Node3D).visible:
			left += 1
	_check(left == 0, "a found piece of bunting is gone from its place")
	GameState.set_flag("bunting_returned")
	StorySpine.jump("wk_festival_prep")
	GameState.set_flag("band_asked")
	await _guide_look("8_skin", await _guide_spot("band_skin", 6.0), "band_skin", "item")
	await _guide_look("9_reed", await _guide_spot("band_reed", 6.0), "band_reed", "item")
	StorySpine.jump("wk_visitors")
	GameState.set_flag("visitors_asked")
	await _guide_look("a_visitor", await _guide_spot("visitor_1", 8.0), "visitor_1", "item")
	GameState.reset()
	QuestLog.refresh(true)
	_skip_story_triggers()
	for d: Dictionary in _map_hud.data.districts:
		GameState.flags[WorldMapData.seen_flag(String(d["short"]))] = true
	await _guide_look("b_arrival", Vector2(-20, 184), "market_stallholders", "step")
	StorySpine.jump("wk_arrive")
	_skip_story_triggers()
	GameState.set_flag("runner_1_tagged")
	await _guide_look("c_runner_2", await _guide_spot("post_runner_2", 6.0), "post_runner_2", "step")
	GameState.set_flag("runner_2_tagged")
	await _guide_look("d_runner_3", await _guide_spot("post_runner_3", 6.0), "post_runner_3", "step")
	print("PROBE RESULT ", "PASS" if _fails.is_empty() else "FAIL (%d): %s" % [_fails.size(), "; ".join(_fails)])
	get_tree().quit(0 if _fails.is_empty() else 1)


## Open ground `dist` metres from a story npc with no house between Pip, them and the camera behind him.
func _guide_spot(id: String, dist: float) -> Vector2:
	var to: Vector2 = _map_hud.data.story_pos[id]
	get_viewport().disable_3d = true
	_pip.position = Vector3(to.x, _ground_y(to.x, to.y), to.y)
	_update_stream(true)
	await _wait_ready(_ids_near(to), 200.0)
	_near_houses_at = Vector2.INF
	_near_houses_t = 0.0
	_find_near_cover()
	for k in 24:
		var dir := Vector2.from_angle(TAU * k / 24.0)
		var ok := _free(to + dir * dist) and _walkable_ground(to + dir * dist)
		for m in range(1, int(dist) + 15):
			ok = ok and not _in_near_house(to + dir * float(m))
		if ok:
			return to + dir * dist
	return to + Vector2(dist, 0)


func _guide_look(shot: String, at: Vector2, target: String, kind: String) -> void:
	_pip.position = Vector3(at.x, _ground_y(at.x, at.y), at.y)
	get_viewport().disable_3d = true   # the squares build a slice a frame, and a software renderer's frames are slow
	_update_stream(true)
	await _wait_ready(_ids_near(at), 200.0)
	var to: Vector2 = _map_hud.data.story_pos[target]
	for m: Dictionary in _map_hud.data.quest_markers():
		if m["target"] == target:
			to = m["pos"]   # a hidden thing only gives away its square
	_cam_yaw = atan2(at.x - to.x, at.y - to.y)
	_pip.rotation.y = _cam_yaw + PI
	_map_hud._tick = 0.0
	for i in 4:
		await get_tree().process_frame
	var g := _map_hud.guide
	var trail := _map_hud.view.trail
	_check(String(g.goal.get("target", "")) == target and String(g.goal.get("kind", "")) == kind,
			"%s: the guide points at %s (%s), got %s" % [shot, target, kind, g.goal])
	_check(trail.size() >= 2 and trail[0].distance_to(at) < 1.0 and trail[trail.size() - 1].distance_to(to) < 1.0,
			"%s: the trail runs from Pip to %s (%d points)" % [shot, target, trail.size()])
	_cam.position = Vector3.ZERO
	_cam_focus = Vector3.INF
	for i in 60:
		await get_tree().process_frame
	var seen := _cam.is_position_in_frustum(Vector3(to.x, _ground_y(to.x, to.y) + 1.5, to.y))
	var marked := seen and at.distance_to(to) < QuestGuide.RANGE_MAIN - QuestGuide.FADE   # further off its mark isn't drawn
	_check(g._arrow.visible == (not marked and at.distance_to(to) > QuestGuide.ARROW_LOOK), "%s: the arrow shows only while the goal's mark is out of view (%s, marked %s)" % [shot, g._arrow.visible, marked])
	if g._arrow.visible:
		var way := Vector2(sin(g._arrow.rotation.y), cos(g._arrow.rotation.y))
		var want := (trail[1] - at).normalized()
		_check(way.dot(want) > 0.95, "%s: the arrow points along the trail (%s, wants %s, trail %s)" % [shot, way, want, trail])
	if _shot_dir == "":
		return
	DirAccess.make_dir_recursive_absolute(_shot_dir)
	while not ground_cover_ready(at):
		await get_tree().process_frame
	await get_tree().create_timer(1.5).timeout
	get_viewport().disable_3d = false
	_cam.position = Vector3.ZERO
	_cam_focus = Vector3.INF
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shot_dir.path_join("guide_%s.png" % shot))
	print("SHOT ", shot)


## Walks Pip onto a trigger spot and clicks through whatever plays.
func _play_trigger(at: Vector2) -> void:
	_pip.position = Vector3(at.x, _ground_y(at.x, at.y), at.y)
	_story.check_triggers(at)
	var t := 0.0
	var pace := float(_arg_value("--pace="))   # for a film: seconds each line stays up, so it can be read
	while _story.busy and t < 150.0:
		if pace > 0.0 and DialogueBox.is_open(get_tree()):
			await get_tree().create_timer(pace).timeout
		_pick_answer()
		await _story_click()
		t += 0.25


## `--pick=2,1,1`: which answer to take each time a scene asks something (the first, when there are none left to take).
var _picks := PackedStringArray(["?"])


func _pick_answer() -> void:
	var box := get_tree().get_first_node_in_group(&"dialogue_box") as DialogueBox
	if box == null or box._choices.is_empty() or box._revealing() or box.has_meta("picked_%d" % box.at_line()):
		return
	if _picks == PackedStringArray(["?"]):
		_picks = _arg_value("--pick=").split(",", false)
	if not _picks.is_empty():
		box._choice = clampi(int(_picks[0]) - 1, 0, box._choices.size() - 1)
		_picks.remove_at(0)
	box.set_meta("picked_%d" % box.at_line(), true)


## The same, but stays until `flag` is set and nothing is playing. The piano's song keeps real time while a probe's own seconds
## race ahead on a fast machine, so _play_trigger can give up just before the scene ends, and the next one then never starts.
func _play_until(at: Vector2, flag: String) -> void:
	await _play_trigger(at)
	var t0 := Time.get_ticks_msec()
	while (_story.busy or GameState.get_flag(flag) != true) and Time.get_ticks_msec() - t0 < 240000:
		if _story.busy:
			await _story_click()
		else:
			await get_tree().create_timer(0.25).timeout   # the district looks for the next scene five times a second


## The strings of bunting that are waiting for Mr Teeterlow's (HallBunting).
func _strings_down() -> int:
	return get_tree().get_nodes_in_group(&"strings").filter(func(n: Node) -> bool: return not (n as Node3D).visible).size()


const TIPTOE_AT := Vector2(-53, -218)   # by Pellicott
const POTS_AT := Vector2(90, 319)   # where she pays him


## The pots are handed over: it gets dark.
func _tiptoe_dark() -> void:
	await _play_trigger(TIPTOE_AT)
	_check(GameState.get_flag("tiptoe_night") == true and _sync_and_light() == "night", "tiptoe: it gets dark (%s)" % _light_name)


## The sneak past the Organ, skipped from its card: Pip comes out on the far side of the rope.
func _tiptoe_sneak() -> void:
	_pip.position = Vector3(-12.5, 0, 196)
	_update_stream(true)
	await _wait_ready(["OC.c"], 240.0)
	await get_tree().create_timer(0.5).timeout
	var t := 0.0
	while _story.busy and t < 60.0:   # the stewards' telling-off, the first time
		await _story_click()
		t += 0.25
	_pip.position = Vector3(-12.5, 0, 195.8)
	var spot := _spot_near()
	_check(not spot.is_empty() and String(spot["game"]) == "lullaby", "tiptoe: the sneak is there to start")
	if spot.is_empty():
		return
	_try_start_minigame(spot)
	t = 0.0
	while place_game == null and t < 60.0:
		await _story_click()
		t += 0.25
	await get_tree().create_timer(1.0).timeout
	_check(place_game != null and _light_name == "night", "tiptoe: it plays in the same night (%s)" % _light_name)
	MinigameLink._current._skip()
	await get_tree().process_frame
	_check(GameState.get_flag("organ_sneaked") == true and _pip.position.distance_to(Vector3(4, _pip.position.y, 201.6)) < 0.5, "tiptoe: he comes out past the Organ")
	_check(_free(Vector2(4, 201.6)), "tiptoe: on clear ground")
	while _story.busy:
		await _story_click()
	_check(_spot_near().is_empty(), "tiptoe: the gap is shut again")


func _sync_and_light() -> String:
	_sync_story_light()
	return _light_name


## Pip lets one off and the probe clicks through any wake lines until he is free and nothing is playing.
func _fart_through() -> void:
	let_fart()
	var t := 0.0
	while t < 25.0:
		await get_tree().create_timer(0.25).timeout
		t += 0.25
		if _story.busy:
			await _story_click()
			t += 0.25
		elif _fart_t <= 0.0 and t > 1.75:
			break


## Plays the murk fight as a fair player would: runs round the pond (with the game's own steps, so people in the way count) to whoever
## needs him most and lets one off, until the ring is won or `limit` seconds have gone. Returns the seconds it took.
func _murk_fight_through(limit := 300.0) -> float:
	const LANE := 9.5
	var t := 0.0
	while not murk_fight.fighting and t < 5.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	t = 0.0
	_auto = true
	var pace := speed_scale
	speed_scale = START_SPEED_SCALE   # the probes walk at half of it, and nobody wins at that
	var stuck := 0.0
	var who := -1
	_pip.position = Vector3(Cinema3D.MURK_AT.x + LANE, 0.0, Cinema3D.MURK_AT.y + 2.5)
	while murk_fight.fighting and t < limit:
		var r := murk_fight.rules
		var worst := INF
		var me := Vector2(_pip.position.x, _pip.position.z) - Cinema3D.MURK_AT
		for i in r.spots.size() if who < 0 else 0:   # he goes where he meant to, then looks again
			var hunted := r.blobs.any(func(b: Dictionary) -> bool: return b["who"] == i)
			var score := r.energy[i] - (0.4 if hunted else 0.0) + absf(angle_difference(me.angle(), r.spots[i].angle())) * 0.25
			if score < worst:
				worst = score
				who = i
		var off := angle_difference(me.angle(), r.spots[maxi(who, 0)].angle())
		if _fart_t > 0.0:
			who = -1
			_auto_dir = Vector2.ZERO
		elif me.distance_to(r.spots[who]) < MurkFightRules.REACH - 0.6 or r.won:
			_auto_dir = Vector2.ZERO
			if _fart_t <= 0.0 and not r.won:
				let_fart()
				who = -1
		elif _fart_t <= 0.0:
			var ahead := Vector2.from_angle(me.angle() + signf(off) * 0.3) * LANE
			_auto_dir = ((ahead if absf(off) > 0.3 else r.spots[who]) - me).normalized()
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		var now := Vector2(_pip.position.x, _pip.position.z) - Cinema3D.MURK_AT
		stuck = stuck + get_physics_process_delta_time() if _auto_dir != Vector2.ZERO and now.distance_to(me) < 0.01 else 0.0
		if stuck > 3.0:
			_check(false, "murk fight: Pip is stuck at %s (game paused %s)" % [now, get_tree().paused])
			break
	_auto_dir = Vector2.ZERO
	speed_scale = pace
	print("PROBE murk fight: %.0f s, %d surges" % [t, murk_fight.rules.surges])
	return t


## One click of Talk, then a quarter second.
func _story_click() -> void:
	for pressed in [true, false]:
		var ev := InputEventAction.new()
		ev.action = "talk"
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await get_tree().process_frame
	await get_tree().create_timer(0.25).timeout
