class_name QuayQuest
extends TownQuest
## Nobody Asked, Bell Tower Quay's main quest (docs/plans/quay-story.md, docs/recipes/quay.md): the bell, the lickers on the houses' legs while the sea is
## out, the last of them in the boat graveyard, and a street that stands up straight and won't say thank you. Also Mrs Keel's kettle, Mr Peel's
## handbells (QuayBells) and what there is to find.

const KEY := "quay"
const MAIN := "quay_asked"
const KETTLE := "quay_kettle"
const KEPT: Array[String] = ["rung", "freed", "b1_won", "done", "paid", "kettle", "gloves", "found", "all_freed",
		"sneezed", "mat", "housed", "bat_down"]   ## the second line: QuayHelping's
const PEOPLE := {"peel": "Mr Peel", "plumb": "Mr Plumb", "plumb_lady": "Mrs Plumb", "hesper": "Hesper", "keel": "Mrs Keel", "frogs": "The frogs", "hobday": "Mr Hobday", "pugh": "Captain Pugh", "little_bat": "The small bat"}
const SEA_OUT_FOR := 150.0               ## seconds he has on the mud before it comes back
const WARNING := 25.0                    ## and how long before that Mr Peel rings his little bell
const PAYS := 90
const GLOVES := "climbing_gloves"
const STAND_RANGE := 9.5
const MAST := Vector2(213.0, 133.5)      ## the wrecked mast, out on the mud
const MAST_TALL := 7.0
const LICKER := "res://assets/creatures/stilt_licker/stilt_licker_small.glb"
## Pebbles for the curious: [id, where, how high over the ground (0) or over the tower's foot, pebbles].
const LOOT: Array[Array] = [["ledge", Vector2(162.1, 106.0), 10.07, 18], ["under", Vector2(222.5, 139.5), 0.0, 15], ["point", Vector2(281, 199), 0.0, 20], ["pontoon", Vector2(150.6, 262), 0.0, 25]]
## Lickers on the tower: [face, along, up, pace].
const ON_TOWER: Array[Array] = [[1, -1.2, 2.8, 0.8], [1, 1.3, 3.6, -0.9], [2, -1.0, 2.6, 1.0], [2, 1.2, 3.8, -0.8], [3, 0.2, 2.8, 1.1]]

var rung := 0                            ## times the big bell has rung
var freed: Array = []                    ## which houses in the basin have nothing on their legs
var all_freed := false                   ## nothing left on any of them (for the quest list)
var b1_won := false
var paid := false                        ## he has picked up what nobody left him
var kettle := false
var gloves := false
var found: Array = []
var sneezed := false                     ## Mr Hobday has
var mat := false                         ## he has Mrs Keel's doormat,
var housed := false                      ## and it has made Captain Pugh's boat a house
var bat_down := false                    ## the small bat has let go
var helping: QuayHelping
var busy := false                        ## a scene of its own is running
var town: Node3D
var folk: QuayFolk
var ground: TownGround
var bells: QuayBells
var _left := 0.0                         ## seconds until the sea comes back
var _warned := false
var _suckers: Array[Dictionary] = []     ## {house, node, foot, out, t, gone}: on the legs of the houses
var _stand: Array[Node3D] = []           ## the last of them, round the old boat
var _backed_off := false                 ## he ran: they wait until he has been away
var _bags := {}
var _thanks: Node3D
var _pot: Node3D
var _last_loss := 0


func _init(for_town: Node3D, with_folk: QuayFolk) -> void:
	town = for_town
	folk = with_folk
	ground = town.get("ground")
	name = "QuayQuest"


func _ready() -> void:
	recall()
	bells = QuayBells.new(town, folk)
	add_child(bells)
	_build_mast()
	_build_graveyard()
	_bags_about()
	helping = QuayHelping.new(self)
	add_child(helping)
	var climb: QuayClimb = town.get("climb")
	for l in ON_TOWER:
		climb.add_licker(licker(0.95), l[0], l[1], l[2], l[3])
	climb.topped.connect(_topped)
	climb.knocked.connect(_fell)
	_show()
	if rung > 0 and freed.size() < houses():
		_left = SEA_OUT_FOR   # somebody who comes back to it finds the sea out


static var _licker_paint: ShaderMaterial

static func licker(big: float) -> Node3D:
	var scene := (load(LICKER) as PackedScene).instantiate()
	var from := scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var box := from.mesh.get_aabb()
	var size := big / maxf(box.size.x, maxf(box.size.y, box.size.z))
	var whole := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = from.mesh
	mi.scale = Vector3.ONE * size
	mi.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z) * size
	if _licker_paint == null:
		_licker_paint = ShaderMaterial.new()
		_licker_paint.shader = KitCreature.TOON
		var was := from.mesh.surface_get_material(0) as BaseMaterial3D
		_licker_paint.set_shader_parameter("base_tex", was.albedo_texture)
		var ink := ShaderMaterial.new()
		ink.shader = KitCreature.HULL
		ink.set_shader_parameter("thickness", 0.014 / size)
		_licker_paint.next_pass = ink
	mi.material_override = _licker_paint
	mi.visibility_range_end = 90.0 * Quality.reach()
	mi.name = "Model"
	whole.add_child(mi)
	scene.free()
	return whole


# --- Remembering ------------------------------------------------------------------------------------------------------------------------

func recall() -> void:
	var raw: Dictionary = GameState.towns.get(KEY, {})
	if raw.is_empty() or bool(town.get("_auto")):
		return
	for k in KEPT:
		if raw.has(k):
			set(k, type_convert(raw[k], typeof(get(k))))
	freed = freed.map(func(i: Variant) -> int: return int(i))
	for id: String in raw.get("heard", {}):
		folk.heard[id] = int(raw["heard"][id])


func keep() -> void:
	if (folk.quick and not folk.remembers) or bool(town.get("_auto")):
		return
	var all := {"heard": folk.heard.duplicate()}
	for k in KEPT:
		all[k] = get(k)
	GameState.towns[KEY] = all
	QuestLog.refresh()


## Everything as the story has it.
func _show() -> void:
	var climb: QuayClimb = town.get("climb")
	climb.gloves = gloves
	helping.show_all()
	folk.show_hesper(rung > 0)
	folk.show_frogs(0 if rung == 0 else mini(2 + rung, QuayFolk.FROGS.size()))
	folk.street_stands()
	for i in freed:
		town.call("lean", i, 1.0)
	for s in _suckers:
		s["gone"] = freed.has(s["house"]) or done
		(s["node"] as Node3D).visible = not s["gone"]
	for n in _stand:
		n.visible = freed.size() >= houses() and not done
	(town.get("bell") as QuayBell).rope_hung = done
	_thanks.visible = done and not paid
	_pot.visible = not kettle
	if done:
		for l in climb.lickers:
			l["gone"] = true
			(l["node"] as Node3D).visible = false


func houses() -> int:
	return (town.get("stilts") as Array).size()


# --- For TownGuide ------------------------------------------------------------------------------------------------------------------------

func town_id() -> String:
	return KEY


func main_id() -> String:
	return MAIN


func people() -> Dictionary:
	return PEOPLE


func _up_there() -> bool:
	return (town.get("pip") as Node3D).position.y > (town.get("bell") as QuayBell).at.y + QuayBell.TOP - 1.0


## Home to tell Tad, until the day is over (TidesendDays).
func goes_on() -> bool:
	return paid and TadDay.later_evening()


func next_step() -> String:
	if goes_on():
		return TadDay.HOMEWARD
	if done:
		return "" if paid else "Somebody's left something by the door of the bell tower."
	if rung == 0:
		if _up_there():
			return "Ring the bell. There's no rope, so use your head."
		if not folk.heard.has("qy_peel"):
			return "Everything here leans. Ask the bell ringer, by the tower's front door."
		return "Climb the outside of the bell tower. The net on the sunny side goes first."
	if freed.size() < houses():
		if _left > 0.0:
			return "Get them off the legs of the houses in the basin: %d of %d done. The sea's back in %d." % [freed.size(), houses(), ceili(_left)]
		return "The sea's in again. Ring the big bell to send it out."
	return "See off the last of them, in the boat graveyard by the point."


func targets() -> Array[Dictionary]:
	var out := helping.targets()
	var bell: QuayBell = town.get("bell")
	if folk.heard.has("qy_keel") and not gloves:
		if kettle:
			out.append({"at": (folk.who("keel")["body"] as Node3D).position, "id": "keel", "quest": KETTLE, "kind": "talk"})
		else:
			out.append({"at": Vector3(MAST.x, ground.height(MAST), MAST.y), "id": "kettle", "quest": KETTLE, "kind": "item", "lift": MAST_TALL + 1.6})
	if done:
		if not paid:
			out.append({"at": _thanks.position, "id": "thanks", "quest": MAIN, "kind": "item", "lift": 1.6})
		return out
	if rung == 0 and not folk.heard.has("qy_peel") and not _up_there():
		out.append({"at": (folk.who("peel")["body"] as Node3D).position, "id": "peel", "quest": MAIN, "kind": "talk"})
	elif rung == 0 or (freed.size() < houses() and _left <= 0.0):
		if _up_there():
			out.append({"at": bell.at + QuayBell.HANGS + Vector3.DOWN * 3.0, "id": "bell", "quest": MAIN, "kind": "step", "lift": 4.6})
		else:
			out.append({"at": bell.at + Vector3(0, 0, 5.2), "id": "net", "quest": MAIN, "kind": "step", "lift": 2.4})
	elif freed.size() < houses():
		for i in houses():
			if not freed.has(i):
				var at: Vector2 = town.get("stilts")[i]["at"]
				out.append({"at": Vector3(at.x, ground.height(at), at.y), "id": "house_%d" % i, "quest": MAIN, "kind": "step", "lift": 2.6})
	else:
		var p := ground.pin("p6")
		out.append({"at": Vector3(p.x, ground.stand(p), p.y), "id": "stand", "quest": MAIN, "kind": "step", "lift": 2.6})
	return out


# --- The bell and the sea ---------------------------------------------------------------------------------------------------------------

## What the water has to do here; "" when it goes by the bell alone.
func tide() -> String:
	if done or freed.size() >= houses():
		return ""
	return "low" if rung > 0 and _left > 0.0 else "high"


func wants_it_seen() -> bool:
	return rung == 0 or not done


## Hesper, before he does it again.
func before_ring() -> void:
	for id: String in ["qy_hesper_ring2", "qy_hesper_ring3"]:
		if rung > 0 and not done and folk.heard.has("qy_hesper") and not folk.heard.has(id):
			await _scene(id, _belfry_view())
			return


func _belfry_view() -> Array[Vector3]:
	var at := (town.get("bell") as QuayBell).at
	return [at + Vector3(-2.3, 22.2, 3.2), at + Vector3(0.9, 20.7, -1.1)]


## The big bell has gone. True if the story says what the sea does.
func rang() -> bool:
	rung += 1
	folk.show_frogs(mini(2 + rung, QuayFolk.FROGS.size()))
	if rung == 1:
		_first_ring()
	if done or freed.size() >= houses():
		keep()
		return false
	_left = SEA_OUT_FOR
	_warned = false
	town.call("rush", "low", 7.0)
	keep()
	return true


## She comes down out of it, a good deal faster than she meant to.
func _first_ring() -> void:
	busy = true
	var bell: QuayBell = town.get("bell")
	folk.show_hesper(true)
	var n := folk.who("hesper")
	var body: Node3D = n["body"]
	var end: Vector3 = body.position
	if not folk.quick:
		var fall := create_tween()
		body.position = bell.at + QuayBell.HANGS + Vector3.DOWN * 2.6
		body.visible = true
		fall.tween_property(body, "position", end, 0.55).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		await fall.finished
		while is_inside_tree() and bell.busy:
			await get_tree().process_frame
		if not is_inside_tree():
			return
	busy = false
	await _scene("qy_hesper", _belfry_view())


func _process(delta: float) -> void:
	if town.get("_auto") and not folk.quick:
		return
	var t := Time.get_ticks_msec() * 0.001
	for s in _suckers:
		if s["gone"]:
			continue
		var node: Node3D = s["node"]
		var home: Node3D = s["on"]
		var out: Vector3 = s["out"]
		var up := 1.35 + 0.75 * sin(t * 0.7 + float(s["t"]))
		node.transform = home.transform * Transform3D(Basis(Vector3.UP.cross(out), out, Vector3.UP).orthonormalized(), (s["foot"] as Vector3) + Vector3.UP * up + out * 0.3)
		(node.get_child(0) as Node3D).rotation.y = PI if cos(t * 0.7 + float(s["t"])) < 0.0 else 0.0
	for i in _stand.size():
		if _stand[i].visible:
			_stand[i].position.y = float(_stand[i].get_meta("y")) + 0.1 * absf(sin(t * 3.0 + i * 1.3))
	for id: String in _bags:
		(_bags[id] as Node3D).rotation.y = t * 1.2
	if _left > 0.0 and not folk.talking and not busy and freed.size() < houses():
		_left -= delta
		if _left < WARNING and not _warned:
			_warned = true
			var sounds: PlaceSounds = town.get("sounds")
			var at := (folk.who("peel")["pos"] as Vector3)
			if sounds != null:
				for i in 4:
					get_tree().create_timer(0.5 * i).timeout.connect(func() -> void:
						if is_instance_valid(sounds):   # he may have walked out of the district since
							sounds.call_out("res://assets/audio/pokes/ting.ogg", at, 4.0, 0.9 + 0.2 * (i % 2)))
			town.call("say", "Mr Peel's little bell! The sea's on its way back.")
		if _left <= 0.0:
			town.call("rush", "high", 12.0)


# --- What he can do where he stands ---------------------------------------------------------------------------------------------------------

func near(pip: Vector3) -> String:
	if busy:
		return ""
	if _nearest_sucker(pip, 2.3) >= 0:
		return "licker"
	if not kettle and pip.distance_to(_pot.global_position) < 1.9:
		return "kettle"
	if _thanks.visible and pip.distance_to(_thanks.position) < 1.8:
		return "thanks"
	if bells.near(pip) >= 0:
		return "handbell"
	return ""


func offer(what: String) -> String:
	return {"licker": "knock it off", "kettle": "take the kettle", "thanks": "see what it is", "handbell": "bonk it"}.get(what, "")


func use(what: String) -> void:
	var pip: TownWalker = town.get("pip")
	match what:
		"licker":
			var i := _nearest_sucker(pip.position, 2.3)
			folk._turn_pip((_suckers[i]["node"] as Node3D).global_position)
			_lunge()
			off_with([i])
		"kettle":
			kettle = true
			_pot.visible = false
			await _scene("qy_kettle")
		"thanks":
			_thanks.visible = false
			paid = true
			await _scene("qy_step")
			folk.paid(PAYS)
			keep()
			if TadDay.later_evening():
				town.set("hour", "")
				TownDusk.of(town).turn("dusk", 9.0)
		"handbell":
			bells.strike(bells.near(pip.position))
			_lunge()


func _lunge() -> void:
	var look := (town.get("pip") as TownWalker).look
	var way := Vector3(sin(look.rotation.y), 0, cos(look.rotation.y))
	var go := create_tween()
	go.tween_property(look, "position", way * 0.45, 0.07)
	go.parallel().tween_property(look, "rotation:x", 0.55, 0.07)
	go.tween_property(look, "position", Vector3.ZERO, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	go.parallel().tween_property(look, "rotation:x", 0.0, 0.2)


func _scene(id: String, seen: Array[Vector3] = []) -> void:
	while folk.talking and is_inside_tree() and not folk.quick:
		await get_tree().process_frame
	if not is_inside_tree():
		return
	folk.talking = true
	folk.hush()
	if not seen.is_empty():
		folk.view = seen
	await folk.play(id)
	folk.view = []
	folk.talking = false
	keep()


## A fart sweeps whatever it reaches.
func farted(at: Vector3) -> void:
	var hit: Array = []
	for i in _suckers.size():
		if not _suckers[i]["gone"] and (_suckers[i]["node"] as Node3D).global_position.distance_to(at) < 3.9:
			hit.append(i)
	if not hit.is_empty():
		off_with(hit)


## What happens by itself as he walks about.
func watch(pip: Vector3) -> void:
	if busy or folk.talking or folk.quick:
		return
	var at := Vector2(pip.x, pip.z)
	for id: String in _bags.keys():
		if pip.distance_to((_bags[id] as Node3D).position) < 1.5:
			_pick_up(id)
	if not folk.heard.has("qy_arrive") and at.x > 14.0 and at.y > 14.0 and at.y < ground.size.y - 14.0:
		await _scene("qy_arrive")
		return
	if (town.get("climb") as QuayClimb).on == 0 and not folk.heard.has("qy_foot"):
		folk.heard["qy_foot"] = 1
		town.call("say", "Firefly: If you fall, I'll... well, I'll watch.")
	if rung > 0 and freed.is_empty() and ground.tide == "low" and not folk.heard.has("qy_sea_gone") and pip.y < 3.0 and at.distance_to(Vector2(232, 134)) < 44.0:
		var house: Vector2 = town.get("stilts")[0]["at"]
		await _scene("qy_sea_gone", [Vector3(house.x + 9.0, 1.9, house.y + 8.0), Vector3(house.x, 2.2, house.y)])
		return
	if rung > 0 and ground.tide == "high" and not freed.is_empty() and freed.size() < houses() and not folk.heard.has("qy_tide_beat"):
		await _scene("qy_tide_beat")
		return
	if freed.size() >= houses() and not done:
		var far := at.distance_to(ground.pin("p6"))
		if far > STAND_RANGE + 7.0:
			_backed_off = false
		elif far < STAND_RANGE and not _backed_off:
			await _last_stand()


# --- The houses' legs ---------------------------------------------------------------------------------------------------------------------

func _nearest_sucker(pip: Vector3, reach: float) -> int:
	var best := -1
	for i in _suckers.size():
		var p := (_suckers[i]["node"] as Node3D).global_position
		var d := Vector2(p.x - pip.x, p.z - pip.z).length()
		if not _suckers[i]["gone"] and ground.tide == "low" and pip.y < 2.5 and d < reach:
			reach = d
			best = i
	return best


func off_with(which: Array) -> void:
	var pip: TownWalker = town.get("pip")
	var touched := {}
	for i: int in which:
		var s := _suckers[i]
		s["gone"] = true
		touched[s["house"]] = true
		_fling(s["node"], ((s["node"] as Node3D).global_position - pip.position) * Vector3(1, 0, 1))
	for h: int in touched:
		if not freed.has(h) and _suckers.all(func(s: Dictionary) -> bool: return s["house"] != h or s["gone"]):
			freed.append(h)
			_stands_up(h)


func _fling(node: Node3D, way: Vector3) -> void:
	var from := node.position
	way = way.normalized() if way.length() > 0.1 else Vector3.RIGHT
	var go := create_tween().set_parallel()
	go.tween_method(func(t: float) -> void: node.position = from + way * 6.0 * t + Vector3.UP * (5.0 * t - 6.5 * t * t), 0.0, 1.0, 0.8)
	go.tween_property(node, "rotation", node.rotation + Vector3(8.0, 3.0, 5.0), 0.8)
	go.chain().tween_callback(func() -> void: node.visible = false)
	var sounds: PlaceSounds = town.get("sounds")
	if sounds != null:
		sounds.call_out("res://assets/audio/pokes/pop.ogg", from, 2.0, 0.75)
		sounds.call_out("res://assets/audio/pokes/boing.ogg", from, -6.0, 0.8)


func _stands_up(h: int) -> void:
	town.call("creak_upright", h)
	var n := freed.size()
	all_freed = n >= houses()
	keep()
	if n >= houses():
		for s in _stand:
			s.visible = true
	if not folk.quick:
		busy = true
		await get_tree().create_timer(0.9).timeout
		if not is_inside_tree():
			return
		busy = false
	var house: Dictionary = town.get("stilts")[h]
	var at: Vector2 = house["at"]
	await _scene("qy_all_up" if n >= houses() else "qy_house_%d" % n, [Vector3(at.x + 8.0, 1.8, at.y + 9.0), Vector3(at.x, float(house["floor"]) + 0.6, at.y)])


# --- The boat graveyard -------------------------------------------------------------------------------------------------------------------

func _last_stand() -> void:
	busy = true
	var at := ground.pin("p6")
	var eye := (town.get("pip") as TownWalker).position
	var back := (Vector2(eye.x, eye.z) - at).normalized()
	var seen: Array[Vector3] = [Vector3(at.x + back.x * 10.5 - back.y * 4.0, eye.y + 2.6, at.y + back.y * 10.5 + back.x * 4.0), Vector3(at.x, eye.y + 0.6, at.y)]
	if not folk.heard.has("qy_stand"):
		await _scene("qy_stand", seen)
	var result := "won"
	if not b1_won:
		result = await _fight("tidesend_quay_b1")
		b1_won = result in ["won", "freed"]
		keep()
	if b1_won:
		for i in 3:
			_stand[i].visible = false
		await _scene("qy_stand_2", seen)
		result = await _fight("tidesend_quay_b2")
	if not is_inside_tree():
		return
	if result in ["won", "freed"]:
		for s in _stand:
			s.visible = false
		await _scene("qy_rope", seen)
		await finish()
	else:
		_backed_off = true
	busy = false


func _fight(group: String) -> String:
	if folk.quick:
		return "won"
	var hide: Array = [town.get("pip"), folk.firefly]
	hide.append_array(_stand.filter(func(n: Node3D) -> bool: return n.visible))
	return await RoadFight.open(get_tree(), group, "", {"ground": func(p: Vector2) -> float: return ground.stand(p), "at": ground.pin("p6") + Vector2(0, 0), "hide": hide})


## The whole street stands up, and nobody says a word about it.
func finish() -> void:
	busy = true
	var pip: TownWalker = town.get("pip")
	var bell: QuayBell = town.get("bell")
	done = true
	if folk.quick:
		town.call("straighten", 0.0)
	else:
		folk.talking = true
		town.call("set_tide", "high", true)
		var crane := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)   # down into Basin Row while they get up
		crane.tween_method(func(k: float) -> void:
			bell.film = [Transform3D(Basis.IDENTITY, Vector3(232, 10.5, 190).lerp(Vector3(230, 6.0, 188.3), k)).looking_at(Vector3(196, 3.6, 168), Vector3.UP), 54.0], 0.0, 1.0, 6.2)
		await get_tree().create_timer(0.8).timeout
		town.call("straighten", 4.5)
		await get_tree().create_timer(5.6).timeout
		if not is_inside_tree():
			return
		pip.put(Vector3(246, ground.stand(Vector2(246, 174)), 174))
		var n := folk.who("plumb")
		pip.look.rotation.y = TownFolk._towards(Vector2(246, 174), Vector2(n["pos"].x, n["pos"].z))
		bell.film = [Transform3D(Basis.IDENTITY, Vector3(252, 5.5, 182)).looking_at(Vector3(243, 2.2, 166), Vector3.UP), 46.0]
		folk.talking = false
		town.set("_yaw", 0.5)
	await folk.play("qy_nobody", func(_i: int, text: String) -> void:
		if text.contains("every window") or text.contains("Hooray"):
			_windows(text.contains("Hooray")))
	bell.film = []
	folk.street_stands()
	_show()
	busy = false
	keep()


## Each of them opens about an inch.
func _windows(cheer: bool) -> void:
	var sounds: PlaceSounds = town.get("sounds")
	if folk.quick or sounds == null:
		return
	var pip: Vector3 = (town.get("pip") as Node3D).position
	for i in 7:
		var at := pip + Vector3(-12 + i * 4, 5, 9)
		get_tree().create_timer(0.16 * i).timeout.connect(func() -> void:
			sounds.call_out("res://assets/audio/pokes/%s.ogg" % ("sing" if cheer else "squeak"), at, -20.0 if cheer else -17.0, 1.0 + 0.12 * (i % 4)))


# --- Mrs Keel's kettle -------------------------------------------------------------------------------------------------------------------

## The mast of something that came in too fast: a pole with pegs, and a crow's nest with a kettle in it.
func _build_mast() -> void:
	var foot := Vector3(MAST.x, ground.height(MAST), MAST.y)
	var wood := Color("7a5a3e")
	folk._pole(0.26, 0.17, MAST_TALL + 0.6, wood, foot + Vector3(0, MAST_TALL * 0.5, 0), Vector3.ZERO, self)
	folk._pole(0.95, 1.1, 0.16, Color("96704b"), foot + Vector3(0, MAST_TALL - 0.05, -0.55), Vector3.ZERO, self)
	for i in 11:
		folk._box(Vector3(0.95, 0.09, 0.09), Color("b98f5d"), foot + Vector3(0, 0.55 + i * 0.58, 0.24), Vector3(0, 0, 0.04 * (i % 3 - 1)), self)
	for i in 7:   # what's left of her: ribs, and a few planks of her side
		for s: float in [-1.0, 1.0]:
			folk._box(Vector3(0.16, 1.9 - absf(i - 3.0) * 0.28, 0.16), wood, foot + Vector3(s * (1.5 - absf(i - 3.0) * 0.24), 0.55, -3.6 + i * 1.2), Vector3(0, 0, -s * 0.42), self)
	folk._box(Vector3(0.22, 0.24, 8.4), Color("5f4632"), foot + Vector3(0, 0.1, 0), Vector3.ZERO, self)
	folk._box(Vector3(0.9, 0.55, 0.03), Color("c8553d"), foot + Vector3(0.5, MAST_TALL + 0.55, 0), Vector3(0, 0.2, 0.1), self)
	var body := StaticBody3D.new()
	body.add_to_group("climb")
	for part: Array in [[Vector3(1.9, 0.2, 1.7), Vector3(0, MAST_TALL - 0.07, -0.75)], [Vector3(0.44, MAST_TALL - 0.3, 0.44), Vector3(0, (MAST_TALL - 0.3) * 0.5, 0)]]:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		(shape.shape as BoxShape3D).size = part[0]
		shape.position = part[1]
		body.add_child(shape)
	body.position = foot
	add_child(body)
	var climb: QuayClimb = town.get("climb")
	climb.faces.append({"mid": foot + Vector3(0, 0, 0.24), "out": Vector3.BACK, "side": Vector3.RIGHT, "half": 0.3, "tall": MAST_TALL, "name": "the mast"})
	_pot = Node3D.new()
	_pot.position = foot + Vector3(0.1, MAST_TALL + 0.02, -1.15)
	add_child(_pot)
	var tin := Color("5d8f9c")
	folk._pole(0.30, 0.22, 0.34, tin, Vector3(0, 0.19, 0), Vector3.ZERO, _pot)
	folk._pole(0.20, 0.06, 0.1, tin, Vector3(0, 0.41, 0), Vector3.ZERO, _pot)
	folk._pole(0.05, 0.05, 0.07, Color("c8553d"), Vector3(0, 0.49, 0), Vector3.ZERO, _pot)
	folk._pole(0.07, 0.045, 0.3, tin, Vector3(0.33, 0.26, 0), Vector3(0, 0, -0.9), _pot)
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.20
	hoop.outer_radius = 0.235
	hoop.rings = 14
	hoop.ring_segments = 6
	folk._thing(hoop, Color("3b3330"), Vector3(0, 0.42, 0), Vector3(PI * 0.5, 0, 0), _pot)


func give_kettle() -> void:
	gloves = true
	await folk.play("qy_kettle_home")
	if not GameState.has_item(GLOVES):
		GameState.add_item(GLOVES)
	(town.get("climb") as QuayClimb).gloves = true
	town.call("say", "Mrs Keel's climbing gloves. Pip climbs half as fast again.")
	keep()


# --- What stands about ---------------------------------------------------------------------------------------------------------------------

func _build_graveyard() -> void:
	var kit: PlankHouses = town.get("_houses")
	var p := ground.pin("p6")
	for b: Array in [["skiff", "grey", Vector2(-6.5, 5.5), 0.5, 0.35], ["skiff", "ox", Vector2(-8.0, 0.5), 1.9, -0.3], ["houseboat", "tar", Vector2(0.5, 9.5), 0.15, 0.16], ["skiff", "slate", Vector2(6.5, 6.5), -0.8, 0.5]]:
		var at: Vector2 = p + (b[2] as Vector2)
		var boat := kit.stand(b[0], b[1], Vector3(at.x, ground.height(at) + 0.15, at.y), b[3])
		boat.rotation.z = b[4]
	for i in 6:
		var n := licker(1.15 if i != 5 else 1.6)
		var a := TAU * i / 6.0
		var at := p + Vector2(cos(a), sin(a)) * 2.5
		n.position = Vector3(at.x, ground.stand(at), at.y)
		n.rotation.y = atan2(-cos(a), -sin(a)) + (PI if i % 2 == 0 else 0.3)
		n.set_meta("y", n.position.y)
		add_child(n)
		_stand.append(n)
	var stilts: Array = town.get("stilts")
	for h in stilts.size():
		var half: Vector2 = stilts[h]["half"]
		for s: float in [1.0, -1.0]:
			var n := licker(1.45)
			add_child(n)
			_suckers.append({"house": h, "on": stilts[h]["node"], "node": n, "foot": Vector3(s * half.x * 0.95, 0, s * half.y * 0.95), "out": Vector3(0, 0, s), "t": h * 1.7 + s, "gone": false})
	_thanks = _bag(Color("d8b46a"))
	var door := (town.get("bell") as QuayBell).at + Vector3(-5.6, 0, 1.6)
	_thanks.position = Vector3(door.x, ground.stand(Vector2(door.x, door.z)), door.z)
	add_child(_thanks)


func _bag(colour: Color) -> Node3D:
	var b := Node3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.25
	ball.height = 0.42
	ball.radial_segments = 12
	ball.rings = 6
	folk._thing(ball, colour, Vector3(0, 0.2, 0), Vector3.ZERO, b)
	folk._pole(0.07, 0.15, 0.16, colour, Vector3(0, 0.45, 0), Vector3.ZERO, b)
	folk._pole(0.085, 0.085, 0.04, Color("c8553d"), Vector3(0, 0.39, 0), Vector3.ZERO, b)
	return b


func _bags_about() -> void:
	for l in LOOT:
		if l[0] in found:
			continue
		var b := _bag(Color("6fae9a"))
		var at: Vector2 = l[1]
		b.position = Vector3(at.x, (town.get("bell") as QuayBell).at.y + float(l[2]) if float(l[2]) > 0.0 else ground.stand(at), at.y)
		add_child(b)
		_bags[l[0]] = b


func _pick_up(id: String) -> void:
	for l in LOOT:
		if l[0] == id:
			found.append(id)
			(_bags[id] as Node3D).queue_free()
			_bags.erase(id)
			town.call("_pop")
			folk.paid(l[3])
			keep()


# --- On the way up -------------------------------------------------------------------------------------------------------------------------

func _topped(face: int) -> void:
	if face == 3 and not folk.heard.has("qy_top") and rung == 0 and not folk.quick:
		await _scene("qy_top")


const FELL: Array[String] = ["Firefly: It's all right. There's a ledge. There was a ledge.", "Firefly: I watched.", "Firefly: Let one go as you get to it. Trust me.", "Licked off a tower. There's no nice way to say it."]

func _fell() -> void:
	town.call("say", FELL[_last_loss % FELL.size()])
	_last_loss += 1


func on_the_ledge() -> void:
	var dusk := TownDusk.found(town)
	if dusk != null and dusk.look == "night":
		await folk.play("qy_ledge_morning")
	else:
		await folk.play("qy_ledge" if not folk.heard.has("qy_ledge") else "qy_ledge_again")


# --- Checking it ---------------------------------------------------------------------------------------------------------------------------

func check(ok: Callable) -> void:
	var pip: TownWalker = town.get("pip")
	var missing: Array[String] = []
	for id: String in ["qy_arrive", "qy_top", "qy_hesper", "qy_hesper_ring2", "qy_hesper_ring3", "qy_sea_gone", "qy_house_1", "qy_house_2", "qy_house_3", "qy_all_up", "qy_tide_beat", "qy_stand", "qy_stand_2", "qy_rope", "qy_nobody",
			"qy_step", "qy_kettle", "qy_kettle_home", "qy_ledge", "qy_ledge_again", "qy_ledge_morning", "qy_bells", "qy_bells_tune", "qy_bells_cross", "qy_sign_tower", "qy_sign_wharf", "qy_door_1", "qy_passing_2"]:
		if not folk.has(id):
			missing.append(id)
	ok.call(missing.is_empty(), "every scene has its lines %s" % [missing])
	ok.call(targets()[0]["id"] == "peel", "it starts by sending him to Mr Peel")
	await folk.talk(folk.who("peel"))
	ok.call(folk.said[-1] == "qy_peel" and targets()[0]["id"] == "net", "who sends him up the net")
	for id: String in ["plumb", "plumb_lady", "keel"]:
		await folk.talk(folk.who(id))
	ok.call(targets().any(func(t: Dictionary) -> bool: return t["id"] == "kettle"), "Mrs Keel wants her kettle")
	town.call("set_tide", "low", true)
	ok.call(ground.tide == "high", "the sea stays in until he rings")
	rang()
	await get_tree().physics_frame
	ok.call(rung == 1 and tide() == "low" and folk.heard.has("qy_hesper") and not folk.who("frogs").has("gone") and folk.who("frog_3").has("gone"), "the first ring: Hesper's out, the sea's going, three frogs")
	town.call("set_tide", "low", true)
	await get_tree().physics_frame
	_process(0.0)
	ok.call(targets().size() == houses() + 1, "a mark on each house in the basin: %d" % targets().size())
	ok.call(not folk.stale("qy_plumb_rung") and not folk.tags_at(Vector3.ZERO).has("high"), "at low water Mr Plumb can see his house's legs, and nobody says the sea's close")
	_left = 0.01
	_process(0.1)
	ok.call(tide() == "high" and next_step().contains("Ring"), "out of time, the sea comes back and he has to ring again")
	town.call("set_tide", "high", true)
	ok.call(folk.stale("qy_plumb_rung") and folk.tags_at(Vector3.ZERO).has("high"), "with the sea in, he can't")
	rang()
	town.call("set_tide", "low", true)
	await get_tree().physics_frame
	for h in houses():
		for i in _suckers.size():
			if _suckers[i]["house"] == h:
				var p := (_suckers[i]["node"] as Node3D).global_position
				var out := (_suckers[i]["on"] as Node3D).global_basis * (_suckers[i]["out"] as Vector3)
				pip.put(Vector3(p.x + out.x * 1.2, 1.0, p.z + out.z * 1.2))
				for k in 30:
					pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
				ok.call(near(pip.position) == "licker" and pip.position.y < 0.3, "he can stand by licker %d and knock it off: '%s' at %s" % [i, near(pip.position), pip.position])
				if i % 2 == 0:
					use("licker")
				else:
					farted(pip.position)
	ok.call(freed.size() == houses() and targets().any(func(t: Dictionary) -> bool: return t["id"] == "stand"), "all %d houses up, and the rest have run" % freed.size())
	ok.call(ground.tide == "low" and folk.stale("qy_plumb_rung"), "nor with nothing left on them")
	var mast := Vector3(MAST.x, ground.height(MAST), MAST.y)
	pip.put(mast + Vector3(0, 0.4, 1.5))
	var t := 0
	while t < 700 and pip.position.y < mast.y + MAST_TALL - 0.1:
		town.call("step", Vector2(0, -1), 1.0 / 60.0)
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		t += 1
	ok.call(near(pip.position) == "kettle", "up the mast in %.1f s, and there's the kettle: '%s' %s" % [t / 60.0, near(pip.position), pip.position - mast])
	await use("kettle")
	await folk.talk(folk.who("keel"))
	ok.call(gloves and GameState.has_item(GLOVES) and (town.get("climb") as QuayClimb).gloves, "Mrs Keel has her kettle, and he has her gloves")
	var p6 := ground.pin("p6")
	ok.call(ground.can_walk(p6) and ground.can_walk(p6 + Vector2(3, 0)) and ground.can_walk(p6 - Vector2(3, 0)), "there's room to fight in the boat graveyard")
	await _last_stand()
	ok.call(done and next_step().contains("left something") and (town.get("bell") as QuayBell).rope_hung and folk.said.has("qy_nobody"), "the street stands up, and nobody says thank you")
	var had := GameState.pebbles
	await use("thanks")
	ok.call(GameState.pebbles == had + PAYS and next_step() == "" and targets().is_empty(), "nobody left him %d pebbles" % PAYS)
	for id: String in ["peel", "plumb", "plumb_lady", "hesper", "keel", "frogs"]:
		for i in 3:
			await folk.talk(folk.who(id))
		ok.call(folk.heard.has("qy_%s_after" % id), "%s has something to say about it" % id)
	for i in [0, 1, 2, 0]:
		bells.strike(i)
	ok.call(bells.answered == 1, "four notes of the tune, and a house sings them back")


func acts() -> Array[String]:
	var out: Array[String] = ["peel", "plumb", "plumb_lady", "hesper", "keel", "frogs", "ring", "lickers", "one", "late", "kettle", "graveyard", "thanks"]
	out.append_array(helping.acts())
	return out


func act(what: String) -> void:
	var pip: TownWalker = town.get("pip")
	match what:
		"hobday", "sneeze", "pugh", "little_bat", "pole":
			await helping.act(what)
		"ring":
			if rang():
				town.call("set_tide", "low", true)
		"late":   # he has dawdled, and the sea is back
			if _left > 0.0:
				_left = 0.01
				_process(0.1)
		"lickers", "one":
			for i in _suckers.size():
				if _suckers[i]["gone"] or ground.tide != "low":
					continue
				var on := (_suckers[i]["on"] as Node3D).global_basis * (_suckers[i]["out"] as Vector3)
				var p := (_suckers[i]["node"] as Node3D).global_position
				pip.put(Vector3(p.x + on.x * 1.2, 1.0, p.z + on.z * 1.2))
				if near(pip.position) == "licker":
					use("licker")
				if what == "one":
					break
		"kettle":
			if ground.tide == "low" and not kettle:
				pip.put(_pot.global_position)
				await use("kettle")
		"graveyard":
			if freed.size() >= houses() and not done:
				await _last_stand()
		"thanks":
			pip.put(_thanks.position)
			if near(pip.position) == "thanks":
				await use("thanks")
		_:
			if not folk.who(what).is_empty() and not folk.who(what).has("gone"):
				await folk.talk(folk.who(what))
