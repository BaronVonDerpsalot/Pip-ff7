extends "res://scripts/wickwater_3d.gd"
## Measures what a screenshot only hints at (THE-294): every creature and prop in Wickwater, against the meshes as drawn.
##   godot --headless --fixed-fps 30 --path . res://tools/visual_sweep/probe.tscn -- --nocap [--only=props|people|roads|camera|hidden|motion] [--squares=A,BG.c] [--part=1/3]
## IN    a creature's body has something solid in it          FLOAT / SUNK   feet or a prop off, or under, what is below it
## TREAD plays its walk without going anywhere                GLIDE          goes somewhere without its walk
## PAIR  two props through each other                          CAM   what gets between the game's camera and Pip, close to the camera
## HID   what covers Pip from the game's camera, standing still and walking every street (THE-281); --turn=still|0|1|2|3 for one part
## Pictures instead: --views=<json> --out=<dir>, under xvfb-run and without --headless (run.sh does it). A view is {"name", "at": [x, z] looked
## at, "from": [x, z], "up", "look_up", "fov"}; with only "at" it is the game's own camera behind Pip there ("yaw" turns it, in degrees).

const FEET_GAP := 0.10
const FEET_SUNK := 0.12

var _names := {}          # physics body RID -> what it is
var _owner_of := {}       # physics body RID -> the top node it belongs to
var _shapes := {}         # Mesh -> shape
var _lifts := {}          # creature scene -> how far its middle is above its feet, unscaled


func _run_flags(_args: PackedStringArray) -> void:
	if _arg_value("--views=") != "":
		_views.call_deferred()
	else:
		_sweep.call_deferred()


func _sweep() -> void:
	slice_ms = 1000.0
	var t0 := Time.get_ticks_msec()
	if not await _build_all():
		print("FAIL the world did not build in time")
		get_tree().quit(1)
		return
	print("BUILT in %.0f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	_skip_story_triggers()
	_solidify()
	await get_tree().physics_frame
	await get_tree().physics_frame
	print("SOLID %d bodies, %.0f s" % [_names.size(), (Time.get_ticks_msec() - t0) / 1000.0])
	var only := _arg_value("--only=")
	if only in ["", "people"]:
		_measure_people("placed")
	if only in ["", "props"]:
		_props()
	if only in ["", "roads"]:
		_roads()
	if only in ["", "camera"]:
		_camera_sweep()
	if only in ["", "hidden"]:
		_hidden_sweep()
	if only in ["", "motion"]:
		await _motion()
	print("PROBE done, %.0f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	get_tree().quit()


func _is_creature(n: Node) -> bool:
	return n is KitCreature or n.has_meta("tall")


## The top-level things in every chunk, and the ground.
func _tops() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for id: String in _chunks:
		for c in (_chunks[id]["node"] as Node).get_children():
			if c is Node3D and not (c is Label3D or c is Light3D):
				out.append(c)
	return out


func _what(n: Node) -> String:
	if n is KitCreature:
		return "kit:%s/%s" % [(n as KitCreature).creature, (n as KitCreature).skin]
	if n.scene_file_path != "":
		return n.scene_file_path.get_file().get_basename()
	for c in n.get_children():
		if c.scene_file_path != "":
			return c.scene_file_path.get_file().get_basename()
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		return "%s%s" % [(n as MeshInstance3D).mesh.get_class().trim_suffix("Mesh"), str((n as MeshInstance3D).mesh.get_aabb().size.snapped(Vector3.ONE * 0.1))]
	return String(n.name).rstrip("0123456789@")


func _solidify() -> void:
	var tops := _tops()
	for c in get_children():
		if c is Node3D and not String(c.name).begins_with("Chunk_") and c != _pip and not _is_creature(c) and c != _firefly:
			tops.append(c)
	var space := get_world_3d().space
	for top in tops:
		if _is_creature(top):
			continue
		var label := _what(top)
		var stack: Array[Node] = [top]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			stack.append_array(n.get_children())
			var mi := n as MeshInstance3D
			if mi == null or mi.mesh == null or mi.is_in_group(Quality.GROUP_INK) or not mi.is_visible_in_tree() or mi.skin != null or mi.mesh is QuadMesh:   # flat quads are shadows and glows
				continue
			if not _shapes.has(mi.mesh):
				_shapes[mi.mesh] = mi.mesh.create_trimesh_shape()
			var sh: Shape3D = _shapes[mi.mesh]
			if sh == null:
				continue
			(sh as ConcavePolygonShape3D).backface_collision = true
			var body := PhysicsServer3D.body_create()
			PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
			PhysicsServer3D.body_set_space(body, space)
			PhysicsServer3D.body_add_shape(body, sh.get_rid(), Transform3D(mi.global_basis, Vector3.ZERO))
			PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis.IDENTITY, mi.global_position))
			_names[body] = label
			_owner_of[body] = top


func _down(at: Vector3, exclude: Array[RID], reach := 6.0) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * reach)
	q.exclude = exclude
	q.hit_back_faces = true
	return get_world_3d().direct_space_state.intersect_ray(q)


func _creatures() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for t in _tops():
		if _is_creature(t) and t.visible and t.global_position.y > -20.0 and absf(t.global_position.x) < 5000.0:
			out.append(t)
	return out


func _tall(n: Node3D) -> float:
	return float(n.get_meta("tall")) if n.has_meta("tall") else (n as KitCreature).height * KIT_WORLD_SCALE


## Where its feet are: a baked body hangs from its middle, so the node itself stands higher.
func _feet(n: Node3D) -> float:
	if n is KitCreature:
		return n.global_position.y
	var path := n.scene_file_path
	if not _lifts.has(path):
		var fresh := (load(path) as PackedScene).instantiate() as Node3D
		var ext := _model_extent(fresh)
		_lifts[path] = -ext.x if ext.y - ext.x >= 0.05 else 0.0
		fresh.free()
	return n.global_position.y - float(_lifts[path]) * n.scale.y


func _tag(n: Node3D) -> String:
	var who := ""
	for e: Dictionary in _active_npcs:
		if is_same(e.get("node", e.get("body")), n) or (e.has("body") and is_same(e["body"], n)):
			who = " %s%s%s" % [e.get("who", ""), (" stall %s" % e["stall"]) if e.has("stall") else "", (" " + String(e["story"])) if String(e.get("story", "")) != "" else ""]
	return "%s%s in %s at %.1f,%.1f" % [_what(n), who, String(n.get_parent().name).trim_prefix("Chunk_"), n.global_position.x, n.global_position.z]


## What is inside a body: a slim capsule up its middle, so a hand over a counter doesn't count.
func _inside(n: Node3D) -> Array[String]:
	var h := _tall(n)
	var cap := CapsuleShape3D.new()
	cap.radius = h * 0.15
	cap.height = h * 0.6
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.transform = Transform3D(Basis.IDENTITY, Vector3(n.global_position.x, _feet(n), n.global_position.z) + Vector3.UP * h * 0.5)
	var found: Array[String] = []
	for hit in get_world_3d().direct_space_state.intersect_shape(q, 16):
		var nm: String = _names.get(hit["rid"], "?")
		if nm not in found:
			found.append(nm)
	return found


func _measure_people(when: String) -> void:
	var tally := {}
	var all := _creatures()
	for n in all:
		var inside := _inside(n)
		if not inside.is_empty():
			print("IN [%s] %s <- %s" % [when, _tag(n), ", ".join(inside)])
			tally["IN"] = tally.get("IN", 0) + 1
		var h := _tall(n)
		var hit := _down(Vector3(n.global_position.x, _feet(n), n.global_position.z) + Vector3.UP * h * 0.45, [])
		var gap: float = _feet(n) - hit["position"].y if not hit.is_empty() else 99.0
		if gap > FEET_GAP or gap < -FEET_SUNK:
			var kind := "FLOAT" if gap > 0.0 else "SUNK"
			print("%s [%s] %.2f %s over %s" % [kind, when, gap, _tag(n), _names.get(hit.get("rid"), "nothing")])
			tally[kind] = tally.get(kind, 0) + 1
	print("PEOPLE [%s] %d creatures %s" % [when, all.size(), tally])


func _rids_of(top: Node3D) -> Array[RID]:
	var out: Array[RID] = []
	for r: RID in _owner_of:
		if _owner_of[r] == top:
			out.append(r)
	return out


func _props() -> void:
	var by_top := {}
	for r: RID in _owner_of:
		if not by_top.has(_owner_of[r]):
			by_top[_owner_of[r]] = [] as Array[RID]
		(by_top[_owner_of[r]] as Array[RID]).append(r)
	var pairs := {}
	var tally := {}
	for top in _tops():
		if not by_top.has(top):
			continue
		var box := _world_box(top)
		if box.size == Vector3.ZERO or box.size.y < 0.2 or box.size.x > 14.0:
			continue
		var own: Array[RID] = by_top[top]
		var c := box.get_center()
		var gap := INF
		for off: Vector2 in [Vector2.ZERO, Vector2(0.3, 0.3), Vector2(-0.3, 0.3), Vector2(0.3, -0.3), Vector2(-0.3, -0.3)]:
			var hit := _down(Vector3(c.x + off.x * box.size.x, box.position.y + minf(0.5, box.size.y * 0.5), c.z + off.y * box.size.z), own)
			if not hit.is_empty():
				gap = minf(gap, box.position.y - hit["position"].y)
		if gap > 0.12 or gap < -0.45 * box.size.y:
			var key := "%s %s" % ["PFLOAT" if gap > 0.0 else "PSUNK", _what(top)]
			if not tally.has(key):
				tally[key] = []
			(tally[key] as Array).append("%.2f@%.0f,%.0f" % [gap, c.x, c.z])
		var probe := BoxShape3D.new()
		probe.size = box.size * Vector3(0.5, 0.6, 0.5)
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = probe
		q.transform = Transform3D(Basis.IDENTITY, c + Vector3.UP * box.size.y * 0.1)
		q.exclude = own
		for hit in get_world_3d().direct_space_state.intersect_shape(q, 24):
			var other: Node = _owner_of.get(hit["rid"])
			if other == null or other == top:
				continue
			var key := "PAIR %s <- %s" % [_what(top), _names[hit["rid"]]]
			if not pairs.has(key):
				pairs[key] = {}
			pairs[key]["%.0f,%.0f" % [c.x, c.z]] = true
	for k: String in tally:
		print("%s x%d: %s" % [k, (tally[k] as Array).size(), " ".join((tally[k] as Array).slice(0, 8))])
	for k: String in pairs:
		print("%s x%d: %s" % [k, (pairs[k] as Dictionary).size(), " ".join((pairs[k] as Dictionary).keys().slice(0, 6))])


## Does grass come up through the paving? Looks straight down on every road and square, a metre apart.
func _roads() -> void:
	var bad := {}
	var n := 0
	for def in _defs():
		if def["kind"] == "meadow":
			continue
		var pts: Array[Vector2] = []
		if def["kind"] == "square":
			var r := float(def["r"]) * float((def["sq"] as Dictionary).get("paving", 0.5))
			for x in range(-int(r), int(r) + 1):
				for z in range(-int(r), int(r) + 1):
					if Vector2(x, z).length() < r - 0.3:
						pts.append((def["c"] as Vector2) + Vector2(x, z))
		else:
			var a: Vector2 = def["a"]
			var b: Vector2 = def["b"]
			var side := (b - a).normalized().orthogonal()
			for i in int(a.distance_to(b)):
				for k in range(-4, 5):
					pts.append(a + (b - a).normalized() * i + side * k)
		for p in pts:
			n += 1
			var top := Vector3(p.x, maxf(_ground_y(p.x, p.y), _terrain.drawn(p)) + 0.9, p.y)
			var hit := _down(top, [])
			if not hit.is_empty() and _names.get(hit["rid"], "") == "TerrainTiles":
				if not bad.has(def["id"]):
					bad[def["id"]] = [0, 0.0, Vector2.ZERO, pts.size()]
				bad[def["id"]][0] += 1
				var over: float = hit["position"].y - _ground_y(p.x, p.y)
				if over > bad[def["id"]][1]:
					bad[def["id"]][1] = over
					bad[def["id"]][2] = p
	for id: String in bad:
		print("GRASS %s %d of %d, worst %.2f at %.1f,%.1f" % [id, bad[id][0], bad[id][3], bad[id][1], bad[id][2].x, bad[id][2].y])
	print("ROADS %d points, grass on top in %d places" % [n, bad.size()])


func _world_box(top: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for m in ([top] if top is MeshInstance3D else []) + top.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or mi.is_in_group(Quality.GROUP_INK):
			continue
		var b := mi.global_transform * mi.mesh.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out


## Pip stands in each square for a while; everyone near him is watched.
func _motion() -> void:
	var ids: Array = Array(_arg_value("--squares=").split(",", false)) if _arg_value("--squares=") != "" else squares.keys()
	var part := _arg_value("--part=").split("/", false)
	if part.size() == 2:
		var mine: Array = []
		for i in ids.size():
			if i % int(part[1]) == int(part[0]) - 1:
				mine.append(ids[i])
		ids = mine
	_cam_follow = false
	var seen := {}
	for id: String in ids:
		var c: Vector2 = squares[id]["c"]
		var spot := c
		for k in 40:
			var q := c + Vector2(0, float(k) * 0.3).rotated(k * 2.4)
			if _free(q):
				spot = q
				break
		_pip.position = Vector3(spot.x, _ground_y(spot.x, spot.y), spot.y)
		_cam.position = _pip.position + Vector3(0, 5, 14)
		var last := {}
		var tread := {}
		var glide := {}
		var inside := {}
		var off := {}
		for step in 600:
			await get_tree().process_frame
			if step % 6 != 0 or step < 30:
				continue
			for n in _creatures():
				var at := n.global_position
				var far := Vector2(at.x, at.z).distance_to(spot)
				if far > 75.0:   # treading is seen from a long way off
					continue
				var key := n.get_instance_id()
				if last.has(key):
					var went := Vector2(at.x - last[key].x, at.z - last[key].z).length()
					var walking := _walks(n)
					if walking and went < 0.02:
						tread[key] = tread.get(key, 0) + 1
					elif not walking and went > 0.06:
						glide[key] = glide.get(key, 0) + 1
				last[key] = at
				if step % 30 == 0 and far < 30.0:
					var found := _inside(n)
					if not found.is_empty():
						inside[key] = [inside.get(key, [0])[0] + 1, found, "%.1f,%.1f" % [at.x, at.z]]
					var hit := _down(Vector3(at.x, _feet(n), at.z) + Vector3.UP * _tall(n) * 0.45, [])
					var gap: float = _feet(n) - hit["position"].y if not hit.is_empty() else 99.0
					if gap > FEET_GAP or gap < -FEET_SUNK:
						off[key] = [off.get(key, [0])[0] + 1, gap, _names.get(hit.get("rid"), "nothing"), "%.1f,%.1f" % [at.x, at.z]]
		print("SQUARE %s %s: %d watched" % [id, squares[id].get("name", ""), last.size()])
		for pair: Array in [["TREAD", tread], ["GLIDE", glide]]:
			for k: int in pair[1]:
				if pair[1][k] >= 5 and not seen.has([pair[0], k]):
					seen[[pair[0], k]] = true
					print("  %s %.1f s of 19  %s [%s]" % [pair[0], pair[1][k] * 0.2, _tag(instance_from_id(k)), _clip(instance_from_id(k))])
		for k: int in inside:
			if not seen.has(["IN", k]):
				seen[["IN", k]] = true
				print("  IN x%d %s <- %s (at %s)" % [inside[k][0], _tag(instance_from_id(k)), ", ".join(inside[k][1]), inside[k][2]])
		for k: int in off:
			if not seen.has(["OFF", k]):
				seen[["OFF", k]] = true
				print("  OFF x%d gap %.2f over %s: %s (at %s)" % [off[k][0], off[k][1], off[k][2], _tag(instance_from_id(k)), off[k][3]])


func _clip(n: Node3D) -> String:
	for s: Dictionary in _routines.states:
		if is_same(s["node"], n):
			return "%s %s step %d, %.0f m off" % [s["def"]["id"], s["phase"], s["step"], (s["pos"] as Vector2).distance_to(Vector2(_pip.position.x, _pip.position.z))]
	var a := _player(n)
	return "%s x%.2f %s" % [a.current_animation, a.get_playing_speed(), "playing" if a.is_playing() else "still"] if a != null else "no player"


func _player(n: Node3D) -> AnimationPlayer:
	for c in n.find_children("*", "AnimationPlayer", true, false) + n.get_children(true):
		if c is AnimationPlayer:
			return c
		for d in c.find_children("*", "AnimationPlayer", true, false):
			return d
	return null


func _walks(n: Node3D) -> bool:
	var a := _player(n)
	if a == null or not a.is_playing():
		return false
	var clip := String(a.current_animation).to_lower()
	return clip.contains("walk") and a.get_playing_speed() > 0.05


func _views() -> void:
	RenderingServer.render_loop_enabled = false
	slice_ms = 1000.0
	_skip_story_triggers()
	var out := _arg_value("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	if not await _build_all(900.0, true):
		print("FAIL the world did not build in time")
	print("BUILT")
	for v: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(_arg_value("--views="))):
		if v.has("keeper"):   # the nth keeper at this shop model (or stall0, stall1: the two market stalls), seen from the customer's side
			var i := int(v.get("nth", 0))
			for e: Dictionary in _all_npcs():
				if int(e.get("stall", -1)) >= 0 and String(e.get("shop", "stall%d" % (int(e.get("stall", -1)) % 2))).contains(String(v["keeper"])):
					if i == 0:
						var st: Vector3 = e["stand"]
						v["at"] = [e["pos"].x, e["pos"].z]
						v["from"] = [st.x + (st.x - e["pos"].x) * 0.8, st.z + (st.z - e["pos"].z) * 0.8 + 0.5]
						break
					i -= 1
		var at := _v2(v["at"])
		var ours := v.has("from")
		if not ours:   # only where he could walk to
			_pip.position = Vector3(at.x, 0, at.y)
			_refresh_active()
			for k in 60:
				var q := at + Vector2(0, k * 0.2).rotated(k * 2.4)
				if _free(q):
					at = q
					break
		_pip.position = Vector3(at.x, _ground_y(at.x, at.y), at.y)
		if ours:   # out of the picture, but near enough that everyone is awake
			var aside := _v2(v["from"]) * 2.0 - at
			_pip.position = Vector3(aside.x, _ground_y(aside.x, aside.y), aside.y)
		_cam_yaw = deg_to_rad(float(v.get("yaw", 0.0)))
		_cam.position = Vector3.ZERO
		_cam_focus = Vector3.INF
		var t0 := Time.get_ticks_msec()
		var n := 0
		while n < int(v.get("frames", 45)) or (not ground_cover_ready(at) and Time.get_ticks_msec() - t0 < 4000):
			await get_tree().process_frame
			n += 1
		var cam: Camera3D = null
		if ours:
			var from := _v2(v["from"])
			cam = Camera3D.new()
			add_child(cam)
			cam.fov = float(v.get("fov", 45.0))
			cam.position = Vector3(from.x, _ground_y(from.x, from.y) + float(v.get("up", 1.6)), from.y)
			cam.look_at(Vector3(at.x, _ground_y(at.x, at.y) + float(v.get("look_up", 0.8)), at.y))
			cam.make_current()
		get_tree().paused = true
		var t1 := Time.get_ticks_msec()
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(out.path_join(String(v["name"]) + ".jpg"), 0.85)
		RenderingServer.render_loop_enabled = false
		get_tree().paused = false
		print("SHOT %s %.1f s, %.1f of it drawing" % [v["name"], (Time.get_ticks_msec() - t0) / 1000.0, (Time.get_ticks_msec() - t1) / 1000.0])
		if cam != null:
			cam.queue_free()
			_cam.make_current()
	get_tree().quit()


func _all_npcs() -> Array:
	var out: Array = []
	for id: String in _chunks:
		out.append_array(_chunks[id]["npcs"])
	return out


## Pip all over every square and street end, looking four ways: where the game would put the camera, and what is then in its face.
func _camera_sweep() -> void:
	var space := get_world_3d().direct_space_state
	var tally := {}
	var tried := 0
	for id: String in squares:
		var c: Vector2 = squares[id]["c"]
		var r: float = squares[id]["r"]
		for k in 16:
			var q := c + Vector2(0, r * (0.35 if k % 2 == 0 else 0.8)).rotated(TAU * k / 16.0)
			if not _free(q):
				continue
			_pip.position = Vector3(q.x, _ground_y(q.x, q.y), q.y)
			_refresh_active()
			_near_houses_at = Vector2.INF
			_near_houses_t = 0.0
			for w in 4:
				tried += 1
				var target := _pip.position + Vector3(0, 1.0, 0)
				var yaw := TAU * w / 4.0
				var unit := Vector3(sin(yaw) * cos(_cam_pitch), sin(_cam_pitch), cos(yaw) * cos(_cam_pitch))
				var cam := target + unit * _camera_reach(target, unit, ViewPrefs.camera_distance())
				cam.y = maxf(cam.y, _ground_y(cam.x, cam.z) + 0.6)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(cam, target))
				if hit.is_empty():
					continue
				var near := cam.distance_to(hit["position"])
				if near > 5.0:
					continue
				var label: String = _names.get(hit["rid"], "?")
				if not tally.has(label):
					tally[label] = []
				tally[label].append("%s pip %.1f,%.1f yaw %d, %.1f m from the camera" % [id, q.x, q.y, 90 * w, near])
	var keys := tally.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return tally[a].size() > tally[b].size())
	print("CAM %d views tried" % tried)
	for label: String in keys:
		print("CAM %4d  %s   e.g. %s" % [tally[label].size(), label, " | ".join(PackedStringArray((tally[label] as Array).slice(0, 3)))])


## How much of Pip, seen from `cam`, is behind something: 0 to 5 places on his body, and what covers the last of them.
## Leaves and flowers in the ground cover aren't counted: they thin out in front of him by themselves.
func _covered(cam: Vector3, feet: Vector3) -> Array:
	var side := (feet - cam).cross(Vector3.UP).normalized() * 0.3
	var n := 0
	var by := ""
	var at := Vector3.ZERO
	for spot: Vector3 in [Vector3(0, 0.3, 0), Vector3(0, 0.8, 0), Vector3(0, 1.3, 0), Vector3(0, 0.8, 0) + side, Vector3(0, 0.8, 0) - side]:
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam, feet + spot))
		if not hit.is_empty():
			n += 1
			by = _names.get(hit["rid"], "?")
			at = hit["position"]
	return [n, by, at]


func _stand_pip(q: Vector2) -> void:
	_pip.position = Vector3(q.x, _ground_y(q.x, q.y), q.y)
	if q.distance_to(_near_houses_at) > 3.0:
		_refresh_active()
		_near_houses_at = Vector2.INF
		_near_houses_t = 0.0


## Standing still all over the squares, looking eight ways; then walking every street both ways with the camera behind him, on
## either side and in front, eased as the game eases it (_process in district_3d.gd; keep the two alike).
func _hidden_sweep() -> void:
	const DT := 1.0 / 30.0
	var pace := RUN_SPEED * speed_scale
	var tally := {}
	var tried := 0
	var gone := 0
	var only_turn := _arg_value("--turn=")   # 0 to 3 for one of the walks, "still" for the squares
	for id: String in squares if only_turn in ["", "still"] else {}:
		for k in 24:
			var q: Vector2 = squares[id]["c"] + Vector2(0, float(squares[id]["r"]) * [0.35, 0.65, 0.9][k % 3]).rotated(TAU * k / 24.0)
			if not _free(q):
				continue
			_stand_pip(q)
			for w in 8:
				tried += 1
				var unit := Vector3(sin(TAU * w / 8.0) * cos(_cam_pitch), sin(_cam_pitch), cos(TAU * w / 8.0) * cos(_cam_pitch))
				var target := _pip.position + Vector3(0, 1.0, 0)
				var cam := target + unit * _camera_reach(target, unit, ViewPrefs.camera_distance())
				cam.y = maxf(cam.y, _ground_y(cam.x, cam.z) + 0.6)
				var c := _covered(cam, _pip.position)
				if c[0] == 5:
					gone += 1
					_note_hidden(tally, ("HOUSE " if _is_house_at(c[2]) else "") + String(c[1]), "%s pip %.1f,%.1f yaw %d, cover %.1f m from him" % [id, q.x, q.y, 45 * w, _pip.position.distance_to(c[2])])
	print("HID still: %d of %d views hide all of him" % [gone, tried])
	_print_hidden(tally)
	for turn in 4:
		if only_turn != "" and only_turn != str(turn):
			continue
		tally = {}
		var frames := 0
		var lost := 0
		var runs: Array[int] = []
		for st in streets:
			for way in 2:
				var a: Vector2 = st["a"] if way == 0 else st["b"]
				var b: Vector2 = st["b"] if way == 0 else st["a"]
				var dir := (b - a).normalized()
				var yaw := atan2(-dir.x, -dir.y) + turn * PI / 2.0
				_stand_pip(a)
				var focus := _pip.position + Vector3(0, 1.0, 0)
				var dist := ViewPrefs.camera_distance()
				var cam := Vector3.INF
				var run := 0
				for i in int(a.distance_to(b) / pace / DT):
					_stand_pip(a + dir * pace * DT * i)
					focus = focus.lerp(_pip.position + Vector3(0, 1.0, 0), DT * 7.0)
					var unit := Vector3(sin(yaw) * cos(_cam_pitch), sin(_cam_pitch), cos(yaw) * cos(_cam_pitch))
					var reach := _camera_reach(focus, unit, ViewPrefs.camera_distance())
					if reach < CAM_TIGHT:
						var best := reach
						var swing := 0.0
						for t: float in [-0.5, 0.5, -1.0, 1.0]:
							var room := _camera_reach(focus, Vector3(sin(yaw + t) * cos(_cam_pitch), sin(_cam_pitch), cos(yaw + t) * cos(_cam_pitch)), CAM_TIGHT + 2.0)
							if room > best + 0.4:
								best = room
								swing = signf(t)
						yaw += swing * 1.2 * DT
						unit = Vector3(sin(yaw) * cos(_cam_pitch), sin(_cam_pitch), cos(yaw) * cos(_cam_pitch))
					dist = lerpf(dist, reach, DT * 8.0)
					cam = focus + unit * dist if cam == Vector3.INF else cam.lerp(focus + unit * dist, DT * 6.0)
					cam.y = maxf(cam.y, _ground_y(cam.x, cam.z) + 0.6)
					frames += 1
					var c := _covered(cam, _pip.position)
					if c[0] == 5:
						lost += 1
						run += 1
						_note_hidden(tally, ("HOUSE " if _is_house_at(c[2]) else "") + String(c[1]), "%s pip %.1f,%.1f yaw %d, cover %.1f m from him" % [st.get("id", "?"), _pip.position.x, _pip.position.z, int(rad_to_deg(yaw)), _pip.position.distance_to(c[2])])
					elif run > 0:
						runs.append(run)
						run = 0
				if run > 0:
					runs.append(run)
		runs.sort()
		runs.reverse()
		print("HID walking, camera %s: %d of %d frames (%.2f%%) hide all of him, %d times, longest %s s, over half a second %d times" % [
				["behind", "to one side", "in front", "to the other side"][turn], lost, frames, 100.0 * lost / maxi(frames, 1), runs.size(),
				str(runs.slice(0, 5).map(func(r: int) -> float: return snappedf(r * DT, 0.1))), runs.filter(func(r: int) -> bool: return r > 15).size()])
		_print_hidden(tally)


## Is this a house (its walls or eaves), as opposed to a stall, a tree or an arch?
func _is_house_at(at: Vector3) -> bool:
	for b: Dictionary in _near_houses:
		if b.has("house"):
			var local := (Vector2(at.x, at.z) - (b["c"] as Vector2)).rotated(deg_to_rad(float(b["yaw"])))
			if absf(local.x) < float(b["hx"]) + 0.8 and absf(local.y) < float(b["hz"]) + 0.8:
				return true
	return false


func _note_hidden(tally: Dictionary, by: String, where: String) -> void:
	if not tally.has(by):
		tally[by] = []
	tally[by].append(where)


func _print_hidden(tally: Dictionary) -> void:
	var keys := tally.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return tally[a].size() > tally[b].size())
	var houses := 0
	for by: String in keys:
		houses += tally[by].size() if by.begins_with("HOUSE") else 0
	print("HID %5d  of those behind a house" % houses)
	for by: String in keys.slice(0, 14):
		var all: Array = tally[by]
		print("HID %5d  %s   e.g. %s | %s" % [all.size(), by, all[0], all[all.size() / 2]])
