class_name NpcTurns
extends Node
## Story people who only stand somewhere on their turn (THE-236): `here: <checks>` in their `== npc` block in
## lines/story_3d.txt, and `away: <checks>` for the other way round: gone while they all pass. While the checks fail they are gone: not seen, not talked to, not in the way. When their turn ends
## with Pip looking on they run along the streets to `runs_to: <npc id>`, all the way and in sight: always quicker than
## Pip, but never so far ahead that he loses them (they stop and look back). The one at `runs_to` only appears once the
## runner gets there, so the post-runner is never in two places and never pops up. Added by WorldMapHud, whose map knows
## the streets.

const RUN_SPEED := 13.0    ## flat out: nearly twice Pip's run (6.9), so he can't catch her
const LEAD_NEAR := 8.0     ## Pip this close or closer: flat out
const LEAD_FAR := 17.0     ## this far ahead she stops and waits, still in the picture
const LOST := 60.0         ## farther than this from Pip nobody sees: she is simply there
const SEEN_FROM := 25.0    ## farther than this from Pip nobody needs to see her go
const SHOUT_FROM := 35.0   ## Pip and Firefly shout after the post-runner from this near
const STRIDE := 2.8        ## metres a second the walk clip covers at its own speed
const AWAY := Vector2(1.0e5, 1.0e5)

var _host: Node3D
var _pip: Node3D
var _data: WorldMapData
var _tick := 0.0
var _running: Array[Dictionary] = []


func setup(host: Node3D, pip: Node3D, data: WorldMapData) -> void:
	_host = host
	_pip = pip
	_data = data


## True when `def` (an npc block) has no `here:`, or its checks pass, and is not `away:`.
static func is_here(def: Dictionary) -> bool:
	for chk in String(def.get("here", "")).split("+", false):
		if not QuestLog.passes(chk.strip_edges()):
			return false
	if not def.has("away"):
		return true
	for chk in String(def["away"]).split("+", false):
		if not QuestLog.passes(chk.strip_edges()):
			return true
	return false


func _process(delta: float) -> void:
	for i in range(_running.size() - 1, -1, -1):
		if not _run(_running[i], delta):
			_running.remove_at(i)
	_tick -= delta
	var story: Story3D = _host.get("_story")
	if _tick > 0.0 or story == null or story.busy:
		return
	_tick = 0.2
	for n: Dictionary in _host.get("_active_npcs"):
		var id := String(n.get("story", ""))
		if id == "" or n.has("reacting") or n.has("swirl_node"):   # VisitorGroups takes those away and brings them back: with
			continue   # both at it, one could keep the other's nowhere as their place, and that visitor could never be woken
		var def := story.npc_def(id)
		if not def.has("here") and not def.has("away"):
			continue
		var here := is_here(def) and not _coming(id)
		if not n.has("node"):
			_spot(n, here)
			continue
		if here:
			n["seen"] = true
		if here and n.has("away"):
			_back(n)
		elif not here and not n.has("away"):
			_go(n, String(def.get("runs_to", "")))


## A talking spot with nobody of its own to show or hide (the bluebell glade): only its reach goes and comes.
func _spot(n: Dictionary, here: bool) -> void:
	if here and n.has("spot_at"):
		n["pos"] = n["spot_at"]
		n.erase("spot_at")
	elif not here and not n.has("spot_at"):
		n["spot_at"] = n["pos"]
		n["pos"] = Vector3(AWAY.x, 0.0, AWAY.y)


## Off they go: out of reach at once, and out of sight at once unless Pip is there to see them run.
func _go(n: Dictionary, runs_to: String) -> void:
	var at := Vector2(n["pos"].x, n["pos"].z)
	var first := not n.has("seen")   # the square has only just been built: they were never here
	n["away"] = {"pos": n["pos"], "wander": n["wander"]}
	n["pos"] = Vector3(AWAY.x, 0.0, AWAY.y)
	var w: Dictionary = n["wander"]
	n.erase("wander")   # NpcWander leaves them alone meanwhile
	if not (w["blocker"] as Dictionary).is_empty():
		w["blocker"]["c"] = AWAY
	var pip := Vector2(_pip.position.x, _pip.position.z)
	if first or not _data.story_pos.has(runs_to) or at.distance_to(pip) > SEEN_FROM:
		_show(n["node"], false)
		return
	# a copy does the running: her square, and she with it, may be put away long before she arrives
	var body := (n["node"] as Node3D).duplicate() as Node3D
	_host.add_child(body)
	body.visible = true
	_show(n["node"], false)
	if not body.has_meta(&"flies"):   # a light has no shadow
		body.set_meta("blob", _host.call("_blob", body.position, 0.55))
	var anim := body.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim != null and w["walks"]:
		SharedClips.walk(anim)
	else:
		anim = null
	_running.append({"node": body, "anim": anim, "at": at, "to": runs_to, "path": _data.route(at, _data.story_pos[runs_to]),
			"i": 1, "turn": 1.0, "stuck": 0.0, "through": 0.0})


func _back(n: Dictionary) -> void:
	var was: Dictionary = n["away"]
	n.erase("away")
	n["pos"] = was["pos"]
	n["wander"] = was["wander"]
	if not (was["wander"]["blocker"] as Dictionary).is_empty():
		was["wander"]["blocker"]["c"] = Vector2(n["pos"].x, n["pos"].z)
	_put(n["node"], Vector2(n["pos"].x, n["pos"].z))
	_show(n["node"], true)


## Whether somebody is still on the way to where `id` stands.
func _coming(id: String) -> bool:
	return _running.any(func(r: Dictionary) -> bool: return r["to"] == id)


## Where the runner heading for `id` is now, or Vector2.INF when nobody is (QuestGuide points at her, not at the far end).
func on_the_way(id: String) -> Vector2:
	for r in _running:
		if r["to"] == id:
			return r["at"]
	return Vector2.INF


## Whether somebody carrying the post is running off with `pip` near enough to shout after her.
func after_letter(pip: Vector2) -> bool:
	return _running.any(func(r: Dictionary) -> bool:
		return String(r["to"]).begins_with("post_runner") and pip.distance_to(r["at"]) < SHOUT_FROM)


## One frame of running. False once she is there (or was put away with the scene).
func _run(r: Dictionary, delta: float) -> bool:
	if not is_instance_valid(r["node"]):
		return false
	var node: Node3D = r["node"]
	var path: PackedVector2Array = r["path"]
	var at: Vector2 = r["at"]
	var pip := Vector2(_pip.position.x, _pip.position.z)
	var ahead := at.distance_to(pip)
	if int(r["i"]) >= path.size() or ahead > LOST:
		var blob: Variant = (node.get_meta("blob") if node.has_meta("blob") else null)
		if is_instance_valid(blob):
			(blob as Node).queue_free()
		node.queue_free()
		return false
	var to: Vector2 = path[r["i"]]
	# Pip coming up from in front (he cut a corner) is no reason to stand and wait
	var waits := (to - at).dot(pip - at) < 0.0
	var speed := RUN_SPEED * (clampf(inverse_lerp(LEAD_FAR, LEAD_NEAR, ahead), 0.0, 1.0) if waits or ahead < LEAD_NEAR else 0.6)
	if ahead < LEAD_NEAR * 0.6:   # no time to go round things with Pip on her heels
		r["through"] = maxf(float(r["through"]), 0.4)
	var anim: AnimationPlayer = r["anim"]
	if anim != null:
		anim.speed_scale = speed / STRIDE
	var dir := pip - at   # stopped: she looks back at him
	if speed > 0.3:
		var next := _step(r, at, to, speed * delta, delta)
		if next.distance_to(to) < 1.2 and int(r["i"]) < path.size() - 1 or next.distance_to(to) < 0.3:
			r["i"] = int(r["i"]) + 1
		dir = next - at if next.distance_to(at) > 0.001 else to - at
		r["at"] = next
		_put(node, next)
	node.rotation.y = lerp_angle(node.rotation.y, atan2(dir.x, dir.y), minf(delta * 12.0, 1.0))
	return true


## The next spot on the way to `to`, round anything that stands in the way. After a second of getting nowhere she goes
## straight on through, since a runner stuck behind a barrel is worse than one who clips it. At once when Pip is close.
func _step(r: Dictionary, at: Vector2, to: Vector2, far: float, delta: float) -> Vector2:
	r["through"] = float(r["through"]) - delta
	var straight := at.move_toward(to, far)
	if float(r["through"]) > 0.0 or (r["node"] as Node).has_meta(&"flies"):
		return straight
	var way := (to - at).normalized()
	var next := at
	for off: float in [0.0, 0.5, 1.0, 1.5, -0.5, -1.0, -1.5]:
		var look := way.rotated(off * float(r["turn"]))
		if bool(_host.call("_npc_free", at + look * maxf(far, 0.5), {})):
			next = straight if off == 0.0 else at + look * far
			if off < 0.0:
				r["turn"] = -float(r["turn"])   # keep going round the same side
			break
	r["stuck"] = float(r["stuck"]) + delta if next.distance_to(to) > at.distance_to(to) - far * 0.3 else 0.0
	if float(r["stuck"]) > 1.0:
		r["stuck"] = 0.0
		r["through"] = 1.0
	return next


func _put(node: Node3D, p: Vector2) -> void:
	node.position = Vector3(p.x, float(_host.call("_ground_y", p.x, p.y)), p.y)
	var blob: Node3D = (node.get_meta("blob") if node.has_meta("blob") else null)
	if blob != null and is_instance_valid(blob):
		blob.position = Vector3(p.x, node.position.y + 0.12, p.y)


func _show(node: Node3D, on: bool) -> void:
	node.visible = on
	var blob: Node3D = (node.get_meta("blob") if node.has_meta("blob") else null)
	if blob != null and is_instance_valid(blob):
		blob.visible = on
