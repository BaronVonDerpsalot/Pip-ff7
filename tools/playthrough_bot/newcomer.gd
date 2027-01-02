extends "res://tools/playthrough_bot/divide.gd"
## Somebody who has never been here: goes only by what the game shows (the strip, the trail and its arrow), from district to district, on foot and with
## button presses. It logs what is on the strip, every line said near him, and each stretch where nothing was said, met or offered (QUIET), which is where
## it is dull; and each place the strip says to go without a trail to it (LOST), which is where it is confusing.
##   godot --headless --fixed-fps 60 --path . res://tools/playthrough_bot/newcomer.tscn -- --bot --leg=strand|quay|<any district> [--at=divide] [--quest]
## --quest: plays that district's main quest once he is there (the Strand's and the Quay's). How to read it: docs/recipes/playthrough-bot.md, "A newcomer".

const DONE := {"strand": "town:strand:done", "quay": "town:quay:paid"}
const QUIET_S := 15.0
const ROUND := 13.0         ## metres: somebody this near is company

var hud_said := ""
var _bubble := ""
var _bark := ""
var _told := ""
var _offered := ""
var _quiet_from := 0
var _quiet_at := ""
var _quiet_in := ""
var _quiet_m := 0.0


func _mark() -> String:
	return "%s %s" % [tide.get("here_id"), Vector2(_pip().x, _pip().z).round()]


## Something happened: the quiet is over.
func _event(kind: String, what: String) -> void:
	_still_quiet()
	_log("%-6s %s" % [kind, what])


func _still_quiet() -> void:
	var secs := (_frame - _quiet_from) / 60.0
	if secs > QUIET_S:
		_log("QUIET  %.0f s, %.0f m, from %s to %s" % [secs, metres - _quiet_m, _quiet_at, _mark()])
	_quiet_from = _frame
	_quiet_at = _mark()
	_quiet_m = metres


func _rebind() -> void:
	var now: Node3D = tide.get("here")
	if now == town:
		return
	town = now
	folk = null
	quest = null
	_was = Vector3.INF
	_event("PLACE", String(tide.get("here_id")))


func _tick() -> void:
	await get_tree().physics_frame
	_frame += 1
	_rebind()
	var pip := _pip()
	if _was != Vector3.INF and _was.distance_to(pip) < 1.0:
		metres += _was.distance_to(pip)
	_was = pip
	var people := TideChat.folk_of(town)
	for box: DialogueBox in get_tree().get_nodes_in_group(&"dialogue_box"):
		var key := "%d/%s" % [box.get_instance_id(), box.text_at(box.at_line())]
		if key != _seen:
			_seen = key
			var who := box.speaker_at(box.at_line())
			_event("LINE", (who + ": " if who != "" else "") + box.text_at(box.at_line()))
	var hud := _hud()
	if hud != null and not _busy():
		var strip := "%s  [%s]" % [hud.strip._text.text, hud.strip._where.text] if hud.strip.visible else "(no strip)"
		var gist := hud.strip._text.text if hud.strip.visible else "(no strip)"
		if gist != hud_said and _frame % 30 == 0:
			hud_said = gist
			_event("STRIP", strip + ("  LOST: no trail" if (town.get("way") as TownTrail)._goal == Vector3.INF else ""))
	var chat := (tide.get("chat") as TideChat)
	if chat != null:
		var up := chat.chat._label.text if chat.chat._label.visible else ""
		if up != _bubble and up != "":
			_event("CHAT", up.replace("\n", " "))
		_bubble = up
	if people != null:
		var up := people._line.text if people._line.visible else ""
		if up != _bark and up != "":
			_event("BARK", up.replace("\n", " "))
		_bark = up
		if _frame % 20 == 0 and people.folk.any(func(n: Dictionary) -> bool: return (n["body"] as Node3D).visible and (n["pos"] as Vector3).distance_to(pip) < ROUND):
			_still_quiet()
	var roadside := town.get("folk_about") as RoadPeople
	if roadside != null:
		for p: Dictionary in roadside.people:
			if (p["label"] as Label3D).visible and _bark != p["label"].text:
				_bark = p["label"].text
				_event("BARK", _bark)
	var told := (town.get("_said") as Label).text if town.get("_said") != null else ""
	if told != _told and told != "":
		_event("SAYS", told)
	_told = told
	if _frame % 10 == 0:
		var near: String = town.call("_near")
		var offer := String(town.call("_offer", near)) if near != "" else ""
		if offer != _offered and offer != "":
			_event("OFFER", offer)
		_offered = offer
	if Combat.on_top and _frame % 600 == 0:
		_log("FIGHT")


func _hud() -> TownMapHud:
	for h in get_tree().get_nodes_in_group(WorldMapHud.GROUP):
		if h is TownMapHud and h.town == town:
			return h
	return null


func _busy() -> bool:
	var people := TideChat.folk_of(town)
	var dig: Variant = (town.get("quest") as Object).get("dig") if town.get("quest") != null else null
	if dig is BeachDig and dig.active != "":
		return false   # his paws are wanted
	return bool(town.get("held")) or bool(town.get("_riding")) or (people != null and (people.talking or people._farting)) or not get_tree().get_nodes_in_group(&"dialogue_box").is_empty()


func _through(_choose := 0) -> void:
	_stick(Vector2.ZERO)
	var free := 0
	while free < 12:
		if not _busy():
			free += 1
			await _tick()
			continue
		free = 0
		if get_tree().get_nodes_in_group(&"dialogue_box").is_empty():
			await _tick()
		else:
			await _tap("talk")


## The day after The Divide's big day, by Tad's, with everything behind him as the story has it.
func _play() -> void:
	await get_tree().process_frame
	seed(int(_arg("--seed=", "7")))
	GameState.towns = {}
	var heard := {}
	for m in RegEx.create_from_string("(?m)^== (\\S+)").search_all(FileAccess.get_file_as_string("res://lines/divide.txt") + FileAccess.get_file_as_string("res://lines/tad.txt")):
		var id := m.get_string(1)
		if not id.contains("_after") and not id in ["dv_tad_barge", "dv_tad_rang", "dv_tad_supper", "dv_tad_night_2", "dv_tad_night_3"]:
			heard[id] = 1
	var was := {"heard": heard}
	for k in DivideQuest.KEPT:
		was[k] = true
	tide = (load(DIVIDE) as PackedScene).instantiate()
	_fresh(was, _arg("--at=", "divide"))
	get_tree().root.add_child(tide)
	get_tree().current_scene = tide
	while tide.get("here") == null or not bool((tide.get("here") as Node).get("built")):
		await get_tree().process_frame
	town = tide.get("here")
	_was = Vector3.INF
	_quiet_at = _mark()
	_log("he stands at %s; the next place is '%s'" % [_mark(), TidesendDays.next_place(String(tide.get("here_id")))])
	await _wait(3.0)
	var leg := _arg("--leg=", "strand")
	if await _walk_to(leg) and _has("--quest"):
		await _quest(leg)
	_still_quiet()
	_log("walked %.0f m in %.1f minutes" % [metres, _frame / 3600.0])
	print("BOT RESULT ", "PASS" if fails.is_empty() else "FAIL (%d): %s" % [fails.size(), "; ".join(fails)])
	get_tree().quit(0 if fails.is_empty() else 1)


## The next district is built by the real clock, and a run with no window goes faster than that: he waits at its edge, and it isn't counted.
func _let_it_build() -> void:
	_stick(Vector2.ZERO)
	var t := Time.get_ticks_msec()
	while String(tide.get("_coming")) != "" and Time.get_ticks_msec() - t < 60000:
		OS.delay_msec(4)
		await get_tree().process_frame


func _wait(secs: float) -> void:
	for i in int(secs * 60.0):
		await _tick()


## By the trail on the screen; where there is none, as he would after opening the map and picking somewhere.
func _walk_to(there: String) -> bool:
	var best := INF
	var still := 0
	var from := _frame
	while tide.get("here_id") != there:
		if _busy():
			await _through()
			continue
		if Combat.on_top:
			await _tick()
			continue
		var way: TownTrail = town.get("way")
		var elsewhere := TidesendDays.next_id(String(tide.get("here_id"))) != there   # he has his own ideas
		if way == null or elsewhere or (way._goal == Vector3.INF and _frame % 60 == 0 and way.paths.ready()):
			if TownWaypoint.current().is_empty():
				var place := TownWaypoint.places(there)[0]
				_log("MAP    %s, so he opens the map and picks %s" % ["he wants to go somewhere else" if elsewhere else "no trail here", place["name"]])
				TownWaypoint.pick(place)
		var boat := way.ferry_leg() if way != null else PackedVector2Array()
		if boat.size() == 2 and boat[0].distance_to(Vector2(_pip().x, _pip().z)) < 2.5 and String(town.call("_offer", town.call("_near"))) == "ride the ferry":
			_event("FERRY", "the trail goes over on it")
			await _tap("talk")
			await _wait(0.3)
			await _through()
			continue
		await _along(way)
		if (_frame - from) % 120 == 0:
			var far := Vector2(_was.x, _was.z).distance_to(Vector2(best, still)) if best != INF else INF
			if far < 1.0 and String(tide.get("_coming")) != "":
				await _let_it_build()
			elif far < 1.0:
				_log("STUCK  at %s: %s" % [_mark(), _what_stops()])
				snags.append(_mark())
				_stick(Vector2.from_angle(randf() * TAU))
				for i in 50:
					await _tick()
			best = _was.x
			still = int(_was.z)
		if _frame - from > 60 * 60 * 6:
			_fail("six minutes and still not in %s: %s" % [there, _mark()])
			return false
	return true


func _along(way: TownTrail) -> void:
	if way == null or way._goal == Vector3.INF:
		_stick(Vector2.ZERO)
	else:
		var to := way._out
		var here := Vector2(_pip().x, _pip().z)
		var left := 1.4
		var off := Vector2(way._goal.x, way._goal.z) - here
		if way._out == Vector2.ZERO or (off.length() >= 6.0 and off.dot(way._out) >= 0.0):   # as the arrow has it: on the road out, keep going
			to = Vector2(way._goal.x, way._goal.z) - here
			for i in way.trail.size() - 1:
				var long := way.trail[i].distance_to(way.trail[i + 1])
				if long >= left:
					to = way.trail[i].lerp(way.trail[i + 1], left / long) - here
					break
				left -= long
		_stick(to.normalized().rotated(float(town.get("_yaw"))))
	await _tick()


## The main quest of the district he is in, by its trail and Talk.
func _quest(id: String) -> void:
	var from := _frame
	var tries := {}
	while not QuestLog.passes(DONE[id]):
		var q: TownQuest = town.get("quest")
		var dig: BeachDig = q.get("dig") if id == "strand" else null
		if dig != null and dig.active != "":
			_stick(Vector2.ZERO)
			await _paws(dig)
			continue
		if _busy():
			await _through()
			continue
		if _frame - from > 60 * 60 * 25:
			return _fail("twenty-five minutes, and the strip says: %s" % hud_said)
		var wanted := q.targets().filter(func(t: Dictionary) -> bool: return t["quest"] == q.main_id())
		if wanted.is_empty():
			await _wait(0.5)
			if _frame - from > 60 * 60 * 20:
				return _fail("nothing is marked: %s" % hud_said)
			continue
		var at: Vector3 = wanted[0]["at"]
		for t: Dictionary in wanted:
			if (t["at"] as Vector3).distance_to(_pip()) < at.distance_to(_pip()):
				at = t["at"]
		var what := String(wanted[0]["id"])
		paths = (town.get("way") as TownTrail).paths
		if (town.get("ground") as TownGround).tide == "high" and id == "strand" and String(q.next_step()).contains("bench"):
			_log("WAIT   the sea's in")
			while (town.get("ground") as TownGround).tide != "low" or not is_equal_approx((town.get("ground") as TownGround).level, TownGround.LEVELS["low"]):
				await _tick()
			continue
		if what == "anchor" and (town.get("barge") as StrandBarge).has_him(_pip()) and _pip().y > 2.5:   # down again the way he came
			var back := (town.get("barge") as StrandBarge).climb().slice(0, 6)
			back.reverse()
			for p: Vector3 in back:
				await _straight(p)
		if Vector2(at.x - _pip().x, at.z - _pip().z).length() > 1.6:
			var there := at
			if not await _reach(there, 1.5):
				tries[what] = int(tries.get(what, 0)) + 1
				if tries[what] > 4:
					return _fail("can't get to %s at %s, from %s" % [what, there.round(), _mark()])
				continue
		if what == "larkin":   # the trail has brought him to the gangplank, and the mark is up on deck: he can see the way
			for p: Vector3 in (town.get("barge") as StrandBarge).climb().slice(0, 6):
				await _straight(p)
			await _straight((q.get("folk").who("larkin")["body"] as Node3D).position, 1.4)
		_log("TALK   '%s' (the strip: %s)" % [town.call("_offer", town.call("_near")), q.next_step()])
		await _tap("talk")
		await _wait(0.3)
		await _through()
		tries[what] = int(tries.get(what, 0)) + 1
		if tries[what] > 8:
			return _fail("talk does nothing at %s: %s" % [what, q.next_step()])
	_log("DONE   %s in %.1f minutes" % [id, (_frame - from) / 3600.0])


func _reach(to: Vector3, near: float) -> bool:
	var t := 0
	var was := _pip()
	while Vector2(to.x - _pip().x, to.z - _pip().z).length() > near and t < 60 * 90:
		if _busy():
			await _through()
			return false
		var here := Vector2(_pip().x, _pip().z)
		var path := paths.route(_pip(), to)
		var go := Vector2(to.x, to.z) - here
		if path.size() > 2 and go.length() > 4.0:
			var left := 1.4
			for i in path.size() - 1:
				var long := path[i].distance_to(path[i + 1])
				if long >= left:
					go = path[i].lerp(path[i + 1], left / long) - here
					break
				left -= long
		_stick(go.normalized().rotated(float(town.get("_yaw"))))
		for i in 6:
			await _tick()
			t += 1
		if t % 120 == 0:
			if was.distance_to(_pip()) < 0.8:
				_log("STUCK  at %s, making for %s: %s" % [_mark(), to.round(), _what_stops()])
				snags.append(_mark())
				_stick(Vector2.from_angle(randf() * TAU))
				for i in 40:
					await _tick()
			was = _pip()
	_stick(Vector2.ZERO)
	return t < 60 * 90


func _straight(to: Vector3, near := 0.5) -> void:
	for i in 60 * 8:
		if _busy():
			await _through()
		var go := Vector2(to.x - _pip().x, to.z - _pip().z)
		if go.length() < near:
			break
		_stick(go.normalized().rotated(float(town.get("_yaw"))))
		await _tick()
	_stick(Vector2.ZERO)
	if Vector2(to.x - _pip().x, to.z - _pip().z).length() >= near:
		_log("STUCK  at %s %.1f up, making straight for %s: %s" % [_mark(), _pip().y, to.round(), _what_stops()])


## One paw and then the other, and a fart where it is baked.
func _paws(dig: BeachDig) -> void:
	var hole: BeachDig.Hole = dig.spots[dig.active]["hole"]
	if hole.baked():
		await _tap("fart")
		await _wait(0.5)
	elif hole.tug > 0.0:
		await _tick()
	else:
		await _tap("move_left" if hole._last == 1 else "move_right")


## Tidesend looks at its own save folder as it opens, and starts a new game where there is none: what he remembers is put in once it has.
func _fresh(was: Dictionary, at: String) -> void:
	SaveGame.folder = "user://saves_tidesend/"   # its own, so it starts nothing over
	SaveGame.autosave_enabled = false
	GameState.reset()
	GameState.set_flag("firefly_joined", true)
	GameState.towns = {"divide": was, "tidesend": {"at": at}}
