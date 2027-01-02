class_name WorldMapData
extends RefCounted
## What the map knows (THE-233): a region's districts, squares, streets, gates, places of interest and quest markers,
## all read from the same layout the 3D builder walks (data/districts/<region>.json), so the map can't drift from the
## world. The words are in lines/map.txt; where quest steps point is in data/districts/<region>_map.json. Drawn by
## WorldMapView; shown by WorldMapHud (corner minimap) and WorldMapPanel (the full map). How-to: docs/recipes/map.md.
##
## Fog: a district shows on the map once Pip has stood in it (flag `map_seen_<short>`, saved with the run). The rest
## is faint ink with no names, so the map fills in as he walks.

const LINES := "res://lines/map.txt"
const SIGN_OFFSET := 5.5
const HUNT_MARGIN := 6.0   ## a hidden thing may be this far outside its square, off in the trees

var title := ""
## {short, name, blurb, centre: Vector2, rect: Rect2, links: Array[String] (names of the districts it opens onto)}
var districts: Array[Dictionary] = []
## {id, name, c: Vector2, r, district (short)}
var squares: Array[Dictionary] = []
## {id, a: Vector2, b: Vector2, district (short), exit: bool}
var streets: Array[Dictionary] = []
## Signposts at the mouths of streets that cross into another district: {pos, text, district (short), exit: bool}
var gates: Array[Dictionary] = []
## Doors, signs and minigame hosts: {pos, name, kind ("door" | "sign" | "game"), district}
var places: Array[Dictionary] = []
## Story npc id -> where it stands (world x, z).
var story_pos: Dictionary = {}
## Story npc id -> the square it belongs to, and its placement as written in the layout.
var story_square: Dictionary = {}
var story_place: Dictionary = {}
## Story npc id -> how tall it stands in metres, 0 for a sign or a thing.
var story_h: Dictionary = {}
## Story npcs the builder finds a spot for (a stall's keeper): their square's middle until they are built, then QuestGuide
## fills in where they stand.
var story_loose: Dictionary = {}
## Story npc id -> the `when` checks of its placements, for those the story brings in and takes away: any one passing will do.
var story_when: Dictionary = {}
var bounds := Rect2()
var unknown_blurb := ""

var _short_by_name: Dictionary = {}
var _links: Dictionary = {}   # street id -> {"at_a": String, "at_b": String, "b_point": bool}
var _targets: Dictionary = {}
var _roads := AStar2D.new()


## The map for one layout (the parsed JSON of data/districts/<region>.json).
static func from_layout(layout: Dictionary) -> WorldMapData:
	var m := WorldMapData.new()
	m._build(layout)
	return m


static func from_file(path: String) -> WorldMapData:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return WorldMapData.new()
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	return from_layout(parsed as Dictionary) if parsed is Dictionary else WorldMapData.new()


func is_empty() -> bool:
	return squares.is_empty()


## What draws this map: a town drawn on the map tool has its own (town_map_view.gd).
func make_view() -> WorldMapView:
	return WorldMapView.new()


## The full map that goes with that view.
func make_panel() -> WorldMapPanel:
	return WorldMapPanel.new()


# --- Building ---------------------------------------------------------------------------------------------------

func _build(layout: Dictionary) -> void:
	title = String(layout.get("title", ""))
	var blurbs := _read_lines()
	unknown_blurb = String(blurbs.get("@unknown", ""))
	for d: Dictionary in layout.get("districts", []):
		var short := String(d.get("short", ""))
		_short_by_name[String(d["name"])] = short
		districts.append({"short": short, "name": String(d["name"]), "blurb": String(blurbs.get(short, "")),
				"centre": Vector2.ZERO, "rect": Rect2(), "links": []})
	var by_square := {}
	for s: Dictionary in layout.get("squares", []):
		var c := _v2(s["c"])
		var sq := {"id": String(s["id"]), "name": String(s.get("name", "")), "c": c, "r": float(s["r"]),
				"district": String(_short_by_name.get(String(s.get("district", "")), ""))}
		squares.append(sq)
		by_square[sq["id"]] = sq
		for it: Dictionary in s.get("place", []):
			_read_place(it, c, String(sq["district"]))
			if it.has("story"):
				story_square[String(it["story"])] = sq
				story_place[String(it["story"])] = it
		for k: String in s.get("story_stalls", {}):
			var keeper := String(s["story_stalls"][k])
			story_pos[keeper] = c
			story_h[keeper] = 1.3
			story_loose[keeper] = true
	for st: Dictionary in layout.get("streets", []):
		_read_street(st, by_square)
	for st: Dictionary in streets:
		_roads.connect_points(_road_node(st["a"]), _road_node(st["b"]))
	_district_extents()
	_read_games(layout)
	_read_targets(layout)
	var r := Rect2()
	var first := true
	for sq: Dictionary in squares:
		var c: Vector2 = sq["c"]
		var rr := float(sq["r"])
		var box := Rect2(c - Vector2(rr, rr), Vector2(rr, rr) * 2.0)
		r = box if first else r.merge(box)
		first = false
	bounds = r


func _read_lines() -> Dictionary:
	var out := {}
	var f := FileAccess.open(LINES, FileAccess.READ)
	if f == null:
		return out
	var key := ""
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line.begins_with("== "):
			key = line.substr(3).strip_edges()
		elif line.begins_with("blurb:") and key != "":
			out[key] = line.substr(6).strip_edges()
	return out


func _read_place(it: Dictionary, c: Vector2, short: String) -> void:
	var at := c + (_v2(it["at"]) if it.has("at") else Vector2.ZERO)
	if it.has("story"):
		story_pos[String(it["story"])] = at
		if it.has("when"):
			(story_when.get_or_add(String(it["story"]), []) as Array).append(String(it["when"]))
		if String(it.get("t", "")) in ["creature", "kit"]:
			story_h[String(it["story"])] = float(it.get("h", 1.2))
	var kind := String(it.get("t", ""))
	if kind == "piece" and it.has("story"):
		story_h[String(it["story"])] = float(it.get("h", 0.0)) + float(it.get("y", 0.0))
	if kind == "shape" and it.has("story"):
		story_h[String(it["story"])] = float((it["size"] as Array)[2])
	if kind == "door" and RoomHost.opens(String(it.get("text", ""))):
		places.append({"pos": at, "name": String(it.get("text", "")).trim_suffix(" door"), "kind": "door", "district": short})
	elif kind == "marker" and String(it.get("kind", "")) == "sign" and not String(it.get("story", "")).begins_with("bunting"):
		places.append({"pos": at, "name": String(it.get("text", "")).replace(" (sign)", ""), "kind": "sign", "district": short})


func _read_street(st: Dictionary, by_square: Dictionary) -> void:
	var id := String(st["id"])
	var a_sq: Dictionary = by_square.get(st["a"], {}) if st["a"] is String else {}
	var b_sq: Dictionary = by_square.get(st["b"], {}) if st["b"] is String else {}
	var a_pt: Vector2 = a_sq["c"] if not a_sq.is_empty() else _v2(st["a"])
	var b_pt: Vector2 = b_sq["c"] if not b_sq.is_empty() else _v2(st["b"])
	var short := String(_short_by_name.get(String(st.get("district", "")), ""))
	var is_exit := String(st.get("exit_to", "")) != ""
	streets.append({"id": id, "a": a_pt, "b": b_pt, "district": short, "exit": is_exit, "bend": st.has("wind") and b_sq.is_empty()})
	var a_d := String(a_sq.get("district", short))
	var dest := ""
	if not b_sq.is_empty():
		dest = String(b_sq["district"])
	else:
		dest = String(_short_by_name.get(_dest_name(st, id), ""))
	var dir := (b_pt - a_pt).normalized()
	if is_exit:
		gates.append({"pos": b_pt - dir * SIGN_OFFSET, "text": String(st.get("gate_name", "")), "district": a_d, "exit": true})
		return
	if st.has("wind"):
		_read_winding(st, a_sq, b_sq)
		return
	if dest == "" or dest == a_d:
		return
	var at_b := a_d if not b_sq.is_empty() else dest
	_links[id] = {"at_a": _name_of(dest), "at_b": _name_of(at_b), "b_point": b_sq.is_empty()}
	var ra := float(a_sq.get("r", 0.0))
	gates.append({"pos": a_pt + dir * (ra + SIGN_OFFSET), "text": _name_of(dest), "district": a_d, "exit": false})
	if not b_sq.is_empty():
		gates.append({"pos": b_pt - dir * (float(b_sq["r"]) + SIGN_OFFSET), "text": _name_of(a_d), "district": dest, "exit": false})
	else:
		gates.append({"pos": b_pt - dir * SIGN_OFFSET, "text": _name_of(dest), "district": a_d, "exit": false})
	_add_link(a_d, _name_of(dest))
	if not b_sq.is_empty():
		_add_link(dest, _name_of(a_d))


## A winding road is many short streets: only the first and the last carry a signpost, at the square each one leaves.
func _read_winding(st: Dictionary, a_sq: Dictionary, b_sq: Dictionary) -> void:
	var ends := String(st["gate_of"]).split("~")
	var from := String(_short_by_name.get(ends[0].get_slice(":", 0), ""))
	var to := String(_short_by_name.get(ends[1].get_slice(":", 0), ""))
	if not a_sq.is_empty():
		_links[String(st["id"])] = {"at_a": _name_of(to)}
		gates.append({"pos": (a_sq["c"] as Vector2) + _v2(st["wind"]["ta"]) * (float(a_sq["r"]) + SIGN_OFFSET), "text": _name_of(to), "district": from, "exit": false})
		_add_link(from, _name_of(to))
	elif not b_sq.is_empty():
		_links[String(st["id"])] = {"at_b": _name_of(from)}
		gates.append({"pos": (b_sq["c"] as Vector2) - _v2(st["wind"]["tb"]) * (float(b_sq["r"]) + SIGN_OFFSET), "text": _name_of(from), "district": to, "exit": false})
		_add_link(to, _name_of(from))


## The district a street leads to when its far end is a point: from its gate name ("South gate: Organ Courtyard (Back
## Lane)") or, for the layout's own cross-district streets, from its id ("Organ Courtyard:e1~Lantern Market:c#0").
func _dest_name(st: Dictionary, id: String) -> String:
	var gate := String(st.get("gate_name", ""))
	if ": " in gate:
		return gate.split(": ", false, 1)[1].split(" (")[0].strip_edges()
	var rx := RegEx.new()
	rx.compile("~([^:]+):")
	var hit := rx.search(id)
	return hit.get_string(1) if hit != null else ""


func _name_of(short: String) -> String:
	for d: Dictionary in districts:
		if d["short"] == short:
			return String(d["name"])
	return short


func _add_link(short: String, to_name: String) -> void:
	for d: Dictionary in districts:
		if d["short"] == short and not (d["links"] as Array).has(to_name):
			(d["links"] as Array).append(to_name)


func _district_extents() -> void:
	for d: Dictionary in districts:
		var rect := Rect2()
		var first := true
		var sum := Vector2.ZERO
		var n := 0
		for sq: Dictionary in squares:
			if sq["district"] != d["short"]:
				continue
			var c: Vector2 = sq["c"]
			var rr := float(sq["r"])
			var box := Rect2(c - Vector2(rr, rr), Vector2(rr, rr) * 2.0)
			rect = box if first else rect.merge(box)
			first = false
			sum += c
			n += 1
		d["rect"] = rect
		d["centre"] = sum / maxf(n, 1.0)
		if n > 0:
			# the square nearest the middle names the district's spot on the map
			var best := INF
			for sq: Dictionary in squares:
				if sq["district"] == d["short"] and (sq["c"] as Vector2).distance_to(d["centre"]) < best:
					best = (sq["c"] as Vector2).distance_to(d["centre"])
					d["centre"] = sq["c"]


func _read_games(layout: Dictionary) -> void:
	var key := String(layout.get("spots_key", ""))
	if key == "":
		return
	var games := MinigameSpots.minigames()
	for sp: Dictionary in MinigameSpots.spots():
		var at: Array = sp.get(key, [])
		if at.size() != 2:
			continue
		var p := Vector2(float(at[0]), float(at[1]))
		var title_ := String((games.get(String(sp.get("minigame", "")), {}) as Dictionary).get("title", sp.get("id", "")))
		places.append({"pos": p, "name": title_, "kind": "game", "district": district_at(p)})


func _read_targets(layout: Dictionary) -> void:
	var path := "res://data/districts/%s_map.json" % String(layout.get("region", "")).to_lower()
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		_targets = (parsed as Dictionary).get("quests", {})


# --- Where is this? ---------------------------------------------------------------------------------------------

## The short name of the district at a world point, or "" for open country between them.
func district_at(p: Vector2) -> String:
	for sq: Dictionary in squares:
		if p.distance_to(sq["c"]) <= float(sq["r"]) + 2.0:
			return String(sq["district"])
	for st: Dictionary in streets:
		if _segment_dist(p, st["a"], st["b"]) <= 6.5:
			return String(st["district"])
	return ""


func district(short: String) -> Dictionary:
	for d: Dictionary in districts:
		if d["short"] == short:
			return d
	return {}


## The name of the square or street Pip is in, "" in open country.
func place_name_at(p: Vector2) -> String:
	for sq: Dictionary in squares:
		if p.distance_to(sq["c"]) <= float(sq["r"]):
			return String(sq["name"])
	return ""


static func _segment_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


## The road graph's node at a street end, made the first time. Ends within 2 m of each other are one node.
func _road_node(p: Vector2) -> int:
	if _roads.get_point_count() > 0:
		var near := _roads.get_closest_point(p)
		if _roads.get_point_position(near).distance_to(p) < 2.0:
			return near
	var id := _roads.get_available_point_id()
	_roads.add_point(id, p)
	return id


## The way along the streets from one world point to another, both ends included. In the open or in the same square it
## is the straight line.
func route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var direct := PackedVector2Array([from, to])
	if _roads.get_point_count() == 0:
		return direct
	var a := _nearest_street(from)
	var b := _nearest_street(to)
	if a == b or from.distance_to(to) < 20.0:
		return direct
	# either end of the street Pip is on may be the way out, and either end of the target's the way in
	var best := direct
	var best_len := INF
	var side := Geometry2D.get_closest_point_to_segment(to, streets[b]["a"], streets[b]["b"])   # beside the target
	for s: Vector2 in [streets[a]["a"], streets[a]["b"]]:
		for e: Vector2 in [streets[b]["a"], streets[b]["b"]]:
			var pts := PackedVector2Array([from])
			pts.append_array(_roads.get_point_path(_roads.get_closest_point(s), _roads.get_closest_point(e)))
			pts.append(side)
			pts.append(to)
			var total := 0.0
			for i in range(1, pts.size()):
				total += pts[i].distance_to(pts[i - 1])
			if total < best_len:
				best_len = total
				best = pts
	# in a square, head for the mouth of the street that leaves it (or come in by it) instead of by way of the middle
	if best.size() >= 4:
		var n := best.size()
		best[1] = _mouth(best[1], best[2], from)
		best[n - 2] = _mouth(best[n - 2], best[n - 3], to)
	return best


## `mid` moved out to the rim of its square towards `next`, when `p` stands in that square; else `mid`.
func _mouth(mid: Vector2, next: Vector2, p: Vector2) -> Vector2:
	for sq: Dictionary in squares:
		var r := float(sq["r"])
		if mid.distance_to(sq["c"]) < 2.0 and p.distance_to(sq["c"]) <= r and mid.distance_to(next) > r:
			return mid + (next - mid).normalized() * r
	return mid


func _nearest_street(p: Vector2) -> int:
	var best := 0
	var bd := INF
	for i in streets.size():
		var d := _segment_dist(p, streets[i]["a"], streets[i]["b"])
		if d < bd:
			bd = d
			best = i
	return best


## What the signposts at a street's two ends read, or {} when the street stays in its district.
## {"at_a": name, "at_b": name, "b_point": bool}; an end piece of a winding road has only its own end.
func link_for_street(id: String) -> Dictionary:
	return _links.get(id, {})


# --- Fog ---------------------------------------------------------------------------------------------------------

static func seen_flag(short: String) -> String:
	return "map_seen_" + short


func is_seen(short: String) -> bool:
	return bool(GameState.get_flag(seen_flag(short), false))


func seen_count() -> int:
	var n := 0
	for d: Dictionary in districts:
		if is_seen(String(d["short"])):
			n += 1
	return n


## Marks the district at p as found. Returns its short name when it was new, "" otherwise.
func discover_at(p: Vector2) -> String:
	var short := district_at(p)
	if short == "" or is_seen(short):
		return ""
	GameState.flags[seen_flag(short)] = true   # no QuestLog.refresh: nothing in a quest asks about the map
	return short


# --- Not been there yet -------------------------------------------------------------------------------------------

const VISIT := 7.0   ## metres from a door or a game at which he has been to it


func visit(p: Vector2) -> void:
	MapFinds.walk(_finds(), p)


func finds() -> Array[Vector2]:
	return MapFinds.left(_finds(), quest_markers())


## Everything worth a "?": the doors and games, side quests he hasn't taken up, and villagers still to wake. The last two have no
## `r`: they go when the quest starts or the villager wakes, not when he passes.
func _finds() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for place: Dictionary in places:
		if place["kind"] != "sign":
			out.append({"key": "%s_%s" % [title, place["name"]], "pos": place["pos"], "r": VISIT})
	for q: Dictionary in QuestLog.quests():
		var giver := String(q.get("from", ""))
		if QuestLog.status(q["id"]) == QuestLog.Status.NOT_STARTED and story_pos.has(giver) and is_out(giver) and StorySpine.allows(q):
			out.append({"key": "quest_%s" % q["id"], "pos": story_pos[giver]})
	for v: Dictionary in QuestLog.villager_roster():
		var id := String(v["npc"])
		if story_pos.has(id) and is_out(id) and GameState.get_npc_flag(id, "woken") != true:
			out.append({"key": "wake_%s" % id, "pos": story_pos[id]})
	return out


# --- Quest markers ----------------------------------------------------------------------------------------------

## The map file's key for the chapter Pip is in: "ch:<id>", or "ch:" before the first one opens.
static func chapter_key() -> String:
	return "ch:" + String(StorySpine.current().get("id", ""))


## What to draw for quests, from the run as it is now: {pos, kind ("give" | "step" | "item"), quest, text, district}.
## A quest not yet started whose giver stands in the region shows a "give"; one under way shows its current step's
## targets (data/districts/<region>_map.json), or its giver when it has none.
func quest_markers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in QuestNudge.unmet():
		if story_pos.has(id):
			out.append(_marker(id, story_pos[id], "step", QuestNudge.PEOPLE, QuestNudge.log_line()))
	var sight := QuestNudge.sight()
	if not sight.is_empty() and QuestNudge.now()["quest"] == QuestNudge.SIGHT:
		var to: Variant = _v2(sight["at"]) if sight["at"] is Array else _target_pos(String(sight["at"]))
		if to != null:
			var m := _marker(String(sight["at"]) if sight["at"] is String else QuestNudge.SIGHT, to, "step", QuestNudge.SIGHT, QuestNudge.log_line())
			m["h"] = float(sight.get("h", m["h"]))
			out.append(m)
	# a chapter with no quest to follow (before the welcome, the festival) says where to go itself
	for t: String in (_targets.get(chapter_key(), {}) as Dictionary).get("go", []):
		var at: Variant = _target_pos(t)
		if at != null:
			out.append(_marker(t, at, "step", chapter_key(), QuestNudge.log_line()))
	for q: Dictionary in QuestLog.quests():
		var id := String(q["id"])
		var status := QuestLog.status(id)
		if status == QuestLog.Status.DONE:
			continue
		if status == QuestLog.Status.NOT_STARTED:
			var giver := String(q.get("from", ""))
			if giver != "" and String(q.get("starts", "")) != "" and story_pos.has(giver) and is_out(giver) and StorySpine.allows(q):
				out.append(_marker(giver, story_pos[giver], "give", id, "New: %s" % String(q["title"])))
			elif StorySpine.allows(q) and StorySpine.kind_of(q) == "main":
				# a main quest a cutscene starts: its "start" targets say where that is
				for t: String in (_targets.get(id, {}) as Dictionary).get("start", []):
					var at: Variant = _target_pos(t)
					if at != null:
						out.append(_marker(t, at, "step", id, String(q["title"])))
			continue
		var step := QuestLog.current_step(id)
		if step.is_empty():
			continue
		var per: Dictionary = (_targets.get(id, {}) as Dictionary)
		var list: Array = per.get(String(step["id"]), [])
		if list.is_empty():
			var from := String(q.get("from", ""))
			if story_pos.has(from):
				out.append(_marker(from, story_pos[from], "step", id, String(step["text"])))
			continue
		for raw in list:
			var t := String(raw)
			var hunt := t.begins_with("hunt:")   # hidden: only the square it is in is given away
			var item := hunt or t.begins_with("item:")
			t = t.trim_prefix("item:").trim_prefix("hunt:")
			if t.contains("?"):   # "<target>?<check>": only while the check passes
				if not QuestLog.passes(t.get_slice("?", 1)):
					continue
				t = t.get_slice("?", 0)
			if (item and _found(t)) or not is_out(t):
				continue
			var pos: Variant = _target_pos(t)
			if pos == null:
				continue
			var m := _marker(t, pos, "item" if item else "step", id, String(step["text"]))
			if hunt and story_square.has(t):
				m["pos"] = story_square[t]["c"]
				m["hunt"] = float(story_square[t]["r"]) + HUNT_MARGIN
			out.append(m)
	return out


## `target` is the story npc id or square id it points at; `h` is that person's height, 0 for a thing or a place.
func _marker(target: String, pos: Vector2, kind: String, quest: String, text: String) -> Dictionary:
	return {"target": target, "h": float(story_h.get(target, 0.0)), "pos": pos, "kind": kind, "quest": quest, "text": text, "district": district_at(pos)}


## Whether a story npc is there at all just now (its placement's `when`).
func is_out(id: String) -> bool:
	if not story_when.has(id):
		return true
	for when: String in story_when[id]:
		if Array(when.split("+", false)).all(func(chk: String) -> bool: return QuestLog.passes(chk.strip_edges())):
			return true
	return false


func _found(id: String) -> bool:
	return bool(GameState.get_flag(id + "_found", false)) or GameState.get_npc_flag(id, "woken") == true


func _target_pos(t: String) -> Variant:
	if story_pos.has(t):
		return story_pos[t]
	for sq: Dictionary in squares:
		if sq["id"] == t:
			return sq["c"]
	return null


static func _v2(v: Variant) -> Vector2:
	var a: Array = v
	return Vector2(float(a[0]), float(a[1]))
