extends Node3D
## Tidesend as one place to walk about in, with no loading screen between its districts (THE-378, docs/recipes/district-joins.md).
## Each district stays a map and a scene of its own (grey_town.gd). This holds the one Pip is in and, when he comes near a way out, builds the one
## beyond it, a little a frame, on the far side of the pass that joins them (data/town_maps/joins.json). At the seam it hands him over.
## The district he is in always stands with its corner at the middle of the world, so a district never has to know where it is: at the
## seam both are moved, not Pip's surroundings as he sees them.
## It is also what a save is made on: `GameState.towns` says which district, and the place is in that district's own metres.
##   godot --headless --fixed-fps 60 --path . res://scenes/grey/tidesend.tscn -- --check      there and back again, PASS or FAIL
##   ... -- --join=<n>        only the join on that row of joins.json (from 0), over it and back
##   ... -- --shot=<dir>      pictures of the walk over (needs a display)

const JOINS := "res://data/town_maps/joins.json"
const KEY := "tidesend"          ## in GameState.towns: {"at": district id}
const FIRST := "divide"
const NEAR := 95.0               ## metres from a way out at which the district beyond it is begun, on the lower quality tiers
const FAR := 140.0               ## and at which it is put away again
const NEAR_ONE := 160.0          ## the most the better tiers make of NEAR, in a district with one way out
const UNSEEN := 45.0            ## how far from the join a fight can do without the neighbour
const NEAR_TWO := 120.0          ## and in one with two: short of half its length, so that only one neighbour stands at a time
const SWAP := 25.0               ## another way out must be this much nearer before the neighbour is changed for its own
const HURRY := 14.0              ## this near the seam and still nothing there: more of each frame goes into it
const SLICE := 6                 ## milliseconds a frame for building, and for putting away
const HURRY_SLICE := 24
const OVER := 0.6                ## metres past the seam before he changes hands, so he can't flicker between the two
const SAVE_GAP := 10.0           ## seconds between autosaves at the least
## Until the story gets to Tidesend it keeps saves of its own here, so that looking round it never touches the player's game.
const TRYOUT := "user://saves_tidesend/"

static var _kept := {}           ## the player's own run and save folder, put back on the way out
static var _again := false       ## this scene is only starting over
static var start_district := ""  ## set by the review list: open in this district, on its sandbox saves rather than the try-out ones
static var _reviewing := false

var here: Node3D                 ## the district Pip is in
var here_id := ""
var next: Node3D                 ## the one beyond the nearest way out, or null
var next_id := ""
var ready_next := false          ## it is built and stands in its place
var building_ms := 0             ## how long the last one took, for the check
var _maps: Dictionary
var _way := {}                   ## the join between the two: {exit, to, to_exit, and any of TownGround.PASS}
var _begun := 0
var _tick := 0
var _seen := -1
var _due := false
var _wait := 0.0
var _probe := not RendererRelaunch.players_run()   ## a check or pictures: nothing is saved, and the player's run is left alone


func _ready() -> void:
	process_physics_priority = 100   # after the districts: what is moved here has settled by the next step
	_maps = JSON.parse_string(FileAccess.get_file_as_string(JOINS))
	var asked := start_district
	start_district = ""
	_reviewing = asked != "" or (_reviewing and SaveGame.folder == ReviewList.SANDBOX)
	if not _probe and not _reviewing:
		_try_out()
	var spot := SaveGame.take_arrival(scene_file_path)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--join="):
			asked = _maps["joins"][int(a.trim_prefix("--join="))]["a"][0]
	here_id = String((GameState.towns.get(KEY, {}) as Dictionary).get("at", FIRST))
	if asked != "":
		here_id = asked
	if not (_maps["districts"] as Dictionary).has(here_id):   # a save from a district that has gone since
		here_id = FIRST
		spot = {}
	here = _make(here_id)
	add_child(here)
	if spot.get("position") is Vector3:
		here.call("place_pip", spot["position"], float(spot.get("heading", 0.0)))
	_remember()
	for a in OS.get_cmdline_user_args():
		if a == "--check":
			_check.call_deferred()
		if a.begins_with("--join="):
			_check_join.call_deferred(_maps["joins"][int(a.trim_prefix("--join="))])
		if a.begins_with("--shot="):
			_shots.call_deferred(a.trim_prefix("--shot="))


func _exit_tree() -> void:
	if next != null and is_instance_valid(next):
		_drop(next, get_tree())
	if _again or String(SaveGame._arrival.get("screen", "")) == scene_file_path:
		return   # coming straight back
	if not _kept.is_empty():
		GameState.from_dict(_kept["run"])
		SaveGame.folder = _kept["folder"]
		SaveGame.last_slot = _kept["slot"]
		_kept = {}


# --- The run ------------------------------------------------------------------------------------------------------------------------

func _try_out() -> void:
	if _again:
		_again = false
		return
	if SaveGame.folder == TRYOUT:
		return
	_kept = {"run": GameState.to_dict(), "folder": SaveGame.folder, "slot": SaveGame.last_slot}
	SaveGame.folder = TRYOUT
	SaveGame.new_game()
	var slot := SaveGame.latest()
	if slot < 0 or SaveGame.restore(slot) != scene_file_path:
		SaveGame.new_game()
		_bring_over()


## What The Divide remembered before it had a save (up to Pip Divide 13), once.
func _bring_over() -> void:
	for old: Array in [["user://divide_quest.json", DivideQuest.KEY], ["user://kart_race.json", KartMemory.KEY]]:
		if FileAccess.file_exists(old[0]):
			var was: Variant = JSON.parse_string(FileAccess.get_file_as_string(old[0]))
			if was is Dictionary:
				GameState.towns[old[1]] = was
			DirAccess.rename_absolute(old[0], String(old[0]) + ".old")


## Everything as if Pip had never come.
func again() -> void:
	SaveGame.new_game()
	_again = true
	get_tree().reload_current_scene()


func _remember() -> void:
	GameState.towns[KEY] = {"at": here_id}


func save_spot() -> Dictionary:
	return {} if _probe or here == null else here.call("save_spot")


func against_the_clock() -> bool:
	return here != null and bool(here.get("held"))


## As in Wickwater: whenever the story has moved, once he is free.
func _process(delta: float) -> void:
	if _probe:
		return
	_wait -= delta
	_tick += 1
	if _tick % 30 != 0:
		return
	var now := hash([GameState.flags, GameState.npcs, GameState.inventory, GameState.pebbles, GameState.towns])
	_due = _due or (_seen != -1 and now != _seen)
	_seen = now
	if _due and _wait <= 0.0 and not ScreenChanger.busy and not save_spot().is_empty() and get_tree().current_scene == self:
		_due = false
		_wait = SAVE_GAP
		SaveGame.autosave(self)


## A phone may close the game without another word once it is put away.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and not _probe and SaveGame.autosave_enabled and not save_spot().is_empty():
		SaveGame.save(SaveGame.AUTOSAVE, self, Image.create_empty(SaveGame.THUMB_SIZE.x, SaveGame.THUMB_SIZE.y, false, Image.FORMAT_RGB8))
		SaveGame.finish_writing()


# --- The districts -------------------------------------------------------------------------------------------------------------------

## The ways out of a district: [{exit, to, to_exit, and any of TownGround.PASS}].
func _ways_out(id: String) -> Array:
	var out := []
	for j: Dictionary in _maps["joins"]:
		for ends: Array in [[j["a"], j["b"]], [j["b"], j["a"]]]:
			if ends[0][0] == id:
				out.append(j.merged({"exit": ends[0][1], "to": ends[1][0], "to_exit": ends[1][1]}))
	return out


func _make(id: String) -> Node3D:
	var town: Node3D = (load(_maps["districts"][id]["scene"]) as PackedScene).instantiate()
	town.set("joins", _ways_out(id))
	town.set("alone", false)
	return town


func _physics_process(_delta: float) -> void:
	if here == null or not bool(here.get("built")):
		return
	var pip: Vector3 = (here.get("pip") as Node3D).position
	var at := Vector2(pip.x, pip.z)
	var ground: TownGround = here.get("ground")
	var nearest := {}
	var least := _near()
	for w: Dictionary in _ways_out(here_id):
		var d := at.distance_to(ground.join(w["exit"])["at"])
		if d < least:
			least = d
			nearest = w
	if next == null:
		if not nearest.is_empty() and not bool(here.get("held")):
			_begin(nearest)
		return
	var j := ground.join(_way["exit"])
	var in_way := TownGround.into(j, at)
	var far := at.distance_to(j["at"])
	if not ready_next:
		if is_instance_valid(next):
			next.set("slice", HURRY_SLICE if in_way.x > TownGround.MARGIN - HURRY and far < _near() else SLICE)
		return
	# a district with several ways out: the one he is now clearly making for takes the place of the one behind him
	if far > maxf(FAR, _near() + 20.0) or (far > maxf(least + SWAP, UNSEEN) and nearest.get("exit") != _way["exit"] and not bool(here.get("held"))):
		_put_away()
		return
	var beyond: TownGround = next.get("ground")
	if Engine.get_physics_frames() % 4 == 0 and (beyond.level != ground.level or beyond.tide != ground.tide):
		next.call("water_is", ground.tide, ground.level)
	var no: String = here.call("kept_in")
	here.call("open_seam", _way["exit"], no == "")
	if no != "" and in_way.x > TownGround.MARGIN - 2.0 and far < _near():
		here.call("say", no)
	if in_way.x > TownGround.MARGIN + OVER and in_way.y < float(j["half"]) + 2.0 and bool(here.call("at_ease")):
		_cross()


## The neighbour, when it is too far off to be missed: a fight goes without it, or a camera turned that way draws all of it.
func out_of_a_fight() -> Node3D:
	if next == null or not ready_next:
		return null
	var pip: Vector3 = (here.get("pip") as Node3D).position
	return next if Vector2(pip.x, pip.z).distance_to((here.get("ground") as TownGround).join(_way["exit"])["at"]) > UNSEEN else null


## The trees of the next district all stand up at once, so where the machine can take it they do that further off.
func _near() -> float:
	return minf(NEAR * Quality.reach(), NEAR_ONE if _ways_out(here_id).size() < 2 else NEAR_TWO)


func _begin(way: Dictionary) -> void:
	_way = way
	next_id = way["to"]
	ready_next = false
	_begun = Time.get_ticks_msec()
	var path: String = _maps["districts"][next_id]["scene"]
	next = Node3D.new()   # holds the place while the scene itself is read
	var place := next
	ResourceLoader.load_threaded_request(path)
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS or Combat.on_top:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	ResourceLoader.load_threaded_get(path)
	place.free()
	next = _make(next_id)
	var town := next
	town.set("gently", true)
	town.set("slice", SLICE)
	add_child(town)
	while not bool(town.get("built")):
		await get_tree().process_frame
		if not is_inside_tree():
			return
	var off := _offset(here.get("ground"), town.get("ground"))
	var theirs: TownGround = town.get("ground")
	theirs.tide = (here.get("ground") as TownGround).tide
	theirs.level = (here.get("ground") as TownGround).level
	town.call("_after_tide")
	await town.call("stand_next_door", off)
	here.call("sea_round", _drawn(theirs, off))
	ready_next = true
	building_ms = Time.get_ticks_msec() - _begun


## Where the neighbour's corner goes, so that the two seams are one.
func _offset(mine: TownGround, theirs: TownGround) -> Vector2:
	var a := mine.join(_way["exit"])
	var b := theirs.join(_way["to_exit"])
	assert((a["out"] as Vector2).is_equal_approx(-(b["out"] as Vector2)), "two exits that join must be on opposite sides of their maps")
	return ((a["at"] as Vector2) + (a["out"] as Vector2) * TownGround.MARGIN * 2.0 - (b["at"] as Vector2)).round()


func _drawn(of: TownGround, at: Vector2) -> Rect2:
	return Rect2(at - Vector2.ONE * TownGround.MARGIN, of.size + Vector2.ONE * TownGround.MARGIN * 2.0)


## The one he has walked into becomes the middle of the world, and the one he has left stands next door to it.
func _cross() -> void:
	var from: Dictionary = here.call("hand_over")
	var off: Vector2 = next.get("home")
	var by := Vector3(off.x, 0, off.y)
	from["at"] -= by
	from["focus"] -= by
	var left := here
	left.call("open_seam", _way["exit"], false)
	left.call("fall_asleep")
	left.call("move_to", -off)
	next.call("move_to", Vector2.ZERO)
	next.call("sea_round", _drawn(left.get("ground"), -off))
	next.call("wake", from)
	next.call("open_seam", _way["to_exit"], true)
	here = next
	next = left
	var was := here_id
	here_id = next_id
	next_id = was
	for w: Dictionary in _ways_out(here_id):
		if w["exit"] == _way["to_exit"]:
			_way = w
			break
	_remember()


## Takes the neighbour down, a little a frame, now that nobody can see it.
func _put_away() -> void:
	var gone := next
	next = null
	ready_next = false
	here.call("open_seam", _way["exit"], false)
	here.call("sea_round", Rect2())
	gone.visible = false
	remove_child(gone)
	_drop(gone, get_tree(), SLICE)


## Frees a district from its twigs down. `slice` 0: at once, unless some of it is still being made on another thread.
static func _drop(town: Node3D, tree: SceneTree, slice := 0) -> void:
	if town.get_parent() != null:
		town.get_parent().remove_child(town)
	while town.has_method("busy_apart") and town.call("busy_apart"):
		await tree.process_frame
	if slice > 0:
		var all := town.find_children("*", "", true, false)
		all.reverse()
		var from := Time.get_ticks_msec()
		for i in all.size():
			if Time.get_ticks_msec() - from >= slice:
				await tree.process_frame
				from = Time.get_ticks_msec()
			if not is_instance_valid(all[i]):   # gone with something that held it: without this the rest of the district stayed in memory
				continue
			var n := all[i]
			if n is VisualInstance3D or n is CollisionObject3D or n is CollisionShape3D:
				n.free()
	town.free()


# --- Checking it --------------------------------------------------------------------------------------------------------------------

var _bad := 0


func _ok(good: bool, what: String) -> void:
	print(("PASS " if good else "FAIL ") + what)
	if not good:
		_bad += 1


## Runs him along `path` as a player does, one step a physics frame. Returns {ok, slowest (ms between frames), off (his biggest jump, as the camera sees it)}.
func _run(path: PackedVector2Array, secs: float, done := Callable()) -> Dictionary:
	var i := 0
	var worst := 0
	var jump := 0.0
	var t := 0.0
	var last := Time.get_ticks_usec()
	var seen := _seen_from()
	while i < path.size() and t < secs and not (done.is_valid() and done.call()):
		var p: Vector3 = (here.get("pip") as Node3D).position
		var to := path[i] - Vector2(p.x, p.z)
		if to.length() < 0.7:
			i += 1
			continue
		var was := here
		here.call("step", to, 1.0 / 60.0)
		here.call("_follow", 1.0 / 60.0)
		await get_tree().physics_frame
		if not is_inside_tree():
			break
		t += 1.0 / 60.0
		var now := Time.get_ticks_usec()
		worst = maxi(worst, now - last)
		if now - last > 25000:
			print("  a frame of %d ms at %s in %s, %s" % [(now - last) / 1000, Vector2(p.x, p.z).round(), here_id, "crossing" if was != here else "building" if next != null and not ready_next else "otherwise"])
		last = now
		if was != here:
			return {"ok": true, "crossed": true, "slowest": worst / 1000.0, "off": jump, "left": path.slice(i)}
		var sees := _seen_from()
		jump = maxf(jump, sees.distance_to(seen))
		seen = sees
	return {"ok": i >= path.size(), "crossed": false, "slowest": worst / 1000.0, "off": jump}


## Where the camera is from Pip: it may not jump when he changes hands.
func _seen_from() -> Vector3:
	return (here.get("cam") as Node3D).position - (here.get("pip") as Node3D).position


func _until(done: Callable, secs := 60.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while not done.call():
		await get_tree().physics_frame
		if not is_inside_tree() or Time.get_ticks_msec() - t0 > secs * 1000.0:
			return false
	return true


func _path_to_seam() -> PackedVector2Array:
	var g: TownGround = here.get("ground")
	var j := g.join(_ways_out(here_id)[0]["exit"])
	return PackedVector2Array([j["at"], (j["at"] as Vector2) + (j["out"] as Vector2) * (TownGround.MARGIN + 3.0)])


func _check() -> void:
	var start_nodes := 0
	_ok(here_id == "divide" and next == null, "he starts in The Divide, and nothing else is built")
	var g: TownGround = here.get("ground")
	var j := g.join("xStrand")
	# he can't get off the map while there is nothing beyond
	here.call("put_pip", (j["at"] as Vector2) + (j["out"] as Vector2) * 20.0)
	var p: TownWalker = here.get("pip")
	for i in 240:
		p.walk(j["out"], 6.9, 1.0 / 60.0)
	_ok(p.position.x < g.size.x + TownGround.MARGIN + 0.1 and p.position.y > TownGround.LAND, "with nothing built beyond, the seam stops him, on his feet at %.1f m" % p.position.y)
	var off := 0
	for k in 32:   # pushing at the banks from inside the pass
		here.call("put_pip", (j["at"] as Vector2) + (j["out"] as Vector2) * (2.0 + 24.0 * (k / 2) / 16.0))
		for i in 200:
			p.walk((j["along"] as Vector2) * (1.0 if k % 2 == 0 else -1.0), 6.9, 1.0 / 60.0)
		off += 1 if TownGround.into(j, Vector2(p.position.x, p.position.z)).y > float(j["half"]) + 1.0 else 0
	_ok(off == 0, "and the banks hold him in: %d of 32 got out" % off)
	await _until(func() -> bool: return ready_next)
	for lap in 3:
		for turn in 2:
			var id := here_id
			g = here.get("ground")
			j = g.join(_ways_out(here_id)[0]["exit"])
			if lap == 0 and turn == 0:   # from out of reach, so that the building is timed while he runs
				here.call("put_pip", g.pin("xCauseway") if id == "divide" else g.size * 0.5)   # The Divide's far corner
				await _until(func() -> bool: return next == null)
				await _until(func() -> bool: return get_tree().get_frame() % 60 == 0)
				start_nodes = get_tree().get_node_count()
				var way: PackedVector2Array = g.way("Spawnbury Bridge")["line"]
				here.call("put_pip", way[1])
				here.call("_follow", 1.0, true)
				var walk := await _run(way.slice(1, way.size() - 1), 30.0)
				_ok(walk["ok"], "he runs up the road while the next district is built: slowest frame %.0f ms" % walk["slowest"])
				await _until(func() -> bool: return ready_next)
				print("  built in %.1f s; %d nodes more" % [building_ms / 1000.0, get_tree().get_node_count() - start_nodes])
			else:
				here.call("put_pip", j["at"])
				here.call("_follow", 1.0, true)
				await get_tree().physics_frame
			var level: float = (here.get("ground") as TownGround).level
			var other: TownGround = next.get("ground")
			var worst := 0.0
			for k in range(-9, 10):   # the two grounds meet
				var at := (j["at"] as Vector2) + (j["out"] as Vector2) * TownGround.MARGIN + (j["along"] as Vector2) * k * 0.5
				worst = maxf(worst, absf(g.height(at) - other.height(at - (next.get("home") as Vector2))))
			_ok(worst < 0.05, "%s: the two grounds meet at the seam, %.2f m out at worst" % [id, worst])
			var high: float = (here.get("pip") as Node3D).position.y
			var sees := _seen_from()
			var run := await _run(_path_to_seam(), 20.0)
			_ok(run["ok"] and run["crossed"] and here_id != id, "%s: he crosses into %s, slowest frame %.0f ms" % [id, here_id, run["slowest"]])
			sees = _seen_from()
			await get_tree().physics_frame
			await get_tree().physics_frame
			var walker: TownWalker = here.get("pip")
			high = walker.position.y
			for i in 30:
				here.call("step", -(((here.get("ground") as TownGround).join(_way["exit"]))["out"] as Vector2), 1.0 / 60.0)
				here.call("_follow", 1.0 / 60.0)
				await get_tree().physics_frame
			_ok(walker.under != null and absf(walker.position.y - high) < 1.0, "%s: he is on his feet on the other side, %.2f m from where he was in height" % [here_id, walker.position.y - high])
			_ok(_seen_from().distance_to(sees) < 1.5, "%s: the camera didn't jump (%.2f m)" % [here_id, _seen_from().distance_to(sees)])
			_ok((here.get("home") as Vector2) == Vector2.ZERO and (here.get("cam") as Camera3D).current and is_equal_approx((here.get("ground") as TownGround).level, level) and (next.get("process_mode") as int) == PROCESS_MODE_DISABLED,
					"%s: it is the middle of the world, with the camera, the same water, and the other asleep" % here_id)
	# the whole road, to the district at the far end
	while here_id == "divide":
		await _run(_path_to_seam(), 20.0)
	var road: PackedVector2Array = (here.get("ground") as TownGround).way("The Strand road")["line"]
	here.call("put_pip", road[0])
	here.call("_follow", 1.0, true)
	var from := Time.get_ticks_msec()
	road.append(road[-1] + (road[-1] - road[-2]).normalized() * (TownGround.MARGIN + 3.0))
	var along := await _run(road, 90.0)
	if not along["crossed"]:   # with no window he runs faster than the clock the building goes by, and has to wait at the seam
		await _until(func() -> bool: return ready_next)
		along["crossed"] = (await _run(road.slice(road.size() - 1), 20.0))["crossed"]
	_ok(along["crossed"] and here_id == "strand", "he runs the whole road and into %s in %.0f s, slowest frame %.0f ms" % [here_id, (Time.get_ticks_msec() - from) / 1000.0, along["slowest"]])
	if here_id == "strand":
		await _run(_path_to_seam(), 20.0)
	here.call("put_pip", (here.get("ground") as TownGround).pin("xDivide"))
	await _until(func() -> bool: return next_id == "divide" and ready_next)
	await _run(_path_to_seam(), 20.0)
	# a save made next door comes back there
	var over := _path_to_seam()
	here.call("put_pip", over[0])
	await _run(over, 20.0)
	await get_tree().physics_frame
	var spot: Dictionary = here.call("save_spot")
	_ok(here_id == "strand_road" and spot.has("position"), "he can be saved in %s" % here_id)
	GameState.towns["divide"] = {"heard": {"dv_nettle_fart": 1}, "has_drain": true}
	var folder := SaveGame.folder
	SaveGame.folder = "user://saves_tidesend_check/"
	_probe = false
	var wrote := SaveGame.save(1, self)
	_probe = true
	GameState.reset()
	var scene := SaveGame.restore(1)
	_ok(wrote and scene == scene_file_path and (GameState.towns[KEY] as Dictionary)["at"] == "strand_road" and bool((GameState.towns["divide"] as Dictionary)["has_drain"]),
			"the save remembers the district and how far The Divide's quest had got")
	SaveGame.clear_all()
	SaveGame.folder = folder
	var again_one: Node3D = (load(scene_file_path) as PackedScene).instantiate()
	get_parent().add_child(again_one)
	var there: Node3D = again_one.get("here")
	_ok(again_one.get("here_id") == "strand_road" and (there.get("pip") as Node3D).position.distance_to(spot["position"]) < 0.3, "loaded again, he stands where he was")
	again_one.free()
	# far off, the other one is put away
	here.call("put_pip", (here.get("ground") as TownGround).pin("loot"))   # the hollow, out of reach of both ends
	var gone := await _until(func() -> bool: return next == null, 5.0)
	_ok(gone, "far from the way through, the other district is put away")
	await get_tree().create_timer(3.0).timeout
	_ok(next == null, "and nothing is built again while he stays there")
	print("  nodes now %d, memory %d MB" % [get_tree().get_node_count(), OS.get_static_memory_usage() / 1000000])
	# and The Divide itself, people and quest and all, is built again while he walks back to it
	here.call("put_pip", (here.get("ground") as TownGround).pin("xDivide") + Vector2(30, -2))
	here.call("_follow", 1.0, true)
	var back := PackedVector2Array()
	for i in 2000:   # his minutes go by in seconds here, and the building goes by the clock
		back.append((here.get("ground") as TownGround).pin("xDivide") + Vector2(10 if i % 2 == 0 else 30, -1))
	var again_walk := await _run(back, 1500.0, func() -> bool: return ready_next and next_id == "divide")
	_ok(ready_next and next_id == "divide" and again_walk["slowest"] < 90.0, "he walks about while The Divide is built: slowest frame %.0f ms" % again_walk["slowest"])
	print("  built in %.1f s" % (building_ms / 1000.0))
	await _run(_path_to_seam(), 20.0)
	for i in 5:
		await get_tree().physics_frame
	var quest: DivideQuest = here.get("quest")
	_ok(here_id == "divide" and quest != null and quest.has_drain and quest.folk.heard.has("dv_nettle_fart"),
			"he is back in The Divide, and it remembers the handle he had")
	print("PASS all" if _bad == 0 else "FAIL %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)


## One join: the next district is built, the grounds meet, and he runs over and back again.
func _check_join(row: Dictionary) -> void:
	while not bool(here.get("built")):
		await get_tree().physics_frame
		if not is_inside_tree():
			return
	here.call("set_tide", "low", true)   # some of the roads are under water at the others
	for ends: Array in [[row["a"], row["b"]], [row["b"], row["a"]]]:
		var id: String = ends[0][0]
		var g: TownGround = here.get("ground")
		var j := g.join(ends[0][1])
		here.call("put_pip", j["at"])
		here.call("_follow", 1.0, true)
		_ok(here_id == id and await _until(func() -> bool: return ready_next and next_id == ends[1][0]), "%s: %s stands beyond %s, built in %.1f s" % [id, ends[1][0], ends[0][1], building_ms / 1000.0])
		var other: TownGround = next.get("ground")
		var worst := 0.0
		for k in range(-9, 10):
			var at := (j["at"] as Vector2) + (j["out"] as Vector2) * TownGround.MARGIN + (j["along"] as Vector2) * k * 0.5
			worst = maxf(worst, absf(g.height(at) - other.height(at - (next.get("home") as Vector2))))
		_ok(worst < 0.05, "%s: the two grounds meet at the seam, %.2f m out at worst" % [id, worst])
		var run := await _run(PackedVector2Array([j["at"], (j["at"] as Vector2) + (j["out"] as Vector2) * (TownGround.MARGIN + 3.0)]), 20.0)
		_ok(run["ok"] and run["crossed"] and here_id == ends[1][0], "%s: he crosses into %s" % [id, here_id])
		var on := (here.get("ground") as TownGround).join(ends[1][1])
		var walk := await _run(PackedVector2Array([on["at"]]), 20.0)
		var walker: TownWalker = here.get("pip")
		_ok(walk["ok"] and walker.under != null, "%s: and on into it, on his feet at %.1f m" % [here_id, walker.position.y])
	print("PASS all" if _bad == 0 else "FAIL %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)


## The way out of The Divide, the road's clearings, and the road from above.
func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var g: TownGround = here.get("ground")
	var j := g.join("xStrand")
	here.set("held", false)
	here.set("_auto", true)
	here.call("put_pip", (j["at"] as Vector2) - (j["out"] as Vector2) * 24.0)
	await _until(func() -> bool: return ready_next)
	var line: PackedVector2Array = g.way("Spawnbury Bridge")["line"]
	for shot: Array in [["1_road", line[16]], ["2_into_the_pass", line[24]], ["3_before_the_seam", (j["at"] as Vector2) + (j["out"] as Vector2) * (TownGround.MARGIN - 0.5)]]:
		here.call("put_pip", shot[1])
		await _look(dir, shot[0], j["out"])
	here.set("_auto", false)
	await _run(_path_to_seam(), 10.0)
	here.set("_auto", true)
	await _look(dir, "4_after_the_seam", Vector2.RIGHT)
	var n := 5
	for c: Dictionary in here.call("clearings"):   # each from where the road comes into it
		var road: PackedVector2Array = (here.get("ground") as TownGround).way("w1" if c["name"] == "The hollow" else "w0")["line"]
		for i in road.size():
			if road[i].distance_to(c["at"]) < c["radius"]:
				here.call("put_pip", road[i])
				await _look(dir, "%d_%s" % [n, String(c["name"]).to_snake_case()], (c["at"] as Vector2) - road[i])
				break
		n += 1
	var cam: Camera3D = here.get("cam")
	here.set_process(false)
	(cam.get_world_3d().environment as Environment).fog_enabled = false
	if here.get("air") != null:
		(here.get("air") as Look3DAtmosphere).rest(true)
	cam.position = Vector3(130, 230, 220)
	cam.look_at(Vector3(130, 0, 98), Vector3.UP)
	await here.call("_snap", dir, "9_above")
	get_tree().quit()


func _look(dir: String, named: String, way: Vector2) -> void:
	here.set("_yaw", atan2(-way.x, -way.y))
	((here.get("pip") as TownWalker).look as Node3D).rotation.y = atan2(way.x, way.y)
	for i in 3:
		await get_tree().physics_frame
	here.call("_follow", 1.0, true)
	await here.call("_snap", dir, named)
