class_name NpcWander
extends RefCounted
## Light wandering for the villagers and crowd in the 3D districts (docs/recipes/npc-wander.md).
##
## One small state machine per NPC: IDLE (wait, walk clip paused), then WALK to a spot inside a small radius of its
## home, then IDLE again. Only NPCs within UPDATE_RANGE of Pip are updated. An NPC near Pip, or any NPC while a
## conversation or cutscene runs, stops and turns to face him. The host (`district_3d.gd`) owns the walk area; this
## class asks it `_npc_free(p, own_blocker)` before every step, so an NPC never enters a house, prop or stall, and
## moves its own blocker along so Pip can't walk through it.

const UPDATE_RANGE := 26.0        ## metres from Pip; farther NPCs stand still (and their walk clip is paused)
const NOTICE_RANGE := 3.6         ## an NPC this close to Pip stops and faces him
const STORY_NOTICE_RANGE := 4.8   ## story NPCs stop a little earlier, so Talk finds them where they were seen
const SPEED_MIN := 0.55
const SPEED_MAX := 0.95
const IDLE_MIN := 1.5
const IDLE_MAX := 5.5

var enabled := true
## Stats for probes: NPCs moved this frame, total updates, steps refused by the host.
var moved_now := 0
var refused := 0
var registered := 0
var update_us := 0.0   ## average microseconds per tick() over the last second
var _us_acc := 0.0
var _us_n := 0


## Marks `entry` (an NPC dictionary of the district) as a wanderer. `radius` is how far from home it strolls.
static func register(entry: Dictionary, node: Node3D, blocker: Dictionary, radius: float, seed_: int) -> void:
	if node == null or radius <= 0.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var anim := node.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var walks := false
	if anim != null:
		for n in anim.get_animation_list():
			if String(n).to_lower().contains("walk"):
				walks = true
	entry["node"] = node
	entry["wander"] = {
		"radius": radius, "state": "idle", "t": rng.randf_range(0.2, IDLE_MAX), "rng": rng,
		"blocker": blocker, "anim": anim, "walks": walks, "home": Vector2.INF, "yoff": INF, "bob": 0.0,
		"target": Vector2.ZERO, "speed": 0.8, "ok": true,
	}


## Called every frame by the district. `hold` is true while a conversation or cutscene runs.
func tick(host: Node, npcs: Array, pip: Vector2, delta: float, hold: bool) -> void:
	if not enabled:
		return
	var t0 := Time.get_ticks_usec()
	moved_now = 0
	# The camera trails Pip by about 17 m, so someone at the bottom of the screen can be out of range of Pip yet right
	# in front of the camera: range counts from whichever is nearer.
	var cam := host.get("_cam") as Camera3D
	var cam_xz := Vector2(cam.global_position.x, cam.global_position.z) if cam != null else Vector2(INF, INF)
	for n: Dictionary in npcs:
		var w: Dictionary = n.get("wander", {})
		if w.is_empty() or n.has("routine") or n.has("reacting") or n.has("fled"):
			continue   # a villager with a routine (npc_routines.gd) is moved by that, never by both
		var node: Node3D = n.get("node")
		if node == null or not is_instance_valid(node) or not node.is_inside_tree():
			continue
		var pos: Vector3 = n["pos"]
		var here := Vector2(pos.x, pos.z)
		if w["home"] == Vector2.INF:
			_first_time(host, n, w, node, here)
		var d := here.distance_to(pip)
		if (d > UPDATE_RANGE and here.distance_to(cam_xz) > UPDATE_RANGE * 0.7) or not w["ok"]:
			_set_anim(w, false, d > UPDATE_RANGE)
			continue
		var notice := STORY_NOTICE_RANGE if n.get("story", "") != "" else NOTICE_RANGE
		if d < notice or (hold and d < 10.0):
			_face(node, pip - here, delta)
			_set_anim(w, false)
			w["state"] = "idle"
			w["t"] = maxf(float(w["t"]), 0.8)
			continue
		if hold:
			_set_anim(w, false)
			continue
		w["t"] = float(w["t"]) - delta
		if w["state"] == "idle":
			_set_anim(w, false)
			if float(w["t"]) <= 0.0:
				_pick_target(host, n, w, here)
		else:
			_step(host, n, w, node, here, delta)
	_us_acc += float(Time.get_ticks_usec() - t0)
	_us_n += 1
	if _us_n >= 60:
		update_us = _us_acc / _us_n
		_us_acc = 0.0
		_us_n = 0


func _first_time(host: Node, n: Dictionary, w: Dictionary, node: Node3D, here: Vector2) -> void:
	w["home"] = here
	var gy := float(host.call("_ground_y", here.x, here.y))
	w["yoff"] = node.position.y - gy
	var blob: Node3D = (node.get_meta("blob") if node.has_meta("blob") else null)
	w["blob"] = blob
	w["boff"] = (blob.position.y - gy) if blob != null and is_instance_valid(blob) else 0.0
	# a home that is already inside something else gets no wandering, so nobody is walked deeper into it
	w["ok"] = bool(host.call("_npc_free", here, w["blocker"]))
	if w["ok"]:
		registered += 1


func _set_anim(w: Dictionary, on: bool, far := false) -> void:
	var anim: AnimationPlayer = w["anim"]
	if anim == null or not is_instance_valid(anim) or not w["walks"]:
		return
	if on:
		SharedClips.walk(anim)
	elif far:
		SharedClips.freeze(anim)
	else:
		SharedClips.stand(anim)


func _pick_target(host: Node, n: Dictionary, w: Dictionary, here: Vector2) -> void:
	var rng: RandomNumberGenerator = w["rng"]
	var home: Vector2 = w["home"]
	var r: float = w["radius"]
	if not bool(host.call("_npc_free", here, w["blocker"])):
		# a neighbouring chunk built a blocker over this spot after the NPC was placed: stay put, don't walk deeper in
		w["ok"] = false
		return
	for _try in 6:
		var a := rng.randf() * TAU
		var cand := home + Vector2(cos(a), sin(a)) * r * sqrt(rng.randf_range(0.15, 1.0))
		if cand.distance_to(here) < 0.6:
			continue
		# story NPCs leave the spot Pip talks from clear
		if n.has("stand") and cand.distance_to(Vector2((n["stand"] as Vector3).x, (n["stand"] as Vector3).z)) < 1.4:
			continue
		if _line_free(host, here, cand, w["blocker"]):
			w["target"] = cand
			w["speed"] = rng.randf_range(SPEED_MIN, SPEED_MAX)
			w["state"] = "walk"
			w["t"] = 12.0   # gives up on a walk that takes this long
			return
	w["t"] = rng.randf_range(IDLE_MIN, IDLE_MAX)   # nowhere to go this time


func _line_free(host: Node, a: Vector2, b: Vector2, own: Dictionary) -> bool:
	var steps := maxi(int(a.distance_to(b) / 0.4), 1)
	for i in range(1, steps + 1):
		if not bool(host.call("_npc_free", a.lerp(b, float(i) / steps), own)):
			return false
	return true


func _step(host: Node, n: Dictionary, w: Dictionary, node: Node3D, here: Vector2, delta: float) -> void:
	var rng: RandomNumberGenerator = w["rng"]
	var to: Vector2 = (w["target"] as Vector2) - here
	if to.length() < 0.15 or float(w["t"]) <= 0.0:
		w["state"] = "idle"
		w["t"] = rng.randf_range(IDLE_MIN, IDLE_MAX)
		return
	var next := here + to.normalized() * minf(float(w["speed"]) * delta, to.length())
	if not bool(host.call("_npc_free", next, w["blocker"])):
		refused += 1
		w["state"] = "idle"
		w["t"] = rng.randf_range(0.5, 1.5)
		return
	_face(node, to, delta)
	_set_anim(w, true)
	moved_now += 1
	var gy := float(host.call("_ground_y", next.x, next.y))
	var pos := Vector3(next.x, gy + float(w["yoff"]), next.y)
	if not w["walks"]:
		w["bob"] = float(w["bob"]) + delta * 9.0
		pos.y += absf(sin(float(w["bob"]))) * 0.05
	node.position = pos
	var blob: Node3D = w.get("blob")
	if blob != null and is_instance_valid(blob):
		blob.position = Vector3(next.x, gy + float(w["boff"]), next.y)
	n["pos"] = Vector3(next.x, gy, next.y)
	var bl: Dictionary = w["blocker"]
	if not bl.is_empty():
		bl["c"] = next


func _face(node: Node3D, dir: Vector2, delta: float) -> void:
	if dir.length() < 0.05:
		return
	node.rotation.y = lerp_angle(node.rotation.y, atan2(dir.x, dir.y), minf(1.0, delta * 6.0))
