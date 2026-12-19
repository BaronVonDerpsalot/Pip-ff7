class_name NpcRoutines
extends RefCounted
## Daily routines for villagers in a 3D square (docs/recipes/npc-routines.md). A routine is a short loop of plain-text
## steps (lines/routines.txt): leave_house, walk_to <spot>, chat_with <who> <chat>, wait, stroll_home. The manager binds
## each routine to a villager the district built (npc dicts with "node", "blk", "sq", "slot"), then moves only the ones
## near Pip. Far villagers stand still, so the cost stays a few microseconds a frame.
##
## The host (scripts/district_3d.gd) owns `_active_npcs`, `_active_blockers`, `_walkable_ground()` and `_ground_y()`.

const FILE := "res://lines/routines.txt"
const ACTIVE_R := 34.0          ## metres from Pip inside which routines run
const WALK := 1.15              ## m/s
const SLOW := 0.8               ## m/s, the amble home
const STUCK_S := 5.0            ## seconds without getting closer before the watchdog fires
const CHAT_LINE_S := 2.4
const FACE_PIP_R := 5.0         ## a story person nearer than this to Pip stops and faces him
const BUBBLES := 4

## Tiers: 2 = all in range, 1 = nearest four at 15 Hz, 0 = off. The graphics preset (Quality.routine_tier) caps it.
var tier := 2
## A bobbing cyan marker over each villager with a routine, so they can be found while testing (debug menu: "Mark routine villagers").
var show_markers := true

var host: Node3D
var spots: Dictionary = {}      # square id -> {name: Vector2}
var chats: Dictionary = {}      # chat id -> Array of [speaker, text]
var defs: Array[Dictionary] = []
var states: Array[Dictionary] = []
var errors: Array[String] = []
## Numbers the probe prints.
var stats := {"ticks": 0, "us": 0, "us_max": 0, "stuck": 0, "chats": 0, "loops": 0, "active_max": 0}

var _bind_t := 0.0
var _acc := 0.0
var _bubbles: Array[Label3D] = []
var _rng := RandomNumberGenerator.new()


static func parse(text: String) -> Dictionary:
	var out := {"spots": {}, "chats": {}, "routines": [], "errors": []}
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
				"routine":
					cur = {"id": key, "steps": [], "square": "", "who": "", "home": "", "loop": true, "delay": "0", "leash": 0.0}
					out["routines"].append(cur)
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
			"routine":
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
	errors.append_array(d["errors"])
	for r: Dictionary in d["routines"]:
		defs.append(r)


## Called every frame by the district. `busy` is true while a conversation or cutscene holds the scene.
func tick(delta: float, pip_xz: Vector2, busy: bool) -> void:
	if host == null:
		return
	var eff := mini(tier, Quality.routine_tier())
	if eff == 0:
		return
	var t0 := Time.get_ticks_usec()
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
	var live: Array[Dictionary] = []
	for i in range(states.size() - 1, -1, -1):
		if not is_instance_valid(states[i]["node"]):
			_drop_bubble_for(states[i])
			_free_marker(states[i])
			states.remove_at(i)  # its square was unloaded
	for s: Dictionary in states:
		if s["pos"].distance_to(pip_xz) < ACTIVE_R or s["phase"] == "chat":
			live.append(s)
	if eff == 1 and live.size() > 4:
		live.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["pos"].distance_to(pip_xz) < b["pos"].distance_to(pip_xz))
		live.resize(4)
	stats["active_max"] = maxi(stats["active_max"], live.size())
	for s: Dictionary in live:
		_step(s, delta, pip_xz, busy)
	_update_bubbles(pip_xz)
	_update_markers()
	var us := Time.get_ticks_usec() - t0
	stats["ticks"] += 1
	stats["us"] += us
	stats["us_max"] = maxi(stats["us_max"], us)


# --- Binding -----------------------------------------------------------------------------------------------------

func _bind() -> void:
	var live_npcs: Array = host.get("_active_npcs")
	# drop states whose villager is gone (square unloaded)
	for i in range(states.size() - 1, -1, -1):
		var found := false
		for n: Dictionary in live_npcs:
			if is_same(n, states[i]["n"]):
				found = true
				break
		if not found:
			_drop_bubble_for(states[i])
			_free_marker(states[i])
			states.remove_at(i)
	for def: Dictionary in defs:
		var bound := false
		for s: Dictionary in states:
			if s["def"] == def:
				bound = true
		if bound:
			continue
		var n := _find_npc(def, live_npcs)
		if n.is_empty():
			continue
		_make_state(def, n)


func _find_npc(def: Dictionary, live_npcs: Array) -> Dictionary:
	var who: PackedStringArray = String(def["who"]).split(" ", false)
	if who.size() < 2:
		return {}
	for n: Dictionary in live_npcs:
		if n.has("routine"):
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
			"goal": Vector2.INF, "speed": WALK, "side": 1.0, "best": INF, "prog": 0.0, "dy": node.position.y - pos3.y,
			"scale": node.scale, "blob": node.get_meta("blob", null), "blk": n.get("blk", {}), "anim": _anim(node),
			"story": String(n.get("story", "")) != "", "origin": Vector2(pos3.x, pos3.z), "home": Vector2.INF,
			"partner": {}, "chat_i": 0, "chat_t": 0.0, "bubble": -1, "loops": 0, "inside": false, "yaw": node.rotation.y}
	n["routine"] = def["id"]
	var home_name := String(def["home"])
	if home_name != "":
		s["home"] = _spot(s, home_name)
		if s["home"] == Vector2.INF:
			errors.append("routine %s: unknown home %s" % [def["id"], home_name])
		else:
			_hide(s)
			s["phase"] = "delay"
			var dl := String(def["delay"]).split("-")
			s["t"] = _rng.randf_range(float(dl[0]), float(dl[dl.size() - 1]))
	if s["phase"] == "start":
		_begin(s)
	states.append(s)


func _anim(node: Node) -> AnimationPlayer:
	for c in node.find_children("*", "AnimationPlayer", true, false):
		return c as AnimationPlayer
	return null


# --- Spots ---------------------------------------------------------------------------------------------------------

func _spot(s: Dictionary, name: String) -> Vector2:
	var sq := String(s["def"]["square"])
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


## Free for a walking villager: on ground and clear of every fixed blocker (other walkers are ignored; they slip past).
func free_at(p: Vector2) -> bool:
	if not host.call("_walkable_ground", p):
		return false
	for b: Dictionary in host.get("_active_blockers"):
		if b.has("mover"):
			continue
		var c: Vector2 = b["c"]
		if b.has("r"):
			if p.distance_to(c) < float(b["r"]):
				return false
		else:
			var local := (p - c).rotated(deg_to_rad(float(b["yaw"])))
			if absf(local.x) < float(b["hx"]) and absf(local.y) < float(b["hz"]):
				return false
	return true


# --- Steps ---------------------------------------------------------------------------------------------------------

func _step(s: Dictionary, dt: float, pip: Vector2, busy: bool) -> void:
	var is_story: bool = s["story"]
	# a conversation or cutscene holds everyone; the story person turns to Pip. Walking resumes afterwards.
	if busy:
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
			_idle(s, false)
			s["t"] -= dt
			if s["t"] <= 0.0:
				_next(s)
		"walk":
			if _walk(s, s["goal"], s["speed"], dt):
				if s.get("home_after", false):
					s["home_after"] = false
					s["phase"] = "vanish"
					s["t"] = 0.45
					_idle(s, false)
				else:
					_next(s)
		"chat_go":
			_chat_go(s, dt)
		"chat":
			_chat(s, dt)
		"say":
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
			_idle(s, false)
			return
		s["step"] = 0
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
	match verb:
		"leave_house":
			if s["home"] == Vector2.INF:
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
		"walk_to", "stroll_home":
			var target := Vector2.INF
			if verb == "stroll_home":
				target = s["home"]
				s["home_after"] = true
				s["speed"] = SLOW
			else:
				target = _spot(s, st[1] if st.size() > 1 else "")
				s["speed"] = WALK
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
			_idle(s, false)
		"say":
			s["t"] = 2.6
			s["phase"] = "say"
			_grab_bubble(s, " ".join(st.slice(1)).trim_prefix("\"").trim_suffix("\""))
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


# --- Walking ---------------------------------------------------------------------------------------------------------

## Moves one step toward goal; true on arrival (or when the watchdog gave up and put the villager there).
func _walk(s: Dictionary, goal: Vector2, speed: float, dt: float) -> bool:
	var pos: Vector2 = s["pos"]
	var to := goal - pos
	var d := to.length()
	if d < 0.2:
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
		if free_at(pos + cand * look):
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
		if s["prog"] > STUCK_S:
			# the watchdog: count it (the probe fails on any) and put the villager on the spot so the day carries on
			stats["stuck"] += 1
			errors.append("STUCK %s at (%.1f, %.1f) going to (%.1f, %.1f)" % [s["def"]["id"], pos.x, pos.y, goal.x, goal.y])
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


func _idle(s: Dictionary, standing: bool) -> void:
	var a: AnimationPlayer = s["anim"]
	if a != null:
		a.speed_scale = 0.0 if standing else 1.0
		# a villager that stands still at a chat or a wait keeps the walk clip paused on a frame
		if not standing and not a.is_playing():
			a.play()


func _set_scale(s: Dictionary, k: float) -> void:
	var node: Node3D = s["node"]
	node.scale = (s["scale"] as Vector3) * maxf(k, 0.001)
	var blob: Node3D = s["blob"]
	if blob != null and is_instance_valid(blob):
		blob.scale = Vector3.ONE * maxf(k, 0.001)


func _hide(s: Dictionary) -> void:
	s["inside"] = true
	s["n"]["inside"] = true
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
	var gy: float = host.call("_ground_y", pos.x, pos.y)
	var node: Node3D = s["node"]
	node.position = Vector3(pos.x, gy + s["dy"], pos.y)
	var blob: Node3D = s["blob"]
	if blob != null and is_instance_valid(blob):
		blob.position = Vector3(pos.x, gy + 0.12, pos.y)
	if not s["inside"] and not (s["blk"] as Dictionary).is_empty():
		s["blk"]["c"] = pos
	s["n"]["pos"] = Vector3(pos.x, gy, pos.y)


# --- Chats -------------------------------------------------------------------------------------------------------------

func _partner_of(s: Dictionary, who: String) -> Dictionary:
	var sq := String(s["def"]["square"])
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
	var near_r := 2.9 if p["pos_of"] == "stall" else 2.0
	if (p["pos_of"] == "walker" and (p["s"]["inside"] or p["s"]["phase"] == "chat_go")) or s["t"] <= 0.0:
		s["partner"] = {}
		_next(s)
		return
	if s["pos"].distance_to(pp) <= near_r:
		var lines: Array = chats.get(st[2] if st.size() > 2 else "", [])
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
			_idle(o, true)
		stats["chats"] += 1
		_idle(s, true)
		return
	var goal := pp
	if p["pos_of"] == "stall":
		goal = _spot(s, st[1])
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


func _drop_bubble_for(s: Dictionary) -> void:
	_release_bubble(s)


func _make_bubble() -> Label3D:
	var l := Label3D.new()
	l.font_size = 26
	l.pixel_size = 0.0042
	l.width = 420.0
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.outline_size = 10
	l.outline_modulate = Color("2a1a10")
	l.modulate = Color("fff6d8")
	l.visible = false
	host.add_child(l)
	return l


func _update_bubbles(pip: Vector2) -> void:
	for b in _bubbles:
		if not b.has_meta("owner"):
			continue
		var target := b.get_meta("target") as Node3D
		if target == null or not is_instance_valid(target):
			b.remove_meta("owner")
			b.visible = false
			continue
		var tp := target.global_position
		b.visible = Vector2(tp.x, tp.z).distance_to(pip) < 16.0 and target.visible
		b.global_position = tp + Vector3(0, float(b.get_meta("height")) + 0.2, 0)


# --- Markers ----------------------------------------------------------------------------------------------------------

## A down-pointing cyan diamond and a name tag over each routine villager. Cyan, so it is not mistaken for the gold
## minigame rings or the violet door beacons. The tag keeps its screen size and shows through walls, so it can be
## found from across the square.
func _update_markers() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for s: Dictionary in states:
		var m := s.get("marker") as Node3D
		if not show_markers or s["inside"]:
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
	root.add_child(l)
	host.add_child(root)
	return root


func _free_marker(s: Dictionary) -> void:
	var m := s.get("marker") as Node3D
	if m != null and is_instance_valid(m):
		m.queue_free()
