class_name TownGuide
extends Node3D
## Where to go in a town of Tidesend (29 Dec review): a gold mark over whoever or whatever the quest wants next, the same mark on the minimap and map, a
## dotted trail to it (TownTrail, which also has the small gold arrow ahead of Pip), and, for something he has to find, Firefly's glow running hotter and colder from
## HOT_FROM metres off: the mark only gets him close. It also names the story's people on the map, so they can be found. The town says what is wanted (`quest.targets()`, the same
## steps as its strip); how-to: docs/recipes/divide-quest.md.

const NEAR_ENOUGH := 16.0     ## metres: from here the mark for a hidden thing goes, and Firefly takes over
const ON_IT := 2.0            ## where she is at her hottest
const HOT_FROM := 45.0        ## and how far off she starts to warm at all
const TREND := 2.0            ## metres nearer or further before the strip says so
## What she reads at, from the least heat of each.
const WARMTH: Array[Array] = [[0.0, "cold"], [0.15, "chilly"], [0.3, "warm"], [0.5, "warmer"], [0.7, "hot"], [0.88, "white hot!"]]
const ROUGH := 8.0            ## how far off the thing itself a hidden thing's mark stands
const KINDS := {"give": 0, "step": 1, "item": 2, "talk": 3, "trouble": 4}
const RANGE_SIDE := 32.0      ## metres: how far off the marks of quests he isn't following show
var town: Node3D
var folk: TownFolk
var quest: TownQuest
var markers: Array[Dictionary] = []   ## for the map: {pos (Vector2), kind, quest, target, text, district}
var people: Array[Dictionary] = []    ## for the map: {pos (Vector2), name}
var heat := -1.0                      ## how close the hidden thing is, 0 to 1; under 0 when he isn't hunting

var _marks: Array[MeshInstance3D] = []
var _goal := Vector3.INF
var _hunted := -1.0                   ## metres to the hidden thing when the trend was last read
var _trend := ""
var _tick := 0.0
var _shown: Array[Dictionary] = []


func _init(for_town: Node3D, with_folk: TownFolk, with_quest: TownQuest) -> void:
	town = for_town
	folk = with_folk
	quest = with_quest
	name = "TownGuide"


## The trail and arrow, which the district's map made (TownMapHud). Null in a district with no map.
func way() -> TownTrail:
	return town.get("way") as TownTrail


func _ready() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/quest_mark.gdshader")
	mat.render_priority = Look3DAtmosphere.OVERLAY_PRIORITY
	var quad := QuadMesh.new()
	for i in 6:
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 3.0
		mi.visible = false
		add_child(mi)
		_marks.append(mi)


func _exit_tree() -> void:
	if QuestNudge.here == _now:
		QuestNudge.here = Callable()


# --- Which quest, and what it wants ---------------------------------------------------------------------------------------------------

## The one he picked on the Quests page, if it is one of this town's; else the main one until that is done; else the first he took on. "" for none.
func following() -> String:
	var picked := QuestNudge.chosen()
	if picked != "" and QuestLog.quest(picked)["town"] == quest.town_id():
		return picked
	if not quest.done or quest.goes_on():
		return quest.main_id()
	var here := QuestLog.active_in(quest.town_id())
	return "" if here.is_empty() else here[-1]


func what_to_do(id: String) -> String:
	return quest.next_step() if id == quest.main_id() else String(QuestLog.current_step(id).get("text", ""))


## For the strip under the map: {text, where, others}.
func lines() -> Dictionary:
	var id := following()
	var where := words()
	var trail_ := way()
	if where == "" and _goal != Vector3.INF and trail_ != null:
		where = trail_.how_far(_goal)
	var others: Array[String] = []
	for other in QuestLog.active_in(quest.town_id()):
		if other != id and others.size() < QuestStrip.MORE:
			others.append(String(QuestLog.quest(other)["title"]))
	var text := what_to_do(id) if id != "" else ""
	return {"text": text, "where": where, "others": others}   # with nothing to do here, TownTrail says where next


## The Quests page and Firefly ask what now: the same answer as the strip.
func _now() -> Dictionary:
	var id := following()
	if id == "" or what_to_do(id) == "":
		var next := "" if Release.first_play() else TidesendDays.next_place(quest.town_id())
		if next != "":
			return {"log": "Have a look at %s. It's on the map." % next, "firefly": "Let's have a look at %s, Pip." % next, "quest": ""}
		return {"log": "Have a look round. There's always somebody.", "firefly": "Have a look round, Pip. There's always somebody.", "quest": ""}
	return {"log": what_to_do(id), "firefly": what_to_do(id), "quest": id}


## A hidden thing's mark: near it but not on it, the same place every time.
static func rough(at: Vector3, id: String) -> Vector3:
	return at + Vector3(ROUGH, 0, 0).rotated(Vector3.UP, float(hash(id) % 628) / 100.0)


## What the strip adds while he hunts.
func words() -> String:
	if heat < 0.0:
		return ""
	var said := ""
	for step: Array in WARMTH:
		if heat >= float(step[0]):
			said = step[1]
	return "Firefly glows " + said + _trend


func _busy() -> bool:
	return folk.talking or folk.away or bool(town.get("held")) or bool(town.get("asleep"))


## Looks again at what is wanted and where everybody is.
func refresh() -> void:
	var pip: Vector3 = (town.get("pip") as Node3D).position
	_shown = []
	markers = []
	heat = -1.0
	_goal = Vector3.INF
	var best := INF
	var hunted := INF
	var id := following()
	var wanted := quest.targets()
	for t in folk.trouble.marks(pip):
		if not wanted.any(func(w: Dictionary) -> bool: return w["id"] == t["id"]):
			wanted.append(t)
	for t: Dictionary in wanted:
		var at: Vector3 = t["at"]
		var d := pip.distance_to(at)
		var shown := t.duplicate()
		shown["main"] = id != "" and t["quest"] == id
		if t.get("hunt", false):
			if shown["main"] and d < HOT_FROM:
				heat = maxf(heat, pow(clampf((HOT_FROM - d) / (HOT_FROM - ON_IT), 0.0, 1.0), 1.4))   # the last few metres change her most
				hunted = minf(hunted, d)
			if d < NEAR_ENOUGH:
				continue
			shown["at"] = rough(at, t["id"])
			d = pip.distance_to(shown["at"])
		shown["far"] = d
		_shown.append(shown)
		if d < best and shown["main"]:
			best = d
			_goal = shown["at"]
	_shown.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["main"] and not b["main"])
	var told := {}
	for t in _shown:
		var at: Vector3 = t["at"]
		var q: String = t["quest"]
		if t["kind"] == "trouble" and not QuestLog.is_active(q):
			continue   # he hasn't asked: the map doesn't know
		var text := quest.place_words(t["id"]) if q == "" else "" if told.has(q) else what_to_do(q)
		told[q] = true
		markers.append({"pos": Vector2(at.x, at.z), "kind": t["kind"], "quest": q, "target": t["id"], "text": text, "district": quest.town_id()})
	_read_trend(hunted)
	if way() != null:
		way().quest_goal = _goal
		way().idle = (id == "" or what_to_do(id) == "") and QuestLog.active_in(quest.town_id()).is_empty()
	folk.wanted.assign(_shown.map(func(t: Dictionary) -> String: return t["id"]))
	people = []
	var names := quest.people()
	for person: String in names:
		var n := folk.who(person)
		if n.is_empty() or n.has("gone"):
			continue
		var p: Vector3 = (n["body"] as Node3D).position
		people.append({"pos": Vector2(p.x, p.z), "name": names[person]})


## Is he getting nearer the hidden thing or further off? It holds its answer until he has moved enough to tell.
func _read_trend(d: float) -> void:
	if d == INF:
		_hunted = -1.0
		_trend = ""
		return
	if _hunted < 0.0:
		_hunted = d
	elif absf(d - _hunted) >= TREND:
		_trend = ", getting warmer" if d < _hunted else ", going cold"
		_hunted = d


func _process(delta: float) -> void:
	if bool(town.get("asleep")):
		if QuestNudge.here == _now:
			QuestNudge.here = Callable()
	else:
		QuestNudge.here = _now
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.25
		refresh()
	var hide := _busy()
	for i in _marks.size():
		var mi := _marks[i]
		mi.visible = not hide and i < _shown.size() and (_shown[i]["main"] or float(_shown[i]["far"]) < RANGE_SIDE)
		if not mi.visible:
			continue
		var t := _shown[i]
		var at: Vector3 = t["at"]
		mi.position = at + Vector3.UP * float(t.get("lift", 2.3))
		mi.set_instance_shader_parameter("kind", KINDS[t["kind"]])
		mi.set_instance_shader_parameter("world_size", 1.25 if t["main"] else 0.85)
		mi.set_instance_shader_parameter("strength", 1.0)
	_glow(hide)


## Small, blue and slow far off; big, red and quick on top of it (Firefly3D does the colour and the beat).
func _glow(hide: bool) -> void:
	var f := folk.firefly
	f.heat = -1.0 if hide else heat
	if f.heat >= 0.0:
		f.glow = lerpf(FireflyFollower.GLOW_REST * 0.5, FireflyFollower.GLOW_FLARE, heat)
	elif not hide:
		f.glow = FireflyFollower.GLOW_REST


# --- Checking it --------------------------------------------------------------------------------------------------------------------------

## The trail at every tide, to places a player has to go, and which quest is followed. `ok`: (good, what).
func check(ok: Callable) -> void:
	var ground: TownGround = town.get("ground")
	var _paths := way().paths
	var from := Vector3(30, TownGround.LAND, 222)
	var spots := {"the winch house": Vector3(108.6, 1.45, 197.1), "Tolliver": folk.who("tolliver")["pos"], "Nettle": folk.who("nettle")["pos"], "the Duchess": folk.who("duchess")["pos"], "Cuthbert": folk.who("cuthbert")["pos"]}
	for tide: String in ["mid", "low", "high"]:
		town.call("set_tide", tide, true)
		var took := 0
		var frames := 0
		var made := _paths.made
		_paths._key = []
		while _paths.made == made and frames < 20000:
			var t := Time.get_ticks_usec()
			_paths.work(TownTrail.WORK_MS)
			took += Time.get_ticks_usec() - t
			frames += 1
		var lost := PackedStringArray()
		var long := PackedStringArray()
		for where: String in spots:
			var t := Time.get_ticks_usec()
			var way := _paths.route(from, spots[where])
			var wet := 0
			for i in way.size() - 1:
				var p := way[i].lerp(way[i + 1], 0.5)
				if way[i].distance_to(way[i + 1]) < 6.0 and not ground.can_walk(p):
					wet += 1
			if way.is_empty() or wet > 3:
				lost.append("%s (%d wet)" % [where, wet])
			long.append("%s %.1f ms" % [where, (Time.get_ticks_usec() - t) / 1000.0])
		ok.call(lost.is_empty(), "%s tide: a trail to everybody. %s Known after %d frames, %d ms. %s" % [tide, ", ".join(lost), frames, took / 1000, ", ".join(long)])
	quest.done = false
	ok.call(following() == DivideQuest.GATE, "the main quest is followed until he picks another")
	QuestLog.start("divide_washing")
	QuestNudge.choose("divide_washing")
	refresh()
	ok.call(following() == "divide_washing" and lines()["others"].size() >= 0 and _goal.distance_to(folk.who("nettle")["body"].position) < 1.0, "and then that one, trail and all: %s" % lines())
	QuestNudge.choose("divide_washing")
