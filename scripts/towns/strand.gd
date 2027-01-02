extends "res://scripts/towns/strand_road.gd"
## Spawnbury's Strand, Tidesend's second district (docs/plans/strand-story.md, docs/recipes/town-map.md, "A beach"): a long beach under one row of houses in a seaside
## style of their own, a party barge that cuts it in two, and a headland with a cove behind it. Its shape is tools/town_map/maps/strand.json.
##   godot --headless --fixed-fps 60 --path . res://scenes/grey/strand.tscn -- --check       PASS or FAIL; =low, mid, high, sea, land, tracks or quest for a part of it
##   ... --fixed-fps 60 ... -- --shot=<dir>                                                      pictures (needs a display)

const TURN := 20.0           ## seconds from one tide to the next: the edge of the sea comes up the sand slower than he walks
const BARGE := "The beached barge"
const OFF := 0.36            ## a side of the pier no higher than this over the sand has no rail
const TIDE_SAYS := {"low": "The tide goes out, and leaves things behind.", "mid": "Middle tide. The barge cuts the beach in two.", "high": "The tide comes in. There's only the top of the beach left."}

## Bathing huts, parasols and the rest: [model, where, how tall, turned by, how wide a thing to walk into].
const ON_SAND: Array[Array] = [
	["hut", Vector2(108, 122), 3.3, 0.15, 2.0], ["hut", Vector2(112.5, 121.6), 3.3, -0.05, 2.0], ["hut", Vector2(117, 121.8), 3.3, 0.1, 2.0], ["hut", Vector2(196, 117), 3.3, -0.2, 2.0], ["hut", Vector2(200.5, 116), 3.3, -0.1, 2.0],
	["parasol", Vector2(100, 128), 2.7, 0.0, 0.3], ["parasol", Vector2(124, 130), 2.7, 0.7, 0.3], ["parasol", Vector2(188, 128), 2.7, 1.3, 0.3], ["parasol", Vector2(214, 130), 2.7, 2.0, 0.3], ["parasol", Vector2(238, 131), 2.7, 2.6, 0.3], ["parasol", Vector2(328, 100), 2.7, 0.4, 0.3],
	["castle", Vector2(128, 133), 1.5, 2.9, 1.5], ["castle", Vector2(222, 133), 1.9, 0.2, 1.8], ["swan", Vector2(189.5, 99.5), 2.1, -0.5, 1.4]]

const LOW_FOR := 110.0       ## seconds the tide stays out,
const BELL := 9.0            ## and this long between the bell and the sea,
const HIGH_FOR := 28.0       ## which stays this long
const MOORED_AT := 176.0     ## how far down the map she lies beside the pier, once she floats
## Seats that look at the sea, where a tide can be let go by.
const BENCHES: Array[Vector2] = [Vector2(100, 107.5), Vector2(140.5, 114.5), Vector2(209, 104.5), Vector2(256, 99)]

var barge: StrandBarge
var folk: StrandFolk
var quest: StrandQuest
var guide: TownGuide
var _clock := 0.0
var _belled := false
var _rest_pose: PipRestPose
var _pier_side := Vector3.ZERO   ## where he steps across to her from


func _map_id() -> String:
	return "strand"


func _called() -> String:
	return "Spawnbury's Strand"


func _town() -> TownGround:
	var g := super()
	for h in g.houses:
		if h["name"] == BARGE:
			h["climb"] = true   # it is no box with a roof: _build_barge makes it
	return g


func _earth() -> Array[String]:
	return ["The Duchess's kart yard"]


func _house_folder() -> String:
	return "res://assets/houses/strand/"


## Nothing of the swamp's out here: no cypresses, lilies or mist.
func _dressing_rules() -> Dictionary:
	var keep: Array[Vector3] = [Vector3(168, 120, 9.0)]
	for b in BENCHES:
		keep.append(Vector3(b.x, b.y, 2.0))
	for t in ON_SAND:
		keep.append(Vector3(t[1].x, t[1].y, 2.5))
	for p: Vector2 in [StrandHelping.CHAIR, StrandHelping.DRY, StrandHelping.X, StrandHelping.DOT_BY, StrandHelping.TOWEL]:
		keep.append(Vector3(p.x, p.y, 2.6))
	return {"swamp": false, "woods": 0.3, "keep": keep, "view": Vector2(170, 260)}


func _scatter() -> Dictionary:
	return {"boulders": 5.0, "stones": 10.0, "bushes": 16.0, "gorse": 26.0, "scrub": 40.0, "flowers": 16.0, "driftwood": 6.0}


func _hill_stop() -> float:
	return INF   # dunes are for running up


func _stand_houses() -> PlankHouses:
	var hull: Dictionary = ground.houses.filter(func(h: Dictionary) -> bool: return h["name"] == BARGE)[0]
	hull["block"] = "barge"   # no house is to be built on it
	var kit := PlankHouses.new(ground, _house_folder(), {"tide_mark": TIDE_MARK, "blocks": 0, "boats": false})
	_boards = PlankWays.new(ground, kit.rows)
	for t in ON_SAND:
		ground._add_house(t[1], t[4], t[4], t[3], t[2] * 0.8, "")
	ground._add_house(StrandHelping.CHAIR, 1.2, 1.4, StrandHelping.CHAIR_TURN, 1.0, "")
	dressing = TownDressing.new(ground, kit, _dressing_rules())
	for b in BENCHES:
		var at := Vector3(b.x, ground.stand(b, -INF), b.y)
		kit.stand("bench", "grey", at, 0.0, 1.1)
		dressing.benches.append(at)
	_strew(kit)
	return kit


func _raise() -> void:
	tide_time = TURN
	await super()
	_build_barge()
	await _breath()
	firefly.queue_free()   # his folk bring her
	firefly = null
	var people := StrandFolk.new(self)
	folk = people
	add_child(people)
	while not people.settled:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	quest = StrandQuest.new(self, people)
	people.quest = quest
	people.played.connect(func(_id: String) -> void: quest.keep())
	add_child(quest)
	await _breath()
	_rest_pose = PipRester.give(pip.look.get_child(0) as Node3D).pose
	_build_signs_by_her()
	guide = TownGuide.new(self, people, quest)
	add_child(guide)


func _housed() -> void:
	super()
	for t in ON_SAND:
		var thing := BeachThings.make(t[0], t[2])
		thing.position = Vector3(t[1].x, ground.height(t[1]), t[1].y)
		thing.rotation.y = t[3]
		add_child(thing)


## The pier has rails he can't walk through. Its first stretch is open, where the sand is no more than a step down; then its sides are boarded to
## the ground, until there is room to walk under it.
func _dress_way(mi: MeshInstance3D, w: Dictionary) -> void:
	if w["kind"] != "bridge" or float(w["up"]) > 0.0:
		await super(mi, w)
		return
	var skirt := PackedVector3Array()
	var line: PackedVector2Array = w["line"]
	for i in line.size() - 1:
		var side := (line[i + 1] - line[i]).orthogonal().normalized() * float(w["w"]) * 0.5
		var n := maxi(1, ceili(line[i].distance_to(line[i + 1]) / 0.5))
		for k in n:
			for by: Vector2 in [side, -side]:
				var a := line[i].lerp(line[i + 1], float(k) / n) + by
				var b := line[i].lerp(line[i + 1], (k + 1.0) / n) + by
				var top := ground.deck(w, a, -0.1) + TownGround.LIFT
				var drop := top - ground.height(a)
				if drop < OFF:
					_boards.gaps.append(Vector3(a.x, a.y, 0.4))
				elif drop < 1.6:
					var a1 := Vector3(a.x, top, a.y)
					var b1 := Vector3(b.x, top, b.y)
					var down := Vector3.DOWN * (drop + 0.4)
					skirt.append_array([a1 + down, b1 + down, b1, a1 + down, b1, a1])
	await super(mi, w)   # its boards and rails, now that the gaps are known
	if not skirt.is_empty():
		var boards := SurfaceTool.new()
		boards.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in skirt:
			boards.add_vertex(v)
		boards.generate_normals()
		var sides := MeshInstance3D.new()
		sides.mesh = boards.commit()
		sides.material_override = BeachThings.shade(StrandBarge.WOOD)
		add_child(sides)
		_fence(skirt)


# --- What stands on the sand ------------------------------------------------------------------------------------------------------------

func _build_barge() -> void:
	for h in ground.houses:
		if h["name"] == BARGE:
			barge = StrandBarge.new(ground, h)
			add_child(barge)
			if gently:
				barge.body.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
	# beside the pier, her gap against it
	var line: PackedVector2Array = ground.way("w7")["line"]
	for i in line.size() - 1:
		if line[i].y <= MOORED_AT and line[i + 1].y > MOORED_AT:
			var way := (line[i + 1] - line[i]).normalized()
			var mid := line[i].lerp(line[i + 1], (MOORED_AT - line[i].y) / (line[i + 1].y - line[i].y))
			var out := Vector2(way.y, -way.x)   # east
			var c := mid + out * (float(ground.way("w7")["w"]) * 0.5 + StrandBarge.WIDE * 0.5 + 0.5)
			barge.moored = Transform3D(Basis(Vector3.UP, atan2(way.x, way.y)), Vector3(c.x, 0, c.y))
			var on := mid + way * StrandBarge.GAP
			_pier_side = Vector3(on.x, ground.stand(on, INF), on.y)
			barge.make_ramp(_pier_side.y)


func _build_signs_by_her() -> void:
	var at := quest.signs()
	folk._board("THIS IS NOT THE DUCHESS'S BARGE", folk._on(at + Vector2(-0.9, 0)), PI + 0.15, 1.6)
	folk._board("NOR IS IT THE ARCHDUKE'S", folk._on(at + Vector2(1.1, 0.3)), PI - 0.12, 1.6)


## The stuck barge's gangplank starts below the sand, where the plan says there is a barge and nobody may stand: a moving tide would hop him off it.
func _ashore() -> void:
	if barge != null and not barge.afloat and pip != null and barge.by_plank(pip.position) and pip.position.y > ground.level:
		return
	super()


# --- The tide ---------------------------------------------------------------------------------------------------------------------------

## It keeps its own time here (docs/plans/strand-story.md): out for LOW_FOR, a bell, then in, and out again. Nobody has to stand about for it: a bench passes the time.
func _tide_clock(delta: float) -> void:
	if folk == null or _auto or quest._busy or aboard() or not is_equal_approx(ground.level, _tide_level()) or (folk.talking and dig().active == ""):
		return
	_clock += delta
	if ground.tide == "high":
		if _clock > HIGH_FOR:
			set_tide("low")
	elif ground.tide == "mid":   # as it was next door, or in an older game
		set_tide("low")
	elif _clock > LOW_FOR + BELL:
		set_tide("high")
	elif _clock > LOW_FOR and not _belled:
		_belled = true
		if sounds != null:
			var at := ground.pin("notices")
			sounds.call_out("tide_bell", Vector3(at.x, 4.0, at.y), -9.0)
		if dig().active == "" and not folk.talking and not folk.heard.has("st_bell_first") and ground.beach(Vector2(pip.position.x, pip.position.z)) > 3.0:
			quest._scene("st_bell_first")
		else:
			say("The bell! The sea's on its way back.")


func dig() -> BeachDig:
	return quest.dig


## Brings the water to `to` in about `secs` seconds, whatever the clock says.
func rush(to: String, secs: float) -> void:
	var far := absf(float(TownGround.LEVELS[to]) - ground.level)
	tide_time = 0.9 * secs / maxf(far, 0.1)
	set_tide(to)


func set_tide(to: String, at_once := false) -> void:
	super(to, at_once)
	_clock = 0.0
	_belled = false
	if quest != null:
		if to == "high":
			quest.sea_came_in()
		quest.light_lamp()
	say("The tide goes out. There's a lamp lit by Mrs Burridge's hatch." if quest != null and quest._lamp.visible else TIDE_SAYS[to])


func _after_tide() -> void:
	super()
	if is_equal_approx(ground.level, _tide_level()):
		tide_time = TURN
	if quest != null:
		folk.show_mossop(quest.found_mossop)
		quest.light_lamp()


# --- The people, and what Talk does -----------------------------------------------------------------------------------------------------

func _people() -> TownFolk:
	return folk


func _bench() -> Vector3:
	for b: Vector3 in dressing.benches:
		if pip.position.distance_to(b) < 1.9:
			return b
	return Vector3.INF


## On the barge, out on the water.
func aboard() -> bool:
	return barge != null and barge.afloat and pip.under == barge.body


## The spot on the pier beside her gap, and the one he steps down on to.
func _boarding(on_deck: bool) -> Vector3:
	return barge.transform * Vector3(-3.0, StrandBarge.DECK + 0.05, StrandBarge.GAP) if on_deck else _pier_side


func _near() -> String:
	if folk == null:
		return ""
	if aboard() and folk.near(pip.position, true).is_empty():
		return "ashore" if pip.position.distance_to(_boarding(true)) < 3.2 else ""
	var wants := quest.near(pip.position)
	if wants != "":
		return "quest"
	if not folk.near(pip.position, true).is_empty():
		return "folk"
	if folk.near_bix(pip.position):
		return "bix"
	if barge.afloat and pip.position.distance_to(_pier_side) < 3.0:
		return "aboard"
	if _bench() != Vector3.INF:
		return "bench"
	if not folk.words_near(pip.position).is_empty():
		return "words"
	if not folk.door_near(pip.position).is_empty():
		return "door"
	return "" if folk.near(pip.position).is_empty() else "stranger"


func _offer(near: String) -> String:
	if near == "quest":
		return quest.offer(quest.near(pip.position))
	return {"folk": "talk", "stranger": "talk", "bix": "talk", "door": "knock", "words": "read", "bench": "sit and wait for the tide", "aboard": "go aboard", "ashore": "go ashore"}.get(near, "")


func _use() -> void:
	match _near():
		"quest": quest.use(quest.near(pip.position))
		"folk": folk.talk(folk.near(pip.position, true))
		"stranger": folk.talk(folk.near(pip.position))
		"bix": folk.talk_to_bix()
		"words": folk.read_out(folk.words_near(pip.position))
		"door": folk.knock(folk.door_near(pip.position))
		"bench": _sit()
		"aboard": _step_across(true)
		"ashore": _step_across(false)


## Between the pier and the barge, which the tide never leaves at the same height.
func _step_across(on_deck: bool) -> void:
	if folk.talking:
		return
	folk.talking = true
	await quest.fade(1.0, 0.25)
	pip.put(_boarding(on_deck))
	pip.look.position.y = 0.0
	if on_deck:   # the camera out over the side, clear of her pavilion
		_yaw = barge.rotation.y - PI * 0.5
		pip.look.rotation.y = barge.rotation.y + PI * 0.5
	_focus = Vector3.INF
	await get_tree().physics_frame
	folk.talking = false
	pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
	await quest.fade(0.0, 0.3)


## Up on a bench with his feet swinging while the sea comes in and goes out again, a good deal faster than it does.
func _sit() -> void:
	var seat := _bench()
	if seat == Vector3.INF or folk.talking:
		return
	folk.talking = true
	folk.hush()
	var stood := pip.position
	var out := Vector3(0, 0, 1)
	var side := out.cross(Vector3.UP)
	pip.position = seat + out * 0.3
	pip.look.rotation.y = 0.0
	_rest_pose.seat = 0.5 / KartPip.SIZE
	folk.cinematic = true
	folk.firefly_at = seat + side * 0.85 + Vector3.UP * 0.85
	folk.view = [seat - out * 4.2 - side * 2.4 + Vector3.UP * 2.3, seat + out * 5.0 + Vector3.UP * 0.2]
	create_tween().tween_property(_rest_pose, "perch", 1.0, 0.5).set_trans(Tween.TRANS_SINE)
	var kick := create_tween().set_loops()
	kick.tween_property(_rest_pose, "swing", 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	kick.tween_property(_rest_pose, "swing", -1.0, 0.7).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(0.8).timeout
	await folk.play("st_bench" if not folk.heard.has("st_bench") else "st_bench_again")
	for to: String in (["low"] if ground.tide != "low" or not is_equal_approx(ground.level, _tide_level()) else ["high", "low"]):
		rush(to, 3.5)
		while is_inside_tree() and not is_equal_approx(ground.level, _tide_level()):
			await get_tree().process_frame
		if not is_inside_tree():
			return
	kick.kill()
	var up := create_tween()
	up.tween_property(_rest_pose, "perch", 0.0, 0.35)
	await up.finished
	_rest_pose.swing = 0.0
	pip.position = stood
	folk.firefly_at = Vector3.INF
	folk.cinematic = false
	folk.view = []
	folk.talking = false
	quest.keep()


func step(dir: Vector2, delta: float) -> void:
	super(folk.round_them(dir, pip.position) if folk != null else dir, delta)


func _physics_process(delta: float) -> void:
	if folk == null or held:
		super(delta)
		return
	_tide_clock(delta)
	if folk.talking or folk._farting:
		if folk.talking and not folk.walking_him and _gait != "pip_idle":
			_gait = "pip_idle"
			_anim.speed_scale = 1.0
			_anim.play("pip_idle")
		_tide_tick(delta)
		return
	super(delta)
	if _auto or held:
		return
	if Input.is_action_just_pressed("fart"):
		await folk.let_fart()
	else:
		quest.watch(pip.position)


func _process(delta: float) -> void:
	super(delta)
	if folk == null:
		return
	folk.tick(delta, cam, pip.position)
	if not asleep and TownWaypoint.secret("strand", "cove") and Vector2(pip.position.x, pip.position.z).distance_to(ground.pin("cove")) < 14.0:
		GameState.set_flag(TownWaypoint.SECRET["strand/cove"])   # the big map lists it from now on
	if folk.talking:
		_hint.text = ""


func _hint_words() -> String:
	if folk == null:
		return _called()
	var what := _offer(_near())
	return TIDE_WORDS[ground.tide] + ("    ·    Talk: " + what if what != "" else "") + "    ·    Fart"


## The barge's plot of sand, once she has left it.
func clear_barge_plot() -> void:
	for h in ground.houses:
		if h["name"] == BARGE:
			h["c"] = Vector2(-500, -500)


func at_ease() -> bool:
	return super() and folk != null and not folk.talking and not folk._farting and not quest._busy and not aboard()


func wake(from: Dictionary) -> void:
	super(from)
	folk.firefly.visible = true
	folk.firefly.jump_to(pip.look.global_position + Vector3(0.7, 1.6, 0.4))
	folk.show_duchess(quest.duchess_here())
	_clock = 0.0


## It is always low tide when he arrives, so a save made out on the low sand finds him out there.
func place_pip(at: Vector3, turn: float) -> void:
	set_tide("low", true)
	super(at, turn)


func fall_asleep() -> void:
	quest.keep()
	folk.firefly.visible = false
	super()


# --- Checking it ------------------------------------------------------------------------------------------------------------------------

func _check(only := "") -> void:
	var part := func(id: String) -> bool: return only == "" or only.split(",").has(id)
	await _settle()
	for t: String in TIDES:
		if part.call(t):
			await _check_tide(t)
	if part.call("sea"):
		await _check_sea()
	if part.call("land"):
		await _check_land()
		_ok(_climb(barge.climb()), "up the barge's gangplank and along its deck")
		var back := barge.climb()
		back.reverse()
		_ok(_climb(back), "and back down to the beach")
	if part.call("tracks"):
		await _check_tracks()
	if part.call("quest"):
		folk.quick = true
		folk.hurry()
		await quest.check(_ok)
		await _check_mooring()
	if part.call("helping"):
		folk.quick = true
		folk.hurry()
		await quest.helping.check(_ok)
	print("PASS all" if _bad == 0 else "FAIL %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)


## His feet leave prints in the sand, none on the pier, rings in the shallows, and the sea wipes them out (town_tracks.gd).
func _check_tracks() -> void:
	set_tide("low", true)
	var go := func(from: Vector2, way: Vector2, secs: float) -> void:
		put_pip(from)
		for i in int(secs * 60.0):
			step(way, 1.0 / 60.0)
			await get_tree().physics_frame
	var before := tracks.prints
	await go.call(Vector2(200, 150), Vector2(1, 0), 2.0)
	_ok(tracks.prints - before >= 8 and tracks.splashes == 0, "two seconds on the sand leave prints: %d" % (tracks.prints - before))
	var last: Dictionary = tracks._kept[posmod(tracks._next - 1, TownTracks.MANY)]
	_ok((last["at"] as Vector2).distance_to(_here()) < 1.2, "and the last is at his feet")
	before = tracks.prints
	var line: PackedVector2Array = ground.way("w7")["line"]
	await go.call(line[line.size() - 1].lerp(line[line.size() - 2], 0.9), (line[line.size() - 2] - line[line.size() - 1]).normalized(), 1.0)
	_ok(tracks.prints == before, "none on the pier's boards: %d" % (tracks.prints - before))
	var z := 140.0
	while ground.height(Vector2(205, z)) > ground.level - 0.1 and z < 199.0:
		z += 0.05
	await go.call(Vector2(205, z), Vector2(1, 0), 1.5)
	_ok(tracks.splashes >= 5, "steps in the low tide's shallows splash: %d" % tracks.splashes)
	var rings := tracks._next_wake
	folk.farted.emit(_here(), 0)
	_ok(tracks._next_wake != rings, "a fart in them makes a ring")
	set_tide("high", true)
	for i in 30:
		await get_tree().process_frame
	_ok(float(last["until"]) < tracks.now + TownTracks.WASHED, "the tide wipes them out")
	set_tide("low", true)


## Across to her from the pier and back, at every tide.
func _check_mooring() -> void:
	for t: String in TIDES:
		set_tide(t, true)
		await get_tree().physics_frame
		await get_tree().physics_frame
		pip.put(_pier_side)
		pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
		_ok(_near() == "aboard", "%s: he can go aboard from the pier: %s at %s" % [t, _near(), pip.position])
		await _step_across(true)
		for i in 60:
			pip.walk(Vector2(0, 0.6), RUN * 0.5, 1.0 / 60.0)
			_ashore()
		_ok(aboard() and absf(pip.position.y - (barge.transform * Vector3(0, StrandBarge.DECK, 0)).y) < 0.3, "%s: and walks about on deck: %s" % [t, pip.position])
		await _step_across(false)
		_ok(pip.position.distance_to(_pier_side) < 0.5, "%s: and ashore again" % t)


func _here() -> Vector2:
	return Vector2(pip.position.x, pip.position.z)


func _climb(trail: PackedVector3Array) -> bool:
	put_pip(Vector2(trail[0].x, trail[0].z), trail[0].y)
	pip.put(trail[0] + Vector3.UP * 0.3)
	for at in trail.slice(1):
		if _run_along(PackedVector2Array([Vector2(at.x, at.z)]), 0.4) < 0.0 or absf(pip.position.y - at.y) > 0.8:
			print("  off it at %s, wanted %s" % [pip.position, at])
			return false
	return true


## Everywhere that has a name, from the road in: reached or not as it should be, how long the walk is, and then really run.
func _check_tide(tide: String) -> void:
	set_tide(tide, true)
	await _settle()
	var from := _first_step()
	var f := _flood(from)
	var spots := {}
	for p in ground.pins:
		if p["kind"] in ["exit", "place", "dig"] and p["id"] != ground.data["start"]:
			spots[p["id"]] = Vector2(p["x"], p["y"])
	for s in ground.spaces:
		spots[s["name"]] = (s["box"] as Rect2).get_center()
	for s: Dictionary in ground.data["shapes"]:
		if s["layer"] == "land":
			spots[s["name"]] = TownGround._box(ground._points(s["line"]), 0.0).get_center()
	var words := PackedStringArray()
	for id: String in spots:
		var c := _close_to(f, spots[id])
		var dry := id.begins_with("d") or id in ["xSunken", "Gull Bar"]   # only the low tide leaves these a way
		if id == "look":   # on top of the headland: the plan's lower floor says nothing about it
			continue
		if c.x < 0 or (dry and tide != "low"):
			_ok(c.x < 0 and dry and tide != "low", "%s: %s is %s" % [tide, id, "cut off" if c.x < 0 else "reached, and shouldn't be"])
			continue
		var far: float = f["dist"][c]
		var path := _plan(f, spots[id])
		put_pip(from)
		var t := _run_along(path)
		words.append("%s %.0f s" % [id, t])
		_ok(t > 0.0 and t < far / RUN * 1.15 + 2.0, "%s: he runs to %s in %.0f s" % [tide, id, t])
	print("  %s: %s" % [tide, ", ".join(words)])
	# from one side of the barge to the other by the sand alone
	var h: Dictionary = ground.houses.filter(func(b: Dictionary) -> bool: return b["name"] == BARGE)[0]
	var end := (h["c"] as Vector2) + Vector2.DOWN.rotated(h["a"]) * (float(h["d"]) * 0.5 + 3.0)
	_ok(ground.can_walk(end) == (tide == "low"), "%s: the way round the barge's stern is %s" % [tide, "dry" if ground.can_walk(end) else "under water"])


## The plan doesn't know the pier is railed and boarded, but for its first stretch.
func _reaches(a: Vector2, y: float, b: Vector2) -> float:
	for w in ground.ways:
		if w["kind"] == "bridge" and float(w["up"]) <= 0.0 and (ground.deck(w, a) > -INF) != (ground.deck(w, b) > -INF):
			if ground.deck(w, a, -1.6) + TownGround.LIFT - minf(ground.height(a), ground.height(b)) > OFF - 0.06:
				return NAN
	return super(a, y, b)


func _plan(f: Dictionary, to: Vector2) -> PackedVector2Array:
	var path := PackedVector2Array()
	var c := _close_to(f, to)
	while f["back"].has(c):
		path.append(Vector2(c.x, c.y))
		c = f["back"][c]
	path.reverse()
	return path


## Nobody gets out of his depth, whatever the water does.
func _check_sea() -> void:
	for t: String in TIDES:
		set_tide(t, true)
		await _settle()
		var deep := 0
		var n := 0
		for x in range(10, int(ground.size.x) - 6, 8):
			var z := 60.0
			while z < ground.size.y and ground.water_at(Vector2(x, z)) < 1.0:
				z += 1.0
			if not ground.can_walk(Vector2(x, z)) or ground.house_at(Vector2(x, z), 0.6) >= 0 or ground.rocks[0].inside(Vector2(x, z)) > -TownRock.OUT - 1.0:
				continue
			n += 1
			put_pip(Vector2(x, z), 1.6)
			for i in 900:
				pip.walk(Vector2(0.25 if (x / 8) % 2 == 0 else -0.25, 1.0), RUN, 1.0 / 60.0)
			if pip.under == _land and (not ground.firm(_here()) or pip.position.y < ground.level - 0.5):
				deep += 1
				print("  in the sea at %s" % pip.position)
		_ok(deep == 0 and n > 20, "%s: running at the sea never takes him out of his depth: %d of %d" % [t, deep, n])
	# caught out on the flats when it turns
	for spot: Vector2 in [Vector2(52, 146), Vector2(150, 160), Vector2(206, 158), Vector2(300, 160)]:
		set_tide("low", true)
		await _settle()
		put_pip(spot)
		pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
		set_tide("high")
		var jump := 0.0
		var was := _here()
		var late := 0
		while not is_equal_approx(ground.level, _tide_level()) or (_up_beach != Vector2.INF and late < 900):
			_tide_tick(1.0 / 60.0)
			_wade(1.0 / 60.0)
			late += 1 if is_equal_approx(ground.level, _tide_level()) else 0
			pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
			jump = maxf(jump, _here().distance_to(was))
			was = _here()
			if Engine.get_physics_frames() % 2 == 0:
				await get_tree().physics_frame
				if not is_inside_tree():
					return
		_ok(ground.can_walk(_here()) and pip.position.y > ground.level - 0.35 and jump < 0.5, "caught at %s, the tide walks him to %s, %.1f m at most at once" % [spot, _here().round(), jump])


func _shots(dir: String) -> void:
	await _pictures(dir, [["1_in_by_the_road", Vector2(26, 68), Vector2(1, 0.9), "mid"], ["2_the_front", Vector2(52, 92), Vector2(1, 0.25), "mid"],
			["3_promenade_and_barge", Vector2(146, 104), Vector2(0.6, 1), "mid"], ["4_barge_at_low", Vector2(136, 156), Vector2(1, -0.5), "low"],
			["5_beach_at_low", Vector2(230, 140), Vector2(-1, 0.1), "low"], ["6_the_same_at_high", Vector2(212, 118), Vector2(-1, 0.3), "high"],
			["7_from_the_headland", Vector2(294, 128), Vector2(-1, 0.05), "low"], ["8_the_cove", Vector2(330, 100), Vector2(-0.6, 1), "mid"],
			["9_lace_backs", Vector2(120, 78), Vector2(1, 0.1), "mid"], ["10_tide_steps", Vector2(267, 150), Vector2(0.05, 1), "low"]], Vector3(178, 190, 268), Vector3(178, 0, 100))
