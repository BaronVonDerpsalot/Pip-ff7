class_name NpcRoutines
extends RefCounted
## Daily routines for villagers in a 3D square (docs/recipes/npc-routines.md). A routine is a short loop of plain-text
## steps (lines/routines.txt): leave_house, walk_to <spot>, chat_with <who> <chat>, wait, stroll_home. The manager binds
## each routine to a villager the district built (npc dicts with "node", "blk", "sq", "slot"), then moves only the ones
## near Pip. Far villagers stand still, so the cost stays a few microseconds a frame.
##
## The host (scripts/district_3d.gd) owns `_active_npcs`, `_active_blockers`, `_walkable_ground()` and `stand_y()`.

const FILE := "res://lines/routines.txt"
const ACTIVE_R := 34.0          ## metres from Pip inside which routines run
const WALK := 1.15              ## m/s
const SLOW := 0.8               ## m/s, the amble home
const STUCK_S := 5.0            ## seconds without getting closer before the watchdog fires
const CHAT_LINE_S := 2.4
const FACE_PIP_R := 5.0         ## a story person nearer than this to Pip stops and faces him
const BUBBLES := 8
const HEAR_R := 18.0            ## stall talk is only spoken this near Pip (metres), so far lines don't use up the bubbles
const STALL_SAY_S := 2.8
const WORDS_R := 10.0           ## talk that isn't for Pip is read this near him,
const WORDS_REST := 4.0         ## one pair or one line of customers at a time, with this many seconds between
const STALL_RECENT := 12        ## a line said at a stall isn't heard there again until this many others have been
const QUEUE_MAX := 5            ## villagers in one line (the one being served counts); a sixth walks on
const QUEUE_GAP := 0.95         ## metres between people in a line
const QUEUE_PATIENCE := 45.0    ## seconds in a line before giving up (not counting the turn at the front)
const GY_STEP := 0.05           ## metres a villager moves before the ground under them is looked up again
const BLOCK_CELL := 4.0         ## metres: the side of a square of ground that keeps its own short list of blockers
const WADDLE_PER_M := 11.0      ## radians of the rocking step per metre, for bodies without a walk clip
const FAR_R := 20.0             ## beyond this from both Pip and the camera a villager is stepped every third tick
## Spot names that are worked out when the step starts (a fresh free point each day), so no spots table is needed.
const DYNAMIC_SPOTS := ["roam", "roam_far", "near", "center", "rim", "stall_any"]

## Tiers: 2 = all in range, 1 = nearest four at 15 Hz, 0 = off. The graphics preset (Quality.routine_tier) caps it.
var tier := 2
## Metres from Pip inside which villagers move. The probes widen it to run everyone at once.
var active_r := ACTIVE_R
## A bobbing cyan marker over each villager with a routine, so they can be found while testing (debug menu: "Mark routine villagers").
var show_markers := false

var host: Node3D
var spots: Dictionary = {}      # square id -> {name: Vector2}
var chats: Dictionary = {}      # chat id -> Array of [speaker, text]
var stall_talk: Dictionary = {}  # stall kind -> {"way" | "wait" | "buy" | "got": Array of lines}
var defs: Array[Dictionary] = []
var templates: Array[Dictionary] = []   # day patterns handed out to every villager without a routine of their own
var states: Array[Dictionary] = []
var errors: Array[String] = []
## Numbers the probe prints.
var stats := {"ticks": 0, "us": 0, "us_max": 0, "stuck": 0, "chats": 0, "loops": 0, "active_max": 0}

var _bind_t := 0.0
var _near: Array[Dictionary] = []   # states within reach of Pip, rebuilt with every bind
var _near_r := -1.0
var _ground_cache := {}
var _pip_seen := Vector2(1.0e7, 1.0e7)
var _circles := PackedFloat32Array()   # fixed round blockers: x, z, r squared
var things: Array[Dictionary] = []       ## blockers near Pip that a villager could find something to do at (NpcJobs.AT)
var left_out: Array[Node3D] = []         ## crates carried over and put down, oldest first
var _boxes: Array = []                  # fixed boxes: x, z, half width, half depth, yaw, reach squared
var _cells := {}                        # Vector2i -> [circles, boxes] that reach into that cell, filled when first asked
var _acc := 0.0
var _clock := 0.0
var _queues: Dictionary = {}       # "square|stall" -> {"keeper", "front", "dir", "line": Array of states, first is being served}
var _groups: Array[Dictionary] = []   # standing groups: {"sq", "pos", "cap", "r", "members": Array of states}
var _bubbles: Array[Label3D] = []
var _read: Variant = null       ## whose words are up: a state, or its queue
var _rest_till := 0.0
var _rng := RandomNumberGenerator.new()


static func parse(text: String) -> Dictionary:
	var out := {"spots": {}, "chats": {}, "stall_talk": {}, "routines": [], "templates": [], "errors": []}
	var kind := ""
	var key := ""
	var cur: Dictionary = {}
	var in_steps := false
	for raw in text.split("\n"):
		var line := raw.strip_edges()
		if line.begins_with("#") or line == "":
			continue
		if line.begins_with("=="):
			var head := line.substr(2).strip_edges().split(" ", false)
			kind = head[0] if head.size() > 0 else ""
			key = head[1] if head.size() > 1 else ""
			in_steps = false
			match kind:
				"spots":
					out["spots"][key] = {}
					cur = out["spots"][key]
				"chat":
					out["chats"][key] = []
					cur = {"lines": out["chats"][key]}
				"stall":
					out["stall_talk"][key] = {}
					cur = out["stall_talk"][key]
				"routine", "template":
					cur = {"id": key, "steps": [], "square": "", "who": "", "home": "", "loop": true, "delay": "0", "leash": 0.0}
					out["routines" if kind == "routine" else "templates"].append(cur)
				_:
					out["errors"].append("unknown block: " + line)
			continue
		match kind:
			"spots":
				var kv := line.split(":", true, 1)
				var xy := kv[1].strip_edges().split(",")
				if kv.size() == 2 and xy.size() == 2:
					cur[kv[0].strip_edges()] = Vector2(float(xy[0]), float(xy[1]))
				else:
					out["errors"].append("bad spot: " + line)
			"chat":
				var kv2 := line.split(":", true, 1)
				if kv2.size() == 2:
					(cur["lines"] as Array).append([kv2[0].strip_edges(), kv2[1].strip_edges()])
			"stall":
				var kv4 := line.split(":", true, 1)
				if kv4.size() == 2:
					if not cur.has(kv4[0].strip_edges()):
						cur[kv4[0].strip_edges()] = []
					(cur[kv4[0].strip_edges()] as Array).append(kv4[1].strip_edges())
			"routine", "template":
				if in_steps:
					cur["steps"].append(Array(line.split(" ", false)))
				elif line == "steps:":
					in_steps = true
				else:
					var kv3 := line.split(":", true, 1)
					if kv3.size() == 2:
						var v := kv3[1].strip_edges()
						match kv3[0].strip_edges():
							"loop": cur["loop"] = v != "no"
							"leash": cur["leash"] = float(v)
							_: cur[kv3[0].strip_edges()] = v
	return out


func setup(host_: Node3D) -> void:
	host = host_
	_rng.seed = 1971
	var d := parse(FileAccess.get_file_as_string(FILE))
	spots = d["spots"]
	chats = d["chats"]
	stall_talk = d["stall_talk"]
	errors.append_array(d["errors"])
	for r: Dictionary in d["routines"]:
		defs.append(r)
	for tm: Dictionary in d["templates"]:
		for k in maxi(1, int(tm.get("weight", "1"))):   # `weight: n` hands the pattern to n times as many villagers
			templates.append(tm)


## Called every frame by the district. `busy` is true while a conversation or cutscene holds the scene.
func tick(delta: float, pip_xz: Vector2, busy: bool) -> void:
	if host == null:
		return
	var eff := mini(tier, Quality.routine_tier())
	if eff == 0:
		return
	var t0 := Time.get_ticks_usec()
	if pip_xz.distance_to(_pip_seen) > 8.0:
		_pip_seen = pip_xz
		_bind_t = 0.0   # Pip came to a new part of the world: refresh the blockers around him now
	_bind_t -= delta
	if _bind_t <= 0.0:
		_bind_t = 0.5
		_bind()
	if eff == 1:
		_acc += delta
		if _acc < 1.0 / 15.0:
			return
		delta = _acc
		_acc = 0.0
	delta = minf(delta, 0.25)
	_clock += delta
	if active_r != _near_r:
		_near_r = active_r
		_rebuild_near()
	var live: Array[Dictionary] = []
	for s: Dictionary in _near:   # only those near Pip: the rest are looked at twice a second, in _bind
		if is_instance_valid(s["node"]) and not s["n"].has("fled") and (s["pos"].distance_to(pip_xz) < active_r or s["phase"] == "chat"):
			live.append(s)
		else:
			_hold_still(s)
	if eff == 1 and live.size() > 4:
		live.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["pos"].distance_to(pip_xz) < b["pos"].distance_to(pip_xz))
		live.resize(4)
	stats["active_max"] = maxi(stats["active_max"], live.size())
	# The camera sits about 17 m behind Pip, so a villager at the bottom of the screen is near the camera but far from
	# Pip: "far" has to mean far from both, or those villagers step at a third rate and look choppy.
	var cam := host.get("_cam") as Camera3D
	var cam_xz := Vector2(cam.global_position.x, cam.global_position.z) if cam != null else Vector2(INF, INF)
	for s: Dictionary in live:
		if not s.get("snapped", false):
			_snap_start(s)
		if s["pos"].distance_to(pip_xz) > FAR_R and s["pos"].distance_to(cam_xz) > FAR_R and s["phase"] != "chat":
			# far from Pip: a third of the steps, three times as long, so the walkers in view stay smooth and the rest are cheap
			s["acc"] = s.get("acc", 0.0) + delta
			s["skip"] = (s.get("skip", 0) + 1) % 3
			if s["skip"] != 0:
				continue
			NpcJobs.arms(s, false)
			_step(s, s["acc"], pip_xz, busy)
			s["acc"] = 0.0
		else:
			NpcJobs.arms(s, true)
			_step(s, delta, pip_xz, busy)
	_update_bubbles(pip_xz)
	_update_markers(pip_xz)
	var us := Time.get_ticks_usec() - t0
	stats["ticks"] += 1
	stats["us"] += us
	stats["us_max"] = maxi(stats["us_max"], us)


# --- Binding -----------------------------------------------------------------------------------------------------

func _bind() -> void:
	_refresh_blockers()
	var live_npcs: Array = host.get("_active_npcs")
	# drop states whose villager is gone (square unloaded): one pass to list who is alive, one over the states
	var alive := {}
	for n: Dictionary in live_npcs:
		var nd: Variant = n.get("node")
		if nd != null and is_instance_valid(nd):
			alive[(nd as Node).get_instance_id()] = true
	for i in range(states.size() - 1, -1, -1):
		var sn: Variant = states[i]["node"]
		if not is_instance_valid(sn) or not alive.has((sn as Node).get_instance_id()):
			_drop_bubble_for(states[i])
			_leave_attraction(states[i])
			states[i].erase("job")
			_free_marker(states[i])
			states[i]["def"]["_bound"] = false
			states.remove_at(i)
	for def: Dictionary in defs:
		if def.get("_bound", false):
			continue
		var n := _find_npc(def, live_npcs)
		if n.is_empty():
			continue
		def["_bound"] = true
		_make_state(def, n)
	_bind_templates(live_npcs)
	_rebuild_near()
	for s: Dictionary in _near:
		s.erase("gy_at")


## This villager has no more plans: out of any line, crowd or chat, and nobody waits for them (FartFolk: never getting up again).
func retire(n: Dictionary) -> void:
	for i in range(states.size() - 1, -1, -1):
		var s: Dictionary = states[i]
		if not is_same(s["n"], n):
			continue
		var with: Dictionary = s["partner"]
		if s["phase"] == "chat" and with.get("pos_of", "") == "walker":
			with["s"]["phase"] = with["s"].get("resume_phase", "wait")
		for o: Dictionary in states:
			if is_same((o["partner"] as Dictionary).get("n"), n):
				_release_bubble(o)
				o["partner"] = {}
				o["phase"] = "wait"
				o["t"] = 1.0
		_drop_bubble_for(s)
		_leave_attraction(s)
		NpcJobs.stop(s)
		_free_marker(s)
		s["def"]["_bound"] = false
		n.erase("routine")
		states.remove_at(i)
		_rebuild_near()
		return


## The states within reach of Pip (with a margin for the half second until the next look); everyone else stands frozen.
func _rebuild_near() -> void:
	var pip := _pip_seen
	var keep: Array[Dictionary] = []
	for s: Dictionary in states:
		if s["pos"].distance_to(pip) < active_r + 5.0 or s["phase"] == "chat" or pip.x > 1.0e6:
			keep.append(s)
		else:
			_leave_attraction(s)   # frozen far away: do not hold up a line or a group
			_hold_still(s)
			var m := s.get("marker") as Node3D
			if m != null:
				m.visible = false
	_near = keep


func _bind_templates(live_npcs: Array) -> void:
	if templates.is_empty():
		return
	# everyone else in a square or on a street gets a day pattern, picked by square and slot so it is the same every run
	for n: Dictionary in live_npcs:
		if n.has("routine") or n.has("story") or n.has("stall") or n.get("node") == null or FartFolk.stays_down(n):
			continue
		var sq := String(n.get("sq", ""))
		var slot := int(n.get("slot", -1))
		if sq == "" or slot < 0:
			continue
		var tm: Dictionary = templates[(slot + sq.hash()) % templates.size()]
		if not _when_ok(tm):
			continue
		var def: Dictionary = tm.duplicate()
		def["id"] = "%s_%s_%d" % [tm["id"], sq.replace(":", "").replace(".", ""), slot]
		def["square"] = sq
		def["tmpl"] = true
		_make_state(def, n)


## `when: <check> + <check>` on a routine or template (QuestLog checks, `ch:<id>` for a story chapter, `!` to negate): it
## binds to its villager only once they pass. Read each time the squares are bound, so a chapter that opens later
## starts the routine the next time a square is built.
static func _when_ok(def: Dictionary) -> bool:
	var w := String(def.get("when", ""))
	for chk in w.split("+", false):
		if not QuestLog.passes(chk.strip_edges()):
			return false
	return true


func _find_npc(def: Dictionary, live_npcs: Array) -> Dictionary:
	if not _when_ok(def):
		return {}
	var who: PackedStringArray = String(def["who"]).split(" ", false)
	if who.size() < 2:
		return {}
	for n: Dictionary in live_npcs:
		if n.has("routine") or FartFolk.stays_down(n):
			continue
		if who[0] == "stroller" and n.get("sq", "") == def["square"] and n.get("slot", -2) == int(who[1]):
			return n
		if who[0] == "npc" and n.get("story", "") == who[1]:
			return n
	return {}


func _make_state(def: Dictionary, n: Dictionary) -> void:
	var node := n.get("node") as Node3D
	if node == null:
		return
	var pos3: Vector3 = n["pos"]
	var s := {"def": def, "n": n, "node": node, "pos": Vector2(pos3.x, pos3.z), "step": 0, "phase": "start", "t": 0.0,
			"goal": Vector2.INF, "speed": WALK, "side": 1.0, "best": INF, "prog": 0.0, "dy": node.position.y - float(host.call("stand_y", pos3.x, pos3.z)),
			"scale": node.scale, "blob": (node.get_meta("blob") if node.has_meta("blob") else null), "blk": n.get("blk", {}), "anim": _anim(node),
			"story": String(n.get("story", "")) != "", "origin": Vector2(pos3.x, pos3.z), "home": Vector2.INF,
			"pace": 0.85 + 0.3 * float(absi(String(n.get("sq", "")).hash() + int(n.get("slot", 0)) * 7919) % 100) / 100.0, "stall_pick": -1, "repicks": 0,
			"partner": {}, "chat_i": 0, "chat_t": 0.0, "bubble": -1, "loops": 0, "inside": false, "yaw": node.rotation.y}
	if _pip_seen.x > 1.0e6 or s["pos"].distance_to(_pip_seen) < active_r:
		_snap_start(s)   # near enough that the blockers around are known; farther ones snap when they come into range
	n["routine"] = def["id"]
	var home_name := String(def["home"])
	if home_name != "":
		s["home"] = _dynamic_spot(s, "rim") if home_name == "rim" else _spot(s, home_name)
		if s["home"] == Vector2.INF:
			errors.append("routine %s: unknown home %s" % [def["id"], home_name])
		elif not QuestNudge.unmet().has(String(n.get("story", ""))):   # somebody to meet is out from the start
			_hide(s)
			s["phase"] = "delay"
			var dl := String(def["delay"]).split("-")
			s["t"] = _rng.randf_range(float(dl[0]), float(dl[dl.size() - 1]))
	if s["phase"] == "start":
		_begin(s)
	states.append(s)


## The builder scatters villagers at random, some into a pond or a prop: a villager starts from the nearest open ground.
## Done when they first come within range, when the blockers around them are known.
func _snap_start(s: Dictionary) -> void:
	s["snapped"] = true
	if s["inside"] or free_at(s["pos"]):
		return
	for k in 160:
		var q: Vector2 = s["pos"] + Vector2.from_angle(float(k) * 2.4) * (0.5 + 0.2 * k)
		if free_at(q) and _roomy(q):
			s["pos"] = q
			s["origin"] = q
			_apply(s)
			if s["phase"] in ["walk", "wait", "chat_go"]:
				_begin(s)   # the goal was picked from the old spot
			return


## Open ground all round (not a pocket between props, where a walker could not get out).
func _roomy(q: Vector2) -> bool:
	var open := 0
	for k in 8:
		if free_at(q + Vector2.from_angle(k * PI / 4.0) * 0.8):
			open += 1
	return open >= 7


func _anim(node: Node) -> AnimationPlayer:
	for c in node.find_children("*", "AnimationPlayer", true, false):
		return c as AnimationPlayer
	return null


# --- Spots ---------------------------------------------------------------------------------------------------------

func _spot(s: Dictionary, name: String) -> Vector2:
	var sq := String(s["def"]["square"])
	if name in DYNAMIC_SPOTS:
		return _dynamic_spot(s, name)
	if name == "home":
		return s["home"]
	if name == "origin":
		return s["origin"]
	if name.begins_with("stall_"):
		var idx := int(name.substr(6))
		for n: Dictionary in host.get("_active_npcs"):
			if n.get("sq", "") == sq and n.get("stall", -1) == idx and n.has("stand"):
				var st: Vector3 = n["stand"]
				return Vector2(st.x, st.z)
		return Vector2.INF
	var table: Dictionary = spots.get(sq, {})
	return table.get(name, Vector2.INF)


## A place worked out now: a free point somewhere in the villager's square (around where they started, on a street or in
## the open). Nothing is cached, so each day goes somewhere new. When nothing free is found the villager stays put.
func _dynamic_spot(s: Dictionary, name: String) -> Vector2:
	var sq := String(s["def"]["square"])
	var sqd: Dictionary = (host.get("squares") as Dictionary).get(sq, {})
	var c: Vector2 = s["origin"]
	var r := 14.0
	if not sqd.is_empty():
		c = sqd["c"]
		r = float(sqd["r"])
	match name:
		"center":
			return _pick(s, c, 0.0, minf(r * 0.2, 3.0))
		"roam":
			return _pick(s, c, r * 0.15, r * 0.7)
		"roam_far":
			return _pick(s, c, r * 0.6, r * 0.88)
		"rim_here":
			return _pick(s, c, r * 0.72, r * 0.9)
		"rim":
			# a gap in the ring of stalls: open ground from the middle out to the edge
			var gap := _pick(s, c, r * 0.72, r * 0.9, c)
			if gap != s["pos"] and not _clear_line(s["pos"], gap):
				# open from the middle but walled off from where they stand (a street villager heading for the door): try for one they can see
				for i in 10:
					var q := _pick(s, c, r * 0.72, r * 0.9, c)
					if q != s["pos"] and _clear_line(s["pos"], q):
						return q
			return gap
		"near":
			return _pick(s, s["pos"], 3.0, 7.0)
		"stall_any":
			var keepers: Array[Vector2] = []
			var idxs: Array[int] = []
			for n: Dictionary in host.get("_active_npcs"):
				if n.get("sq", "") == sq and n.has("stall") and n.has("stand") and String(n.get("story", "")) == "":
					var st: Vector3 = n["stand"]
					if free_at(Vector2(st.x, st.z)) and _clear_line(s["pos"], Vector2(st.x, st.z)):
						keepers.append(Vector2(st.x, st.z))
						idxs.append(int(n["stall"]))
			if keepers.is_empty():
				return _pick(s, c, 0.0, minf(r * 0.3, 4.0))
			if s["stall_pick"] < 0 or not idxs.has(s["stall_pick"]):
				s["stall_pick"] = idxs[_rng.randi() % idxs.size()]
			return keepers[idxs.find(s["stall_pick"])]
	return Vector2.INF


## A free point in the ring rmin..rmax around c that the villager can see across open ground from `from` (so it is not
## walled in behind stalls). Stays put when there is none.
func _dynamic_step(s: Dictionary) -> bool:
	var st: Array = s["def"]["steps"][s["step"]]
	return st[0] == "walk_to" and st.size() > 1 and st[1] in DYNAMIC_SPOTS


func _pick(s: Dictionary, c: Vector2, rmin: float, rmax: float, from := Vector2.INF) -> Vector2:
	var src: Vector2 = s["pos"] if from == Vector2.INF else from
	for i in 14:
		var p := c + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(rmin, maxf(rmax, rmin + 0.1))
		if free_at(p) and (p - s["pos"]).length() > 1.0 and _clear_line(src, p):
			return p
	return s["pos"]


func _clear_line(a: Vector2, b: Vector2) -> bool:
	var d := b - a
	var n := int(d.length() / 0.4)
	for k in range(1, n + 1):
		if not free_at(a + d * (float(k) / float(n + 1))):
			return false
	return true


## Free for a walking villager: on ground and clear of every fixed blocker (other walkers are ignored; they slip past).
func free_at(p: Vector2) -> bool:
	var key := Vector2i(floori(p.x * 4.0), floori(p.y * 4.0))   # the ground never changes: ask the district once per quarter metre
	var g: Variant = _ground_cache.get(key)
	if g == null:
		g = host.call("_walkable_ground", Vector2((key.x + 0.5) * 0.25, (key.y + 0.5) * 0.25))
		if _ground_cache.size() > 60000:
			_ground_cache.clear()
		_ground_cache[key] = g
	if not g:
		return false
	var at := Vector2i(floori(p.x / BLOCK_CELL), floori(p.y / BLOCK_CELL))
	var cell: Array = _cells[at] if _cells.has(at) else _cell(at)
	var cc: PackedFloat32Array = cell[0]
	for i in range(0, cc.size(), 3):
		var dx := p.x - cc[i]
		var dy := p.y - cc[i + 1]
		if dx * dx + dy * dy < cc[i + 2]:
			return false
	for bx: Array in cell[1]:
		var dx2: float = p.x - bx[0]
		var dy2: float = p.y - bx[1]
		if dx2 * dx2 + dy2 * dy2 > bx[5]:
			continue
		var local := Vector2(dx2, dy2).rotated(bx[4])
		if absf(local.x) < bx[2] and absf(local.y) < bx[3]:
			return false
	return true


## The blockers that could touch anywhere in one cell: a walker asks about the few near it, not every prop in the town.
func _cell(at: Vector2i) -> Array:
	var x := (at.x + 0.5) * BLOCK_CELL
	var y := (at.y + 0.5) * BLOCK_CELL
	var half := BLOCK_CELL * 0.7072   # centre to corner
	var cc := PackedFloat32Array()
	var bb: Array = []
	for i in range(0, _circles.size(), 3):
		var reach := sqrt(_circles[i + 2]) + half
		var dx := x - _circles[i]
		var dy := y - _circles[i + 1]
		if dx * dx + dy * dy < reach * reach:
			cc.append(_circles[i])
			cc.append(_circles[i + 1])
			cc.append(_circles[i + 2])
	for bx: Array in _boxes:
		var reach2: float = sqrt(bx[5]) + half
		var dx2: float = x - bx[0]
		var dy2: float = y - bx[1]
		if dx2 * dx2 + dy2 * dy2 <= reach2 * reach2:
			bb.append(bx)
	_cells[at] = [cc, bb]
	return _cells[at]


## The fixed blockers (buildings, props) in a flat form, refreshed with every bind; walkers are ignored, so only these count.
func _refresh_blockers() -> void:
	var cc := PackedFloat32Array()
	var bb: Array = []
	var odd: Array[Dictionary] = []
	var near := active_r + 20.0
	for b: Dictionary in host.get("_active_blockers"):
		if b.has("mover"):
			continue
		var c: Vector2 = b["c"]
		if _pip_seen.x < 1.0e6 and near < 1.0e5 and c.distance_squared_to(_pip_seen) > near * near:
			continue   # nobody near enough to walk there is moving
		if b.has("house") or NpcJobs.AT.has(b.get("word", "")):
			odd.append(b)
		if b.has("r"):
			var r: float = b["r"]
			cc.append_array([c.x, c.y, r * r])
		else:
			var hx: float = b["hx"]
			var hz: float = b["hz"]
			bb.append([c.x, c.y, hx, hz, deg_to_rad(float(b["yaw"])), (hx + hz) * (hx + hz)])
	_circles = cc
	_boxes = bb
	_cells.clear()
	things = odd
	for i in range(left_out.size() - 1, -1, -1):
		var gone := not is_instance_valid(left_out[i])
		if gone or i < left_out.size() - NpcJobs.LEFT_MAX or Vector2(left_out[i].global_position.x, left_out[i].global_position.z).distance_to(_pip_seen) > active_r:
			if not gone:
				left_out[i].queue_free()
			left_out.remove_at(i)


## How far the day has got: 0 morning, 1 golden (DayClock).
func day_part() -> float:
	var d: Variant = host.get("_day")
	return DayClock.NOON if d == null else float(d)


# --- Steps ---------------------------------------------------------------------------------------------------------

func _step(s: Dictionary, dt: float, pip: Vector2, busy: bool) -> void:
	var is_story: bool = s["story"]
	if float(s.get("say_t", 0.0)) > 0.0:
		s["say_t"] -= dt
		if s["say_t"] <= 0.0:
			_release_bubble(s)
	if (s["n"] as Dictionary).has("reacting"):
		NpcJobs.pause(self, s, dt)
		return   # Pip has just said hello, or worse (NpcReact)
	NpcJobs.resume(s)
	# a conversation or cutscene holds everyone; the story person turns to Pip. Walking resumes afterwards.
	if busy and not (s["phase"] == "work" and s.has("job") and s["job"]["stage"] == "do" and not is_story):   # whoever is at work gets on with it
		_idle(s, true)
		if is_story:
			_face(s, pip, dt)
		return
	if is_story and s["pos"].distance_to(pip) < FACE_PIP_R and s["phase"] != "chat":
		_idle(s, true)
		_face(s, pip, dt)
		return
	match s["phase"]:
		"delay":
			s["t"] -= dt
			if s["t"] <= 0.0:
				_begin(s)
		"appear":
			s["t"] -= dt
			var k := clampf(1.0 - s["t"] / 0.45, 0.0, 1.0)
			_set_scale(s, k)
			if s["t"] <= 0.0:
				_next(s)
		"vanish":
			s["t"] -= dt
			var k2 := clampf(s["t"] / 0.45, 0.0, 1.0)
			_set_scale(s, k2)
			if s["t"] <= 0.0:
				_hide(s)
				_next(s)
		"wait":
			_idle(s, true)
			s["t"] -= dt
			if s["t"] <= 0.0:
				_next(s)
		"walk":
			if _walk(s, s["goal"], s["speed"], dt):
				if s.get("home_after", false):
					s["home_after"] = false
					s["phase"] = "vanish"
					s["t"] = 0.45
					_idle(s, true)
				else:
					_next(s)
		"work":
			if NpcJobs.step(self, s, dt):
				NpcJobs.stop(s)
				_next(s)
		"queue":
			_queue_step(s, dt)
		"group":
			_group_step(s, dt)
		"chat_go":
			_chat_go(s, dt)
		"chat":
			_chat(s, dt)
		"chat_hold":   # being talked to
			_idle(s, true, "chat")
		"say":
			_idle(s, true)
			s["t"] -= dt
			if s["t"] <= 0.0:
				_release_bubble(s)
				_next(s)
	_apply(s)


func _next(s: Dictionary) -> void:
	var steps: Array = s["def"]["steps"]
	s["step"] += 1
	if s["step"] >= steps.size():
		s["loops"] += 1
		stats["loops"] += 1
		if not s["def"]["loop"]:
			s["phase"] = "done"
			_idle(s, true)
			return
		s["step"] = 0
		s["stall_pick"] = -1
	s["repicks"] = 0
	_begin(s)


func _begin(s: Dictionary) -> void:
	var steps: Array = s["def"]["steps"]
	if steps.is_empty():
		s["phase"] = "done"
		return
	var st: Array = steps[s["step"]]
	var verb: String = st[0]
	s["best"] = INF
	s["prog"] = 0.0
	if verb in ["stroll_home", "enter_house"] and QuestNudge.unmet().has(String(s["n"].get("story", ""))):
		s["t"] = 5.0   # somebody the user is looking for stays out
		s["phase"] = "wait"
		_idle(s, true)
		return
	match verb:
		"leave_house":
			if String(s["def"]["home"]) == "rim" and s["inside"]:
				s["home"] = _dynamic_spot(s, "rim")
			if s["home"] == Vector2.INF or (not s["inside"] and QuestNudge.unmet().has(String(s["n"].get("story", "")))):
				_next(s)
				return
			s["pos"] = s["home"]
			_show(s)
			_set_scale(s, 0.0)
			s["phase"] = "appear"
			s["t"] = 0.45
			_apply(s)
		"enter_house":
			s["phase"] = "vanish"
			s["t"] = 0.45
			_idle(s, true)
		"walk_to", "stroll_home":
			var target := Vector2.INF
			if verb == "stroll_home":
				if String(s["def"]["home"]) == "rim":
					s["home"] = _dynamic_spot(s, "rim_here")
					if s["home"] == s["pos"]:
						s["home"] = _dynamic_spot(s, "rim")
				target = s["home"]
				s["home_after"] = true
				s["speed"] = SLOW * s["pace"]
			else:
				target = _spot(s, st[1] if st.size() > 1 else "")
				s["speed"] = WALK * s["pace"]
			if target == Vector2.INF:
				errors.append("routine %s: step %d has no spot (%s)" % [s["def"]["id"], s["step"], " ".join(st)])
				_next(s)
				return
			s["goal"] = target
			s["phase"] = "walk"
		"wait":
			var arg: String = st[1] if st.size() > 1 else "2"
			var parts := arg.split("-")
			s["t"] = _rng.randf_range(float(parts[0]), float(parts[parts.size() - 1]))
			s["phase"] = "wait"
			_idle(s, true)
		"say":
			s["t"] = 2.6
			s["phase"] = "say"
			var alts := " ".join(st.slice(1)).trim_prefix("\"").trim_suffix("\"").split("|")
			_grab_bubble(s, alts[_rng.randi() % alts.size()])
		"work":   # work <any | a job> <a-b>: finds something to do near by (NpcJobs)
			var span := String(st[2] if st.size() > 2 else "20-40").split("-")
			if NpcJobs.begin(self, s, String(st[1] if st.size() > 1 else "any"), Vector2(float(span[0]), float(span[span.size() - 1]))):
				s["phase"] = "work"
			else:
				_next(s)   # nothing wants doing here
		"queue":
			_begin_queue(s)
		"huddle", "gather":
			_begin_group(s, verb, st)
		"chat_with":
			s["phase"] = "chat_go"
			s["t"] = 16.0
			s["partner"] = {}
			s["goal"] = Vector2.INF
			s["chat_i"] = 0
		_:
			errors.append("routine %s: unknown step %s" % [s["def"]["id"], verb])
			_next(s)
			return


# --- Lines at stalls and shops, and standing groups (THE-229) --------------------------------------------------------
# A villager who `queue`s walks to a stall or shop front, joins the back of its line (up to QUEUE_MAX), shuffles forward as
# the line moves, is served for a few seconds and goes. `huddle` stands with two to four others in a small knot and
# `gather` joins a looser crowd round the middle of the square; each stays a while and leaves. Group and line slots
# are checked for open ground, so nobody is sent into a wall.

## Everything with a keeper in this square: stalls and shop windows. {"key", "keeper", "front", "idx"}.
func _attractions(sq: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for n: Dictionary in host.get("_active_npcs"):
		if n.get("sq", "") == sq and n.has("stall") and n.has("stand") and String(n.get("story", "")) == "":
			var st: Vector3 = n["stand"]
			var kp: Vector3 = n["pos"]
			out.append({"key": "%s|%d" % [sq, int(n["stall"])], "keeper": Vector2(kp.x, kp.z), "front": Vector2(st.x, st.z), "idx": int(n["stall"]),
					"kind": String(n.get("bark", "")).trim_prefix("bark_stall_"), "n": n})
	return out


func _begin_queue(s: Dictionary) -> void:
	var sq := String(s["def"]["square"])
	var best: Dictionary = {}
	var best_w := -1.0
	for a: Dictionary in _attractions(sq):
		var q: Dictionary = _queues.get(a["key"], {})
		var line: Array = q.get("line", [])
		if line.size() >= QUEUE_MAX or not free_at(a["front"]) or not _clear_line(s["pos"], a["front"]):
			continue
		var w := (1.0 + 1.5 * line.size()) * _rng.randf_range(0.6, 1.4)   # a crowd draws a crowd
		if w > best_w:
			best_w = w
			best = a
	if best.is_empty():
		_next(s)   # every line is long or out of reach: carry on with the day
		return
	var q2: Dictionary = _queues.get(best["key"], {})
	if q2.is_empty():
		q2 = {"keeper": best["keeper"], "front": best["front"], "dir": (best["front"] - best["keeper"]).normalized(), "line": [],
				"kind": best["kind"], "n": best["n"], "recent": [], "hush": 0.0}
		_queues[best["key"]] = q2
	NpcJobs.let_go(s)   # what they bought last time is at home by now
	(q2["line"] as Array).append(s)
	s["q"] = q2
	s["qi"] = -1
	s["t"] = QUEUE_PATIENCE
	s["serve"] = -1.0
	s["phase"] = "queue"
	s["said"] = []
	s["chatter"] = _rng.randf_range(0.2, 1.6)   # something to say on the way there
	s["bought"] = false
	s["n"]["in_line"] = true


func _queue_slot(q: Dictionary, i: int) -> Vector2:
	var dir: Vector2 = q["dir"]
	var perp := Vector2(-dir.y, dir.x)
	var p: Vector2 = q["front"] + dir * QUEUE_GAP * float(i) + perp * 0.22 * sin(float(i) * 2.3)
	if not free_at(p):
		for off in [0.7, -0.7, 1.4, -1.4]:
			var alt: Vector2 = p + perp * float(off)
			if free_at(alt):
				return alt
	return p


func _queue_step(s: Dictionary, dt: float) -> void:
	var q: Dictionary = s.get("q", {})
	var line: Array = q.get("line", [])
	var i := line.find(s)
	if i < 0:
		_end_queue(s)
		return
	var slot := _queue_slot(q, i)
	if s["qi"] != i:
		s["qi"] = i
		s["best"] = INF
		s["prog"] = 0.0
	s["chatter"] -= dt
	if s["pos"].distance_to(slot) > 0.3 and s["serve"] < 0.0:
		if s["chatter"] <= 0.0 and (s["said"] as Array).is_empty() and s["pos"].distance_to(q["front"]) > 2.5:
			s["chatter"] = _rng.randf_range(5.0, 9.0) if _stall_say(s, "way") else 0.8
		_walk(s, slot, WALK * s["pace"], dt)
		if s["prog"] > 2.5:
			_end_queue(s)   # a prop in the way: not stuck, just give up on this line
		return
	_idle(s, true)
	_face(s, q["keeper"], dt)
	if i > 0:
		if s["chatter"] <= 0.0:
			s["chatter"] = _rng.randf_range(6.0, 12.0) if _stall_say(s, "wait") else 0.8
		s["t"] -= dt
		if s["t"] <= 0.0:
			_end_queue(s)
		return
	if s["serve"] < 0.0:
		s["serve"] = _rng.randf_range(4.0, 8.0)
		stats["served"] = stats.get("served", 0) + 1
	s["serve"] -= dt
	if not s["bought"] and s["serve"] > 1.0:
		s["bought"] = _stall_say(s, "buy")
	if s["serve"] <= 0.0:
		_release_bubble(s)
		NpcJobs.buy(self, s, String(s["q"]["kind"]))
		var pleased := _rng.randf() < 0.6 and _stall_say(s, "got")
		_end_queue(s, pleased)


## Says something about this stall that nobody in its line has said or is saying, one voice at a time. `what` is way (coming up),
## wait (in the line), buy (at the front) or got (leaving with it). False when it isn't the moment.
func _stall_say(s: Dictionary, what: String) -> bool:
	var q: Dictionary = s["q"]
	if _clock < float(q["hush"]) or s["pos"].distance_to(_pip_seen) > HEAR_R + 8.0:
		return false
	var taken := {}
	for other: Dictionary in q["line"]:
		for text: String in other["said"]:
			taken[text] = true
	for b in _bubbles:
		if b.has_meta("owner"):
			taken[b.text] = true
	var fresh: Array[String] = []
	var again: Array[String] = []
	for kind: String in [q["kind"], "any"]:
		for text: String in (stall_talk.get(kind, {}) as Dictionary).get(what, []):
			if not taken.has(text):
				(again if (q["recent"] as Array).has(text) else fresh).append(text)
	var from := fresh if not fresh.is_empty() else again
	if from.is_empty():
		return false
	var line := from[_rng.randi() % from.size()]
	_grab_bubble(s, line)
	if s["bubble"] < 0:
		return false
	s["say_t"] = STALL_SAY_S
	(s["said"] as Array).append(line)
	(q["recent"] as Array).append(line)
	if (q["recent"] as Array).size() > STALL_RECENT:
		(q["recent"] as Array).pop_front()
	q["hush"] = _clock + STALL_SAY_S * 0.6
	stats["stall_lines"] = stats.get("stall_lines", 0) + 1
	return true


## Whether somebody is being served by, or chatting with, this keeper (StallKeepers).
func at_counter(keeper: Dictionary) -> bool:
	for q: Dictionary in _queues.values():
		if is_same(q["n"], keeper) and not (q["line"] as Array).is_empty() and float(q["line"][0]["serve"]) > 0.0:
			return true
	for s: Dictionary in _near:
		if s["phase"] == "chat" and is_same((s["partner"] as Dictionary).get("n"), keeper):
			return true
	return false


func _end_queue(s: Dictionary, talking := false) -> void:
	_leave_attraction(s)
	if not talking:
		_release_bubble(s)
	s["serve"] = -1.0
	_next(s)


func _begin_group(s: Dictionary, verb: String, st: Array) -> void:
	var sq := String(s["def"]["square"])
	var cap := 4 if verb == "huddle" else 8
	var g: Dictionary = {}
	var best := 14.0
	for o: Dictionary in _groups:
		if o["sq"] == sq and o["kind"] == verb and (o["members"] as Array).size() < o["cap"]:
			var d: float = (o["pos"] as Vector2).distance_to(s["pos"])
			if d < best:
				best = d
				g = o
	if g.is_empty() or (verb == "huddle" and _rng.randf() < 0.15):
		var at := Vector2.INF
		if verb == "gather":
			var sqd: Dictionary = (host.get("squares") as Dictionary).get(sq, {})
			at = sqd["c"] if not sqd.is_empty() else _dynamic_spot(s, "roam")
		else:
			at = _dynamic_spot(s, "roam" if _rng.randf() < 0.7 else "near")
		if at == Vector2.INF:
			_next(s)
			return
		g = {"sq": sq, "kind": verb, "pos": at, "cap": cap, "members": []}
		_groups.append(g)
	var slot := _group_slot(s, g)
	if slot == Vector2.INF:
		_next(s)   # no room round them: skip
		return
	(g["members"] as Array).append(s)
	stats["group_max"] = maxi(stats.get("group_max", 0), (g["members"] as Array).size())
	var dw := String(st[1]) if st.size() > 1 else "20-40"
	var parts := dw.split("-")
	s["g"] = g
	s["goal"] = slot
	s["dwell"] = _rng.randf_range(float(parts[0]), float(parts[parts.size() - 1]))
	s["t"] = 0.0
	s["gsay"] = _rng.randf_range(4.0, 12.0)
	s["best"] = INF
	s["prog"] = 0.0
	s["phase"] = "group"


## An open spot round the group's middle for the next member (their place is the order they came, spread round the ring).
func _group_slot(s: Dictionary, g: Dictionary) -> Vector2:
	var members: Array = g["members"]
	var k := members.size()
	var at: Vector2 = g["pos"]
	var base_r := 1.0 if g["kind"] == "huddle" else 2.4
	for tries in 10:
		var ang := (float(k) + 0.37 * float(tries)) * 2.4 + float(absi(hash(g["pos"])) % 7)
		var rr := base_r + 0.35 * float(k / 4) + 0.25 * float(tries / 3)
		var p := at + Vector2.from_angle(ang) * rr
		if free_at(p) and _clear_line(s["pos"], p):
			return p
	return Vector2.INF


func _group_step(s: Dictionary, dt: float) -> void:
	var g: Dictionary = s.get("g", {})
	if g.is_empty() or not (g["members"] as Array).has(s):
		_end_group(s)
		return
	var slot: Vector2 = s["goal"]
	if s["pos"].distance_to(slot) > 0.3 and s["t"] <= 0.0:
		_walk(s, slot, WALK * s["pace"], dt)
		if s["prog"] > 2.5:
			_end_group(s)
		return
	_idle(s, true)
	_face(s, g["pos"], dt)
	s["t"] += dt
	if g["kind"] == "huddle" and (g["members"] as Array).size() > 1:
		s["gsay"] -= dt
		if s["gsay"] <= 0.0:
			s["gsay"] = _rng.randf_range(9.0, 18.0)
			_grab_bubble(s, ["Mm-hm.", "Is that so?", "Did you hear?", "Ha!", "Never!", "Well, I never."][_rng.randi() % 6])
		elif s["gsay"] < 6.9 and s["bubble"] >= 0 and s["gsay"] > 5.0:
			_release_bubble(s)
	if s["t"] >= s["dwell"]:
		_end_group(s)


func _end_group(s: Dictionary) -> void:
	_leave_attraction(s)
	_release_bubble(s)
	_next(s)


## Takes the villager out of any line or group (done, gave up, or frozen far from Pip).
func _leave_attraction(s: Dictionary) -> void:
	var q: Dictionary = s.get("q", {})
	if not q.is_empty():
		(q["line"] as Array).erase(s)
		s.erase("q")
		s["n"].erase("in_line")
	var g: Dictionary = s.get("g", {})
	if not g.is_empty():
		(g["members"] as Array).erase(s)
		if (g["members"] as Array).is_empty():
			_groups.erase(g)
		s.erase("g")


# --- Walking ---------------------------------------------------------------------------------------------------------

## Moves one step toward goal; true on arrival (or when the watchdog gave up and put the villager there).
func _walk(s: Dictionary, goal: Vector2, speed: float, dt: float) -> bool:
	var pos: Vector2 = s["pos"]
	var to := goal - pos
	var d := to.length()
	if d < 0.2 or (s["prog"] > 1.5 and d < 1.5):   # close enough once the last metre is squeezed between props
		_idle(s, false)
		return true
	var dir := to / d
	var step_len := minf(speed * dt, d)
	var look := minf(maxf(step_len, 0.55), d)
	var sd: float = s["side"]
	var moved := false
	for ang in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9, 2.6]:
		var a: float = float(ang) * sd
		var cand := dir.rotated(a)
		if free_at(pos + cand * look) and free_at(pos + cand * step_len):
			s["pos"] = pos + cand * step_len
			if absf(a) > 0.01:
				s["side"] = signf(a)
			_face_dir(s, cand, dt)
			moved = true
			break
	_idle(s, not moved)
	if d < s["best"] - 0.04:
		s["best"] = d
		s["prog"] = 0.0
	else:
		s["prog"] += dt
		if s["prog"] > 2.0 and s["repicks"] < 3 and s["phase"] == "walk" and not s.get("home_after", false) and (not free_at(goal) or _dynamic_step(s)):
			# the spot was picked before a prop there was built, or is walled off: pick another
			s["repicks"] += 1
			_begin(s)
			return false
		if s["prog"] > 3.0 and s.get("home_after", false) and String(s["def"]["home"]) == "rim":
			s["home"] = pos   # the street way out is blocked: slip away where they stand
			s["goal"] = pos
			return false
		if s["prog"] > STUCK_S:
			# the watchdog: count it (the probe fails on any) and put the villager on the spot so the day carries on
			stats["stuck"] += 1
			errors.append("STUCK %s %s step %d at (%.1f, %.1f) going to (%.1f, %.1f)" % [s["def"]["id"], s["phase"], s["step"], pos.x, pos.y, goal.x, goal.y])
			s["pos"] = goal if free_at(goal) else (s["home"] if s["home"] != Vector2.INF else s["origin"])
			return true
	return false


func _face_dir(s: Dictionary, dir: Vector2, dt: float) -> void:
	var node: Node3D = s["node"]
	node.rotation.y = lerp_angle(node.rotation.y, atan2(dir.x, dir.y), minf(1.0, dt * 8.0))


func _face(s: Dictionary, at: Vector2, dt: float) -> void:
	var d: Vector2 = at - s["pos"]
	if d.length() > 0.05:
		_face_dir(s, d.normalized(), dt)


## Standing (breathing, or `clip`: a shared clip such as "chat") or walking.
func _idle(s: Dictionary, standing: bool, clip := "") -> void:
	var a: AnimationPlayer = s["anim"]
	if a != null:
		if standing:
			SharedClips.stand(a, clip)
		else:
			SharedClips.walk(a)
	else:
		s["waddle"] = not standing


## Nobody steps this one now (too far from Pip), so it must not go on walking on the spot (THE-294).
func _hold_still(s: Dictionary) -> void:
	var a: Variant = s["anim"]
	if a != null and is_instance_valid(a) and not s["n"].has("fled") and not s["n"].has("reacting"):
		SharedClips.freeze(a as AnimationPlayer)


func _set_scale(s: Dictionary, k: float) -> void:
	var node: Node3D = s["node"]
	node.scale = (s["scale"] as Vector3) * maxf(k, 0.001)
	var blob: Node3D = s["blob"]
	if blob != null and is_instance_valid(blob):
		blob.scale = Vector3.ONE * maxf(k, 0.001)


func _hide(s: Dictionary) -> void:
	s["inside"] = true
	s["n"]["inside"] = true
	NpcJobs.let_go(s)
	(s["node"] as Node3D).visible = false
	var blob: Node3D = s["blob"]
	if blob != null and is_instance_valid(blob):
		blob.visible = false
	if not (s["blk"] as Dictionary).is_empty():
		s["blk"]["c"] = Vector2(1.0e5, 1.0e5)
	if s["home"] != Vector2.INF:
		s["pos"] = s["home"]
	_apply(s)


func _show(s: Dictionary) -> void:
	s["inside"] = false
	s["n"].erase("inside")
	(s["node"] as Node3D).visible = true
	var blob: Node3D = s["blob"]
	if blob != null and is_instance_valid(blob):
		blob.visible = true


## Puts the node, shadow, blocker and the district's npc record where the routine says.
func _apply(s: Dictionary) -> void:
	var pos: Vector2 = s["pos"]
	var up := 0.0
	if s.has("seat"):   # on the bench, while `pos` keeps to the open ground in front of it
		var k := smoothstep(0.0, 1.0, float(s["seat"]["k"]))
		pos = pos.lerp(s["seat"]["to"], k)
		up = float(s["seat"]["lift"]) * k + 0.18 * sin(k * PI)   # a little hop up, and down again
	# Finding the ground under a spot was about half the cost of a tick, so a villager keeps their last answer until
	# they've gone GY_STEP from where they asked. _bind forgets it twice a second, in case the land was built since.
	if not s.has("gy_at") or pos.distance_squared_to(s["gy_at"]) > GY_STEP * GY_STEP:
		s["gy_at"] = pos
		s["gy"] = host.call("stand_y", pos.x, pos.y)
	var gy: float = s["gy"]
	var node: Node3D = s["node"]
	var hop := 0.0
	if s["anim"] == null:   # a goose has no walk to play: she rocks from foot to foot as she goes, and doesn't slide
		var on: bool = s.get("waddle", false)
		s["gone"] = float(s.get("gone", 0.0)) + Vector2(node.position.x, node.position.z).distance_to(pos)
		var beat := sin(float(s["gone"]) * WADDLE_PER_M)
		node.rotation.z = beat * 0.13 if on else lerpf(node.rotation.z, 0.0, 0.2)
		hop = absf(beat) * 0.04 if on else 0.0
	node.position = Vector3(pos.x, gy + s["dy"] + hop + up, pos.y)
	var blob: Node3D = s["blob"]
	if blob != null and is_instance_valid(blob):
		blob.position = Vector3(pos.x, gy + 0.04, pos.y)
	if not s["inside"] and not (s["blk"] as Dictionary).is_empty():
		s["blk"]["c"] = pos
	s["n"]["pos"] = Vector3(pos.x, gy, pos.y)


# --- Chats -------------------------------------------------------------------------------------------------------------

func _partner_of(s: Dictionary, who: String) -> Dictionary:
	var sq := String(s["def"]["square"])
	if who == "stall_any":
		if s["stall_pick"] < 0:
			return {}
		who = "stall_%d" % s["stall_pick"]
	if who == "near":
		var best := {}
		var best_d := 8.0
		for o: Dictionary in states:
			if o != s and not o["inside"] and String(o["def"]["square"]) == sq and not o["story"] \
					and o["phase"] != "chat" and o["phase"] != "chat_go" and o["phase"] != "chat_hold":
				var d: float = o["pos"].distance_to(s["pos"])
				if d < best_d:
					best_d = d
					best = {"s": o, "n": o["n"], "pos_of": "walker"}
		return best
	if who.begins_with("stall_"):
		var idx := int(who.substr(6))
		for n: Dictionary in host.get("_active_npcs"):
			if n.get("sq", "") == sq and n.get("stall", -1) == idx and String(n.get("story", "")) == "":
				return {"n": n, "pos_of": "stall"}
		return {}
	for o: Dictionary in states:
		if o["def"]["id"] == who and o != s and not o["inside"] and o["phase"] != "chat" and o["phase"] != "chat_go" and o["phase"] != "chat_hold":
			return {"s": o, "n": o["n"], "pos_of": "walker"}
	return {}


## A chat id ending in * stands for any chat whose id starts with the rest (gossip* picks one of gossip_1, gossip_2 ...).
func _chat_lines(id: String) -> Array:
	if not id.ends_with("*"):
		return chats.get(id, [])
	var pre := id.trim_suffix("*")
	var keys: Array = []
	for k: String in chats:
		if k.begins_with(pre):
			keys.append(k)
	if keys.is_empty():
		return []
	return chats[keys[_rng.randi() % keys.size()]]


func _partner_xz(p: Dictionary) -> Vector2:
	var v: Vector3 = p["n"]["pos"]
	return Vector2(v.x, v.z)


func _chat_go(s: Dictionary, dt: float) -> void:
	var st: Array = s["def"]["steps"][s["step"]]
	s["t"] -= dt
	var p: Dictionary = s["partner"]
	if p.is_empty():
		p = _partner_of(s, st[1] if st.size() > 1 else "")
		s["partner"] = p
		if p.is_empty():
			# nobody to talk to right now (partner is indoors or busy): skip the chat
			_next(s)
			return
	var pp := _partner_xz(p)
	var near_r := 3.6 if p["pos_of"] == "stall" else 2.0   # a keeper is behind the counter
	if (p["pos_of"] == "walker" and (p["s"]["inside"] or p["s"]["phase"] == "chat_go")) or s["t"] <= 0.0:
		s["partner"] = {}
		_next(s)
		return
	if s["pos"].distance_to(pp) <= near_r:
		var lines: Array = _chat_lines(st[2] if st.size() > 2 else "")
		if lines.is_empty():
			errors.append("routine %s: unknown chat %s" % [s["def"]["id"], " ".join(st)])
			_next(s)
			return
		s["phase"] = "chat"
		s["chat_i"] = 0
		s["chat_t"] = 0.0
		s["chat_lines"] = lines
		if p["pos_of"] == "walker":
			var o: Dictionary = p["s"]
			o["resume_phase"] = o["phase"]
			o["phase"] = "chat_hold"
			_idle(o, true, "chat")
		stats["chats"] += 1
		_idle(s, true, "talk")
		return
	if s["prog"] > 2.5:
		# no way through to them (a prop in between): give up on this chat, it is not a stuck villager
		s["partner"] = {}
		_next(s)
		return
	var goal := pp
	if p["pos_of"] == "stall":
		goal = _spot(s, "stall_%d" % int(p["n"].get("stall", 0)))
		if goal == Vector2.INF:
			_next(s)
			return
	else:
		goal = pp + (s["pos"] - pp).normalized() * 1.4
	_walk(s, goal, WALK, dt)


func _chat(s: Dictionary, dt: float) -> void:
	var p: Dictionary = s["partner"]
	var pp := _partner_xz(p)
	_face(s, pp, dt)
	var partner_node := p["n"]["node"] as Node3D
	if p["pos_of"] == "walker":
		_face(p["s"], s["pos"], dt)
	elif partner_node != null:
		var d: Vector2 = s["pos"] - pp
		partner_node.rotation.y = lerp_angle(partner_node.rotation.y, atan2(d.x, d.y), minf(1.0, dt * 6.0))
	s["chat_t"] -= dt
	if s["chat_t"] <= 0.0:
		var lines: Array = s["chat_lines"]
		if s["chat_i"] >= lines.size():
			_release_bubble(s)
			if p["pos_of"] == "walker":
				var o: Dictionary = p["s"]
				o["phase"] = o.get("resume_phase", "wait")
				_idle(o, false)
			s["partner"] = {}
			_next(s)
			return
		var first_speaker: String = lines[0][0]
		var line: Array = lines[s["chat_i"]]
		_say_bubble(s, line[1], line[0] == first_speaker, p)
		s["chat_i"] += 1
		s["chat_t"] = CHAT_LINE_S
	_apply(s)


# --- Speech bubbles (a few Label3Ds, only near Pip) --------------------------------------------------------------------

func _grab_bubble(s: Dictionary, text: String) -> void:
	_release_bubble(s)
	for i in BUBBLES:
		if i >= _bubbles.size():
			_bubbles.append(_make_bubble())
		var b := _bubbles[i]
		if not b.has_meta("owner"):
			b.set_meta("owner", s)
			b.set_meta("target", s["node"])
			b.set_meta("height", 1.9)
			b.text = text
			s["bubble"] = i
			return


func _say_bubble(s: Dictionary, text: String, mine: bool, p: Dictionary) -> void:
	_release_bubble(s)
	var speaker: Node3D = s["node"] if mine else (p["n"]["node"] as Node3D)
	for i in BUBBLES:
		if i >= _bubbles.size():
			_bubbles.append(_make_bubble())
		var b := _bubbles[i]
		if not b.has_meta("owner"):
			b.set_meta("owner", s)
			b.set_meta("target", speaker)
			b.set_meta("height", 1.9)
			b.text = text
			s["bubble"] = i
			return


func _release_bubble(s: Dictionary) -> void:
	var i: int = s.get("bubble", -1)
	if i >= 0 and i < _bubbles.size():
		_bubbles[i].remove_meta("owner")
		_bubbles[i].visible = false
	s["bubble"] = -1
	s["say_t"] = 0.0


func _drop_bubble_for(s: Dictionary) -> void:
	_release_bubble(s)


func _make_bubble() -> Label3D:
	var l := Label3D.new()
	l.font_size = 34
	l.pixel_size = 0.0046
	l.width = 480.0
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.outline_size = 10
	l.outline_modulate = Color("2a1a10")
	l.modulate = Color("fff6d8")
	l.visible = false
	l.add_to_group(&"speech")
	host.add_child(l)
	return l


## Everybody talks, but only the nearest talk is shown, and none while somebody speaks to Pip: a street with words over every
## head hides the ones that are for him.
func _update_bubbles(pip: Vector2) -> void:
	var best: Label3D = null
	var bd := INF
	var kept := false
	for b in _bubbles:
		b.visible = false
		if not b.has_meta("owner"):
			continue
		var target_v: Variant = b.get_meta("target")   # a freed villager can't be cast, so test it before `as`
		if target_v == null or not is_instance_valid(target_v as Object):
			b.remove_meta("owner")
			continue
		var target := target_v as Node3D
		var tp := target.global_position
		b.global_position = tp + Vector3(0, float(b.get_meta("height")) + 0.2, 0)
		var d := Vector2(tp.x, tp.z).distance_to(pip)
		if d > WORDS_R + (1.0 if _is_read(b) else 0.0) or not target.visible:
			continue
		if _is_read(b):
			kept = true
			d -= WORDS_R   # they finish what they were saying
		if d < bd:
			bd = d
			best = b
	if _read != null and not kept:
		_read = null
		_rest_till = _clock + WORDS_REST
	if best == null or _clock < _rest_till or _pip_is_spoken_to():
		return
	_read = _talk_of(best)
	best.visible = true


func _talk_of(b: Label3D) -> Variant:
	var s: Dictionary = b.get_meta("owner")
	return s["q"] if s.get("q") is Dictionary and not (s["q"] as Dictionary).is_empty() else s


func _is_read(b: Label3D) -> bool:
	return _read != null and is_same(_talk_of(b), _read)


func _pip_is_spoken_to() -> bool:
	return SoundMix.rank_now() != SoundMix.NOBODY or (host.has_method(&"someone_speaks") and host.call(&"someone_speaks")) \
			or (host.has_method(&"road_chatting") and host.call(&"road_chatting"))


# --- Markers ----------------------------------------------------------------------------------------------------------

## A down-pointing cyan diamond and a name tag over each routine villager. Cyan, so it is not mistaken for the gold
## minigame rings or the violet door beacons. The tag keeps its screen size and shows through walls, so it can be
## found from across the square.
func _update_markers(pip: Vector2) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for s: Dictionary in _near:
		var m := s.get("marker") as Node3D
		if not show_markers or s["inside"] or s["pos"].distance_to(pip) > active_r:
			if m != null:
				m.visible = false
			continue
		if m == null:
			m = _make_marker(String(s["def"]["id"]))
			s["marker"] = m
		var np: Vector3 = (s["node"] as Node3D).position
		m.visible = true
		m.position = Vector3(np.x, np.y + 2.5 + sin(t * 3.0 + np.x) * 0.12, np.z)
		m.rotation.y = t * 1.5


func _make_marker(id: String) -> Node3D:
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.55, 0.7, 0.55)
	mi.mesh = pm
	mi.rotation_degrees.x = 180.0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("19e6e6")
	mat.no_depth_test = true
	mat.render_priority = 10
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var l := Label3D.new()
	l.text = id.replace("_", " ")
	l.font_size = 40
	l.pixel_size = 0.0012
	l.fixed_size = true
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.outline_size = 12
	l.outline_modulate = Color("06383a")
	l.modulate = Color("b8ffff")
	l.position = Vector3(0, 0.75, 0)
	ViewPrefs.tag_label(l)
	root.add_child(l)
	host.add_child(root)
	return root


func _free_marker(s: Dictionary) -> void:
	var m := s.get("marker") as Node3D
	if m != null and is_instance_valid(m):
		m.queue_free()
