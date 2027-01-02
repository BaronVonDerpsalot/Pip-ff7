class_name RoadPeople
extends Node3D
## The odd person met half way along a road between two districts, where there was nobody for 280 m (THE-493, docs/recipes/wild-country.md): what they
## stand in, what they call out as Pip comes up, and a few talks that go round. Nobody here wants anything of him. Their words are lines/road_people.txt.

const LINES := "res://lines/road_people.txt"
const TALK := 2.8            ## metres at which Talk is for them
const CALLS := 13.0          ## and at which they call out to him, once until he has gone away again
const SEEN := 95.0
const TURNS := 3.0           ## how fast they turn to him, radians a second
## `road`: which one, by its name in world_ground.json. `part`: how far along it, 0 to 1. `out`: metres from its middle, + on the right going along it.
## `up`: how high their feet are. `talks`: wild_<id>_1 and on; the first is only heard once.
const WHO: Array[Dictionary] = [
	{"id": "middle", "road": "Quay road", "part": 0.5, "out": 4.3, "up": 0.0, "talks": 3, "calls": "Mind the middle!",
		"who": {"creature": "badger_gent_bright", "height": 1.15, "outfit": "cap"}},
	{"id": "boat", "road": "Market road", "part": 0.5, "out": 5.6, "up": 0.32, "talks": 3, "calls": "Ahoy!",
		"who": {"creature": "toad_gent_bright", "height": 1.0, "outfit": "straw"}}]

var host: Node3D             ## the wilds
var people: Array[Dictionary] = []   ## {id, body, at, calls, label, called}
var talking := false


static func attach(to: Node3D) -> RoadPeople:
	var f := RoadPeople.new()
	f.name = "RoadPeople"
	f.host = to
	to.add_child(f)
	return f


## Where somebody is: {at: beside the road, mid: on it, along: the way it goes}.
static func spot(ground: WildGround, w: Dictionary) -> Dictionary:
	var line := PackedVector2Array()
	for r: Dictionary in WildGround.roads():
		if r["name"] == w["road"]:
			for p: Array in r["line"]:
				line.append(Vector2(p[0], p[1]) - ground.origin)
	var long := 0.0
	for i in range(1, line.size()):
		long += line[i].distance_to(line[i - 1])
	var left := long * float(w["part"])
	for i in range(1, line.size()):
		var step := line[i].distance_to(line[i - 1])
		if left <= step:
			var along := (line[i] - line[i - 1]).normalized()
			var mid := line[i - 1] + along * left
			return {"at": mid - along.orthogonal() * float(w["out"]), "mid": mid, "along": along}
		left -= step
	return {}


## What grows out here keeps off them (Wilds._keep_clear).
static func clear_of(ground: WildGround) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for w in WHO:
		var at: Vector2 = spot(ground, w)["at"]
		out.append(Vector3(at.x, at.y, 6.0))
	return out


func _ready() -> void:
	var ground: WildGround = host.get("ground")
	for w in WHO:
		var s := spot(ground, w)
		var at: Vector2 = s["at"]
		var mid: Vector2 = s["mid"]
		var along: Vector2 = s["along"]
		var body := TownFolk.body_for(w["who"])
		body.scale = Vector3.ONE * TownCrowd.SCALE
		body.position = Vector3(at.x, ground.stand(at) + float(w["up"]), at.y)
		body.rotation.y = atan2(mid.x - at.x, mid.y - at.y)
		add_child(body)
		TownFolk.dress(body, w["who"])
		TownEffects.edge(body)
		body.set_process(false)
		body._process(0.5)
		var label := Label3D.new()
		label.text = w["calls"]
		label.font_size = 40
		label.pixel_size = 0.0056
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.outline_size = 12
		label.outline_modulate = Color("2a1a10")
		label.modulate = Color("fff6d8")
		label.add_to_group(&"speech")
		label.visible = false
		label.position = body.position + Vector3.UP * 2.1
		add_child(label)
		people.append({"id": w["id"], "body": body, "at": body.position, "turn": body.rotation.y, "label": label, "up": 0.0, "called": false, "talks": w["talks"]})
		match w["id"]:
			"middle": _middle(ground, mid, along, at)
			"boat": _boat(ground, at, along)
		if w["id"] != "boat":   # the boat's own hull keeps him off
			_solid(body.position, 0.4)


## A chalk line across the road, and a notice.
func _middle(ground: WildGround, mid: Vector2, along: Vector2, at: Vector2) -> void:
	var across := along.orthogonal()
	for i in 12:   # a dash to each half metre, so that it lies along the ground
		var p := mid + across * ((i - 5.5) * 0.5)
		var dash := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.44, 0.03, 0.2)
		dash.mesh = b
		dash.material_override = BeachThings.shade(Color("f7f1de"))
		dash.position = Vector3(p.x, ground.stand(p) + 0.02, p.y)
		dash.rotation.y = -across.angle()
		dash.visibility_range_end = 70.0
		add_child(dash)
	var post := at + along * 2.0
	var facing := (mid - at).normalized() - along * 0.9   # turned a little to whoever comes from The Divide
	_notice("THE MIDDLE", Vector3(post.x, ground.stand(post), post.y), atan2(facing.x, facing.y))
	_solid(Vector3(post.x, ground.stand(post), post.y), 0.5)


func _boat(ground: WildGround, at: Vector2, along: Vector2) -> void:
	var houses: PlankHouses = host.get("_houses")
	var foot := Vector3(at.x, ground.stand(at) - 0.12, at.y)
	var boat := houses.stand("skiff", "teal", foot, atan2(along.x, along.y), 1.25)
	boat.reparent(self)
	for d: float in [-1.3, 0.0, 1.3]:
		_solid(foot + Vector3(along.x, 0, along.y) * d, 0.85)


func _solid(at: Vector3, r: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = TownWalker.EDGE   # only he feels it: the camera isn't shoved
	var shape := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = 2.4
	shape.shape = c
	body.add_child(shape)
	body.position = at + Vector3.UP * 1.0
	add_child(body)


func _notice(words: String, at: Vector3, turn: float) -> void:
	var s := Node3D.new()
	s.position = at
	s.rotation.y = turn
	add_child(s)
	for part: Array in [[Vector3(0.09, 1.5, 0.09), Vector3(-0.5, 0.75, 0), Color("7d6248")], [Vector3(0.09, 1.5, 0.09), Vector3(0.5, 0.75, 0), Color("7d6248")], [Vector3(1.5, 0.6, 0.07), Vector3(0, 1.45, 0.05), Color("efe2bd")]]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = part[0]
		mi.mesh = b
		mi.position = part[1]
		mi.material_override = BeachThings.shade(part[2])
		mi.visibility_range_end = SEEN
		s.add_child(mi)
	var l := Label3D.new()
	l.text = words
	l.font_size = 52
	l.pixel_size = 0.0036
	l.outline_size = 0
	l.modulate = Color("4a2c22")
	l.position = Vector3(0, 1.45, 0.095)
	l.visibility_range_end = 45.0
	UIStyle.paint_sign(l, "notice")
	s.add_child(l)


func _process(delta: float) -> void:
	var pip: Node3D = host.get("pip")
	var asleep := bool(host.get("asleep"))
	for p in people:
		var label: Label3D = p["label"]
		if asleep or pip == null:
			label.visible = false
			continue
		var body: KitCreature = p["body"]
		var to := pip.position - (p["at"] as Vector3)
		var far := Vector2(to.x, to.z).length()
		body.visible = far < SEEN
		if far > SEEN * 0.6:
			continue
		body._process(delta)
		var want := atan2(to.x, to.z) if far < CALLS else float(p["turn"])
		body.rotation.y = rotate_toward(body.rotation.y, body.rotation.y + angle_difference(body.rotation.y, want), TURNS * delta)
		if far < CALLS and not p["called"]:
			p["called"] = true
			p["up"] = 3.5
		elif far > CALLS * 2.0:
			p["called"] = false
		p["up"] = float(p["up"]) - delta
		label.visible = float(p["up"]) > 0.0 and not talking


## Whoever he is beside, or "".
func near(at: Vector3) -> String:
	for p in people:
		var to := at - (p["at"] as Vector3)
		if Vector2(to.x, to.z).length() < TALK:
			return p["id"]
	return ""


## The next of somebody's talks: the first once, and the rest in turn for ever after.
static func next_talk(id: String, many: int) -> String:
	var had := int(GameState.get_flag("wild_met_" + id, 0))
	GameState.set_flag("wild_met_" + id, had + 1)
	return "wild_%s_%d" % [id, 1 if had == 0 else 2 + (had - 1) % (many - 1)]


func talk(id: String) -> void:
	if talking or id == "":
		return
	talking = true
	var p: Dictionary = people.filter(func(q: Dictionary) -> bool: return q["id"] == id)[0]
	var pip: TownWalker = host.get("pip")
	var to := (p["at"] as Vector3) - pip.position
	pip.look.rotation.y = atan2(to.x, to.z)
	host.set("_gait", "pip_idle")
	PipLoops.play(host.get("_anim"), "pip_idle")
	(host.get("_anim") as AnimationPlayer).speed_scale = 1.0
	host.set("still_for", 0.2)
	var box := DialogueBox.open(get_tree(), next_talk(id, p["talks"]), false, LINES)
	while is_instance_valid(box) and box.is_inside_tree():
		host.set("still_for", 0.2)   # longer than the press that shuts the box, or it would start the next
		await get_tree().physics_frame
		if not is_inside_tree():
			return
	talking = false
