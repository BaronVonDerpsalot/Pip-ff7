class_name QuayFolk
extends TownFolk
## Who is on Bell Tower Quay (docs/plans/quay-story.md): where each one stands and what they say when. What Pip does about the bell, the lickers and the
## kettle is QuayQuest's.

const LINES := "res://lines/quay.txt"
const STREET := "res://lines/quay_street.txt"
const DOORS := "res://lines/quay_doors.txt"
const PASSING := "res://lines/quay_passing.txt"
const STRAIGHT := "quay_straight"        ## the flag for "the houses have stood up"
const STRANGERS := 22
const WORKERS := 7
const PEEL := {"creature": "mole_bright", "height": 1.0, "outfit": "cap"}
const PLUMB := {"creature": "goat_bright", "height": 1.25, "hue": 0.03}
const PLUMB_LADY := {"creature": "goat_lady_bright", "height": 1.2}
const HESPER := {"creature": "hesper_bright", "height": 1.05}
const KEEL := {"creature": "keel_bright", "height": 1.15}
const FROGS: Array[String] = ["frog_gent_bright", "frog_lady_bright", "frog_slim_gent_bright", "frog_child_bright", "frog_slim_lady_bright", "frog_grandpa_bright", "frog_granny_bright"]
const SHEETS: Array[Color] = [Color("efe8d6"), Color("dfe6ea"), Color("f0dcd6"), Color("efe8d6"), Color("e6d9ec"), Color("c9544a"), Color("dfe6ea")]   ## Brian's is a tablecloth
const FROG_AT: Array[Vector2] = [Vector2(147.2, 98.4), Vector2(145.6, 100.4), Vector2(147.0, 102.6), Vector2(143.9, 98.2), Vector2(143.6, 102.4), Vector2(145.0, 96.3), Vector2(142.0, 100.2)]
const PERCH := Vector3(1.55, 20.07, -1.65)   ## Hesper's corner of the belfry, in metres from the tower's foot

var quest: QuayQuest                     ## set by the town
var settled := false


func _init(for_town: Node3D) -> void:
	super(for_town)
	lines = LINES
	_sets = StreetTalk.read(STREET)


func _ready() -> void:
	super()
	if bool(town.get("gently")):
		await fetch([PEEL, PLUMB, PLUMB_LADY, HESPER, KEEL, QuayHelping.HOBDAY, QuayHelping.PUGH, QuayHelping.BAT])
	for part: Callable in [_by_the_tower, _on_the_wharf, _in_trouble, _sheets]:
		await part.call()
		await town.call("_breath")
	work = TownWork.new(self)
	add_child(work)
	work.look_about()
	await town.call("_breath")
	await town.call("_apart", work.look_further)
	var at_work: int = await town.call("_apart", work.hire.bind(WORKERS))
	await town.call("_apart", add.bind(STRANGERS - at_work))
	if bool(town.get("gently")):
		while waiting():
			(_due.pop_front() as Callable).call()
			await town.call("_breath")
	_models.clear()
	settled = true


# --- Who stands where --------------------------------------------------------------------------------------------------------------------

func _foot() -> Vector3:
	return (town.get("bell") as QuayBell).at


func _by_the_tower() -> void:
	var at := Vector2(_foot().x, _foot().z)
	person("peel", PEEL, [_stop(at + Vector2(-6.6, 3.4), at + Vector2(-14, 4.5), STAND)])
	await town.call("_breath")
	var n := person("hesper", HESPER, [{"at": _foot() + PERCH, "turn": -2.3, "clip": STAND, "secs": 1.0}])
	n["over"] = 1.0
	n["gone"] = true
	_board("RING FOR\nTHE SEA", _on(at + Vector2(-3.4, 7.6)), -0.15, 1.5)
	to_read.append({"at": _on(at + Vector2(-3.4, 7.9)) + Vector3.UP * 0.2, "talk": "qy_sign_tower"})


func _on_the_wharf() -> void:
	person("plumb", PLUMB, [_stop(Vector2(238.2, 160.2), Vector2(244, 172), STAND)])
	await town.call("_breath")
	person("plumb_lady", PLUMB_LADY, [_stop(Vector2(241.0, 161.3), Vector2(244, 172), "talk_hip")])
	await town.call("_breath")
	var hers := _at_door(ground.pin("keel"))
	person("keel", KEEL, [_stop(hers[0], hers[1], STAND)])
	_board("THE STRAIGHTEST STREET IN TIDESEND", _on(Vector2(246.5, 168.5)), 0.1, 2.1)
	to_read.append({"at": _on(Vector2(246.5, 169.0)) + Vector3.UP * 0.2, "talk": "qy_sign_wharf"})


## The three who need help (QuayHelping, which puts each of them where they really are).
func _in_trouble() -> void:
	person("hobday", QuayHelping.HOBDAY, [_stop(QuayHelping.HOUSE, QuayHelping.HOUSE + Vector2(0, -5))])
	await town.call("_breath")
	person("pugh", QuayHelping.PUGH, [_stop(QuayHelping.SHIP, QuayHelping.SHIP + Vector2(1, 1), "cheer")])
	await town.call("_breath")
	person("little_bat", QuayHelping.BAT, [_stop(QuayHelping.POLE, QuayHelping.POLE + Vector2(0, 5))])


## A step out from the door of a house of its own on the map, and what is straight ahead of it.
func _at_door(building: Vector2, out := 2.6, along := 1.5) -> Array[Vector2]:
	var best := {}
	for d: Dictionary in (town.get("_houses") as PlankHouses).doors:
		var at := Vector2(d["at"].x, d["at"].z)
		if best.is_empty() or at.distance_to(building) < Vector2(best["at"].x, best["at"].z).distance_to(building):
			best = d
	var door := Vector2(best["at"].x, best["at"].z)
	var way: Vector2 = best["out"]
	var p := door + way * out + way.orthogonal() * along
	return [p, p + way * 5.0]


## Frogs who believe in him, in what they had to hand. Three of them at first, and one more each time he rings.
func _sheets() -> void:
	for i in FROGS.size():
		var who_ := {"creature": FROGS[i], "height": 0.8 if FROGS[i].contains("child") else 1.0, "named": i == 0}
		var n := person("frogs" if i == 0 else "frog_%d" % i, who_, [_stop(FROG_AT[i], Vector2(_foot().x, _foot().z), STAND)])
		n["gone"] = true
		n.erase("story") if i > 0 else null
		_sheet(n["body"], SHEETS[i], float(who_["height"]))
		await town.call("_breath")


## A bedsheet with its head through the middle: folds all the way round, longer at the back.
func _sheet(body: Node3D, colour: Color, tall: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(row: int, k: int) -> Vector3:
		var t := row / 5.0
		var a := TAU * k / 28.0
		var fold := 1.0 + 0.13 * t * sin(a * 7.0)
		var r := lerpf(0.13, 0.40, pow(t, 0.55)) * fold
		return Vector3(sin(a) * r, 0.60 - 0.50 * t - 0.05 * t * (1.0 - cos(a)) * 0.5, cos(a) * r * 0.9) * tall
	for row in 5:
		for k in 28:
			for v: Vector3 in [at.call(row, k), at.call(row, k + 1), at.call(row + 1, k + 1), at.call(row, k), at.call(row + 1, k + 1), at.call(row + 1, k)]:
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var paint := _shade(colour).duplicate() as ShaderMaterial
	mi.material_override = paint
	mi.visibility_range_end = 60.0 * Quality.reach()
	body.add_child(mi)


func show_frogs(many: int) -> void:
	for i in FROGS.size():
		var n := who("frogs" if i == 0 else "frog_%d" % i)
		if i < many:
			n.erase("gone")
		else:
			n["gone"] = true


func show_hesper(on: bool) -> void:
	var n := who("hesper")
	if on:
		n.erase("gone")
	else:
		n["gone"] = true


# --- What they say ------------------------------------------------------------------------------------------------------------------------

func _talk(n: Dictionary) -> void:
	var id: String = n["id"]
	if id.begins_with("frog"):
		id = "frogs"
	if id == "keel" and quest.kettle and not quest.gloves:
		pass   # her kettle first
	elif await quest.helping.talk(id):
		return
	if id == "peel" and quest.rung > 0 and not quest.done and not heard.has("qy_peel_rung") and not heard.has("qy_peel"):
		await play("qy_peel_rung")
		return
	if id == "keel" and quest.kettle and not quest.gloves:
		if not heard.has("qy_keel"):
			await play("qy_keel")
		await quest.give_kettle()
		return
	await play(_next("qy_" + id))


func _next(as_who: String) -> String:
	if as_who == "qy_keel":
		return next_talk(as_who, "qy_keel_after" if quest.gloves else "")
	if quest.done:
		if as_who == "qy_peel" and heard.has("qy_peel_after"):
			return "qy_peel_after_1" if int(_turns.get("after", 0)) % 2 == 0 and not _count_up() else "qy_peel_after"
		return next_talk(as_who, as_who + "_after")
	if quest.rung > 0 and as_who != "qy_hesper" and as_who != "qy_frogs":
		if as_who == "qy_peel" and heard.has("qy_peel_rung"):
			return "qy_peel_rung_again"
		return next_talk(as_who, as_who + "_rung")
	return next_talk(as_who)


func _count_up() -> bool:
	_turns["after"] = int(_turns.get("after", 0)) + 1
	return false


## Small talk about a slope that isn't there any more.
func stale(id: String) -> bool:
	if quest == null or (quest.rung == 0 and not quest.done):
		return false
	if id == "qy_plumb_rung":   # he's looking at what's on his legs, so the sea is out and they're still there
		return ground.tide != "low" or quest.freed.has(0)
	if id in ["qy_peel_1", "qy_peel_2", "qy_peel_3", "qy_plumb_2"]:
		return true
	return quest.done and id in ["qy_plumb_1", "qy_plumb_lady_1", "qy_plumb_lady_2", "qy_hesper_ring2"]


func _takes_it_their_own_way(n: Dictionary) -> bool:
	return quest.helping.wants_a_fart(n)


func _farted_on(_n: Dictionary) -> void:
	await quest.helping.sneeze()


func street_talk() -> String:
	return "qy_passing_"


func door_talk() -> String:
	return "qy_door_"


func tags_at(_at: Vector3) -> Array[String]:
	return ["after" if quest != null and quest.done else "before", ground.tide]


func file_of(id: String) -> String:
	return DOORS if id.begins_with("qy_door_") else PASSING if id.begins_with("qy_passing_") else super(id)


func street_stands() -> void:
	GameState.set_flag(STRAIGHT, quest.done)
	for n in folk:
		n.erase("saying")
