class_name HelpingQuest
extends TownQuest
## People in trouble in a district with no story yet (THE-495, docs/recipes/in-trouble.md). A district's own script extends this (reach_helping.gd) and says who is there,
## what Pip does about it and what is kept. They are side quests and nothing else: no story may read what they keep.
##   godot --headless --fixed-fps 60 --path . res://scenes/grey/reach.tscn -- --check=helping

const POKES := "res://assets/audio/pokes/%s.ogg"

var town: Node3D
var folk: HelpingFolk
var ground: TownGround
var busy := false                        ## a scene of its own is on
var _t := 0.0


func _init(for_town: Node3D) -> void:
	town = for_town
	ground = town.get("ground")
	name = "HelpingQuest"
	done = true   # there is no main quest to be in the middle of


# --- What a district says -----------------------------------------------------------------------------------------------------------------

## Who is there: id -> [who (as `TownFolk.person` takes it), where, what they look at, clip].
func cast() -> Dictionary:
	return {}


## Builds what stands about, and adds everybody to `folk.trouble`.
func set_up() -> void:
	pass


## Everything as it is kept.
func show_all() -> void:
	pass


func talk(_id: String) -> void:
	pass


## Is a fart near this one what they need?
func wants_a_fart(_id: String) -> bool:
	return false


func fart_did_it(_id: String) -> void:
	pass


## He farted, and nobody wanted it.
func farted() -> void:
	pass


## Things to use, besides people: {id, at, say (what the button does), far}. Only the ones that can be used now.
func things() -> Array[Dictionary]:
	return []


func use(_id: String) -> void:
	pass


## Every frame he is free to walk.
func watch(_delta: float) -> void:
	pass


## Is the sea to stay where it is?
func holds_the_tide() -> bool:
	return false


func check_all(_ok: Callable) -> void:
	pass


# --- The rest is the same everywhere --------------------------------------------------------------------------------------------------------

func _ready() -> void:
	recall()
	set_up()
	show_all()


func town_id() -> String:
	return String(town.call("_map_id"))


func _kept() -> Array:
	return (get_script() as Script).get_script_constant_map()["KEPT"]


func recall() -> void:
	var raw: Dictionary = GameState.towns.get(town_id(), {})
	if raw.is_empty() or bool(town.get("_auto")):
		return
	for k: String in _kept():
		if raw.has(k):
			set(k, type_convert(raw[k], typeof(get(k))))
	for id: String in raw.get("heard", {}):
		folk.heard[id] = int(raw["heard"][id])


func keep() -> void:
	if (folk.quick and not folk.remembers) or bool(town.get("_auto")):
		return
	var all := {"heard": folk.heard.duplicate()}
	for k: String in _kept():
		all[k] = get(k)
	GameState.towns[town_id()] = all
	QuestLog.refresh()


func near(at: Vector3) -> String:
	if busy:
		return ""
	for t in things():
		if at.distance_to(t["at"]) < float(t.get("far", 1.9)):
			return t["id"]
	return ""


func offer(id: String) -> String:
	for t in things():
		if t["id"] == id:
			return t["say"]
	return ""


func heard(id: String) -> bool:
	return folk.heard.has(id)


func pip() -> TownWalker:
	return town.get("pip")


func on(at: Vector2) -> Vector3:
	return folk._on(at)


func body(id: String) -> KitCreature:
	return folk.who(id)["body"]


## Stands somebody somewhere for good.
func put(id: String, at: Vector3, turn: float) -> void:
	var n := folk.who(id)
	(n["body"] as Node3D).position = at
	(n["body"] as Node3D).rotation = Vector3(0, turn, 0)
	n["pos"] = at
	n["turn"] = turn
	(n["stops"] as Array)[0]["at"] = at
	n["path"] = PackedVector3Array([at])


func does(id: String, clip: String) -> void:
	var n := folk.who(id)
	if n["clip"] != clip:
		n["clip"] = clip
		n["on"] = ""


func give(item: String) -> void:
	if not GameState.has_item(item):
		GameState.add_item(item)
		PipWear.put_on(item)


func sound(file: String, at: Vector3, loud := 0.0, pitch := 1.0) -> void:
	var sounds: PlaceSounds = town.get("sounds")
	if sounds != null and not folk.quick:
		sounds.call_out(POKES % file, at, loud, pitch)


## Pip stands at `at` and looks at `to`, and the camera at `eye` looks at `look`, both from `to`.
func frame(at: Vector2, to: Vector3, eye: Vector3, look: Vector3) -> void:
	if folk.quick:
		return
	pip().put(on(at))
	folk._turn_pip(to)
	folk.view = [to + eye, to + look]


## A scene that no talk began. `end_scene` after it.
func begin_scene() -> void:
	busy = true
	folk.talking = true
	folk.hush()


func end_scene() -> void:
	folk.view = []
	folk.firefly_at = Vector3.INF
	folk.talking = false
	busy = false
	keep()


func wait(secs: float) -> void:
	if not folk.quick:
		await get_tree().create_timer(secs).timeout


## Reaches somebody's two hands to two places, in their own metres for one a metre tall. Returns the two, to be moved.
func hold(id: String, left: Vector3, right: Vector3) -> Array[Node3D]:
	var b := body(id)
	var out: Array[Node3D] = []
	if b._skeleton == null:
		return out
	var holds := KitHoldArms.new()
	for at: Vector3 in [left, right]:
		var spot := Node3D.new()
		spot.position = at * b.height
		b.add_child(spot)
		out.append(spot)
	holds.left_target = out[0]
	holds.right_target = out[1]
	b._skeleton.add_child(holds)
	return out


## A solid thing he can't walk through.
func solid(at: Vector3, dims: Vector3, turn := 0.0) -> CollisionShape3D:
	var b := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = dims
	b.add_child(shape)
	b.position = at + Vector3.UP * dims.y * 0.5
	b.rotation.y = turn
	add_child(b)
	return shape


func targets() -> Array[Dictionary]:
	return []


func act(what: String) -> void:
	if what == "fart":
		for n in folk.folk:
			if wants_a_fart(n["id"]):
				pip().put(n["pos"])
				await fart_did_it(n["id"])
				return
		farted()
	elif not folk.who(what).is_empty():
		if not folk.who(what).has("gone"):
			await folk.talk(folk.who(what))
	else:
		for t in things():
			if t["id"] == what:
				pip().put(t["at"])
				await use(what)
				return


# --- Checking it ------------------------------------------------------------------------------------------------------------------------------

## Him stood at `p`, the camera on him, and whoever he could talk to there.
func by(p: Vector2) -> String:
	town.call("put_pip", p)
	var cam: Camera3D = town.get("cam")
	cam.position = Vector3(p.x, pip().position.y + 5.0, p.y + 5.0)
	for i in 20:
		pip().walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
	for i in 4:
		await get_tree().process_frame
	return folk.near(pip().position, true).get("id", "")


func check(ok: Callable) -> void:
	await check_all(ok)
	if not is_inside_tree():
		return
	var missing: Array[String] = []
	for id: String in folk.ids_in(folk.lines):
		if not folk.heard.has(id) and not id.ends_with("_shouts"):
			missing.append(id)
	ok.call(missing.is_empty(), "everything they have to say was said, but for %s" % [missing])
	ok.call(targets().is_empty() and folk.trouble.people.all(func(p: Dictionary) -> bool: return p["helped"].call()), "and nobody is in trouble any more")
	for id: String in cast():
		var n := folk.who(id)
		var at: Vector3 = n["pos"]
		ok.call(n.has("gone") or ground.house_at(Vector2(at.x, at.z), 0.1) < 0, "%s stands clear of the houses" % id)


## Talks to somebody he has helped till they have nothing new to say.
func small_talk(id: String) -> void:
	for i in 4:
		await folk.talk(folk.who(id))
