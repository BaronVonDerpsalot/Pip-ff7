class_name TownGuide
extends Node3D
## Where to go in a town of Tidesend (29 Dec review): a gold mark over whoever or whatever the quest wants next, the same mark on the minimap and map, a
## dotted trail to it along the streets, a small gold arrow ahead of Pip while that mark is out of the picture, and, for something he has to find, Firefly's glow running hotter and colder: the
## mark only gets him close. It also names the story's people on the map, so they can be found. The town says what is wanted (`quest.targets()`, the same
## steps as its strip); how-to: docs/recipes/divide-quest.md.

const NEAR_ENOUGH := 16.0     ## metres: from here the mark for a hidden thing goes, and Firefly takes over
const ON_IT := 2.0            ## where she is at her hottest
const ROUGH := 8.0            ## how far off the thing itself a hidden thing's mark stands
const ARROW_AHEAD := 2.4
const ARROW_LIFT := 0.3
const KINDS := {"give": 0, "step": 1, "item": 2, "talk": 3, "trouble": 4}
const RANGE_SIDE := 32.0      ## metres: how far off the marks of quests he isn't following show
const LOOK_ALONG := 7.0       ## the arrow points this far along the trail
const OFF_TRAIL := 5.0        ## he has left it: find him another
const BLOCK := 8.0            ## metres of town looked over for rails at once
const WORK_MS := 0.8          ## a frame, on knowing the ways
## Who the map names: the story's people, wherever they are just now.
const PEOPLE := {"tad": "Tad", "archduke": "The Archduke", "duchess": "The Duchess", "tolliver": "Mr Tolliver", "nettle": "Nettle",
		"dilly": "Dilly", "posy": "Posy", "biff": "Biff", "tuck": "Mrs Tuck", "cuthbert": "Cuthbert", "wilf": "Wilf", "enid": "Enid"}

var town: Node3D
var folk: DivideFolk
var quest: DivideQuest
var markers: Array[Dictionary] = []   ## for the map: {pos (Vector2), kind, quest, target, text, district}
var people: Array[Dictionary] = []    ## for the map: {pos (Vector2), name}
var heat := -1.0                      ## how close the hidden thing is, 0 to 1; under 0 when he isn't hunting

var trail := PackedVector2Array()     ## for the map: the way to go, from Pip

var _paths: TownPaths
var _ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, TownWalker.RAILS | TownWalker.EDGE)
var _box := PhysicsShapeQueryParameters3D.new()
var _railed := {}                     ## block of the town -> has it any rails?
var _trail_to := Vector3.INF
var _trail_made := -1
var _marks: Array[MeshInstance3D] = []
var _arrow: MeshInstance3D
var _goal := Vector3.INF
var _tick := 0.0
var _shown: Array[Dictionary] = []


func _init(for_town: Node3D, with_folk: DivideFolk, with_quest: DivideQuest) -> void:
	town = for_town
	folk = with_folk
	quest = with_quest
	name = "TownGuide"
	_paths = TownPaths.new(town.get("ground"))
	_paths.barred = barred
	var block := BoxShape3D.new()
	block.size = Vector3(BLOCK + 3.0, 40.0, BLOCK + 3.0)
	_box.shape = block
	_box.collision_mask = _ray.collision_mask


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
	_arrow = MeshInstance3D.new()
	_arrow.mesh = QuestGuide._arrow_mesh()
	var am := StandardMaterial3D.new()
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.vertex_color_use_as_albedo = true
	am.vertex_color_is_srgb = true
	am.cull_mode = BaseMaterial3D.CULL_DISABLED
	_arrow.material_override = am
	_arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arrow.visible = false
	add_child(_arrow)


func _exit_tree() -> void:
	if QuestNudge.here == _now:
		QuestNudge.here = Callable()


# --- Which quest, and what it wants ---------------------------------------------------------------------------------------------------

## The one he picked on the Quests page, if it is one of this town's; else the main one until that is done; else the first he took on. "" for none.
func following() -> String:
	var picked := QuestNudge.chosen()
	if picked != "" and QuestLog.quest(picked)["town"] == DivideQuest.KEY:
		return picked
	if not quest.done or quest.tad.evening():
		return DivideQuest.GATE
	var here := QuestLog.active_in(DivideQuest.KEY)
	return "" if here.is_empty() else here[-1]


func what_to_do(id: String) -> String:
	return quest.next_step() if id == DivideQuest.GATE else String(QuestLog.current_step(id).get("text", ""))


## For the strip under the map: {text, where, others}.
func lines() -> Dictionary:
	var id := following()
	var where := words()
	if where == "" and _goal != Vector3.INF:
		var pip: Vector3 = (town.get("pip") as Node3D).position
		var far := 0.0
		for i in trail.size() - 1:
			far += trail[i].distance_to(trail[i + 1])
		if trail.is_empty():
			far = Vector2(_goal.x - pip.x, _goal.z - pip.z).length()
		far = roundf(far / 5.0) * 5.0
		where = "here" if far < 10.0 else "%d m" % int(far)
	var others: Array[String] = []
	for other in QuestLog.active_in(DivideQuest.KEY):
		if other != id and others.size() < QuestStrip.MORE:
			others.append(String(QuestLog.quest(other)["title"]))
	return {"text": what_to_do(id) if id != "" else "", "where": where, "others": others}


## The Quests page and Firefly ask what now: the same answer as the strip.
func _now() -> Dictionary:
	var id := following()
	if id == "" or what_to_do(id) == "":
		return {"log": "Have a look round. There's always somebody.", "firefly": "Have a look round, Pip. There's always somebody.", "quest": ""}
	return {"log": what_to_do(id), "firefly": what_to_do(id), "quest": id}


## A hidden thing's mark: near it but not on it, the same place every time.
static func rough(at: Vector3, id: String) -> Vector3:
	return at + Vector3(ROUGH, 0, 0).rotated(Vector3.UP, float(hash(id) % 628) / 100.0)


## What the strip adds while he hunts.
func words() -> String:
	if heat < 0.0:
		return ""
	return "Firefly glows " + ("cold" if heat < 0.3 else "warm" if heat < 0.6 else "hot" if heat < 0.85 else "white hot!")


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
			if d < NEAR_ENOUGH:
				if shown["main"]:
					heat = maxf(heat, clampf((NEAR_ENOUGH - d) / (NEAR_ENOUGH - ON_IT), 0.0, 1.0))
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
		var text := "Tad's garage" if q == "" else "" if told.has(q) else what_to_do(q)
		told[q] = true
		markers.append({"pos": Vector2(at.x, at.z), "kind": t["kind"], "quest": q, "target": t["id"], "text": text, "district": "divide"})
	_find_trail(pip)
	people = []
	for person: String in PEOPLE:
		var n := folk.who(person)
		if n.is_empty() or n.has("gone"):
			continue
		var p: Vector3 = (n["body"] as Node3D).position
		people.append({"pos": Vector2(p.x, p.z), "name": PEOPLE[person]})


## A handrail or a fence between two spots, as wide as he is and at the height of his middle. The plan the trail is made from has none of them.
## Most of a town has none either, so each block of it is asked once whether it is worth looking.
func barred(a: Vector3, b: Vector3) -> bool:
	var space := (town as Node3D).get_world_3d().direct_space_state
	var at := (town as Node3D).global_transform
	var block := Vector3i(floori(a.x / BLOCK), floori(a.z / BLOCK), int((town.get("ground") as TownGround).freed))
	if not _railed.has(block):
		_box.transform = at * Transform3D(Basis.IDENTITY, Vector3((block.x + 0.5) * BLOCK, 10.0, (block.y + 0.5) * BLOCK))
		_railed[block] = not space.intersect_shape(_box, 1).is_empty()
	if not _railed[block]:
		return false
	var side := Vector3(a.z - b.z, 0, b.x - a.x).normalized() * TownWalker.WIDE
	for s: float in [-1.0, 1.0]:
		_ray.from = at * (a + Vector3.UP * 0.75 + side * s)
		_ray.to = at * (b + Vector3.UP * 0.75 + side * s)
		if not space.intersect_ray(_ray).is_empty():
			return true
	return false


## The way to the goal, from where he is now. It is only looked for again when he has left it, or it leads to the wrong place.
func _find_trail(pip: Vector3) -> void:
	if _goal == Vector3.INF:
		trail = PackedVector2Array()
		_trail_to = Vector3.INF
		return
	var here := Vector2(pip.x, pip.z)
	if _trail_to.distance_to(_goal) < 3.0 and _trail_made == _paths.made and not trail.is_empty():
		var near := 0
		var off := INF
		for i in mini(trail.size() - 1, 12):
			var d := Geometry2D.get_closest_point_to_segment(here, trail[i], trail[i + 1]).distance_to(here)
			if d <= off:
				off = d
				near = i
		if off < OFF_TRAIL:
			trail = trail.slice(near)   # what is behind him goes
			trail[0] = here
			return
	elif _trail_to.distance_to(_goal) < 3.0 and _trail_made == _paths.made:
		return   # there was none, and there still isn't
	trail = _paths.route(pip, _goal)
	if not trail.is_empty():
		trail[0] = here
	_trail_to = _goal
	_trail_made = _paths.made


func _process(delta: float) -> void:
	if bool(town.get("asleep")):
		if QuestNudge.here == _now:
			QuestNudge.here = Callable()
	else:
		QuestNudge.here = _now
		_paths.work(WORK_MS)
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.25
		refresh()
	var hide := _busy()
	var cam := town.get("cam") as Camera3D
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
	_place_arrow(cam, hide)


## Cold and blue and slow far off, red and quick on top of it.
func _glow(hide: bool) -> void:
	var f := folk.firefly
	f.heat = -1.0 if hide else heat
	if f.heat >= 0.0:
		f.glow = lerpf(FireflyFollower.GLOW_REST * 0.7, FireflyFollower.GLOW_FLARE, heat)
	elif not hide:
		f.glow = FireflyFollower.GLOW_REST


func _place_arrow(cam: Camera3D, hide: bool) -> void:
	_arrow.visible = false
	var pip := town.get("pip") as Node3D
	if hide or cam == null or _goal == Vector3.INF:
		return
	var to := Vector2(_goal.x - pip.position.x, _goal.z - pip.position.z)
	if to.length() < 5.0 or (to.length() < 40.0 and cam.is_position_in_frustum(town.to_global(_goal + Vector3.UP * 2.0))):
		return
	var left := LOOK_ALONG
	for i in trail.size() - 1:   # round the houses, not through them
		var long := trail[i].distance_to(trail[i + 1])
		if long >= left or i == trail.size() - 2:
			to = trail[i].lerp(trail[i + 1], minf(left / maxf(long, 0.01), 1.0)) - Vector2(pip.position.x, pip.position.z)
			break
		left -= long
	if to.length() < 0.5:
		return
	var dir := to.normalized()
	_arrow.rotation.y = lerp_angle(_arrow.rotation.y, atan2(dir.x, dir.y), minf(1.0, get_process_delta_time() * 6.0))
	var ahead := Vector2(sin(_arrow.rotation.y), cos(_arrow.rotation.y)) * (ARROW_AHEAD + 0.12 * sin(Time.get_ticks_msec() * 0.004))
	_arrow.position = Vector3(pip.position.x + ahead.x, pip.position.y + ARROW_LIFT, pip.position.z + ahead.y)
	_arrow.visible = true


# --- Checking it --------------------------------------------------------------------------------------------------------------------------

## The trail at every tide, to places a player has to go, and which quest is followed. `ok`: (good, what).
func check(ok: Callable) -> void:
	var ground: TownGround = town.get("ground")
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
			_paths.work(WORK_MS)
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
