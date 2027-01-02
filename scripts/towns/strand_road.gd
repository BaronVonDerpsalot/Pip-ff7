extends "res://scripts/towns/tidesend_town.gd"
## The Strand road between The Divide and Spawnbury's Strand (THE-276, docs/recipes/district-joins.md): a map of its own, joined at both ends, long
## enough for foes. What stands beside it is RoadDressing's (docs/recipes/road-dressing.md). The clearings are the spaces on its map, so moving one there moves what stands in it.
## The last of them, the hollow, is off the road: a longer way round, with something worth having beside whatever sleeps there.

var firefly: Firefly3D   ## The Divide's is one of its people (town_folk.gd), and there is nobody out here, so the road has its own

## What each part of the way between the clearings is like (RoadDressing.MOODS), in metres along it from the map's edge.
const STRETCHES: Array[Dictionary] = [
	{"way": "w0", "from": 0.0, "to": 70.0, "mood": "kept"}, {"way": "w0", "from": 110.0, "to": 180.0, "mood": "oaks"},
	{"way": "w0", "from": 212.0, "to": 262.0, "mood": "toll"}, {"way": "w0", "from": 304.0, "to": 346.0, "mood": "shore"},
	{"way": "w1", "from": 12.0, "to": 58.0, "mood": "deep"}, {"way": "w1", "from": 92.0, "to": 236.0, "mood": "hill"}]
## One of a kind: [model, way, metres along it, side (1 is on his right as he leaves The Divide), metres out from its edge, turned by, words].
const THINGS: Array[Array] = [
	["scarecrow", "w0", 63.0, 1.0, 3.5, 0.0, ""], ["sign_board", "w0", 63.0, 1.0, 1.2, 0.0, "GUARD\nON DUTY"],
	["cart_wreck", "w0", 134.0, -1.0, 1.7, 0.5, ""], ["cart_wheel", "w0", 143.0, 1.0, 1.5, 0.0, ""], ["sign_board", "w0", 130.0, -1.0, 0.9, 0.0, "BACK IN\n5 MINUTES"],
	["toll_bar", "w0", 238.0, 1.0, 0.5, 0.0, ""], ["hut", "w0", 238.0, 1.0, 3.2, 0.0, ""], ["sign_board", "w0", 227.0, 1.0, 0.8, 0.0, "TOLL: 2 PEBBLES\nMURK GOES FREE"],
	["sign_board", "w1", 53.0, -1.0, 0.9, 0.0, "PLEASE DON'T\nWAKE HIM"], ["sign_board", "w1", 17.0, 1.0, 0.9, 0.0, "SHORT CUT\n(it isn't)"],
	["sign_board", "w0", 312.0, -1.0, 1.0, 0.0, "NEARLY\nSOMEWHERE"]]
const CHEST_REACH := 2.6         ## metres from the chest at which Talk opens it
const CHEST_GEAR := "stop_sign"  ## what is in it, once a game (docs/recipes/gear.md), and the pebbles beside it
const CHEST_PEBBLES := 40
const CHEST_FLAG := "strand_road_chest"
const BED := 2.1                 ## metres from the chest its guard sleeps, on the side Pip comes from

## Things to wear, one to a stump (THE-436), each well off the road, past a clearing or round the back of something: [item, where].
const FINDS: Array[Array] = [
	["ruff", Vector2(6, 74)], ["wellington", Vector2(14, 79)], ["daisy_chain", Vector2(46, 14)], ["paper_boat", Vector2(98, 3)],
	["bird_nest", Vector2(106, 106)], ["sausages", Vector2(158, 84)], ["lampshade", Vector2(246, 30)], ["flower_crown", Vector2(172, 135)],
	["captain_cap", Vector2(254, 110)], ["life_ring", Vector2(234, 164)], ["toadstool_cap", Vector2(158, 184)], ["tin_crown", Vector2(175, 183)]]
const FIND_REACH := 1.5          ## metres at which he picks one up by walking to it
const FIND_SIZE := 1.25          ## metres across the biggest way, as it turns over its stump
const FIND_GLINT := Color(1.0, 0.88, 0.45, 0.22)   ## the column of light over it, to be seen from the road
var shown := {}                  ## item -> what turns over its stump until he takes it
var chest := Vector2.INF   ## where the hollow keeps it; INF on a map with none
var crate: Node3D
var foes: RoadFoes

## Where foes may stand, nearest The Divide first: [{name, at, radius}], in the road's own metres.
func clearings() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in ground.spaces:
		var mid := Vector2.ZERO
		for p: Vector2 in s["line"]:
			mid += p / (s["line"] as PackedVector2Array).size()
		var r := INF
		for p: Vector2 in s["line"]:
			r = minf(r, mid.distance_to(p))
		out.append({"name": s["name"], "at": mid, "radius": r})
	return out


func _map_id() -> String:
	return "strand_road"


func _town() -> TownGround:
	var g := TownGround.read(_map_id(), joins, _corner(_map_id()))
	g.earth = _earth()
	return g


## Its clearings are trodden bare: nobody lays boards out here.
func _earth() -> Array[String]:
	return ["First clearing", "Middle clearing", "Far clearing", "The hollow"]


func _stand_houses() -> PlankHouses:
	var kit := PlankHouses.new(ground, PlankHouses.KIT, {"tide_mark": TIDE_MARK, "blocks": 0, "lamps": false, "boats": false, "props": RoadDressing.KIT})
	_boards = PlankWays.new(ground, kit.rows)
	var spots: Array = FINDS.map(func(f: Array) -> Vector2: return f[1]) if _map_id() == "strand_road" else []
	dressing = RoadDressing.new(ground, kit, {"clear": clearings(), "stretches": STRETCHES, "things": THINGS, "finds": spots})
	return kit


func _plots_seen() -> bool:
	return dressing == null


## A clearing's floor goes from grass at its edge to bare earth inside, so it needs corners inside as well.
func _dress_space(mi: MeshInstance3D, s: Dictionary) -> void:
	if not _earth().has(String(s["name"])):   # a district made from this script has squares of boards too
		await super(mi, s)
		return
	mi.mesh = await _apart(ground.trodden.bind(s))
	mi.material_override = _paint_ground
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _raise() -> void:
	ground = await _apart(_town)
	_light()
	await _breath()
	await _build()
	_build_pip()
	await _breath()
	firefly = Firefly3D.new()
	add_child(firefly)
	firefly.visible = false
	if dressing != null:   # a district made from this script may still be plain
		await _grow_grass()
		await _breath()
	_build_words()
	_build_sounds()
	await _breath()
	await _build_map()
	await _breath()
	_build_chest()
	await _breath()
	_build_finds()
	await _breath()
	if dressing != null and not gently:
		_open_air()
	# The foes (road-fights.md). Not in a district made from this script, and not under `-- --check`, which walks every clearing and would stop in a fight.
	if _map_id() == "strand_road" and not Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--check")):
		var spots := clearings()
		if chest != Vector2.INF:
			var last := spots[-1]
			last["bed"] = chest + ((last["at"] as Vector2) - chest).normalized() * BED
		foes = RoadFoes.new(self, spots)
		add_child(foes)


## How far up a hill he may go, metres over the road. They look too steep, but going slantwise he could get up anything.
func _hill_stop() -> float:
	return 4.0 if alone else INF   # with country beyond them, they are only hills


func _build_pip() -> void:
	super()
	var before := pip.may_stand
	pip.may_stand = func(spot: Vector3, on: CollisionObject3D) -> bool:
		if on == _land and spot.y > TownGround.LAND + _hill_stop() and spot.y > pip.position.y:
			return false
		return bool(before.call(spot, on))


## The crate in the hollow, which the biggest thing on the road sleeps against.
func _build_chest() -> void:
	chest = ground.pin("loot")
	if chest == Vector2.ZERO:
		chest = Vector2.INF
		return
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(1.3, 0.9, 0.8)
	body.add_child(shape)
	body.position = Vector3(chest.x, ground.stand(chest) + 0.45, chest.y)
	if dressing != null:
		crate = _houses.stand("crate", "grey", body.position + Vector3.DOWN * 0.45, 0.2, 1.25)
	else:
		_box(Vector3(1.3, 0.9, 0.8), Color(0.62, 0.44, 0.30), body)
	add_child(body)


## What he hasn't found yet, turning over its stump.
func _build_finds() -> void:
	if dressing == null or _map_id() != "strand_road":
		return
	for f: Array in FINDS:
		if GameState.has_item(f[0]):
			continue
		var p: Vector2 = f[1]
		var turning := Node3D.new()
		var model := PipWear.model_of(f[0])
		var box := model.get_aabb()
		model.position = -box.get_center()
		turning.add_child(model)
		var size := FIND_SIZE / maxf(maxf(box.size.x, box.size.y), maxf(box.size.z, 0.001))
		turning.scale = Vector3.ONE * size
		turning.position = Vector3(p.x, ground.height(p) + 1.05 + box.size.y * size * 0.5, p.y)
		turning.set_meta("rest", turning.position.y)
		add_child(turning)
		shown[f[0]] = turning
		var glint := MeshInstance3D.new()
		var column := CylinderMesh.new()
		column.top_radius = 0.04
		column.bottom_radius = 0.28
		column.height = 6.0
		column.radial_segments = 8
		column.cap_top = false
		column.cap_bottom = false
		glint.mesh = column
		glint.material_override = _glint_paint()
		glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glint.position = Vector3(p.x, ground.height(p) + 3.4, p.y)
		add_child(glint)
		turning.set_meta("glint", glint)


static func _glint_paint() -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.albedo_color = FIND_GLINT
	return paint


func _turn_finds(delta: float) -> void:
	var at := Vector2(pip.position.x, pip.position.z)
	for item: String in shown.keys():
		var turning: Node3D = shown[item]
		turning.rotation.y += delta * 1.3
		turning.position.y = float(turning.get_meta("rest")) + sin(Time.get_ticks_msec() * 0.003 + turning.position.x) * 0.07
		if at.distance_to(Vector2(turning.position.x, turning.position.z)) < FIND_REACH and not held:
			_take(item)


## Into his bag, and straight on if he has nothing there.
func _take(item: String) -> void:
	GameState.add_item(item)
	var where := PipWear.place_of(item)
	var bare := PipWear.on(where) == "" and not (where == "head" and PipHat.worn())
	if bare:
		PipWear.put_on(item)
	var had := FINDS.filter(func(f: Array) -> bool: return GameState.has_item(f[0])).size()
	say("%s. %d of %d. %s" % [String(Inventory.item(item, "name", item)), had, FINDS.size(), "He has put it straight on." if bare else "It's on the Gear page."])
	_pop()
	var turning: Node3D = shown[item]
	shown.erase(item)
	(turning.get_meta("glint") as Node).queue_free()
	var t := create_tween()
	t.tween_property(turning, "position:y", turning.position.y + 1.4, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(turning, "scale", Vector3.ONE * 0.001, 0.25)
	t.tween_callback(turning.queue_free)


func _pop() -> void:
	var noise := AudioStreamPlayer.new()
	noise.stream = load("res://assets/audio/pokes/pop.ogg")
	add_child(noise)
	noise.play()
	noise.finished.connect(noise.queue_free)


## She keeps by his shoulder while this is the district he is in.
func _process(delta: float) -> void:
	super(delta)
	if firefly == null or asleep:
		return
	_turn_finds(delta)
	if not firefly.visible:
		firefly.visible = true
		firefly.jump_to(_by_him())
		firefly.settle()
	firefly.fly_to(_by_him(), delta, 5.0)


func _by_him() -> Vector3:
	var right := cam.global_basis.x
	return pip.look.global_position - Vector3(right.x, 0.0, right.z).normalized() * 0.9 + Vector3.UP * 1.25


func fall_asleep() -> void:
	if firefly != null:
		firefly.visible = false   # she goes where he goes
	super()


## Nobody here to talk to, and the water is The Divide's business.
func _near() -> String:
	return "chest" if Vector2(pip.position.x, pip.position.z).distance_to(chest) < CHEST_REACH else ""


func _use() -> void:
	if _near() != "chest":
		return
	if guarded():
		say("Something enormous is using this as a pillow.")
	elif GameState.get_flag(CHEST_FLAG):
		say("Empty. It's a good crate, though.")
	else:
		_open_chest()


## Its guard is asleep against it. Beaten, or led away, he isn't.
func guarded() -> bool:
	if foes == null or foes.foes.is_empty():
		return false
	var f: Dictionary = foes.foes[-1]
	return f["state"] != RoadFoes.State.GONE and foes.in_bed(f)


func _open_chest() -> void:
	GameState.set_flag(CHEST_FLAG, true)
	var better := Gear.bonk() < int(Gear.numbers(CHEST_GEAR).get("bonk", 0))
	GameState.add_item(CHEST_GEAR)
	GameState.pebbles += CHEST_PEBBLES
	if better:
		PipWear.put_on(CHEST_GEAR)
	say("A stop sign, and %d pebbles. %s" % [CHEST_PEBBLES, "Pip will bonk with it from now on." if better else "It's on the Gear page."])
	_pop()
	if crate != null:
		var hop := create_tween()
		hop.tween_property(crate, "position:y", crate.position.y + 0.25, 0.12)
		hop.tween_property(crate, "position:y", crate.position.y, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	# up out of the crate, once round, and into his bag
	var shown := Node3D.new()
	var model := PipWear.model_of(CHEST_GEAR)
	var box := model.get_aabb()
	model.position = -box.get_center()
	shown.add_child(model)
	add_child(shown)
	shown.position = Vector3(chest.x, ground.stand(chest) + 0.6, chest.y)
	shown.scale = Vector3.ONE * 0.05
	var size := 1.1 / maxf(box.size.length(), 0.001)
	var t := create_tween()
	t.tween_property(shown, "position:y", shown.position.y + 1.5, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(shown, "scale", Vector3.ONE * size, 0.4)
	t.tween_property(shown, "rotation:y", TAU, 1.6)
	t.tween_property(shown, "scale", Vector3.ONE * 0.01, 0.25)
	t.tween_callback(shown.queue_free)


func _called() -> String:
	return "The Strand road"


func _hint_words() -> String:
	return _called() + "    ·    " + TIDE_WORDS[ground.tide] + ("    ·    Talk: open the crate" if _near() == "chest" else "")


## The road, the way round, and the chest, really run; and the hills, which must hold him in.
func _check(_only := "") -> void:
	await _settle()
	var road: PackedVector2Array = ground.way("w0")["line"]
	var side: PackedVector2Array = ground.way("w1")["line"]
	for trip: Array in [["the road", road.slice(0, -1)], ["the way round by the hollow", side], ["the way round, backwards", _backwards(side)]]:
		var line: PackedVector2Array = trip[1]
		put_pip(line[0])
		var far := 0.0
		for i in range(1, line.size()):
			far += line[i].distance_to(line[i - 1])
		var t := _run_along(line)
		_ok(t > 0.0, "%s: %.0f m in %.0f s" % [trip[0], far, t])
	var f := _flood(_first_step())
	for c in clearings():
		_ok(_close_to(f, c["at"]).x >= 0, "%s can be reached" % c["name"])
	put_pip(chest + Vector2(0, -6))
	pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
	for i in 120:
		pip.walk(Vector2.DOWN, RUN, 1.0 / 60.0)
	_ok(_near() == "chest", "he can stand at the chest")
	if _map_id() == "strand_road":
		var found := 0
		for f_: Array in FINDS:
			var p: Vector2 = f_[1]
			var near := _close_to(f, p)
			var off := INF   # metres from the nearest way: these are meant to be out of the way
			for line: PackedVector2Array in [road, side]:
				for i in line.size() - 1:
					off = minf(off, Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1]).distance_to(p))
			var fine := near.x >= 0 and Vector2(near.x, near.y).distance_to(p) < 2.0 and ground.water_at(p) < -0.5 and off > 6.0
			print("  %s at %s: %.0f m off the way%s" % [f_[0], p, off, "" if fine else "  <- NOT GOOD"])
			found += 1 if fine else 0
		_ok(found == FINDS.size(), "every find is dry, off the way and can be walked to: %d of %d" % [found, FINDS.size()])
		var first: Array = FINDS[0]
		put_pip((first[1] as Vector2) + Vector2(2.5, 0))
		for i in 90:
			pip.walk(Vector2.LEFT.rotated(0.0), RUN * 0.4, 1.0 / 60.0)
			_turn_finds(1.0 / 60.0)
		_ok(GameState.has_item(first[0]) and not shown.has(first[0]), "walking up to a stump picks up what is on it")
		_ok(PipWear.any_owned(), "and the menu has a Gear page for it")
	# straight at the hills from every few metres of both ways
	var over := 0
	var n := 0
	for line: PackedVector2Array in [road, side]:
		for i in range(1, line.size() - 1):
			for k in 8:
				put_pip(line[i], ground.height(line[i]))   # under the bridge, not on it
				for j in 420:
					pip.walk(Vector2.from_angle(TAU * k / 8.0), RUN, 1.0 / 60.0)
				n += 1
				if pip.position.y > TownGround.LAND + _hill_stop() + 0.5:
					over += 1
					if over % 12 == 1:
						print("  over from %s to %s" % [line[i].round(), pip.position.round()])
	_ok(over == 0, "nobody runs up over a hill: %d of %d" % [over, n])
	print("PASS all" if _bad == 0 else "FAIL %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)


func _shots(dir: String) -> void:
	await _pictures(dir, [["1_first_clearing", Vector2(58, 37), Vector2(1, -0.4), "mid"], ["2_the_fork", Vector2(122, 80), Vector2(0.35, 1), "mid"], ["3_into_the_hollow", Vector2(150, 150), Vector2(1, 0.7), "mid"],
			["4_by_the_chest", Vector2(169, 172), Vector2(1, 0.2), "mid"], ["5_round_the_hill", Vector2(228, 150), Vector2(0.7, -1), "mid"], ["6_back_on_the_road", Vector2(245, 74), Vector2(-0.2, -1), "mid"]], Vector3(130, 230, 230), Vector3(130, 0, 100))


## Pictures from [name, where, which way he faces, tide], then the whole of it from `eye`, at each tide.
func _pictures(dir: String, shots: Array[Array], eye: Vector3, middle: Vector3) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	RenderingServer.render_loop_enabled = false   # drawn only for the pictures themselves: needs --fixed-fps 60
	await _settle()
	for s in shots:
		set_tide(s[3], true)
		put_pip(s[1])
		await _look_at(dir, s[0], s[2])
	set_process(false)
	(cam.get_world_3d().environment as Environment).fog_enabled = false
	if air != null:
		air.rest(true)
	for l in find_children("*", "Label3D", true, false):
		(l as Label3D).visibility_range_end = 0.0
	for t: String in TIDES:
		set_tide(t, true)
		cam.position = eye
		cam.look_at(middle, Vector3.UP)
		RenderingServer.render_loop_enabled = true
		await _snap(dir, "above_" + t)
	get_tree().quit()


func _look_at(dir: String, named: String, way: Vector2) -> void:
	_yaw = atan2(-way.x, -way.y)
	pip.look.rotation.y = atan2(way.x, way.y)
	for i in 3:
		await get_tree().physics_frame
	pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
	_follow(1.0, true)
	RenderingServer.render_loop_enabled = true
	await _snap(dir, named)
	RenderingServer.render_loop_enabled = false


func _backwards(line: PackedVector2Array) -> PackedVector2Array:
	var back := line.duplicate()
	back.reverse()
	return back
