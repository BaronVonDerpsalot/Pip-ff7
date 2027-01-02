extends Node
## Plays The Divide from the causeway to the morning after, and the jobs that open up then, with button presses only: it follows the town's own trail
## (TownGuide), talks, farts and picks choices, and never moves Pip, sets a flag or calls a story function. Every line it reads goes in the log.
##   godot --headless --fixed-fps 60 --path . res://tools/playthrough_bot/divide.tscn -- [--early] [--saves] [--sign=0..2]
## --early: for the handles first, before the winch house. --saves: the run is saved and read back, and the town built anew, after every step.
## How to read it: docs/recipes/playthrough-bot.md, "The Divide".

const DIVIDE := "res://scenes/grey/tidesend.tscn"
const LIMIT := 60 * 60 * 40    ## frames: forty minutes of play is stuck

var tide: Node
var town: Node3D
var folk: DivideFolk
var quest: DivideQuest
var guide: TownGuide
var paths: TownPaths             ## the same ways as the trail on the map, less what he has walked into
var fails: Array[String] = []
var metres := 0.0
var snags: Array[String] = []                 ## times he had to go round something the trail goes through
var _frame := 0
var _seen := ""
var _was := Vector3.INF
var _said := ""
var _held := {}
var _steps: Array[String] = []


func _ready() -> void:
	seed(7)
	_play.call_deferred()


func _has(flag: String) -> bool:
	return OS.get_cmdline_user_args().has(flag)


func _log(text: String) -> void:
	print("BOT %5.0fs  %s" % [_frame / 60.0, text])


func _fail(what: String) -> void:
	_log("FAIL  " + what)
	fails.append(what)


func _open(at := {}) -> void:
	tide = (load(DIVIDE) as PackedScene).instantiate()
	get_tree().root.add_child(tide)
	get_tree().current_scene = tide
	while tide.get("here") == null or not bool((tide.get("here") as Node).get("built")):
		await get_tree().process_frame
	town = tide.get("here")
	folk = town.get("folk")
	quest = town.get("quest")
	guide = town.get("guide")
	paths = TownPaths.new(town.get("ground"), town)
	if not at.is_empty():
		town.call("place_pip", at["position"], at["heading"])
	_was = Vector3.INF


# --- Hands and eyes -----------------------------------------------------------------------------------------------------------------

func _tick() -> void:
	await get_tree().physics_frame
	_frame += 1
	paths.work(6.0)
	var pip := (town.get("pip") as Node3D).position
	if _was != Vector3.INF and _was.distance_to(pip) < 1.0:
		metres += _was.distance_to(pip)
	_was = pip
	var strip := quest.next_step()
	if strip != _said and not _busy():
		_said = strip
		_log("STRIP  " + strip)
	for box: DialogueBox in get_tree().get_nodes_in_group(&"dialogue_box"):
		var key := "%d/%s" % [box.get_instance_id(), box.text_at(box.at_line())]
		if key != _seen:
			_seen = key
			var who := box.speaker_at(box.at_line())
			_log("LINE   %s | %s" % [folk.said[-1] if not folk.said.is_empty() else "?", (who + ": " if who != "" else "") + box.text_at(box.at_line())])
	if _frame > LIMIT:
		_fail("still at it after forty minutes: %s" % strip)
		_end()


func _tap(action: String) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		e.strength = 1.0 if down else 0.0
		Input.parse_input_event(e)
		await _tick()
		await _tick()


func _stick(v: Vector2) -> void:
	for a: Array in [["move_left", -v.x], ["move_right", v.x], ["move_up", -v.y], ["move_down", v.y]]:
		if float(a[1]) > 0.01:
			Input.action_press(a[0], a[1])
			_held[a[0]] = true
		elif _held.has(a[0]):
			Input.action_release(a[0])
			_held.erase(a[0])


func _busy() -> bool:
	return folk.talking or folk._farting or bool(town.get("_riding")) or bool(town.get("held")) or not get_tree().get_nodes_in_group(&"dialogue_box").is_empty()


## Reads on, plays or shops until Pip is his own again. `choose`: which answer to take.
func _through(choose := 0) -> void:
	_stick(Vector2.ZERO)
	var waited := 0
	var free := 0
	while free < 12:   # one scene may lead to the next
		if not _busy():
			free += 1
			await _tick()
			continue
		free = 0
		waited += 1
		if waited > 60 * 120:
			_fail("a scene that never ends: %s" % [folk.said.slice(-3)])
			_end()
		var boxes := get_tree().get_nodes_in_group(&"dialogue_box")
		if quest.game != null and quest.game.going:
			_stick(quest._bot(quest.game, "quick"))
			await _tick()
			continue
		_stick(Vector2.ZERO)
		if folk.posy.view != null:
			await _tap("talk")
			for i in 10:
				await _tick()
		elif not boxes.is_empty():
			waited = 0
			var box: DialogueBox = boxes[-1]
			if not box._choices.is_empty() and box._choice != choose and choose < box._choices.size() and not box._revealing():
				await _tap("move_down")
			else:
				await _tap("talk")
				if is_instance_valid(box) and not box._choices.is_empty() and box._armed == box._choice:
					OS.delay_msec(120)   # its guard against a double press goes by the real clock
		else:
			await _tick()


## Everything solid he is up against, and whoever stands there.
func _what_stops() -> String:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = SphereShape3D.new()
	(q.shape as SphereShape3D).radius = 0.75
	q.transform = Transform3D(Basis.IDENTITY, town.to_global(_pip() + Vector3.UP * 0.85))
	q.collision_mask = 0xFFFFFFFF
	var out := PackedStringArray()
	for hit in town.get_world_3d().direct_space_state.intersect_shape(q, 8):
		var on := hit["collider"] as CollisionObject3D
		if on != town.get("pip"):
			var shape := on.shape_owner_get_owner(on.shape_find_owner(hit["shape"])) as Node3D
			out.append("%s, layer %d, %s at %s" % [town.get_path_to(on), on.collision_layer, shape.name, town.to_local(shape.global_position).snapped(Vector3.ONE * 0.1)])
	var people := town.get("folk") as TownFolk
	for n in (people.folk if people != null else [] as Array[Dictionary]):
		if (n["pos"] as Vector3).distance_to(_pip()) < 1.3:
			out.append("%s" % n.get("id", (n["body"] as KitCreature).creature))
	return "; ".join(out) if not out.is_empty() else "nothing solid"


func _pip() -> Vector3:
	return (town.get("pip") as Node3D).position


## A push towards `to`, on the ground.
func _push(to: Vector2) -> void:
	var dir := (to - Vector2(_pip().x, _pip().z)).normalized()
	_stick(dir.rotated(float(town.get("_yaw"))))


## The whole trail, every metre of it: the one on the map skips two steps in three, which cuts corners.
func _route(to: Vector3) -> PackedVector2Array:
	var out := PackedVector2Array()
	if not paths.route(_pip(), to).is_empty():
		var g := paths._graph
		for p in g.get_point_path(g.get_closest_point(_pip()), g.get_closest_point(to), true):
			out.append(Vector2(p.x, p.z))
		out.append(Vector2(to.x, to.z))
	return out


## Follows the ways of the town there. `near` gives where it is just now, so somebody on the move is still met. True once within `reach`.
func _go(near: Callable, reach: float, what: String) -> bool:
	var tries := 0
	var from_frame := _frame
	while tries < 14:
		tries += 1
		while paths._graph == null or paths._next != null or paths._key[0] != (town.get("ground") as TownGround).tide or not is_equal_approx((town.get("ground") as TownGround).level, town.call("_tide_level")):
			_stick(Vector2.ZERO)
			await _tick()   # the tide is moving
		var to: Vector3 = near.call()
		var way := _route(to)
		if way.is_empty():
			_log("NOTE   no trail to %s at %s from %s" % [what, to.round(), _pip().round()])
			return false
		var i := 0
		var best := INF
		var still := 0
		while i < way.size():
			if _busy():
				await _through()
				break
			to = near.call()
			var here := Vector2(_pip().x, _pip().z)
			if Vector3(to.x, _pip().y, to.z).distance_to(_pip()) < reach and absf(to.y - _pip().y) < 2.4:
				_stick(Vector2.ZERO)
				return true
			if i > 0 and way[i].distance_to(way[i - 1]) > 9.0 and i < way.size() - 1:   # the ferry
				if here.distance_to(way[i]) > 9.0:
					await _board()
				if quest.owned_up and what == "dilly":
					return true
				i += 1
				best = INF
				continue
			var d := here.distance_to(way[i])
			if d < 0.7:
				i += 1
				best = INF
				still = 0
				continue
			if d < best - 0.05:
				best = d
				still = 0
			else:
				still += 1
			if still > 150:
				_log("STUCK  %s making for %s, on the way to %s (try %d): %s" % [_pip().snapped(Vector3.ONE * 0.1), way[i], what, tries, _what_stops()])
				snags.append("%s for %s" % [_pip().snapped(Vector3.ONE * 0.1), what])
				var on := (way[i] - here).normalized()   # as anybody would: that's shut, so back a bit and round it
				for id in paths._graph.get_point_ids():
					var q := paths._graph.get_point_position(id)
					var off := Vector2(q.x, q.z) - here
					if absf(q.y - _pip().y) < 1.0 and off.length() < 1.9 and off.dot(on) > 0.25:
						paths._graph.set_point_disabled(id)
				for k in 45:
					if _busy():
						break
					_stick((-on).rotated(float(town.get("_yaw"))))
					await _tick()
				break
			_push(way[i])
			await _tick()
	_stick(Vector2.ZERO)
	_fail("can't get to %s: he is at %s, it is at %s, %d s" % [what, _pip().round(), (near.call() as Vector3).round(), (_frame - from_frame) / 60])
	return false


func _board() -> void:
	var t := 0
	while t < 5 and not bool(town.get("_riding")):
		t += 1
		_log("FERRY  he says '%s'" % town.call("_offer", town.call("_near")))
		var from := _pip()
		await _tap("talk")
		await _through()
		if from.distance_to(_pip()) > 15.0:
			return


## Up the outside stairs of a block, to somebody on one of its floors.
func _climb(block: String, id: String) -> bool:
	var trail: PackedVector3Array = folk._blocks[block]["trail"]
	var to: Vector3 = folk.who(id)["pos"]
	var goal := 0
	for i in trail.size() - 1:
		if Geometry3D.get_closest_point_to_segment(to, trail[i], trail[i + 1]).distance_to(to) < Geometry3D.get_closest_point_to_segment(to, trail[goal], trail[goal + 1]).distance_to(to):
			goal = i
	if absf(_pip().y - trail[0].y) < 1.5 and not await _go(func() -> Vector3: return trail[0], 1.2, "the foot of the %s" % block):
		return false
	var on := 0
	for i in trail.size() - 1:
		if Geometry3D.get_closest_point_to_segment(_pip(), trail[i], trail[i + 1]).distance_to(_pip()) < Geometry3D.get_closest_point_to_segment(_pip(), trail[on], trail[on + 1]).distance_to(_pip()):
			on = i
	var path: Array[Vector3] = []
	for i in (range(on + 1, goal + 1) if on <= goal else range(on, goal, -1)):   # up, or down, from the landing he is on
		path.append(trail[i])
	path.append(Geometry3D.get_closest_point_to_segment(to, trail[goal], trail[goal + 1]))
	for p in path:
		var still := 0
		while Vector2(p.x - _pip().x, p.z - _pip().z).length() > 0.5:
			if _busy():
				await _through()
			if absf((folk.who(id)["pos"] as Vector3).y - _pip().y) < 1.2 and (folk.who(id)["pos"] as Vector3).distance_to(_pip()) < 2.0:
				_stick(Vector2.ZERO)
				return true
			_push(Vector2(p.x, p.z))
			await _tick()
			still += 1
			if still % 240 == 0:   # caught on a corner of the stairs: a step back the way he came, and on
				snags.append("%s on the stairs" % _pip().snapped(Vector3.ONE * 0.1))
				for k in 40:
					_push(Vector2(_pip().x, _pip().z) * 2.0 - Vector2(p.x, p.z))
					await _tick()
				if Vector2(p.x - _pip().x, p.z - _pip().z).length() < 2.0:
					break
			if still > 1200:
				_fail("can't climb to %s: stopped at %s below %s" % [id, _pip(), p])
				return false
	_stick(Vector2.ZERO)
	return (folk.who(id)["pos"] as Vector3).distance_to(_pip()) < 3.2


const UP := {"nettle": "tenement", "orrin": "tenement", "maudie": "tenement", "plashett": "tenement", "oakes": "tenement", "pell": "tenement"}

func _meet(id: String, choose := 0) -> bool:
	var there: bool = await _climb(UP[id], id) if UP.has(id) else await _go(func() -> Vector3: return (folk.who(id)["body"] as Node3D).position, 1.9, id)
	if not there:
		_fail("never reached %s" % id)
		return false
	var count := folk.said.size()
	for i in 4:
		var n := folk.near(_pip(), true)
		for step in 90:   # a neighbour is nearer (Maudie visits Nettle's landing): step up to the one he came for, as anybody would
			if n.get("id", "") == id or _busy():
				break
			var to: Vector3 = (folk.who(id)["body"] as Node3D).global_position
			_push(Vector2(to.x, to.z))
			await _tick()
			n = folk.near(_pip(), true)
		_stick(Vector2.ZERO)
		if n.get("id", "") != id:
			_log("NOTE   by %s, but Talk is for '%s'" % [id, n.get("id", "nobody")])
		await _tap("talk")
		await _through(choose)
		if folk.said.size() > count:
			return true
	_fail("%s says nothing when he talks" % id)
	return false


func _down() -> void:
	for again in 5:   # the flights are stacked, so he can take the one below for his own and walk at a rail: look again from where he ended up
		if _pip().y < 2.6:
			return
		await _down_from_here()


func _down_from_here() -> void:
	var trail: PackedVector3Array = folk._blocks["tenement"]["trail"]
	var on := 0
	for i in trail.size() - 1:
		if Geometry3D.get_closest_point_to_segment(_pip(), trail[i], trail[i + 1]).distance_to(_pip()) < Geometry3D.get_closest_point_to_segment(_pip(), trail[on], trail[on + 1]).distance_to(_pip()):
			on = i
	for i in range(on, -1, -1):
		var t := 0
		while Vector2(trail[i].x - _pip().x, trail[i].z - _pip().z).length() > 0.5:
			if _busy():
				await _through()
			_push(Vector2(trail[i].x, trail[i].z))
			await _tick()
			t += 1
			if t > 400:
				_stick(Vector2.ZERO)
				return
	_stick(Vector2.ZERO)


# --- The story ----------------------------------------------------------------------------------------------------------------------

func _play() -> void:
	await get_tree().process_frame
	GameState.towns = {}
	await _open()
	_log("he stands at %s, %d people about" % [_pip().round(), folk.folk.size()])
	await _story()
	_log("--- the main quest is over: done %s, in bed %s ---" % [quest.done, folk.heard.has("dv_tad_bed")])
	if not Release.first_play():   # there "to be continued" takes the town away in the morning: scratch/first_play/end.tscn checks that
		await _after()
	_end()


func _saved(what: String) -> void:
	_log("DONE   " + what)
	_steps.append(what)
	if not _has("--saves"):
		return
	await _through()
	var before := [quest.next_step(), quest.unfitted(), folk.heard.size(), (town.get("ground") as TownGround).tide]
	quest.keep()
	var spot: Dictionary = town.call("save_spot")
	var kept: String = var_to_str(GameState.to_dict())
	tide.free()
	await get_tree().process_frame
	GameState.from_dict(str_to_var(kept))
	await _open(spot)
	for i in 5:
		await _tick()
	var now := [quest.next_step(), quest.unfitted(), folk.heard.size(), (town.get("ground") as TownGround).tide]
	if now.slice(0, 3) != before.slice(0, 3):
		_fail("a save after '%s' came back as %s, not %s" % [what, now, before])
	_log("SAVED  at %s, and back at %s, tide %s (was %s), strip '%s'" % [spot.get("position", Vector3.INF), _pip().round(), now[3], before[3], now[0]])
	if spot.has("position") and (spot["position"] as Vector3).distance_to(_pip()) > 1.5:
		_fail("the save put him back somewhere else")


func _winch() -> void:
	await _down()
	await _go(func() -> Vector3: return Vector3(108.0, 1.45, 197.1), 1.2, "the winch house")
	_log("TALK   '%s'" % town.call("_offer", town.call("_near")))
	await _tap("talk")
	await _through()


func _story() -> void:
	var guard := 0
	while not folk.heard.has("dv_tad_bed") and guard < 24:
		guard += 1
		await _through()
		if not folk.heard.has("dv_arrive_after"):
			await _go(func() -> Vector3: return Vector3(25.5, 1.45, 224.4), 2.0, "the end of the causeway")
			await _saved("arrived")
		elif not folk.explained():
			await _go(func() -> Vector3: return folk.who("tolliver")["pos"], 3.0, "tolliver")
			await _through()
			await _saved("told by Tolliver")
		elif not _has("--early") and not folk.heard.has("dv_winch_empty"):
			await _winch()
			await _saved("seen the levers")
		elif not quest.has_drain:
			if not await _meet("nettle"):
				return
			await _tap("fart")
			await _through()
			await _saved("the washing prop")
		elif not quest.has_flood:
			await _down()
			for i in 5:
				if not quest.has_flood:
					await _meet("mudges")
			await _saved("the fishing rod")
		elif not quest.owned_up:
			await _down()
			var dilly := folk.who("dilly")
			await _go(func() -> Vector3: return (dilly["body"] as Node3D).position, 1.9, "dilly")
			if not quest.owned_up:
				await _meet("dilly")
			await _saved("Dilly owns up")
		elif not quest.drained:
			await _winch()
			await _saved("drained")
		elif not quest.has_hold:
			await _go(func() -> Vector3: return Vector3(quest.MUD_SPOT.x, (town.get("ground") as TownGround).height(quest.MUD_SPOT), quest.MUD_SPOT.y), 1.6, "the handle in the mud")
			_log("TALK   '%s'" % town.call("_offer", town.call("_near")))
			await _tap("talk")
			await _through()
			if not quest.has_hold:
				return _fail("no handle out of the mud")
			await _saved("the handle in the mud")
		elif not quest.flooded or not quest.held:
			var was := quest.next_step()
			await _winch()
			if quest.next_step() == was:
				return _fail("the winch house did nothing")
			await _saved("flooded" if not quest.held else "held")
		elif quest.wants_soup():
			await _meet("tolliver")
			await _saved("soup")
		elif not quest.done:
			var foot: Vector2 = town.get("_hinges")[0]["foot"]
			await _go(func() -> Vector3: return Vector3(foot.x, 1.45, foot.y), 7.0, "the hinge")
			await _tap("fart")
			await _through()
			await _saved("a fart at the gate")
		else:
			await _meet("archduke")
			await _saved("bed")
	if not folk.heard.has("dv_tad_bed"):
		_fail("the story never got to bed: %s" % quest.next_step())


## The morning after: the footprints, both cousins, the sign, the washing, everybody else.
func _after() -> void:
	var foot: Vector2 = town.get("_hinges")[0]["foot"]
	await _go(func() -> Vector3: return Vector3(foot.x, 1.45, foot.y), 6.0, "the bridge in the morning")
	await _through()
	if not quest.morning:
		_fail("the morning after never played")
	for id: String in ["archduke", "duchess", "cuthbert"]:
		await _meet(id, int(_arg("--sign=", "0")) if id == "cuthbert" else 0)
		if id == "cuthbert" and quest.sign_said == "":
			await _meet(id, int(_arg("--sign=", "0")))
	if quest.sign_said == "":
		_fail("no sign on the bridge")
	await _saved("sign")
	await _meet("nettle")
	await _through()
	if quest.washed == 0:
		_fail("the washing game never ran")
	await _down()
	await _saved("washing")
	for id: String in ["oakes", "plashett", "orrin", "pell"]:
		await _meet(id)
	await _down()
	for id: String in ["mudges", "dilly", "tolliver", "tad", "tansley", "pobble"]:
		await _meet(id)
	await _go(func() -> Vector3: return (folk.who("posy")["body"] as Node3D).position, 2.6, "posy")
	await _tap("talk")
	await _through()
	await _tap("fart")
	await _through()
	if not folk.posy.out():
		_fail("Posy is still in the mud")


func _arg(prefix: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return fallback


func _end() -> void:
	_stick(Vector2.ZERO)
	print("BOT walked %.0f m in %.1f minutes of play, caught on something %d times: %s" % [metres, _frame / 3600.0, snags.size(), "; ".join(snags)])
	print("BOT quests: ", ["divide_gate", "divide_sign", "divide_washing", "divide_posy"].map(func(q: String) -> String: return "%s %s" % [q, "done" if QuestLog.is_done(q) else "open" if QuestLog.is_active(q) else "unseen"]))
	print("BOT RESULT ", "PASS" if fails.is_empty() else "FAIL (%d): %s" % [fails.size(), "; ".join(fails)])
	get_tree().quit(0 if fails.is_empty() else 1)
	await get_tree().create_timer(1000.0).timeout   # nothing after this counts
