extends Node3D
## Films the music video for the film in Extras, inside the real 3D Wickwater (THE-300, docs/recipes/extras.md).
## Run from the project folder, with a screen to draw on and a fixed rate, so every run gives the same film:
##   godot --path . --fixed-fps 24 --resolution 1280x720 tools/music_video/film.tscn -- out=<dir> [what]
##     scout=OC.c,BG.a1   two stills of each place, to choose where to film
##     shot=<name>[,..]   those shots from FilmShots, one JPEG a frame
##     every=12           only one frame in so many, for a quick look
##     check              with shot=: draws nothing (so --headless will do) and lists whoever blinks in or out of the picture,
##                        jumps, or walks on the spot
## The song, the pictures and the film stay out of the repo.

const TOWN := "res://scenes/wickwater_3d.tscn"
const FPS := 24.0

var host: Node3D
var cam: Camera3D
var hero: Node3D
var hero_face: PipFace
var out := "/tmp/film"
var _opts := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		_opts[a.get_slice("=", 0)] = a.get_slice("=", 1) if a.contains("=") else ""
	out = _opts.get("out", out)
	DirAccess.make_dir_recursive_absolute(out)
	seed(300)
	if RenderingServer.get_current_rendering_method() != "forward_plus" and not _opts.has("check"):   # it falls back to the plain look without a word
		push_error("FILM needs Forward+, and this run has %s" % RenderingServer.get_current_rendering_method())
		get_tree().quit(1)
		return
	host = (load(TOWN) as PackedScene).instantiate() as Node3D
	host.set("backdrop", true)   # no map, words or marks, and nobody waits for Pip
	add_child(host)
	host.set("_cam_follow", false)
	host.set("slice_ms", 200.0)
	hero = host.get("_pip")
	hero_face = PipFace.of(hero)
	hero_face.fidgets = false
	hero_face.follows_talk = false
	hero_face._anim = null   # his mood and his mouth are the shots' to choose
	var run := AnimationLibrary.new()
	run.add_animation(&"run", FilmPip.anime_run())
	(hero.get_node("AnimationPlayer") as AnimationPlayer).add_animation_library(&"anime", run)
	cam = Camera3D.new()
	cam.far = 900.0
	add_child(cam)
	cam.make_current()
	if _opts.has("scout"):
		await _scout()
	elif _opts.has("serve"):
		await _serve()
	elif _opts.has("view"):
		await _views()
	elif _opts.has("cover"):
		await _list_cover()
	elif _opts.has("shot"):
		await _film()
	get_tree().quit()


## Stands the streets up round a point. Nothing is drawn meanwhile.
func stand_at(p: Vector2, reach := 60.0) -> void:
	RenderingServer.render_loop_enabled = false
	hero.position = Vector3(p.x, ground(p), p.y)
	var since := Time.get_ticks_msec()
	host.call("_update_stream", true)
	while Time.get_ticks_msec() - since < 240000:
		var up := true
		var chunks: Dictionary = host.get("_chunks")
		for def: Dictionary in host.call("_defs"):
			var room := minf(reach, float(host.call("stream_radius", def)) - 1.0)
			if float(host.call("_def_dist", def, p)) < room and String(chunks.get(def["id"], {}).get("state", "none")) != "ready":
				up = false
				break
		if up:
			break
		await get_tree().process_frame
	if host.has_method("ground_cover_ready"):
		while not bool(host.call("ground_cover_ready", p)) and Time.get_ticks_msec() - since < 260000:
			await get_tree().process_frame
	print("FILM streets up in %.1f s" % ((Time.get_ticks_msec() - since) / 1000.0))
	RenderingServer.render_loop_enabled = true


func ground(p: Vector2) -> float:
	return float(host.call("_ground_y", p.x, p.y))


## No signs of the game: words over heads, and the light beams and rings that mark doors and talks.
func hide_marks() -> void:
	for n: Node in host.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		var size := (g as MeshInstance3D).get_aabb().size if g is MeshInstance3D else Vector3.ZERO
		var beam := absf(size.y - 7.0) < 0.05 and size.x < 1.2 and g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if beam or (g is Label3D and not g.has_meta("painted") and not String(g.get_path()).contains("GateSign")):
			g.layers = 0   # the game turns some of them on and off itself


## Clears the grass and flowers round a point.
func mow(p: Vector2, reach: float) -> void:
	for n: MultiMeshInstance3D in host.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := n.multimesh
		if mm == null or n.global_position.distance_to(Vector3(p.x, 0, p.y)) > 120.0 or String(n.get_path()).contains("OrganHush"):
			continue
		for i in mm.instance_count:
			var at := n.global_transform * mm.get_instance_transform(i)
			if Vector2(at.origin.x, at.origin.z).distance_to(p) < reach:
				mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))


func light(named: String) -> void:
	host.call("_apply_light", named)


func still(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(path, 0.93)


func _scout() -> void:
	light(_opts.get("light", "morning"))
	for id: String in String(_opts["scout"]).split(","):
		var sq: Dictionary = (host.get("squares") as Dictionary)[id]
		var c: Vector2 = sq["c"]
		await stand_at(c)
		for k in 2:
			var from := c + Vector2.from_angle(0.6 + k * 2.6) * (float(sq["r"]) * 0.8)
			cam.position = Vector3(from.x, ground(from) + 2.2, from.y)
			cam.fov = 60.0
			cam.look_at(Vector3(c.x, ground(c) + 1.2, c.y))
			for i in 4:
				await get_tree().process_frame
			var t := Time.get_ticks_msec()
			await still("%s/%s_%d.jpg" % [out, id, k])
			print("FILM still %s %d, %d ms" % [id, k, Time.get_ticks_msec() - t])


## One still a view, from a text file of lines "name light fov  x up z  x up z": where the camera is and what it looks at.
func _views() -> void:
	var was := Vector2.INF
	for line in FileAccess.get_file_as_string(_opts["view"]).split("\n", false):
		var w := line.split(" ", false)
		if w.size() < 9 or line.begins_with("#"):
			continue
		var from := Vector2(float(w[3]), float(w[5]))
		var to := Vector2(float(w[6]), float(w[8]))
		var stand := from + (to - from).limit_length(25.0)
		if stand.distance_to(was) > 20.0:
			was = stand
			await stand_at(stand, float(_opts.get("reach", "60")))
			hide_marks()
		hero.visible = false
		light(w[1])
		cam.fov = float(w[2])
		cam.position = Vector3(from.x, ground(from) + float(w[4]), from.y)
		cam.look_at(Vector3(to.x, ground(to) + float(w[7]), to.y))
		for i in 3:
			await get_tree().process_frame
		await still("%s/%s.jpg" % [out, w[0]])


## What stands in a place that a Pip could hide behind: [box in the world, name], for boxes between two heights.
func cover(near: Vector2, reach: float, low := 0.5, high := 14.0) -> Array:
	var found := []
	for v: VisualInstance3D in host.find_children("*", "VisualInstance3D", true, false):
		if not v.is_visible_in_tree() or v is Light3D or v is Label3D or v is GPUParticles3D:
			continue
		if v is MultiMeshInstance3D:
			var mm := (v as MultiMeshInstance3D).multimesh
			if mm == null or mm.mesh == null or mm.instance_count > 400:
				continue
			for i in mm.instance_count:
				_note_cover(found, v.global_transform * mm.get_instance_transform(i) * mm.mesh.get_aabb(), v, near, reach, low, high)
		else:
			_note_cover(found, v.global_transform * v.get_aabb(), v, near, reach, low, high)
	return found


func _note_cover(found: Array, box: AABB, v: Node, near: Vector2, reach: float, low: float, high: float) -> void:
	var c := box.get_center()
	if Vector2(c.x, c.z).distance_to(near) < reach and box.size.y > low and box.size.y < high and maxf(box.size.x, box.size.z) < 16.0:
		found.append([box, v])


func _list_cover() -> void:
	for id: String in String(_opts["cover"]).split(","):
		var c := Vector2(float(id.get_slice(":", 0)), float(id.get_slice(":", 1))) if id.contains(":") else \
				(host.get("squares") as Dictionary)[id]["c"] as Vector2
		await stand_at(c)
		for f: Array in cover(c, float(_opts.get("reach", "32"))):
			var b: AABB = f[0]
			print("COVER %s %s c=(%.1f,%.1f) y=%.1f..%.1f size=%.1fx%.1f" % [id, String((f[1] as Node).get_path()).right(60), b.get_center().x,
					b.get_center().z, b.position.y, b.end.y, b.size.x, b.size.z])


## Stays open and films what is asked for, so that trying a shot again takes seconds: write "shot=face every=8" to the file
## given as serve=, and it is deleted once the pictures are there. The shots are read afresh each time.
func _serve() -> void:
	var ask: String = _opts["serve"]
	print("FILM waiting")
	while true:
		RenderingServer.render_loop_enabled = false
		while not FileAccess.file_exists(ask):
			await get_tree().process_frame
			OS.delay_msec(20)
		OS.delay_msec(50)
		var words := FileAccess.get_file_as_string(ask).strip_edges()
		if words == "quit":
			return
		for a in words.split(" ", false):
			_opts[a.get_slice("=", 0)] = a.get_slice("=", 1)
		if words.begins_with("cover="):
			await _list_cover()
		elif words.begins_with("view="):
			await _views()
		else:
			await _film()
		DirAccess.remove_absolute(ask)


func _film() -> void:
	var src := GDScript.new()
	src.source_code = FileAccess.get_file_as_string("res://tools/music_video/film_shots.gd").replace("class_name FilmShots", "")
	if src.reload() != OK:
		return
	var shots: RefCounted = src.new(self)
	var every := int(_opts.get("every", "1"))
	var since := Time.get_ticks_msec()
	for named: String in String(_opts["shot"]).split(","):
		var dir := out.path_join(named)
		DirAccess.make_dir_recursive_absolute(dir)
		for f in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir.path_join(f))
		await shots.begin(named)
		var frames := roundi(shots.seconds(named) * FPS)
		if _opts.has("check"):
			await _check(shots, named, frames)
			shots.end()
			continue
		for f in frames:
			shots.step(f / FPS)
			if f % every == 0 or f == frames - 1:
				RenderingServer.render_loop_enabled = true
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s/%05d.jpg" % [dir, f], 0.95)
			else:
				RenderingServer.render_loop_enabled = false
				await get_tree().process_frame
		shots.end()
		print("FILM %s: %d frames, %.0f s" % [named, frames, (Time.get_ticks_msec() - since) / 1000.0])
	shots.close()


## Goes through a shot without drawing it, looking for the things that spoil it.
func _check(shots: RefCounted, named: String, frames: int) -> void:
	var was := {}
	var still_for := {}
	for f in frames:
		shots.step(f / FPS)
		var seen := {}
		for d: Dictionary in shots._d:
			var clip := String((d["anim"] as AnimationPlayer).current_animation)
			seen["pip%d" % shots._d.find(d)] = [d["pip"], clip in ["anime/run", "pip_walk", "pip_creep", "pip_run"]]
		for v: Dictionary in shots._folk():
			seen["folk %s %s" % [v.get("story", ""), (v["node"] as Node).name]] = [v["node"], false]
		for k: String in seen:
			var n := seen[k][0] as Node3D
			var mid := n.global_position + Vector3.UP * 0.5
			var on := n.is_visible_in_tree() and n.scale.length() > 0.05 and cam.is_position_in_frustum(mid)
			var px := cam.unproject_position(mid) / get_viewport().get_visible_rect().size if on else Vector2.ZERO
			if was.has(k):
				var old: Array = was[k]
				if on != bool(old[0]):
					var p: Vector2 = px if on else old[2]
					if n.is_visible_in_tree() != bool(old[3]):
						print("CHECK %s f%d %s %s at (%.2f, %.2f), %.1f m off" % [named, f, k, "appears" if on else "vanishes", p.x, p.y,
								cam.position.distance_to(mid)])
				elif on and k.begins_with("folk") and mid.distance_to(old[1]) > 0.5:
					print("CHECK %s f%d %s jumps %.1f m" % [named, f, k, mid.distance_to(old[1])])
				var stuck := on and bool(seen[k][1]) and mid.distance_to(old[1]) < 0.004
				still_for[k] = int(still_for.get(k, 0)) + 1 if stuck else 0
				if still_for[k] == 5:
					print("CHECK %s f%d %s walks on the spot at (%.2f, %.2f)" % [named, f, k, px.x, px.y])
			was[k] = [on, mid, px, n.is_visible_in_tree()]
		await get_tree().process_frame
	print("CHECKED %s, %d villagers in it, %d kept out, %d held" % [named, shots._there.size(), shots._away.size(), shots._held.size()])
