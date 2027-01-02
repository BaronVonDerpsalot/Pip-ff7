class_name TownWork
extends Node3D
## Jobs for a town's strangers (THE-435; docs/recipes/town-folk.md, "Jobs"). It looks round the town for things that want doing (front doors,
## lamps, crates, nets, flower boats, the water's edge), stands somebody at each with a tool, and has one or two carry crates to and fro.
## Nothing is placed by hand, so any district gets it from `TownFolk.set_to_work`. The tools and their movements are Wickwater's (NpcJobs):
## this stands in as their host. Workers are still strangers: he can stop them, hello them or fart at them, and the tool goes down meanwhile.

const ARMS := 28.0          ## metres: nearer than this the hands and the tool move
const SEEN := 34.0          ## and nearer than this (times the graphics reach) the tool is drawn
const APART := 7.0          ## between one job and the next
const HAUL := Vector2(5.0, 16.0)   ## how far a crate is worth carrying
const WAIT := 3.0           ## what a carrier takes to get their breath back
## Which models want what done to them, and how far from the middle of it to stand.
const THINGS := {"lamp_post": ["polish", 0.6], "crate": ["count", 1.0], "barrel": ["count", 1.0], "net_rack": ["mend", 1.35],
		"crab_pot": ["mend", 0.95], "flower_boat": ["water", 1.6]}
## Who goes where when there aren't enough of them for everything: round and round this list.
const ORDER: Array[String] = ["haul", "sweep", "fish", "polish", "mend", "count", "water", "sweep", "fish"]

var folk: TownFolk
var hands: Array[Dictionary] = []   ## {n, s, kind, at, turn, ...}
var _spots := {}                    ## kind -> [{at, look}]
var _mats := {}
var _inked := {}


func _init(crowd: TownFolk) -> void:
	folk = crowd
	name = "TownWork"


## Sets `many` of them to work and says how many found some. Their bodies are made with the rest of the crowd's.
func hire(many: int) -> int:
	if _spots.is_empty():
		_find()
	var taken: Array[Vector2] = []
	var i := 0
	var dry := 0
	while hands.size() < many and dry < ORDER.size():
		var kind := ORDER[i % ORDER.size()]
		i += 1
		var spot := _next(kind, taken)
		if spot.is_empty():
			dry += 1
			continue
		dry = 0
		var at: Vector2 = spot["at"]
		var look: Vector2 = spot["look"] - at
		var job := {"kind": kind, "at": at, "turn": atan2(look.x, look.y)}
		if kind == "haul":
			job.merge({"there": spot["there"], "path": spot["path"], "stage": "lift", "t": folk._rng.randf() * WAIT, "from": 0})
		taken.append(at)
		_take_on(job)
	return hands.size()


func _take_on(job: Dictionary) -> void:
	var at: Vector2 = job["at"]
	var here := Vector2i(at.floor())
	folk._stood[here] = (folk._stood.get(here, []) as Array) + [at]   # strangers who stand about keep clear
	hands.append(job)
	folk._make(PackedVector3Array([Vector3(at.x, folk.ground.stand(at, -INF), at.y)]), job["turn"], TownFolk.STAND, 0.0)
	var made := folk._due.pop_back() as Callable
	folk._due.append(func() -> void:
		folk.hiring = true
		made.call()
		folk.hiring = false
		var n := folk.folk[-1]
		var body: Node3D = n["body"]
		n["job"] = job["kind"]
		job["n"] = n
		job["s"] = {"node": body, "scale": body.scale, "inside": false,
				"job": {"kind": job["kind"], "t": folk._rng.randf() * 11.0, "water": 0.0}})


# --- What wants doing --------------------------------------------------------------------------------------------------------------

func _find() -> void:
	look_about()
	look_further()


## First what stands there, and then `look_further`, which touches nothing in the scene and may run on another thread.
func look_about() -> void:
	_spots = {}
	for kind: String in ORDER:
		_spots[kind] = []
	var houses := folk.town.get("_houses") as PlankHouses
	for d: Dictionary in houses.doors:
		var sill: Vector3 = d["at"]
		var out: Vector2 = d["out"]
		var door := Vector2(sill.x, sill.z)
		if absf(sill.y - folk.ground.stand(door + out, -INF)) > 0.6:
			continue
		for side: float in [1.0, -1.0]:
			var along := out.orthogonal() * side
			var p := door + out * 1.5 + along * 1.0
			if _fits(p):
				_spots["sweep"].append({"at": p, "look": p + along + out * 0.3})
				break
	for node in houses.get_children():
		var model := String(node.get_meta("model", ""))
		if not THINGS.has(model):
			continue
		var c := Vector2((node as Node3D).position.x, (node as Node3D).position.z)
		var start := folk._rng.randf() * TAU
		for k in 8:
			var p := c + Vector2.from_angle(start + TAU * k / 8.0) * float(THINGS[model][1])
			if absf(folk.ground.stand(p, -INF) - (node as Node3D).position.y) < 0.4 and _fits(p):
				_spots[THINGS[model][0]].append({"at": p, "look": c})
				break


func look_further() -> void:
	_find_water()
	_find_hauls()
	for kind: String in _spots:
		_shuffle(_spots[kind])


## Dry ground with water a rod's length off.
func _find_water() -> void:
	var size := folk.ground.size
	for tries in 6000:
		var p := Vector2(folk._rng.randf() * size.x, folk._rng.randf() * size.y)
		if folk.ground.water_at(p) > -0.2 or folk.ground.water_at(p) < -1.6 or not _fits(p):
			continue
		for k in 8:
			var way := Vector2.from_angle(TAU * k / 8.0)
			if folk.ground.water_at(p + way * 2.2) > 0.6 and folk.ground.house_at(p + way * 2.2, 0.3) < 0:
				_spots["fish"].append({"at": p, "look": p + way * 3.0})
				break


func _find_hauls() -> void:
	var piles: Array = _spots["count"]
	for a: Dictionary in piles:
		for b: Dictionary in piles:
			var far: float = (a["at"] as Vector2).distance_to(b["at"])
			if far < HAUL.x or far > HAUL.y:
				continue
			var path := folk.route(a["at"], b["at"])
			if path.size() > 2 and _clear(path):
				_spots["haul"].append({"at": a["at"], "look": a["look"], "there": b, "path": path})
				break
		if (_spots["haul"] as Array).size() >= 4:
			return


## Somewhere a person can stand: dry, walkable, not in a wall, and out of the way of the named and their things.
func _fits(p: Vector2) -> bool:
	var g := folk.ground
	if not Rect2(Vector2.ONE, g.size - Vector2.ONE * 2.0).has_point(p) or g.water_at(p) > -0.2 or g.house_at(p, 0.25) >= 0 or not g.can_walk(p):
		return false
	for n in folk.folk:
		if n.has("stops"):
			for s: Dictionary in n["stops"]:
				if Vector2(s["at"].x, s["at"].z).distance_to(p) < 3.0:
					return false
	return true


func _clear(path: PackedVector3Array) -> bool:
	for i in path.size() - 1:
		for k in 4:
			var q := path[i].lerp(path[i + 1], k / 4.0)
			var p := Vector2(q.x, q.z)
			if folk.ground.house_at(p, 0.15) >= 0 or folk.ground.water_at(p) > -0.1:
				return false
	return true


func _next(kind: String, taken: Array[Vector2]) -> Dictionary:
	var list: Array = _spots[kind]
	while not list.is_empty():
		var spot: Dictionary = list.pop_back()
		var at: Vector2 = spot["at"]
		if taken.all(func(t: Vector2) -> bool: return t.distance_to(at) > APART):
			return spot
	return {}


func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var k := folk._rng.randi_range(0, i)
		var held: Variant = list[i]
		list[i] = list[k]
		list[k] = held


# --- At it ------------------------------------------------------------------------------------------------------------------------

func tick(delta: float, cam: Camera3D) -> void:
	for job in hands:
		if not job.has("n"):
			continue
		var n: Dictionary = job["n"]
		var s: Dictionary = job["s"]
		var body: Node3D = s["node"]
		var off := body.position.distance_to(cam.position) if cam != null else 0.0
		if n.has("reacting") or n.has("faces"):
			NpcJobs.pause(null, s, delta)
			continue
		NpcJobs.resume(s)
		if job["kind"] == "haul":
			_haul(job, delta)
		elif not s.has("held"):
			if off < ARMS * 1.5:
				NpcJobs._give(self, s, job["kind"])
		NpcJobs.arms(s, off < ARMS)
		if off >= ARMS or job["kind"] == "haul":
			continue
		var j: Dictionary = s["job"]
		j["t"] += delta
		if job["kind"] == "fish":   # the float lies on the water, or on the mud when the harbour is out: they are optimists
			var tip := body.to_global(Vector3(0, 0, 1.9) / body.scale.y)
			j["water"] = maxf(folk.ground.level, folk.ground.stand(Vector2(tip.x, tip.z), -INF)) - body.global_position.y
		NpcJobs._work(null, s)


## Stoop for a crate, carry it to the other pile, put it down, get their breath back, stroll home for the next.
func _haul(job: Dictionary, delta: float) -> void:
	var n: Dictionary = job["n"]
	var s: Dictionary = job["s"]
	var path: PackedVector3Array = job["path"]
	match String(job["stage"]):
		"lift", "set":
			var up: bool = job["stage"] == "lift"
			var was: float = job["t"]
			job["t"] = was + delta
			if float(job["t"]) < WAIT:
				return
			var t := float(job["t"]) - WAIT
			var pose := NpcJobs._pose(s)
			pose.active = true
			pose.lean = 0.95 * sin(clampf(t / 1.1, 0.0, 1.0) * PI)
			if t >= 0.55 and was - WAIT < 0.55:
				if up:
					NpcJobs._give(self, s, "crate")
				else:
					NpcJobs.let_go(s)
			if s.has("held"):
				NpcJobs._carry(s, 1.0 - sin(clampf(t / 1.1, 0.0, 1.0) * PI))
			if t < 1.1:
				return
			pose.lean = 0.0
			if not up:
				NpcJobs.let_go(s)
			var way := path.duplicate()
			if not up:
				way.reverse()
			var end: Dictionary = job["there"] if up else {"at": job["at"], "look": job["at"] + Vector2.from_angle(PI / 2.0 - float(job["turn"]))}
			var look: Vector2 = end["look"] - end["at"]
			job["stage"] = "carry" if up else "back"
			folk.send(n, way, atan2(look.x, look.y), TownFolk.STAND, 0.75 if up else 0.9)
		"carry", "back":
			if not n.has("then"):
				job["stage"] = "set" if job["stage"] == "carry" else "lift"
				job["t"] = 0.0


# --- The tools' shapes (what NpcJobs asks of its host) ---------------------------------------------------------------------------

func _mat(_kind: int, col: Color, _col_b := Color.WHITE, _pattern := 1.0, _emit := 0.0) -> ShaderMaterial:
	if not _mats.has(col):
		var m := ShaderMaterial.new()
		m.shader = KitCreature.TOON
		m.set_shader_parameter("use_texture", false)
		m.set_shader_parameter("base_colour", col)
		_mats[col] = m
	return _mats[col]


func _shape(mesh: Mesh, mat: Material, pos: Vector3, yaw := 0.0, parent: Node = null, outline := true, _hull_w := 0.02) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if outline:
		if not _inked.has(mat):
			var line := ShaderMaterial.new()
			line.shader = KitCreature.HULL
			line.set_shader_parameter("thickness", 0.012)
			var copy := (mat as ShaderMaterial).duplicate() as ShaderMaterial
			copy.next_pass = line
			_inked[mat] = copy
		mat = _inked[mat]
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = SEEN * Quality.reach()
	parent.add_child(mi)
	return mi


func _box(dims: Vector3, mat: Material, base: Vector3, yaw := 0.0, parent: Node = null, outline := true) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = dims
	return _shape(b, mat, base + Vector3(0, dims.y / 2.0, 0), yaw, parent, outline)


func _cyl(d: float, h: float, mat: Material, base: Vector3, parent: Node = null, outline := true, segs := 16) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = d / 2.0
	c.bottom_radius = d / 2.0
	c.height = h
	c.radial_segments = segs
	c.rings = 1
	return _shape(c, mat, base + Vector3(0, h / 2.0, 0), 0.0, parent, outline)


# --- Check ------------------------------------------------------------------------------------------------------------------------

## Part of the town's `--check=folk`.
func check(ok: Callable) -> void:
	var kinds := {}
	for job in hands:
		kinds[job["kind"]] = int(kinds.get(job["kind"], 0)) + 1
	print("jobs: ", kinds)
	ok.call(hands.size() >= 10 and kinds.size() >= 4, "at least ten are at work, at four jobs or more (%d, %d)" % [hands.size(), kinds.size()])
	ok.call(hands.all(func(j: Dictionary) -> bool: return j.has("n") and _fits(j["at"])), "every one of them stands somewhere a person can")
	var carriers := hands.filter(func(j: Dictionary) -> bool: return j["kind"] == "haul")
	var loaded := {}
	var put_down := {}
	for step in 1200:
		folk.tick(0.1, folk.town.get("cam"), Vector3(-100, 0, -100))
		for j: Dictionary in carriers:
			if j["s"].has("held"):
				loaded[j["at"]] = true
			elif j["stage"] == "back":
				put_down[j["at"]] = true
	ok.call(put_down.size() == carriers.size() and loaded.size() == carriers.size(), "every crate carrier picks one up and gets it there (%d of %d)" % [put_down.size(), carriers.size()])
