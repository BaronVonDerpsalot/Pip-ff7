extends "res://scripts/towns/the_divide.gd"
## Pictures of The Divide's look (THE-358), drawing only what is kept.
##   xvfb-run ... scratch/divide_richer/views.tscn -- --out=<dir> [--only=a,b] [--light=dusk|night]
##   "signs" is the nearest three cards with writing on, from 4 m
## Each: where Pip stands and the way he looks, or where the camera is and what it looks at.
const VIEWS := [
	["arrive", Vector2(74, 192), -0.45], ["west", Vector2(37, 125), 0.25], ["halfway", Vector2(58, 136), -1.5], ["fall", Vector2(106, 17), -1.15],
	["fall_near", Vector3(121, 4.5, 14), Vector3(127, 6, 5)], ["foot", Vector3(117, 5.5, 22), Vector3(121, 2.0, 13)], ["lily", Vector2(160, 82), -0.5], ["quay", Vector2(156, 176), 0.6], ["bluff", Vector2(120, 78), -0.4],
	["over_west", Vector3(75, 30, 165), Vector3(35, 0, 110)], ["over_east", Vector3(130, 30, 165), Vector3(185, 0, 100)],
	["walk1", Vector2(150, 90), 2.2], ["walk2", Vector2(143, 95), 2.2], ["houses", Vector3(139, 9, 118), Vector3(160, 1, 100)], ["houses2", Vector3(172, 9, 118), Vector3(186, 2, 96)],
	["pond", Vector3(170, 3.4, 81), Vector3(170, 0.6, 72)], ["pool", Vector3(114, 4.2, 15), Vector3(119, 0.9, 8)], ["leaves", Vector2(0, 0), 0.0],
	["cave_in", Vector2(1, 0), 0.0], ["cave_mid", Vector2(2, 0), 0.0], ["cave_out", Vector2(3, 0), 0.0], ["face", Vector2(0, 0), 0.0], ["pip", Vector2(1, 0), 0.0], ["washing", Vector2(2, 0), 0.0],
	["bank", Vector3(120, 5, 178), Vector3(120, 4, 60)], ["bank_near", Vector3(120, 5, 140), Vector3(120, 4, 40)], ["trees", Vector3(150, 9, 95), Vector3(120, 4, 200)]]

var light := ""


func _raise() -> void:
	await super()
	var out := "/tmp/dr"
	var only: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
		if a.begins_with("--off="):
			for effect in a.trim_prefix("--off=").split(","):
				TownEffects.switch(effect, false)
		if a == "--low":
			Quality.set_tier(Quality.Tier.LOW)
		if a == "--medium":   # what a phone starts on
			Quality.set_tier(Quality.Tier.MEDIUM)
		if a == "--max":
			Quality.set_tier(Quality.Tier.MAX)
		if a == "--sharp":
			ViewPrefs._ensure()
			ViewPrefs._tilt = false   # not saved
			get_tree().call_group(TiltShift3D.GROUP, "refresh")
		if a.begins_with("--light="):
			light = a.trim_prefix("--light=")
	_go.call_deferred(out, only)


func _go(out: String, only: PackedStringArray) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps: only the frames that are kept are drawn
	await _settle()
	if OS.get_cmdline_user_args().has("--cut"):   # the posts by the water as they were, gone beyond 110 m
		for g: MultiMeshInstance3D in dressing.find_children("*", "MultiMeshInstance3D", true, false):
			if g.multimesh.mesh == dressing.houses.mesh("stake"):
				g.visibility_range_end = 110.0 * Quality.reach() + TownDressing.CELL * 0.5
	if OS.get_cmdline_user_args().has("--pops"):
		_pops()
	if light != "":
		var d := TownDusk.new(self)
		add_child(d)
		d.turn(light)
	var views := VIEWS.duplicate()
	if only.has("signs"):
		for l: Label3D in find_children("*", "Label3D", true, false).slice(0, 400):
			if l.text.length() > 3 and views.filter(func(x: Array) -> bool: return String(x[0]).begins_with("signs")).size() < 40:
				var p := l.global_position
				var way := l.global_basis.z * 3.5 if l.billboard == BaseMaterial3D.BILLBOARD_DISABLED else Vector3(2.0, 0.3, 3.0)
				views.append(["signs%d" % views.size(), p + way + Vector3(0, 0.3, 0), p])
				print("SIGN %d %s '%s' %s" % [views.size() - 1, l.font.get_font_name() if l.font != null else "-", l.text.left(30).replace("\n", " "), l.is_visible_in_tree()])
	if only.has("swing"):
		await _swing(out)
	if only.has("under"):
		await _swing(out, true)
	if only.has("swap"):   # each kind of tree at the distance where the plain one takes over: the near one, then the far one
		set_process(false)
		set_physics_process(false)
		var done := {}
		for n: Node in houses_in(dressing.houses):
			var model := String(n.get_meta("model", ""))
			if done.has(model) or not (model.begins_with("cypress") or model.begins_with("moss_oak")):
				continue
			done[model] = true
			var t := n as Node3D
			for far: bool in [false, true]:
				for i in 3:
					var part := t.get_child(i) as MeshInstance3D
					part.visibility_range_begin = 0.0
					part.visibility_range_end = 0.0
					part.visible = far == (i == 2)
				cam.look_at_from_position(t.position + Vector3(0, 9, 24), t.position + Vector3(0, 6, 0))
				dressing.tick(0.5)
				RenderingServer.render_loop_enabled = true
				await _snap(out, "swap_%s_%s" % [model, "far" if far else "near"])
				RenderingServer.render_loop_enabled = false
	for v: Array in views:
		if not only.is_empty() and not only.has(v[0]) and not only.has(String(v[0]).rstrip("0123456789")):
			continue
		_said.text = ""
		_hint.visible = false
		if v[0] == "leaves":   # under a tree, with the sun behind it
			var q: Vector2 = dressing.trees[40]
			var s := (get_child(0) as Node3D).basis.z
			v = [v[0], Vector3(q.x - s.x * 11.0, ground.top(q) + 2.0, q.y - s.z * 11.0), Vector3(q.x, ground.top(q) + 6.0, q.y)]
		if v[0] == "face" or v[0] == "pip":
			if v[0] == "pip":
				put_pip(Vector2(76, 190))
			var who: Node3D = pip if v[0] == "pip" else folk.folk[0]["body"]
			var from := who.position + who.basis.z.rotated(Vector3.UP, 0.7 if v[0] == "face" else 2.2) * (3.2 if v[0] == "face" else 2.1) + Vector3(0, 1.3, 0)
			v = [v[0], from, who.position + Vector3(0, 0.75, 0)]
		if v[0] == "washing":
			for mmi: MultiMeshInstance3D in dressing.find_children("*", "MultiMeshInstance3D", true, false):
				if mmi.material_override == dressing._cloth and mmi.multimesh.instance_count > 4 and mmi.multimesh.get_instance_custom_data(mmi.multimesh.instance_count / 2).r < 3.5:
					var spot := mmi.global_transform * mmi.multimesh.get_instance_transform(mmi.multimesh.instance_count / 2).origin
					var s := (get_child(0) as Node3D).basis.z
					v = [v[0], spot - Vector3(s.x, 0.12, s.z) * 17.0, spot]
					break
		if String(v[0]).begins_with("cave"):
			var rock: TownRock = ground.rocks.filter(func(r: TownRock) -> bool: return not r.cave.is_empty())[0]
			var l: PackedVector2Array = rock.cave["line"]
			var i := int([0.02, 0.30, 0.62][int(v[1].x) - 1] * l.size())
			var j := mini(i + 7, l.size() - 1)
			print("CAVE %s to %s, %d rows" % [l[0], l[-1], l.size()])
			v = [v[0], Vector3(l[i].x, rock.cave["floor"][i] + 2.1, l[i].y), Vector3(l[j].x, rock.cave["floor"][j] + 1.7, l[j].y)]
		var eye := v[1] is Vector3
		var at := Vector2(v[1].x, v[1].z) if eye else v[1] as Vector2
		set_process(not eye)
		set_physics_process(not eye)
		if not eye:
			put_pip(at)
			_yaw = v[2]
			pip.look.rotation.y = _yaw + PI
			await _settle()
			_follow(1.0, true)
		else:
			cam.look_at_from_position(v[1], v[2])
			folk.tick(0.1, cam, pip.position)
		if grass != null:
			grass.tick(at, 60000000)
		RenderingServer.render_loop_enabled = true
		await _snap(out, v[0])
		print("VIEW %s: %.2f M triangles, %d draws, tufts %d" % [v[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), grass.in_view(cam)])
		RenderingServer.render_loop_enabled = false
	get_tree().quit()


## Pip through one sheet of washing, seen from the side: twelve pictures, a tenth of a second apart. And how many in the town he can reach.
## `stay`: he stops under it instead, and the pictures are two seconds apart, so that every gust gets its go at him.
func _swing(out: String, stay := false) -> void:
	var best := {}
	var low := 0
	var all := 0
	for l in dressing.washing.lines:
		for c: Dictionary in l["cards"]:
			if c.has("peg"):
				continue
			all += 1
			var p := Vector2(c["top"].x, c["top"].z)
			var up: float = c["top"].y - float(c["long"]) - ground.stand(p, 0.5)
			if up < TownWashing.TALL and up > 0.2 and ground.house_at(p, 0.3) < 0:
				low += 1
				if c["wide"] > 1.0 and (best.is_empty() or absf(up - 0.75) < absf(float(best["up"]) - 0.75)):
					best = c
					best["up"] = up
	for l in dressing.washing.lines:
		var c: Dictionary = l["cards"][0]
		print("LINE %d cloths at %s, their feet %.2f m up" % [l["cards"].size(), (c["top"] as Vector3).round(), c["top"].y - float(c["long"]) - ground.stand(Vector2(c["top"].x, c["top"].z), c["top"].y - 1.5)])
	print("WASHING %d cloths, %d low enough for him, this one %.2f m up at %s" % [all, low, best.get("up", -1.0), best.get("top")])
	set_process(false)
	set_physics_process(false)
	var face: Vector3 = best["face"]
	var top: Vector3 = best["top"]
	for i in (1440 if stay else 108):
		var p := top + face * (minf(-1.0 + i * 0.05, 0.25 if i < 720 else 0.7) if stay else -1.0 + i * 0.05)
		pip.position = Vector3(p.x, ground.stand(Vector2(p.x, p.z), 0.5), p.z)
		pip.look.rotation.y = atan2(face.x, face.z)
		dressing.washing.tick(1.0 / 60.0, pip.position)
		if i % (120 if stay else 9) == 0:
			cam.look_at_from_position(top + (best["across"] as Vector3) * 3.4 + face * 1.2 + Vector3(0, -0.5, 0), top + Vector3(0, -1.0, 0))
			dressing.tick(0.5)
			RenderingServer.render_loop_enabled = true
			await _snap(out, ("under%02d" if stay else "swing%02d") % (i / (120 if stay else 9)))
			RenderingServer.render_loop_enabled = false


## What comes out of nothing as he nears it: all that is cut off by distance and has no plainer stand-in, the ones that are tallest on the screen as they appear first.
func _pops() -> void:
	var seen := {}
	for g: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		if g.visibility_range_end <= 0.0 or not g.is_visible_in_tree():
			continue
		var tall := g.get_aabb().size.y
		var what := "?"
		if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null and (g as MultiMeshInstance3D).multimesh.mesh != null:
			tall = (g as MultiMeshInstance3D).multimesh.mesh.get_aabb().size.y
			what = (g as MultiMeshInstance3D).multimesh.mesh.resource_path.get_file()
		elif g is MeshInstance3D:
			what = (g as MeshInstance3D).mesh.resource_path.get_file()
		var up: Node = g.get_parent()
		var k := "%s < %s %s, %s, to %.0f m, %.1f tall" % [g.get_class(), up.get_class(), up.get_meta("model", ""), what, g.visibility_range_end, tall]
		if not seen.has(k):
			seen[k] = [tall / g.visibility_range_end, 0, g.global_position.round()]
		seen[k][1] += 1
	var order := seen.keys()
	order.sort_custom(func(a: String, b: String) -> bool: return seen[a][0] > seen[b][0])
	for k: String in order.slice(0, 70):
		print("POP %.3f x%d %s %s" % [seen[k][0], seen[k][1], k, seen[k][2]])


func houses_in(of: Node) -> Array[Node]:
	return of.get_children().filter(func(n: Node) -> bool: return n.has_meta("model"))
