class_name NpcJobs
extends RefCounted
## What villagers do with their day besides queueing and nattering (THE-311, docs/recipes/npc-routines.md "Jobs"): the `work <a-b>` step
## of a routine. A villager looks round for something that wants doing (the district notes what each blocker is in its
## `word`), walks up to it and gets on with it, tool in hand. The tools are plain shapes moved here; the hands follow
## them (NpcPose). `bench` is the other one: sitting down. NpcRoutines owns the villager's entry (`s`) and calls `begin`,
## `step`, `pause` and `stop`; everything a job needs is in `s["job"]`.

const REACH := 15.0       ## metres a villager will go for a job
const GAP := 0.32         ## between them and the thing's blocker
const TRIES := 6
## What can be done at each kind of thing, commonest first.
const AT := {
	"bush": ["water", "hoe"], "fence": ["mend"], "lowwall": ["mend"], "barrel": ["count", "haul"], "crate": ["haul", "count"],
	"lamp": ["polish"], "pond": ["fish"], "house": ["sweep"], "bench": ["bench"],
}
## How keen anyone is on a job, by the time of day (DayClock.STOPS); 1 when it isn't listed.
const KEEN := {
	"sweep": [2.2, 1.2, 0.8, 0.8], "water": [2.0, 0.8, 0.8, 1.8], "polish": [0.5, 0.7, 1.0, 2.6], "fish": [1.6, 1.6, 1.6, 1.6],
	"bench": [0.7, 1.4, 1.8, 1.8], "haul": [2.0, 1.6, 1.0, 0.6],
}
const SEAT_TOP := 0.5     ## how high a bench is to sit on
const FENCE_POST := 1.62   ## metres from the middle of a fence to its end posts
const LEFT_MAX := 6       ## crates left standing about
const SEATS: Array[float] = [-0.46, 0.46]   ## along the bench, from its middle
const SIT_CLIPS: Array[String] = ["sit", "sit", "sit_doze", "sit_talk"]
## What they carry away from each kind of stall, and from a shop.
const BOUGHT := {"berries": "basket", "carver": "carving", "cloth": "cloth", "pots": "pot", "rope": "rope"}

const PARCELS: Array[String] = ["crate", "basket", "carving", "cloth", "pot", "rope", "bag"]

static var _sizes := {}   # model file -> [shoulder height, arm length] at scale 1


## Anyone with two arms on the kit's rig. A goose has none, and watches.
static func able(s: Dictionary) -> bool:
	if not s.has("able"):
		var skel := SharedClips._skeleton(s["node"])
		s["able"] = s["anim"] != null and skel != null and skel.find_bone("LeftForeArm") >= 0 and skel.find_bone("LeftHand") >= 0
	return s["able"]


# --- Finding something to do ---------------------------------------------------------------------------------------------

## Sets `s` off to a job. `what` narrows it to one kind ("any" otherwise). False when there's nothing to be done.
static func begin(r: NpcRoutines, s: Dictionary, what: String, span: Vector2) -> bool:
	if not able(s):
		return false
	var at: Vector2 = s["pos"]
	NpcJobs.let_go(s)
	var stop_i := clampi(roundi(r.day_part() * 3.0), 0, 3)
	var found: Array[Array] = []   # [weight, job, thing, seat]
	var taken := {}
	for o: Dictionary in r._near:
		if o.has("job"):   # two to a bench, but one to anything else
			taken[o["job"]["key"]] = true
	for th: Dictionary in r.things:
		var c: Vector2 = th["c"]
		if c.distance_to(at) > REACH + float(th.get("r", 0.0)):
			continue
		var word := "house" if th.has("house") else String(th["word"])
		for kind: String in AT[word]:
			if (what != "any" and what != kind) or (kind == "bench" and s["story"]):
				continue
			for seat in (SEATS.size() if kind == "bench" else 1):
				var key := "%s|%s|%d" % [c, kind, seat]
				if not taken.has(key):
					var keen: float = (KEEN[kind] as Array)[stop_i] if KEEN.has(kind) else 1.0
					found.append([keen * r._rng.randf_range(0.2, 1.0), kind, th, seat, key])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for i in mini(found.size(), TRIES):
		var f: Array = found[i]
		var spot := _spot_at(r, s, f[1], f[2], f[3])
		if spot.is_empty():
			continue
		s["job"] = {"kind": f[1], "thing": f[2], "key": f[4], "seat": f[3], "stage": "go", "look": spot["look"], "for": r._rng.randf_range(span.x, span.y),
				"t": r._rng.randf() * 6.0, "clip": SIT_CLIPS[r._rng.randi() % SIT_CLIPS.size()]}
		if f[1] == "haul":
			var to := _drop(r, s, spot["at"])
			if to.is_empty():
				s.erase("job")
				continue
			s["job"]["to"] = to
		s["goal"] = spot["at"]
		s["best"] = INF
		s["prog"] = 0.0
		return true
	return false


## Where to stand for it and what to look at, or {} when there's no way there.
static func _spot_at(r: NpcRoutines, s: Dictionary, kind: String, th: Dictionary, seat: int) -> Dictionary:
	var c: Vector2 = th["c"]
	if kind == "bench":
		var yaw := deg_to_rad(float(th["front"]))
		var fwd := Vector2(sin(yaw), cos(yaw))
		var p := c + fwd * (float(th["hz"]) + GAP) + Vector2(fwd.y, -fwd.x) * SEATS[seat]
		return {"at": p, "look": p + fwd * 3.0} if r.free_at(p) and r._clear_line(s["pos"], p) else {}
	if kind == "sweep":   # along the front of the house
		var way := deg_to_rad(float(th["face"]))
		var out := Vector2(sin(way), cos(way))
		var along := Vector2(out.y, -out.x)
		for i in 4:
			var q := c + out * (float(th["hz"]) + 0.6) + along * r._rng.randf_range(-0.7, 0.7) * float(th["hx"])
			if r.free_at(q) and r._clear_line(s["pos"], q):
				return {"at": q, "look": q + along * (3.0 if i % 2 == 0 else -3.0) + out}
		return {}
	if kind == "mend":   # square on to one of its end posts, so far off that the mallet in their right hand lands on it
		var rail := Vector2.from_angle(PI / 2.0 - deg_to_rad(float(th["front"])))   # the model runs along its z
		var arm: float = _size(s)[1]
		for k in 4:
			var post := c + rail * (FENCE_POST if k % 2 == 0 else -FENCE_POST)
			var f := rail.orthogonal() * (1.0 if k < 2 else -1.0)
			var p3 := post - f * (0.5 + arm * 0.55) + Vector2(f.y, -f.x) * (0.12 + 0.5 * arm)
			if r.free_at(p3) and r._clear_line(s["pos"], p3):
				return {"at": p3, "look": p3 + f * 3.0}
		return {}
	var gap := 0.12 if kind == "polish" else GAP
	var near: float = (s["pos"] - c).angle()
	for i in 5:
		var a := near + 0.5 * ceilf(i / 2.0) * (1.0 if i % 2 == 0 else -1.0)
		var p2 := c + Vector2.from_angle(a) * (float(th["r"]) + gap)
		if r.free_at(p2) and r._clear_line(s["pos"], p2):
			return {"at": p2, "look": c}
	return {}


## Where a crate goes: the front of a stall or shop a little way off.
static func _drop(r: NpcRoutines, s: Dictionary, from: Vector2) -> Dictionary:
	var best := {}
	var best_d := 26.0
	for a: Dictionary in r._attractions(String(s["def"]["square"])):
		var k: Vector2 = a["keeper"]
		var out: Vector2 = (a["front"] - k).normalized()
		var side := Vector2(out.y, -out.x) * 1.5
		for p: Vector2 in [a["front"] + side, a["front"] - side]:   # beside the line, not in it
			var d := p.distance_to(from)
			if d > 4.0 and d < best_d and r.free_at(p) and r._clear_line(from, p):
				best_d = d
				best = {"at": p, "look": p + (k - a["front"])}
	return best


# --- Doing it --------------------------------------------------------------------------------------------------------------

## One tick. True when it's done, or there turned out to be no way there.
static func step(r: NpcRoutines, s: Dictionary, dt: float) -> bool:
	if not s.has("job"):
		return true
	var j: Dictionary = s["job"]
	j["t"] += dt
	match String(j["stage"]):
		"go":
			var there := r._walk(s, s["goal"], NpcRoutines.WALK * s["pace"], dt)
			if s["prog"] > 2.5 and not there:
				return true
			if there and s["pos"].distance_to(s["goal"]) < 1.5:
				j["stage"] = "do"
				r.stats["jobs"] = r.stats.get("jobs", 0) + 1
				var kinds: Dictionary = r.stats.get_or_add("job_kinds", {})
				kinds[j["kind"]] = int(kinds.get(j["kind"], 0)) + 1
				_start(r, s)
			elif there:
				return true
		"do":
			j["for"] -= dt
			if s["pos"].distance_to(s["goal"]) > 1.5:
				return true   # the clock's dance took them off somewhere: let it be
			s["pos"] = (s["pos"] as Vector2).move_toward(s["goal"], dt * 0.5) if r.free_at(s["goal"]) else s["pos"]   # the last few inches
			r._idle(s, true, String(j["clip"]) if s.has("seat") and float(j["for"]) > 0.6 else "")
			if not s.has("seat"):
				r._face(s, j["look"], dt)
			if j["kind"] == "haul":
				if _bend(r, s, dt, true):
					j["stage"] = "carry"
					s["goal"] = j["to"]["at"]
					s["best"] = INF
					s["prog"] = 0.0
				return false
			if j["kind"] == "bench":
				_sit(r, s, dt)
			else:
				_work(r, s)
			return j["for"] <= 0.0
		"carry":
			var in_ := r._walk(s, s["goal"], NpcRoutines.WALK * 0.85 * s["pace"], dt)
			if in_ or s["prog"] > 2.5:
				j["stage"] = "drop"
				j["bent"] = 0.0
		"drop":
			r._idle(s, true)
			r._face(s, j["to"]["look"], dt)
			return _bend(r, s, dt, false)
	return false


static func _start(r: NpcRoutines, s: Dictionary) -> void:
	var j: Dictionary = s["job"]
	(s["anim"] as AnimationPlayer).set_meta("fidget_at", INF)   # nobody scratches their head with a broom in their hands
	if j["kind"] == "bench":
		var th: Dictionary = j["thing"]
		var yaw := deg_to_rad(float(th["front"]))
		var fwd := Vector2(sin(yaw), cos(yaw))
		s["seat"] = {"to": (th["c"] as Vector2) + Vector2(fwd.y, -fwd.x) * SEATS[j["seat"]] + fwd * 0.12, "yaw": yaw, "k": 0.0, "lift": 0.0}
	elif j["kind"] == "haul":
		j["bent"] = 0.0
	else:
		_give(r.host, s, j["kind"])


## Down for it (or down with it) and up again. True once they're upright.
static func _bend(r: NpcRoutines, s: Dictionary, dt: float, up: bool) -> bool:
	var j: Dictionary = s["job"]
	j["bent"] = float(j["bent"]) + dt
	var t: float = j["bent"]
	if up and t > 0.55 and not s.has("held"):
		_give(r.host, s, "crate")
	var pose := _pose(s)
	pose.lean = 0.95 * sin(clampf(t / 1.1, 0.0, 1.0) * PI)
	if s.has("held"):
		_carry(s, 1.0 - sin(clampf(t / 1.1, 0.0, 1.0) * PI))
	if not up and t > 0.55 and s.has("held"):
		_leave(r, s)
	if t >= 1.1:
		pose.lean = 0.0
		return true
	return false


## Leaves the crate standing where they put it down.
static func _leave(r: NpcRoutines, s: Dictionary) -> void:
	var main: Node3D = s["held"]["main"]
	main.reparent(r.host)
	var at := main.global_position
	main.global_position.y = float(r.host.call("_ground_y", at.x, at.z)) + 0.36
	main.rotation.x = 0.0
	main.rotation.z = 0.0
	r.left_out.append(main)
	_drop_held(s)


static func _sit(r: NpcRoutines, s: Dictionary, dt: float) -> void:
	var seat: Dictionary = s["seat"]
	var j: Dictionary = s["job"]
	seat["k"] = move_toward(float(seat["k"]), 0.0 if float(j["for"]) < 0.6 else 1.0, dt / 0.55)
	# whatever their size, their behind is on the seat: worked out from where the clip has their hips
	var body: Node3D = s["node"]
	var skel := SharedClips._skeleton(body)
	var hips := (skel.global_transform * skel.get_bone_global_pose(skel.find_bone("Hips"))).origin.y - body.global_position.y
	seat["lift"] = lerpf(float(seat["lift"]), SEAT_TOP + 0.09 * float(body.get_meta("tall", 1.0)) - hips, minf(1.0, dt * 6.0))
	r._face_dir(s, Vector2(sin(float(seat["yaw"])), cos(float(seat["yaw"]))), dt)


# --- Tools -------------------------------------------------------------------------------------------------------------------

## Shoulder height and arm's length of this villager in metres, from the bones as they rest.
static func _size(s: Dictionary) -> Array:
	var body: Node3D = s["node"]
	var key := body.scene_file_path
	if key == "" and body is KitCreature:   # a town's people are made by script, not from a file
		key = "%s %.2f %.2f" % [(body as KitCreature).creature, (body as KitCreature).height, (body as KitCreature).width]
	if not _sizes.has(key):
		var skel := SharedClips._skeleton(body)
		var to := body.global_transform.affine_inverse() * skel.global_transform
		var arm := to * skel.get_bone_global_rest(skel.find_bone("LeftArm")).origin
		var fore := to * skel.get_bone_global_rest(skel.find_bone("LeftForeArm")).origin
		var hand := to * skel.get_bone_global_rest(skel.find_bone("LeftHand")).origin
		_sizes[key] = [arm.y, arm.distance_to(fore) + fore.distance_to(hand)]
	var k := maxf(body.scale.y, 0.01) if not s["inside"] else 1.0
	return [float(_sizes[key][0]) * k, float(_sizes[key][1]) * k]


static func _pose(s: Dictionary) -> NpcPose:
	if s.has("pose") and is_instance_valid(s["pose"]):
		return s["pose"]
	var pose := NpcPose.new()
	pose.body = s["node"]
	SharedClips._skeleton(s["node"]).add_child(pose)
	s["pose"] = pose
	return pose


## Puts a tool (or a parcel) in their hands. It hangs on the body, in metres.
static func _give(host: Node3D, s: Dictionary, what: String) -> void:
	_drop_held(s)
	var body: Node3D = s["node"]
	var tool := Node3D.new()
	tool.name = "Held"
	tool.scale = Vector3.ONE / maxf((s["scale"] as Vector3).y, 0.01)
	body.add_child(tool)
	var left := Node3D.new()
	var right := Node3D.new()
	tool.add_child(left)
	tool.add_child(right)
	var held := {"what": what, "root": tool, "left": left, "right": right, "size": _size(s)}
	s["held"] = held
	var pose := _pose(s)
	pose.active = true
	pose.left_target = left
	pose.right_target = right
	_model(host, held)
	if what in PARCELS:
		_carry(s, 1.0)


static func _part(held: Dictionary, name_: String) -> Node3D:
	var n := Node3D.new()
	n.name = name_
	(held["root"] as Node3D).add_child(n)
	held[name_] = n
	return n


static func _model(host: Node3D, held: Dictionary) -> void:
	var wood: Material = host.call("_mat", 7, Color("9a7048"))
	var dark: Material = host.call("_mat", 7, Color("6b4a30"))
	var tin: Material = host.call("_mat", 0, Color("8fa9a6"))
	var straw: Material = host.call("_mat", 0, Color("d9b25c"))
	var main := _part(held, "main")
	match String(held["what"]):
		"sweep":
			host.call("_cyl", 0.045, 1.3, wood, Vector3(0, 0.2, 0), main, false, 6)
			host.call("_cyl", 0.09, 0.09, dark, Vector3(0, 0.22, 0), main, false, 8)
			host.call("_shape", _cone(0.17, 0.05, 0.26), straw, Vector3(0, 0.11, 0), 0.0, main, true, 0.02)
		"hoe":
			host.call("_cyl", 0.045, 1.4, wood, Vector3(0, 0.05, 0), main, false, 6)
			host.call("_box", Vector3(0.26, 0.04, 0.16), tin, Vector3(0, 0.0, -0.05), 0.0, main, true)
		"water":
			host.call("_cyl", 0.26, 0.24, tin, Vector3(0, -0.12, 0), main, true, 12)
			var spout: Node3D = host.call("_cyl", 0.05, 0.34, tin, Vector3.ZERO, main, false, 6)
			spout.position = Vector3(0, 0.03, 0.24)
			spout.rotation.x = 0.95
			var rose: Node3D = host.call("_cyl", 0.11, 0.04, tin, Vector3.ZERO, main, false, 8)
			rose.position = Vector3(0, 0.13, 0.38)
			rose.rotation.x = 0.95
			var pour := _part(held, "pour")
			var wet: Material = host.call("_mat", 0, Color("4fb4ea"), Color.WHITE, 1.0, 0.35)
			for x: float in [-0.045, 0.0, 0.045]:
				var drop: MeshInstance3D = host.call("_cyl", 0.032, 1.0, wet, Vector3(x, -1.0, 0), pour, false, 5)
				drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"mend":
			host.call("_cyl", 0.045, 0.34, wood, Vector3(0, -0.06, 0), main, false, 6)
			var head: Node3D = host.call("_cyl", 0.13, 0.2, dark, Vector3.ZERO, main, true, 8)
			head.position = Vector3(0, 0.3, 0)
			head.rotation.x = PI / 2.0
		"polish":
			host.call("_cyl", 0.04, 2.0, wood, Vector3(0, 0.0, 0), main, false, 6)
			for y: float in [0.0, 0.1, 0.2]:
				_ball(host, main, 0.13 - 0.02 * absf(y - 0.1) / 0.1, Color("f3e3bd"), Vector3(0, y, 0))
		"count":
			host.call("_box", Vector3(0.26, 0.34, 0.025), wood, Vector3(0, -0.17, 0), 0.0, main, true)
			host.call("_box", Vector3(0.21, 0.27, 0.01), host.call("_mat", 0, Color("f6edd6")), Vector3(0, -0.15, -0.017), 0.0, main, false)
			var pen := _part(held, "pen")
			host.call("_cyl", 0.022, 0.18, host.call("_mat", 0, Color("d8573c")), Vector3.ZERO, pen, false, 5)
		"fish":
			host.call("_cyl", 0.035, 1.9, wood, Vector3(0, -0.15, 0), main, false, 6)
			var line := _part(held, "line")
			var thread: MeshInstance3D = host.call("_cyl", 0.012, 1.0, host.call("_mat", 0, Color("f2efe4")), Vector3(0, 0, 0), line, false, 4)
			thread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var bob := _part(held, "float")
			host.call("_cyl", 0.1, 0.07, host.call("_mat", 0, Color("d8402f")), Vector3(0, 0.03, 0), bob, false, 8)
			host.call("_cyl", 0.1, 0.05, host.call("_mat", 0, Color("f6f0e2")), Vector3(0, -0.02, 0), bob, false, 8)
		"crate":
			host.call("_box", Vector3(0.52, 0.36, 0.38), host.call("_mat", 7, Color("b48f58")), Vector3(0, -0.18, 0), 0.0, main, true)
			for y: float in [-0.13, 0.09]:
				host.call("_box", Vector3(0.54, 0.05, 0.4), dark, Vector3(0, y, 0), 0.0, main, false)
			held["wide"] = 0.52
			held["foot"] = 0.36
			held["deep"] = 0.38
		"basket":
			host.call("_shape", _cone(0.13, 0.18, 0.2), host.call("_mat", 0, Color("c99a55")), Vector3.ZERO, 0.0, main, true, 0.02)
			for i in 6:
				var a := TAU * i / 6.0
				_ball(host, main, 0.065, Color("7a3b8f") if i % 2 == 0 else Color("c43a4e"), Vector3(cos(a) * 0.09, 0.12, sin(a) * 0.09))
			_ball(host, main, 0.07, Color("c43a4e"), Vector3(0, 0.15, 0))
		"carving":   # a small wooden frog
			var oak := Color("a87843")
			_ball(host, main, 0.12, oak, Vector3(0, -0.02, 0))
			_ball(host, main, 0.09, oak, Vector3(0, 0.1, 0.04))
			for x: float in [-0.055, 0.055]:
				_ball(host, main, 0.038, Color("c99d62"), Vector3(x, 0.18, 0.05))
			held["wide"] = 0.24
		"cloth":
			for y: float in [-0.07, 0.0, 0.07]:
				host.call("_box", Vector3(0.36, 0.06, 0.24), host.call("_mat", 0, Color("3f7f8c") if y != 0.0 else Color("e0b04a")), Vector3(0, y - 0.03, 0), 0.0, main, true)
			held["wide"] = 0.36
		"pot":
			host.call("_shape", _cone(0.1, 0.16, 0.2), host.call("_mat", 0, Color("b5623e")), Vector3.ZERO, 0.0, main, true, 0.02)
			host.call("_shape", _cone(0.16, 0.1, 0.08), host.call("_mat", 0, Color("b5623e")), Vector3(0, 0.14, 0), 0.0, main, false)
			host.call("_cyl", 0.24, 0.04, host.call("_mat", 0, Color("d98a5f")), Vector3(0, 0.17, 0), main, false, 12)
		"rope":
			for y: float in [-0.05, 0.03]:
				var ring := TorusMesh.new()
				ring.inner_radius = 0.09
				ring.outer_radius = 0.17
				ring.rings = 14
				ring.ring_segments = 6
				host.call("_shape", ring, straw, Vector3(0, y, 0), 0.0, main, false)
		"bag":
			host.call("_box", Vector3(0.24, 0.28, 0.16), host.call("_mat", 0, Color("c9a878")), Vector3(0, -0.14, 0), 0.0, main, true)
			held["wide"] = 0.24


static func _cone(low: float, high: float, tall: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = low
	m.top_radius = high
	m.height = tall
	m.radial_segments = 10
	m.rings = 1
	return m


static func _ball(host: Node3D, parent: Node3D, r: float, col: Color, at: Vector3) -> void:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 10
	m.rings = 5
	host.call("_shape", m, host.call("_mat", 0, col), at, 0.0, parent, false)


## Something held against the tummy in both hands. `up` 1 is there, 0 down by the feet.
static func _carry(s: Dictionary, up: float) -> void:
	var held: Dictionary = s["held"]
	var sh: float = held["size"][0]
	var arm: float = held["size"][1]
	var wide: float = held.get("wide", 0.3)
	var deep: float = held.get("deep", 0.26)
	(held["main"] as Node3D).position = Vector3(0, lerpf(0.25, sh - arm * 0.55, up), arm * 0.45 + deep * 0.5 + lerpf(0.15, 0.0, up))
	(held["left"] as Node3D).position = (held["main"] as Node3D).position + Vector3(wide * 0.5, -0.05, 0)
	(held["right"] as Node3D).position = (held["main"] as Node3D).position + Vector3(-wide * 0.5, -0.05, 0)


## Lays a long tool from its `foot` through `grip`, the right hand there and the left `lower` metres down it.
static func _shaft(held: Dictionary, foot: Vector3, grip: Vector3, lower: float) -> void:
	var up := (grip - foot).normalized()
	var x := up.cross(Vector3.BACK).normalized() if absf(up.z) < 0.98 else Vector3.RIGHT
	(held["main"] as Node3D).transform = Transform3D(Basis(x, up, x.cross(up)), foot)
	(held["right"] as Node3D).position = grip
	(held["left"] as Node3D).position = grip - up * lower


## The tool's movement for this moment.
static func _work(r: NpcRoutines, s: Dictionary) -> void:
	var held: Dictionary = s.get("held", {})
	if held.is_empty():
		return
	var j: Dictionary = s["job"]
	var t: float = j["t"]
	var sh: float = held["size"][0]
	var arm: float = held["size"][1]
	var main: Node3D = held["main"]
	var left: Node3D = held["left"]
	var right: Node3D = held["right"]
	var pose := _pose(s)
	if not j.has("water"):
		j["water"] = 0.1
	var rest := smoothstep(0.86, 0.9, fposmod(t / 11.0, 1.0)) * (1.0 - smoothstep(0.96, 1.0, fposmod(t / 11.0, 1.0)))   # a breather now and then
	match String(j["kind"]):
		"sweep":
			var w := sin(t * 3.0) * (1.0 - rest)
			_shaft(held, Vector3(0.3 * w, 0.02 + 0.07 * maxf(0.0, cos(t * 3.0)) * (1.0 - rest), 0.55), Vector3(0.06 * w, sh - arm * 0.2, arm * 0.5), arm * 0.55)
			pose.twist = 0.2 * w
			pose.lean = 0.14 * (1.0 - rest)
		"hoe":
			var c := sin(t * 2.6) * (1.0 - rest)
			_shaft(held, Vector3(0.0, 0.03 + 0.2 * maxf(0.0, cos(t * 2.6)) * (1.0 - rest), 0.68 + 0.17 * c), Vector3(0.05, sh - arm * 0.25, arm * 0.5), arm * 0.55)
			pose.lean = 0.2 + 0.1 * c
		"water":
			var tip := smoothstep(0.15, 0.3, fposmod(t / 6.0, 1.0)) * (1.0 - smoothstep(0.8, 0.92, fposmod(t / 6.0, 1.0)))
			main.position = Vector3(0.12 * sin(t * 0.7), sh - arm * 0.4, arm * 0.72 + 0.1)
			main.rotation = Vector3(0.75 * tip - 0.1, 0.0, 0.0)
			left.position = main.position + Vector3(0.12, 0.05, -0.05)
			right.position = main.position + Vector3(-0.12, 0.05, -0.05)
			pose.lean = 0.16 * tip
			var pour: Node3D = held["pour"]
			pour.visible = tip > 0.55
			pour.position = main.transform * Vector3(0, 0.14, 0.4)
			pour.scale = Vector3(1.0 + 0.3 * sin(t * 17.0), maxf(pour.position.y - 0.04, 0.1), 1.0)
		"mend":
			var beat := fposmod(t * 1.5, 1.0)
			var hit := (1.0 - pow(1.0 - minf(beat / 0.6, 1.0), 2.0)) * (1.0 - smoothstep(0.7, 0.85, beat)) * (1.0 - rest)   # up slowly, down smartly
			right.position = Vector3(-0.12 - 0.5 * arm - 0.1 * hit, sh - arm * 0.65 + hit * arm * 0.5, arm * 0.55 - hit * 0.05)
			main.position = right.position
			main.rotation = Vector3(1.45 - 1.1 * hit, 0.0, 0.0)
			left.position = Vector3(0.14, sh - arm * 0.75, arm * 0.8)
			pose.lean = 0.3 - 0.1 * hit
		"polish":
			# a duster on a pole, up at the glass
			var top_ := Vector3(0.2 * sin(t * 3.2) * (1.0 - rest), 2.62 + 0.13 * sin(t * 1.3), 0.6)
			_shaft(held, top_, Vector3(0.02, sh - arm * 0.35, arm * 0.7), arm * 0.6)
			pose.lean = -0.12
			pose.twist = 0.1 * sin(t * 3.2)
		"count":
			main.position = Vector3(0.05, sh - arm * 0.42, arm * 0.62)
			main.rotation = Vector3(0.85, 0.0, 0.0)
			left.position = main.position + Vector3(0.12, -0.08, 0.0)
			var writes := fposmod(t / 5.0, 1.0) < 0.55
			right.position = main.position + (Vector3(-0.03 + 0.02 * sin(t * 13.0) + 0.05 * sin(t * 2.1), 0.05, -0.05) if writes else Vector3(-0.14, 0.12 + 0.03 * sin(t * 6.0), 0.12))
			(held["pen"] as Node3D).position = right.position
			(held["pen"] as Node3D).rotation = Vector3(-0.5, 0.0, 0.4)
			pose.lean = 0.1 if writes else -0.04
		"fish":
			var tug := maxf(0.0, sin(t * 0.8) - 0.93) * 14.0 * sin(t * 24.0)
			var grip := Vector3(-0.04, sh - arm * 0.55, arm * 0.55)
			var aim := Vector3(0.0, 0.62 + 0.03 * tug, 0.78).normalized()
			main.transform = Transform3D(Basis(Vector3.RIGHT, aim, Vector3.RIGHT.cross(aim)), grip)
			right.position = grip
			left.position = grip + aim * 0.18
			var top := grip + aim * 1.75
			var bob := Vector3(0.08 * sin(t * 0.5), float(j["water"]) + 0.02 * sin(t * 1.9) - 0.05 * absf(tug), top.z + 0.5)
			(held["float"] as Node3D).position = bob
			var line: Node3D = held["line"]
			var way := bob - top
			var y := way.normalized()
			line.transform = Transform3D(Basis(Vector3.RIGHT, y * way.length(), Vector3.RIGHT.cross(y)), top)


## Walks off with what they bought.
static func buy(r: NpcRoutines, s: Dictionary, kind: String) -> void:
	if able(s):
		_give(r.host, s, BOUGHT.get(kind, "bag"))


static func _drop_held(s: Dictionary) -> void:
	var held: Dictionary = s.get("held", {})
	s.erase("held")
	if held.is_empty():
		return
	if is_instance_valid(held["root"]):
		(held["root"] as Node3D).visible = false
		(held["root"] as Node3D).queue_free()
	if s.has("pose") and is_instance_valid(s["pose"]):
		var pose: NpcPose = s["pose"]
		pose.left_target = null
		pose.right_target = null
		pose.lean = 0.0
		pose.twist = 0.0
		pose.active = false


## Empty hands.
static func let_go(s: Dictionary) -> void:
	_drop_held(s)


## Something has come over them (Pip's hello, a fart, the clock's dance): up off the bench, or whatever they had in their hands
## down on the ground beside them till it's over.
static func pause(r: NpcRoutines, s: Dictionary, dt: float) -> void:
	if s.has("seat"):
		s["seat"]["k"] = move_toward(float(s["seat"]["k"]), 0.0, dt / 0.25)
		r._apply(s)
		if s["seat"]["k"] <= 0.0:
			stop(s)
			s["t"] = 1.0
			s["phase"] = "wait"
	elif s.has("held") and not s["held"].has("down") and is_instance_valid(s["held"]["root"]):
		var held: Dictionary = s["held"]
		var root: Node3D = held["root"]
		held["down"] = true
		var parcel: bool = held["what"] in PARCELS
		(held["main"] as Node3D).transform = Transform3D(Basis.IDENTITY, Vector3(0.35, float(held.get("foot", 0.14)), 0.35)) if parcel \
				else Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.7, 0.07, 0.4))
		for part: String in ["pour", "line", "float", "pen"]:
			if held.has(part):
				(held[part] as Node3D).visible = false
		root.top_level = true
		_pose(s).active = false


static func resume(s: Dictionary) -> void:
	if not s.has("held") or not s["held"].has("down") or not is_instance_valid(s["held"]["root"]):
		return
	var held: Dictionary = s["held"]
	var root: Node3D = held["root"]
	held.erase("down")
	root.top_level = false
	root.transform = Transform3D(Basis.from_scale(Vector3.ONE / maxf((s["scale"] as Vector3).y, 0.01)), Vector3.ZERO)
	for part: String in ["line", "float", "pen"]:
		if held.has(part):
			(held[part] as Node3D).visible = true
	_pose(s).active = true
	if held["what"] in PARCELS:
		_carry(s, 1.0)


## Whether to work the arms out: not for somebody too far off for it to show.
static func arms(s: Dictionary, on: bool) -> void:
	if s.has("held") and not s["held"].has("down") and s.has("pose") and is_instance_valid(s["pose"]):
		(s["pose"] as NpcPose).active = on


## The job's over: tools away, back on their feet.
static func stop(s: Dictionary) -> void:
	s.erase("job")
	s.erase("seat")
	_drop_held(s)
	var a: Variant = s["anim"]
	if a != null and is_instance_valid(a):
		(a as AnimationPlayer).remove_meta("fidget_at")
