extends "res://scripts/towns/plain_district.gd"
## A district of Tidesend that is dressed and has no story yet (THE-486, docs/recipes/district-looks.md): its own buildings, its own colours, things to look at and a
## night of its own. The only people are the ones in trouble (`_helping`, THE-495): the rest come with its story, and its script then takes over from this one.
## A district is a small script that extends this (reach.gd): what it is made of, where its things stand, and what is worth seeing there.
##   godot --headless --fixed-fps 60 --path . res://scenes/grey/reach.tscn -- --check       as a plain one's, and =helping

## How much night there is at each of TownDusk.LOOKS.
const GLOOM := {"morning": 0.0, "day": 0.0, "golden": 0.12, "dusk": 0.55, "night": 1.0}

var night := 0.0                     ## 0 by day to 1 at night: what every light here goes by
var lights: TownLights               ## its lamps, and the glow round them
var shows: Array[Node3D] = []        ## what is worth seeing: each has tick(delta)
var folk: HelpingFolk                ## whoever is in trouble here,
var quest: HelpingQuest              ## and what he does about it
var guide: TownGuide
var _lamps_at: Array[Dictionary] = []
var _lamp_spots: Array[Dictionary] = []
var _posts := StaticBody3D.new()     ## what is thin and can be walked into


func _dressed() -> bool:
	return true


func _house_folder() -> String:
	return "res://assets/houses/%s/" % map


## Things that stand about: [model, skin, where, turned, how big, how wide a thing to walk into (0 for none), more: {"y": its height, "up": over the ground, "feet" and "foot": `_feet`}].
func _things() -> Array[Array]:
	return []


## Where no tree, bush or washing may go: x, z and a radius.
func _keep_clear() -> Array[Vector3]:
	return []


## The people in trouble here: a HelpingQuest. Null for none.
func _helping() -> HelpingQuest:
	return null


## Where they and their things stand: x, z and a radius, as `_keep_clear`.
func _helping_spots() -> Array[Vector3]:
	return []


func _dressing_rules() -> Dictionary:
	var keep := _keep_clear()
	keep.append_array(_helping_spots())
	for t in _things():
		keep.append(Vector3(t[2].x, t[2].y, maxf(float(t[5]), 0.6) + 0.6))
	return {"keep": keep, "swamp": false, "woods": 0.4}


## The colours of its ground, by tidesend_ground.gdshader's own names: lane_deep, lane_pale, grass_deep, grass_pale, grass_dry, mud and the rest.
## The country round it takes them from the same place.
func _earth_colours() -> Dictionary:
	return WildCountry.EARTH.get(_map_id(), {})


func _dress_land(mi: MeshInstance3D) -> void:
	super(mi)
	var own := _earth_colours()
	for part: String in own:
		_paint_ground.set_shader_parameter(part, own[part])


func _hill_stop() -> float:
	return INF


## What its decks, bridges and rails are laid in: the kit's own four woods (PlankWays) to strips of this district's picture.
func _woods() -> Dictionary:
	return {}


## Its things are plots, so that the plan of the ground goes round them.
func _town() -> TownGround:
	var g := super()
	for t in _things():
		if float(t[5]) > 0.0:
			_go_round(g, t[2], t[5], t[3])
		for foot in _feet(t):
			_go_round(g, foot, t[6].get("foot", 1.0))
	_plan_lamps(g)
	return g


## Where a thing that stands over a road comes down either side of it: {"feet": how far from its middle, "foot": how thick}.
func _feet(t: Array) -> Array[Vector2]:
	var far: float = t[6].get("feet", 0.0) * float(t[4]) if t.size() > 6 else 0.0
	var side := Vector2(cos(t[3]), -sin(t[3])) * far
	return [t[2] + side, t[2] - side] if far > 0.0 else []


## Who works out a way through the town goes round it, and it has no box: its walls are `_post`'s.
func _go_round(g: TownGround, at: Vector2, r: float, turn := 0.0) -> void:
	g._add_house(at, r * 1.8, r * 1.8, turn, 0.0, "")
	g.houses[-1]["climb"] = true
	g.houses[-1]["block"] = true


func _stand_houses() -> PlankHouses:
	var kit := PlankHouses.new(ground, _house_folder(), {"tide_mark": TIDE_MARK, "blocks": 0, "lamps": false, "boats": false})
	var rows := kit.rows.duplicate()
	var woods := _woods()
	for wood: String in woods:
		rows[wood] = kit.rows[woods[wood]]
	_boards = PlankWays.new(ground, rows)
	_boards.gaps = _rail_gaps()
	dressing = TownDressing.new(ground, kit, _dressing_rules())
	_strew(kit)
	return kit


func _raise() -> void:
	await super()
	lights = TownLights.new(self)
	await _breath()
	_stand_things()
	await _breath()
	_stand_lamps()
	await _breath()
	await _shows()
	await _breath()
	lights.lit(_lamps_at)
	add_child(lights)
	await _settle_in()


func _settle_in() -> void:
	var helping := _helping()
	if helping == null:
		return
	await _breath()
	firefly.queue_free()   # his folk bring her
	firefly = null
	var people := HelpingFolk.new(self, helping)
	folk = people
	helping.folk = people
	add_child(people)
	while not people.settled:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	quest = helping
	people.played.connect(func(_id: String) -> void: quest.keep())
	add_child(helping)
	await _breath()
	guide = TownGuide.new(self, people, helping)
	add_child(guide)


## Puts up what this district has to show (`_show`), and its lamps (`_lamp`).
func _shows() -> void:
	pass


func _show(what: Node3D) -> void:
	shows.append(what)
	if what.get_parent() == null:
		add_child(what)


## Something to show that takes long to work out, made on another thread while the district is built gently. It may touch nothing in the scene until it is in it.
func _made_apart(make: Callable) -> Node3D:
	return await _apart(make)


## A light that comes on at dusk: where, its colour, how big its glow, and when (0 with the first of them, 1 with the last). `floor_`: what it shines on, INF for none. `core` 0: no bulb to be seen, only what it lights.
func _lamp(at: Vector3, colour := Color(1.0, 0.72, 0.32), big := 2.6, order := 0.5, floor_ := INF, core := 1.0) -> void:
	_lamps_at.append({"core": core, "at": at, "colour": colour, "big": big, "order": order, "floor": floor_})


## A round thing he can't walk through.
func _post(at: Vector3, r: float) -> void:
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	(shape.shape as CylinderShape3D).radius = r
	(shape.shape as CylinderShape3D).height = 4.0
	shape.position = at + Vector3.UP
	_posts.add_child(shape)


## Lamps down its streets, each [way, model, skin, metres apart, more]. more: `light` (where its light is, in the lamp's own metres), `colour`, `big` (as in
## `_lamp`), `tall` (times its size), `both` (sides at once; else turn about), `turned` (so that its front is to the road), `wet` (they may stand where the tide comes).
func _lamp_rows() -> Array[Array]:
	return []


## Where there is room for them. Worked out with the ground, so that whoever plans a way through goes round them.
func _plan_lamps(g: TownGround) -> void:
	for row in _lamp_rows():
		var more: Dictionary = row[4] if row.size() > 4 else {}
		var w := g.way(row[0])
		var line: PackedVector2Array = w["line"]
		var long: float = w["at"][-1]
		var s: float = float(row[3]) * 0.5
		var side := 1.0
		while s < long:
			var k := 1
			while k < line.size() - 1 and float(w["at"][k]) < s:
				k += 1
			var t := inverse_lerp(w["at"][k - 1], w["at"][k], s)
			var out := (line[k] - line[k - 1]).normalized().orthogonal()
			for turn: float in ([side, -side] if more.get("both", false) else [side]):
				var p := line[k - 1].lerp(line[k], t) + out * turn * (float(w["w"]) * 0.5 + 0.7)
				var crowded := g.ways.any(func(o: Dictionary) -> bool: return o["id"] != row[0] and g.deck(o, p, 0.9) > -INF)
				if crowded or g.space_at(p) >= 0 or g.house_at(p, 0.45) >= 0 or (g.water_at(p) > -0.6 and not more.get("wet", false)):
					continue
				_lamp_spots.append({"row": row, "more": more, "at": p, "face": atan2(-out.x * turn, -out.y * turn) + float(more.get("turned", 0.0)), "order": 0.15 + 0.8 * s / long})
				_go_round(g, p, 0.25)
			side = -side
			s += row[3]


func _stand_lamps() -> void:
	for l in _lamp_spots:
		var more: Dictionary = l["more"]
		var at := Vector3(l["at"].x, ground.height(l["at"]), l["at"].y)
		var tall: float = more.get("tall", 1.0)
		_houses.stand(l["row"][1], l["row"][2], at, l["face"], tall)
		_post(at, 0.22)
		_lamp(at + Basis(Vector3.UP, l["face"]) * ((more.get("light", Vector3(0, 3, 0)) as Vector3) * tall), more.get("colour", Color(1.0, 0.72, 0.32)), more.get("big", 2.6), l["order"], at.y)


func _stand_things() -> void:
	_posts.name = "Things"
	for t in _things():
		var at: Vector2 = t[2]
		var more: Dictionary = t[6] if t.size() > 6 else {}
		var y: float = more.get("y", maxf(ground.stand(at), ground.height(at)) if not more.has("wet") else ground.level)
		var node := _houses.stand(t[0], t[1], Vector3(at.x, y + float(more.get("up", 0.0)), at.y), t[3], t[4])
		if float(t[5]) > 0.0:
			_post(Vector3(at.x, y, at.y), t[5])
		for foot in _feet(t):
			_post(Vector3(foot.x, ground.height(foot), foot.y), more.get("foot", 1.0))
		_stood(node, t)
	add_child(_posts)


## Called for each of `_things` as it is stood, for one that has a light in it or moves.
func _stood(_node: Node3D, _thing: Array) -> void:
	pass


# --- Its people, and what Talk does ------------------------------------------------------------------------------------------------------

func _people() -> TownFolk:
	return folk


func _near() -> String:
	if quest == null:
		return super()
	if quest.near(pip.position) != "":
		return "quest"
	if not folk.near(pip.position, true).is_empty():
		return "folk"
	return "" if quest.busy or quest.holds_the_tide() else super()


func _offer(near: String) -> String:
	if near == "quest":
		return quest.offer(quest.near(pip.position))
	return {"folk": "talk", "": ""}[near] if near in ["folk", ""] else super(near)


func _use() -> void:
	match _near():
		"quest": quest.use(quest.near(pip.position))
		"folk": folk.talk(folk.near(pip.position, true))
		"": pass
		_: super()


func _hint_words() -> String:
	if quest == null or _near() not in ["quest", "folk", ""]:
		return super()
	var what := _offer(_near())
	return _called() + ("    ·    Talk: " + what if what != "" else "") + "    ·    Fart"


func at_ease() -> bool:
	return super() and (quest == null or not folk.talking and not folk._farting and not quest.busy)


func step(dir: Vector2, delta: float) -> void:
	super(folk.round_them(dir, pip.position) if folk != null else dir, delta)


func _physics_process(delta: float) -> void:
	if quest == null or held:
		super(delta)
		return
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
		if is_inside_tree() and not folk.talking:
			quest.farted()
	else:
		quest.watch(delta)


func wake(from: Dictionary) -> void:
	super(from)
	if folk != null:
		folk.firefly.visible = true
		folk.firefly.jump_to(pip.look.global_position + Vector3(0.7, 1.6, 0.4))


func fall_asleep() -> void:
	if quest != null:
		quest.keep()
		folk.firefly.visible = false
	super()


func _check(only := "") -> void:
	if quest != null and (only == "" or only.split(",").has("helping")):
		await _settle()
		folk.quick = true
		folk.hurry()
		await quest.check(_ok)
	await super(only)


func _process(delta: float) -> void:
	super(delta)
	if quest != null:
		folk.tick(delta, cam, pip.position)
		if folk.talking:
			_hint.text = ""
	var dusk := TownDusk.found(self)
	night = move_toward(night, GLOOM[dusk.look if dusk != null else "day"], delta * 0.14)
	if lights != null and not asleep:
		lights.tick(night)
		for s in shows:
			s.call("tick", delta)


## At once, for a picture or a check.
func hour_is(to: String) -> void:
	TownDusk.of(self).turn(to)
	night = GLOOM[to]
