class_name NpcTurns
extends Node
## Story people who only stand somewhere on their turn (THE-236): `here: <checks>` in their `== npc` block in
## lines/story_3d.txt. While the checks fail they are gone: not seen, not talked to, not in the way. When their turn ends
## with Pip looking on they run off along the streets toward `runs_to: <npc id>` and are gone round the corner, so the
## post-runner is never in two places. Added by WorldMapHud, whose map knows the streets.

const RUN_SPEED := 8.5     ## faster than Pip, so she gets away
const RUN_TIME := 5.0      ## seconds until she is out of sight
const SEEN_FROM := 25.0    ## farther than this from Pip nobody needs to see her go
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


## True when `def` (an npc block) has no `here:`, or its checks pass.
static func is_here(def: Dictionary) -> bool:
	for chk in String(def.get("here", "")).split("+", false):
		if not QuestLog.passes(chk.strip_edges()):
			return false
	return true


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
		if id == "" or not n.has("node"):
			continue
		var def := story.npc_def(id)
		if not def.has("here"):
			continue
		var here := is_here(def)
		if here:
			n["seen"] = true
		if here and n.has("away"):
			_back(n)
		elif not here and not n.has("away"):
			_go(n, String(def.get("runs_to", "")))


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
	var anim: AnimationPlayer = w["anim"]
	if anim != null and w["walks"]:
		SharedClips.walk(anim)
		anim.speed_scale = 3.0
	_running.append({"n": n, "node": n["node"], "anim": anim, "t": RUN_TIME, "at": at, "path": _data.route(at, _data.story_pos[runs_to]), "i": 1})


func _back(n: Dictionary) -> void:
	var was: Dictionary = n["away"]
	n.erase("away")
	_running = _running.filter(func(r: Dictionary) -> bool: return r["n"] != n)
	n["pos"] = was["pos"]
	n["wander"] = was["wander"]
	if not (was["wander"]["blocker"] as Dictionary).is_empty():
		was["wander"]["blocker"]["c"] = Vector2(n["pos"].x, n["pos"].z)
	_put(n["node"], Vector2(n["pos"].x, n["pos"].z))
	_show(n["node"], true)


## One frame of running. False once they are gone.
func _run(r: Dictionary, delta: float) -> bool:
	if not is_instance_valid(r["node"]):
		return false
	var node: Node3D = r["node"]
	r["t"] = float(r["t"]) - delta
	var path: PackedVector2Array = r["path"]
	var at: Vector2 = r["at"]
	if float(r["t"]) <= 0.0 or int(r["i"]) >= path.size():
		var anim: AnimationPlayer = r["anim"]
		if anim != null:
			anim.speed_scale = 1.0
			SharedClips.freeze(anim)
		_show(node, false)
		return false
	var to: Vector2 = path[r["i"]]
	var next := at.move_toward(to, RUN_SPEED * delta)
	if next.distance_to(to) < 0.3:
		r["i"] = int(r["i"]) + 1
	if next.distance_to(at) > 0.001:
		var dir := next - at
		node.rotation.y = lerp_angle(node.rotation.y, atan2(dir.x, dir.y), minf(delta * 12.0, 1.0))
	r["at"] = next
	_put(node, next)
	return true


func _put(node: Node3D, p: Vector2) -> void:
	node.position = Vector3(p.x, float(_host.call("_ground_y", p.x, p.y)), p.y)
	var blob: Node3D = node.get_meta("blob", null)
	if blob != null and is_instance_valid(blob):
		blob.position = Vector3(p.x, node.position.y + 0.12, p.y)


func _show(node: Node3D, on: bool) -> void:
	node.visible = on
	var blob: Node3D = node.get_meta("blob", null)
	if blob != null and is_instance_valid(blob):
		blob.visible = on
