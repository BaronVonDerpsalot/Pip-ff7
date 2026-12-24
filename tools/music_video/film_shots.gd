class_name FilmShots
extends RefCounted
## The shots of the film, to the user's outline (THE-300): what is in each and how it moves. film.gd draws them, cut.py puts
## them together with the song. How-to: docs/recipes/extras.md.
## `_do_<shot>(t)` works everything out from the shot's own time, so a shot comes out the same every time.

## The song: 140 beats a minute, four to a bar. It is quiet until the kick at 0:41, which is bar 0.
const DROP := 40.54
const BEAT := 60.0 / 140.0
const BAR := BEAT * 4.0

## Each shot: the bar it starts at and how many it lasts. The quiet opening is in seconds before the kick.
const SHOTS := {
	# 0:00 the village, and nothing whatever happens
	"dawn_lake": [-DROP / BAR, 11.6 / BAR], "dawn_rocks": [-28.94 / BAR, 7.6 / BAR], "dawn_tree": [-21.34 / BAR, 7.2 / BAR],
	"dawn_square": [-14.14 / BAR, 7.1 / BAR], "dawn_street": [-7.04 / BAR, 7.04 / BAR],
	# 0:41 glimpses
	"dash_street": [0, 2], "dash_rocks": [2, 2], "dash_roofs": [4, 2], "dash_stall": [6, 2], "dash_crate": [8, 2],
	"dash_tree": [10, 1], "dash_fin": [11, 1], "dash_square": [12, 2], "nobody": [14, 2],
	# 1:08 boom
	"boom_lens": [16, 1], "boom_far": [17, 1], "boom_top": [18, 2], "boom_stall": [20, 1], "boom_roofs": [21, 1], "boom_all": [22, 2],
	# 1:22 a rest: sunset, and two or three things at once
	"dusk_lake": [24, 3], "split_a1": [27, 3], "split_a2": [27, 3], "split_b1": [30, 3], "split_b2": [30, 3], "split_b3": [30, 3],
	"dusk_street": [33, 3],
	# 1:42 he thinks we can't see him
	"hide_barrel": [36, 2], "hide_post": [38, 2],
	# 1:49 the rooftop, a side for each run of the guitar
	"hero_low": [40, 2], "hero_side": [42, 2], "hero_back": [44, 2], "hero_sun": [46, 3],
	# 2:05 stealth again, by night, and more of it
	"night_wall": [49, 2], "night_crate": [51, 2], "night_fins": [53, 2], "night_leap": [55, 2], "night_shadow": [57, 2],
	"night_corner": [59, 2], "night_barrels": [61, 2], "night_statue": [63, 2], "night_dash1": [65, 1], "night_dash2": [66, 1],
	"night_dash3": [67, 1], "night_dash4": [68, 1], "night_dash5": [69, 1], "night_eyes": [70, 2],
	# 2:44 boom, boom, boom
	"bang_lens": [72, 1], "bang_far": [73, 1], "bang_fountain": [74, 1], "bang_stall": [75, 1], "bang_roofs": [76, 1],
	"bang_top": [77, 1], "bang_pack": [78, 4], "bang_crowd": [82, 2], "bang_stop": [84, 1],
	# 3:06 the game is up
	"caught": [85, 2], "strut_front": [87, 3], "sass": [90, 2], "strut_side": [92, 2], "shrug": [94, 2], "wiggle": [96, 2],
	"kiss": [98, 2], "strut_away": [100, 5.4],
}
## Where the grass has to go for the camera to see anything: x, z, metres round it.
const MOWN := {
	"dawn_rocks": [Vector3(284, 195.5, 5), Vector3(288, 202, 6)], "dash_rocks": [Vector3(285.6, 195, 5), Vector3(289.5, 202, 6), Vector3(294, 206, 3)],
	"dawn_tree": [Vector3(-14.5, -261, 6)], "dash_tree": [Vector3(-17.5, -268, 5), Vector3(-20.5, -273, 5), Vector3(-23, -278, 4.5)],
	"split_b2": [Vector3(268, -68, 5), Vector3(272, -72, 6)], "split_b3": [Vector3(-2, 212, 4)],
}
const RUN := 9.0              ## metres a second, his anime run
const RUN_ON := 0.7           ## and how much of a dash he runs before it and after it, so that he comes and goes out of sight
const TOWN := Vector2(0, 0)
const ROAD := Vector2(0, 62)  ## the straight road south out of Market Square
const STALL := Vector2(6.6, -16.2)
const HOUSE_A := Vector2(15.4, 25.1)
const HOUSE_B := Vector2(23.3, 18.1)
## Where the camera stands in Market Square for the pops, and what it looks at.
const HOUSE_C := Vector2(19.0, 12.2)
const ROOFS_EYE := Vector3(2.4, 2.1, 16.5)
const SQUARE_EYE := Vector2(-9.0, 4.0)
const SQUARE_AIM := Vector2(4.0, -6.0)
const NEW := "res://assets/new_models/"

var film: Node3D
var sun := Vector3.DOWN
var tint := Color.WHITE       ## the light of the hour on the Pips, who are drawn without the scene's own
var _shot := ""
var _props: Array[Node] = []
var _pops: Array[Dictionary] = []
var _puffs: Array[Dictionary] = []
var _d: Array[Dictionary] = []   # the shot's own Pips
var _flock: FilmFlock
var _lines: ShaderMaterial
var _layer := CanvasLayer.new()
var _rng := RandomNumberGenerator.new()
var _spot := Vector3.ZERO     # worked out once a shot, for whatever it needs
var _things: Array[Node3D] = []
var _room: Array[Array] = []  # places the shot needs clear: [where, metres, whether it is the camera's]
var _there := {}              # villagers in the shot from its first picture
var _away := {}               # and those kept out of it
var _moved := {}              # what of the town was put elsewhere or out of sight for the shot: where it was
var _held := {}               # and those told to stand still, with their record


func _init(f: Node3D) -> void:
	film = f
	_layer.layer = 5
	f.add_child(_layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lines = ShaderMaterial.new()
	_lines.shader = load("res://tools/music_video/speed_lines.gdshader")
	rect.material = _lines
	_layer.add_child(rect)


func close() -> void:
	_layer.queue_free()


func seconds(named: String) -> float:
	return float(SHOTS[named][1]) * BAR


func begin(named: String) -> void:
	_shot = named
	_rng.seed = hash(named)
	film.hero.visible = false
	_rush(0.0)
	await film.stand_at(_place(named), 60.0)
	_sky(_time_of_day(named))
	tint = {"morning": Color.WHITE, "golden": Color(1.0, 0.92, 0.80), "dusk": Color(0.98, 0.78, 0.80), "bluehour": Color(0.72, 0.62, 0.86)}[_time_of_day(named)]
	await call("_set_" + named)
	film.hide_marks()
	if named.contains("stall") or named in ["split_b1", "night_dash3"]:
		_ready_stall()
	if _place(named) == TOWN:
		film.mow(STALL, 3.4)
	for m: Vector3 in MOWN.get(named, []):   # x, z, and how far round it
		film.mow(Vector2(m.x, m.y), m.z)
	for i in 16:   # the villagers find their places
		await film.get_tree().process_frame
	_cast()


func _place(named: String) -> Vector2:
	match named:
		"dawn_lake", "dusk_lake": return Vector2(396, -22)
		"dawn_rocks", "dash_rocks": return Vector2(294, 206)
		"dawn_tree", "dash_tree": return Vector2(-22, -272)
		"split_b2": return Vector2(276, -74)
		"split_b3": return Vector2(-1, 196)
		"dawn_street", "dash_street", "dusk_street", "split_a1", "night_wall", "night_dash2", "night_dash4", "strut_front", "strut_away", \
				"bang_pack", "night_corner":
			return Vector2(ROAD.x, 58)
	return TOWN


func _time_of_day(named: String) -> String:
	if named.begins_with("dusk") or named.begins_with("hero") or named == "split_a1" or named == "strut_away":
		return "dusk"
	if named.begins_with("split") or named.begins_with("hide") or named in ["dawn_lake", "strut_front", "sass", "strut_side", "shrug", "wiggle", "kiss"]:
		return "golden"
	if named.begins_with("night"):
		return "bluehour"
	return "morning"


func step(t: float) -> void:
	_play_to(t)
	_hold_folk()


func _play_to(t: float) -> void:
	call("_do_" + _shot, t)
	for p in _pops:
		_step_pop(p, t)
	for p in _puffs:
		_step_puff(p, t)


func end() -> void:
	for n in _props:
		if is_instance_valid(n):
			n.queue_free()
	_props.clear()
	_pops.clear()
	_puffs.clear()
	_d.clear()
	_things.clear()
	_flock = null
	for v in _folk():
		if _held.has(v["node"]):
			v.erase("reacting")
		if not v.has("inside"):
			_see(v["node"], true)
	_away.clear()
	_held.clear()
	_there.clear()
	for n: Node3D in _moved:
		if is_instance_valid(n):
			n.transform = _moved[n]
			n.visible = true
	_moved.clear()


# --- what the shots are made of --------------------------------------------------------------------------------

func _own(n: Node) -> Node:
	film.add_child(n)
	_props.append(n)
	return n


func _at(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, film.ground(Vector2(x, z)) + up, z)


func _on(p: Vector2, up := 0.0) -> Vector3:
	return _at(p.x, p.y, up)


func _look(from: Vector3, to: Vector3, fov := 50.0, roll := 0.0) -> void:
	film.cam.position = from
	film.cam.fov = fov
	film.cam.look_at(to)
	film.cam.rotate_object_local(Vector3.BACK, deg_to_rad(roll))


## A knock to the camera at `since` 0, dying away.
func _shake(since: float, by: float) -> void:
	if since < 0.0:
		return
	var k := by * exp(-since * 7.0)
	film.cam.position += film.cam.basis * Vector3(sin(since * 71.0), cos(since * 83.0), 0.0) * k


func _rush(amount: float, t := 0.0) -> void:
	_lines.set_shader_parameter("amount", amount)
	_lines.set_shader_parameter("now", t)


## The time of day, with the sun put wherever the shot wants it (`from`: the way to it from here).
func _sky(named: String, from := Vector3.ZERO) -> void:
	film.light(named)
	if from != Vector3.ZERO:
		var look: Dictionary = (film.host.get("_look_now") as Dictionary).duplicate()
		look["pos"] = from
		film.host.call("_put_light", look)
	sun = -((film.host.get("_look_now")["pos"] as Vector3).normalized())


## One of the shot's Pips: {pip, face, pose, anim}.
func _pip(mood := &"happy") -> Dictionary:
	var pip := FilmPip.make(sun)
	_own(pip)
	var face := FilmPip.wake(pip)
	face.mood = mood
	face._anim = null
	_tint(pip, tint)
	var d := {"pip": pip, "face": face, "pose": pip.get_meta(&"pose"), "anim": pip.get_node("AnimationPlayer")}
	_d.append(d)
	return d


## Where one of them is and what he is doing. `poses` are FilmPose's, with how much of each.
func _act(d: Dictionary, at: Vector3, yaw: float, clip: StringName, poses := {}, t := 0.0, pace := 1.0) -> void:
	var pip: Node3D = d["pip"]
	pip.visible = true
	pip.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * FilmPip.SCALE), at)
	var anim: AnimationPlayer = d["anim"]
	var loop := "pip_run" if clip == &"anime/run" else String(clip)
	if anim.current_animation != clip:
		anim.play(clip, 0.0, PipLoops.beat(loop) * pace if clip != &"pip_idle" else 1.0)
	(d["pose"] as FilmPose).on = poses
	(d["pose"] as FilmPose).now = t


## Dashes one from `a` to `b` between two moments of the shot, and hides him the rest of the time.
func _dash(d: Dictionary, a: Vector3, b: Vector3, from: float, to: float, t: float) -> void:
	var k := (t - from) / (to - from)
	_act(d, a.lerp(b, clampf(k, -RUN_ON, 1.0 + RUN_ON)), atan2(b.x - a.x, b.z - a.z), &"anime/run", {}, t, 1.35)
	(d["pip"] as Node3D).visible = k >= -RUN_ON and k <= 1.0 + RUN_ON


## Cartwheels one along from `a` to `b`, `turns` times over.
func _cartwheel(d: Dictionary, a: Vector3, b: Vector3, from: float, to: float, turns: float, t: float) -> void:
	var k := (t - from) / (to - from)
	var u := clampf(k, 0.0, 1.0)
	var way := (b - a).normalized()
	var spin := u * turns * TAU
	_act(d, Vector3.ZERO, 0.0, &"pip_idle", {&"star": 1.0}, t)
	# he faces across the way he goes, and turns about his middle, which rises as he goes over
	var facing := Basis(Vector3.UP, atan2(way.x, way.z) - PI * 0.5)
	var middle := a.lerp(b, u) + Vector3.UP * (0.56 + 0.10 * absf(sin(spin * 0.5)))
	var turned := Basis(facing.z, -spin) * facing
	(d["pip"] as Node3D).transform = Transform3D(turned.scaled(Vector3.ONE * FilmPip.SCALE), middle - turned.y * 0.5)
	(d["pip"] as Node3D).visible = k >= 0.0 and k <= 1.0


## Leaps one in an arc `high` over the line, rolled up and turning over in the air.
func _leap(d: Dictionary, a: Vector3, b: Vector3, from: float, to: float, high: float, turns: float, t: float) -> void:
	var u := clampf((t - from) / (to - from), 0.0, 1.0)
	var rolled := smoothstep(0.08, 0.3, u) * (1.0 - smoothstep(0.7, 0.92, u))
	_act(d, Vector3.ZERO, 0.0, &"pip_idle" if u <= 0.0 or u >= 1.0 else &"anime/run", {&"tuck": rolled}, t)
	var facing := Basis(Vector3.UP, atan2(b.x - a.x, b.z - a.z))
	var turned := Basis(facing.x, smoothstep(0.12, 0.88, u) * turns * TAU) * facing
	var middle := a.lerp(b, u) + Vector3.UP * (0.5 + high * 4.0 * u * (1.0 - u))
	(d["pip"] as Node3D).transform = Transform3D(turned.scaled(Vector3.ONE * FilmPip.SCALE), middle - turned.y * 0.5)


## A thing to hide behind, `high` metres tall.
func _thing(named: String, at: Vector3, yaw: float, high: float) -> Node3D:
	var path := named if named.begins_with("res://") else NEW + named + ".glb"
	var n: Node3D = film.host.call("_piece", path, at, yaw, 0.0, high, Color.WHITE, 0.03)
	_props.append(n)
	_things.append(n)
	return n


func _tint(pip: Node3D, by: Color) -> void:
	for mi: MeshInstance3D in pip.find_children("*", "MeshInstance3D", true, false):
		for i in mi.get_surface_override_material_count():
			var mat := mi.get_surface_override_material(i) as ShaderMaterial
			if mat != null:
				var was: Variant = mat.get_shader_parameter("base_colour")
				mat.set_shader_parameter("base_colour", (was as Color if was is Color else Color.WHITE) * by)


## Only his shape, against the light, with a thread of it round his edge.
func _shadow_only(d: Dictionary, dark := 0.05) -> void:
	for mi: MeshInstance3D in (d["pip"] as Node3D).find_children("*", "MeshInstance3D", true, false):
		for i in mi.get_surface_override_material_count():
			var mat := mi.get_surface_override_material(i) as ShaderMaterial
			if mat != null:
				mat.set_shader_parameter("base_colour", Color(dark * 1.25, dark * 0.7, dark * 1.0))
				mat.set_shader_parameter("tex_bright", 1.0)


## How near the camera a villager may be in this shot.
func _camera_room() -> float:
	if _shot in ["dash_fin", "night_fins", "night_crate", "dash_crate", "night_barrels", "dash_tree"]:
		return 9.0
	if _shot in ["dawn_street", "dash_street", "night_dash2", "night_dash4"] or _shot == "hide_post":   # seen through a long lens
		return 14.0
	if _shot.contains("stall") or _shot == "split_b1" or _shot == "boom_far":
		return 7.5
	if _shot.begins_with("bang") or _shot.begins_with("hide_b"):
		return 5.0
	return 5.5


## Before the first picture: runs through the shot unseen to learn where the camera and the Pips will go, and sends away
## whoever stands there. Nobody comes or goes after that (`_hold_folk`), so no villager ever blinks out of the picture.
func _cast() -> void:
	_room.clear()
	_away.clear()
	_held.clear()
	var last := seconds(_shot)
	var clear := _camera_room()
	var t := 0.0
	while t <= last:
		_play_to(t)
		_room.append([film.cam.position, clear, true])
		for d in _d:
			if (d["pip"] as Node3D).visible and not d.has("mixes"):
				_room.append([(d["pip"] as Node3D).global_position, 1.7, false])
		t += 0.1
	for v: Dictionary in _folk():
		if _in_the_way(v, 0.0) or v.has("inside") or not (v["node"] as Node3D).visible \
				or (v["node"] as Node3D).scale.x < _full_size(v) * 0.98:
			_away[v["node"]] = true
		else:
			_there[v["node"]] = true


func _folk() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for v: Dictionary in film.host.get("_active_npcs"):
		if is_instance_valid(v.get("node")):
			out.append(v)
	return out


func _full_size(v: Dictionary) -> float:
	for s: Dictionary in (film.host.get("_routines") as Object).get("states"):
		if is_same(s["n"], v):
			return (s["scale"] as Vector3).x
	return 0.0


func _in_the_way(v: Dictionary, more: float) -> bool:
	var there := (v["node"] as Node3D).global_position
	if _flock != null and _place(_shot) != TOWN and absf(there.x - ROAD.x) < 7.0 + more:
		return true
	if _moved.has(v["node"]):   # the frog minds the stall, whatever happens
		return false
	for r: Array in _room:
		if there.distance_to(r[0]) < float(r[1]) + more:
			return true
	return false


## The villagers during the shot: whoever is away stays away, and whoever is there stops short of the Pips and the camera
## and doesn't go home.
func _hold_folk() -> void:
	for l: Node in film.get_tree().get_nodes_in_group(&"speech"):
		(l as VisualInstance3D).layers = 0
	var going := {}
	for s: Dictionary in (film.host.get("_routines") as Object).get("states"):
		if s["phase"] == "vanish" or (s.get("home_after", false) and s["phase"] == "walk" and (s["goal"] as Vector2).distance_to(s["pos"]) < 0.5):
			going[s["node"]] = s["scale"]
	for v in _folk():
		var n := v["node"] as Node3D
		if not _there.has(n):
			_away[n] = true
		if _away.has(n):
			_see(n, false)
			continue
		if not _held.has(n) and not v.has("reacting") and (going.has(n) or _in_the_way(v, 0.25)):
			_held[n] = v
			v["reacting"] = true   # the routines leave whoever has this alone
			for a: AnimationPlayer in n.find_children("*", "AnimationPlayer", true, false):
				SharedClips.stand(a)
		if _held.has(n) and going.has(n):
			n.scale = going[n]


func _see(n: Node3D, on: bool) -> void:
	n.visible = on
	var blob: Variant = n.get_meta("blob") if n.has_meta("blob") else null
	if is_instance_valid(blob):
		(blob as Node3D).visible = on


## A Pip who pops up at `beat` of the shot: `at` is where his feet end up, `from` where he comes from (added to it).
func _pop(beat: float, at: Vector3, from: Vector3, yaw: float, mood := &"happy", poses := {}, size := 1.0, tilt := 0.0) -> Dictionary:
	var d := _pip(mood)
	d.merge({"t": beat * BEAT, "at": at, "from": from, "yaw": yaw, "size": size, "tilt": tilt, "poses": poses, "lens": false, "gone": INF})
	(d["pip"] as Node3D).visible = false
	_pops.append(d)
	return d


## One who pops into the picture right at the lens: `at` and `from` are in the camera's own space, and he looks at it.
func _pop_lens(beat: float, at: Vector3, from: Vector3, tilt: float, mood := &"happy", yaw := 0.0, poses := {}) -> Dictionary:
	var d := _pop(beat, at, from, yaw, mood, poses, 1.0, tilt)
	d["lens"] = true
	return d


func _step_pop(p: Dictionary, t: float) -> void:
	var since: float = t - float(p["t"]) + 0.06   # he starts a hair early, so that he is up on the beat
	var pip: Node3D = p["pip"]
	pip.visible = since >= 0.0
	if since < 0.0:
		return
	var k := _spring(since)
	if t > float(p["gone"]):
		k = 1.0 - smoothstep(0.0, 0.16, t - float(p["gone"]))
		pip.visible = k > 0.02
	var stretch := 1.0 + 0.30 * exp(-since * 9.0) * cos(since * 26.0)
	(p["pose"] as FilmPose).on = p["poses"]
	(p["pose"] as FilmPose).now = t
	var size := FilmPip.SCALE * float(p["size"])
	var place := (p["at"] as Vector3) + (p["from"] as Vector3) * (1.0 - k)
	var turned := Basis(Vector3.BACK, deg_to_rad(p["tilt"])) * Basis(Vector3.UP, p["yaw"])
	var shape := turned * Basis.from_scale(Vector3(size / sqrt(stretch), size * stretch, size / sqrt(stretch)))
	if p["lens"]:
		pip.global_transform = film.cam.global_transform * Transform3D(shape, place)
	else:
		pip.global_transform = Transform3D(shape, place)


## 0 to 1 in about a sixth of a second, going past it and settling.
func _spring(since: float) -> float:
	return 1.0 - exp(-since * 15.0) * cos(since * 17.0)


## A cartoon puff of dust at a moment of the shot.
func _puff(when: float, at: Vector3, size := 1.0) -> void:
	var balls: Array[MeshInstance3D] = []
	for i in 7:
		var b := MeshInstance3D.new()
		b.mesh = SphereMesh.new()
		(b.mesh as SphereMesh).radial_segments = 14
		(b.mesh as SphereMesh).rings = 7
		var mat := StandardMaterial3D.new()
		mat.albedo_color = (Color("f3e6cc") if i % 2 == 0 else Color("dfcfae")) * tint * (0.6 if tint.r < 0.8 else 1.0)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		b.material_override = mat
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.visible = false
		_own(b)
		balls.append(b)
	_puffs.append({"balls": balls, "t": when, "at": at, "size": size, "turn": _rng.randf() * TAU})


func _step_puff(p: Dictionary, t: float) -> void:
	var k := (t - float(p["t"])) / 0.55
	for i in (p["balls"] as Array).size():
		var b: MeshInstance3D = p["balls"][i]
		b.visible = k >= 0.0 and k < 1.0
		if b.visible:
			var a := float(p["turn"]) + TAU * i / 7.0
			var out := 1.0 - pow(1.0 - k, 3.0)
			b.position = (p["at"] as Vector3) + Vector3(cos(a), 0.35 + 0.3 * sin(i * 2.3), sin(a)) * out * 0.7 * float(p["size"])
			b.scale = Vector3.ONE * (0.45 * (1.0 - k * k) * (0.7 + 0.3 * sin(i * 1.7)) * float(p["size"]))


## The highest thing at a spot, by dropping a ray on the meshes there. `among`: from `_tall`, when many spots are asked about.
func _roof(p: Vector2, among: Array[Array] = []) -> float:
	var best: float = film.ground(p)
	for f: Array in (_tall(p, 9.0) if among.is_empty() else among):
		var box: AABB = f[0]
		if p.x < box.position.x or p.x > box.end.x or p.y < box.position.z or p.y > box.end.z:
			continue
		var at: Transform3D = f[1]
		var inv := at.affine_inverse()
		var hit := (f[2] as TriangleMesh).intersect_ray(inv * Vector3(p.x, 60.0, p.y), (inv.basis * Vector3.DOWN).normalized())
		if not hit.is_empty():
			best = maxf(best, (at * (hit["position"] as Vector3)).y)
	return best


## The buildings round a spot, ready for rays: [box, where, triangles].
func _tall(p: Vector2, reach: float) -> Array[Array]:
	var out: Array[Array] = []
	for f: Array in film.cover(p, reach, 3.0, 30.0):
		var mi := f[1] as MeshInstance3D
		if (f[0] as AABB).position.y > 2.0 or mi == null or mi.mesh == null:   # smoke, bunting, lanterns
			continue
		var tri := mi.mesh.generate_triangle_mesh()
		if tri != null:
			out.append([f[0], mi.global_transform, tri])
	return out


## The top of a house: the highest spot within `reach` of its middle.
func _peak(house: Vector2, reach := 3.0) -> Vector3:
	var best := Vector3(house.x, -INF, house.y)
	var among := _tall(house, 9.0 + reach)
	for ix in range(-4, 5):
		for iz in range(-4, 5):
			var p := house + Vector2(ix, iz) * reach / 4.0
			var y := _roof(p, among)
			if y > best.y:
				best = Vector3(p.x, y, p.y)
	return best


func _yaw_to(from: Vector3, to: Vector3) -> float:
	return atan2(to.x - from.x, to.z - from.z)


## Half a view's worth of drift, for shots that only breathe.
func _drift(from: Vector3, to: Vector3, move: Vector3, t: float, fov: float) -> void:
	_look(from + move * (t / seconds(_shot)), to, fov)


# --- 0:00 nothing happens -----------------------------------------------------------------------------------------

func _set_dawn_lake() -> void:
	pass


func _do_dawn_lake(t: float) -> void:
	_look(_at(399.0, -31.0, 1.6) + Vector3(0.25 * t, 0.05 * t, 0.12 * t), _at(458, -3, 7.0), 44.0)
	_sky("golden", Vector3(59.0, lerpf(4.0, 12.0, t / seconds(_shot)), 31.0).normalized() * 15.0)   # the sun, coming up


func _set_dawn_rocks() -> void:
	_rocks()


func _rocks() -> void:
	_thing("rock_mossy", _at(286.7, 203.6), 200.0, 1.15)


func _do_dawn_rocks(t: float) -> void:
	_drift(_at(285.5, 195.0, 0.85), _at(292.6, 207.5, 1.3), Vector3(1.0, 0.0, -0.3), t, 42.0)


func _set_dawn_tree() -> void:
	pass


func _do_dawn_tree(t: float) -> void:
	_look(_at(-14.0, -261.0, 0.9) + Vector3(-0.12 * t, 0, 0), _at(-26, -280, lerpf(7.5, 4.4, smoothstep(0.0, 7.0, t))), 45.0)


func _set_dawn_square() -> void:
	pass


func _do_dawn_square(t: float) -> void:
	_look(_on(SQUARE_EYE, 1.7) + Vector3(-1.4 + 0.2 * t, 0, 0.9 - 0.12 * t), _on(SQUARE_AIM, 2.3), 52.0)


func _set_dawn_street() -> void:
	pass


## The same picture as the first dash, so that the kick is the first thing to move in it.
func _do_dawn_street(_t: float) -> void:
	_street_eye()


func _street_eye() -> void:
	_look(_at(0.6, 79.0, 1.25), _at(-0.4, 40.0, 2.0), 30.0)


# --- 0:41 glimpses ------------------------------------------------------------------------------------------------

func _set_dash_street() -> void:
	_pip()
	_puff(0.4 * BEAT, _at(-4.0, 69.9), 0.6)


func _do_dash_street(t: float) -> void:
	_street_eye()
	if t < 3.0 * BEAT:
		_dash(_d[0], _at(-6.0, 69.9), _at(6.0, 69.9), 0.0, 2.3 * BEAT, t)
	else:
		_dash(_d[0], _at(6.5, 60.9), _at(-6.5, 60.9), 4.0 * BEAT, 6.5 * BEAT, t)


func _set_dash_rocks() -> void:
	_rocks()
	_thing("rock_mossy", _at(294.6, 206.4), 60.0, 1.25)
	_pip(&"cheeky")


func _do_dash_rocks(t: float) -> void:
	_drift(_at(285.6, 195.0, 0.9), _at(291.8, 205.2, 0.9), Vector3(0.4, 0.0, 0.0), t, 42.0)
	if t < 4.0 * BEAT:
		_cartwheel(_d[0], _at(291.6, 202.8), _at(286.9, 205.0, -0.5), 0.5 * BEAT, 3.6 * BEAT, 2.0, t)
	else:   # and only his eyes over the top of it, a moment too late
		var up := smoothstep(4.6, 5.0, t / BEAT) * (1.0 - smoothstep(6.6, 6.9, t / BEAT))
		_act(_d[0], _at(287.0, 204.7) + Vector3.UP * (1.2 * up - 0.4), _yaw_to(_at(287.0, 204.7), film.cam.position), &"pip_idle")


func _set_dash_roofs() -> void:
	_pip()
	_things.assign([Node3D.new(), Node3D.new()])
	for i in 2:
		_props.append(_things[i])
		film.add_child(_things[i])
		_things[i].position = _peak([HOUSE_A, HOUSE_B][i])


func _do_dash_roofs(t: float) -> void:
	var a := _things[0].position
	var b := _things[1].position
	_look(Vector3(7.0, 2.4, 9.5), (a + b) * 0.5 + Vector3(0, 0.5 + 0.1 * t, 0), 30.0)
	if t < 1.0 * BEAT:
		_act(_d[0], a - Vector3.UP * lerpf(1.2, 0.0, smoothstep(0.0, 0.5 * BEAT, t)), _yaw_to(a, b), &"pip_idle", {&"crouch": 1.0}, t)
	else:
		_leap(_d[0], a, b, 1.0 * BEAT, 3.4 * BEAT, 1.9, 2.0, t)
		if t > 5.4 * BEAT:   # and on over the next roof, right out of the picture
			_leap(_d[0], b, _beyond(a, b), 5.4 * BEAT, 7.6 * BEAT, 1.9, 2.0, t)
		elif t > 3.4 * BEAT:
			_act(_d[0], b, _yaw_to(b, film.cam.position), &"pip_idle", {&"crouch": 1.0}, t)


## Where a leap from `a` to `b` goes next, far enough that the camera has lost him.
func _beyond(a: Vector3, b: Vector3) -> Vector3:
	var way := Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()
	return b + way * 11.0 + Vector3.DOWN * 1.0


## The frog's stall as the camera sees it: its middle, the way in and the way across.
func _stall() -> Array[Vector3]:
	var eye := _at(4.0, -12.1)
	var middle := _on(STALL)
	var deep := (middle - eye).normalized()
	return [middle, deep, deep.cross(Vector3.UP), eye]


## In the game the frog stands beside his stall and a stage has been put up before it. Here he is behind the counter, with
## nothing between him and us.
func _ready_stall() -> void:
	var s := _stall()
	for v in _folk():
		var n := v["node"] as Node3D
		if v.has("stall") and n.global_position.distance_to(s[0]) < 4.0:
			_moved[n] = n.transform
			n.global_position = s[0] + s[1] * 0.75 + Vector3.UP * 0.25
	for mi: MeshInstance3D in film.host.find_children("*", "MeshInstance3D", true, false):
		var box := mi.global_transform * mi.get_aabb()
		if box.size.y < 0.8 and box.size.x > 2.5 and box.size.x < 4.0 and box.get_center().distance_to(s[0]) < 2.5:
			var stage := mi.get_parent() as Node3D
			_moved[stage] = stage.transform
			stage.visible = false


func _set_dash_stall() -> void:
	_pip(&"cheeky")["mixes"] = true   # the frog stays: he is the one who mustn't notice


func _do_dash_stall(t: float) -> void:
	var s := _stall()
	_look(s[3] + Vector3.UP * 1.3 + s[1] * (0.4 + 0.08 * t), s[0] + Vector3.UP * 1.45, 46.0)
	var b := t / BEAT   # tiptoe, tiptoe, behind his back, a stop to see if he's noticed, and on out of the picture
	var stopped := b > 3.3 and b < 4.3
	var gone := minf(b, 3.3) + maxf(b - 4.3, 0.0)
	var at := s[0] + s[1] * 1.35 + s[2] * (-2.8 + 1.18 * gone)
	_act(_d[0], at + Vector3.UP * 0.32, _yaw_to(Vector3.ZERO, s[2]), &"pip_idle" if stopped else &"pip_creep", {}, t, 1.3)


func _set_dash_crate() -> void:
	for p: Array in [[-4.2, -9.0, 12.0], [-2.7, -9.6, 40.0], [-3.4, -10.6, 75.0]]:
		_thing("crate" if p[0] != -2.7 else "barrel", _at(p[0], p[1]), p[2], 0.95)
	_crate_pip()


## A crate with Pip's feet under it.
func _crate_pip() -> void:
	_pip()
	_things.append(_thing("crate", Vector3.ZERO, 0.0, 0.95))


func _do_dash_crate(t: float) -> void:
	_look(_at(-1.4, -4.2, 0.45), _at(-1.2, -9.0, 0.7), 44.0)
	_walk_crate(_at(-1.2, -8.6), _at(1.5, -8.0), t, [[1.0, 2.6], [4.2, 6.4]])


## Moves the crate along in goes ([from, to] in beats), settled on the ground in between.
func _walk_crate(a: Vector3, b: Vector3, t: float, goes: Array) -> void:
	var k := 0.0
	var up := 0.0
	for g: Array in goes:
		k += clampf((t / BEAT - float(g[0])) / (float(g[1]) - float(g[0])), 0.0, 1.0) / goes.size()
		up = maxf(up, smoothstep(float(g[0]) - 0.35, float(g[0]) - 0.1, t / BEAT) * (1.0 - smoothstep(float(g[1]), float(g[1]) + 0.2, t / BEAT)))
	var at := a.lerp(b, k)
	var crate: Node3D = _things[-1]
	crate.position = at + Vector3.UP * 0.3 * up
	crate.rotation.z = 0.07 * sin(t * 26.0) * up
	crate.rotation.y = _yaw_to(a, b)
	_act(_d[0], at, _yaw_to(a, b), &"pip_walk" if up > 0.0 else &"pip_idle", {}, t, 1.6)
	(_d[0]["pip"] as Node3D).scale = Vector3(0.8, 0.8, 0.8) * FilmPip.SCALE
	(_d[0]["pip"] as Node3D).visible = up > 0.02


func _set_dash_tree() -> void:
	_pip(&"cheeky")


## One side of the trunk, and then the other.
func _do_dash_tree(t: float) -> void:
	var eye := _at(-17.5, -268.0, 1.2)
	var trunk := _at(-23.9, -279.0)
	_look(eye, trunk + Vector3.UP * 1.6, 36.0)
	var way := (trunk - eye).normalized()
	var across := way.cross(Vector3.UP).normalized()
	var left := t < 1.9 * BEAT
	var b := t / BEAT - (0.3 if left else 2.2)
	var out := smoothstep(0.0, 0.25, b) * (1.0 - smoothstep(1.1, 1.35, b))
	var s := -1.0 if left else 1.0
	_act(_d[0], trunk + across * (lerpf(-1.2, -2.4, out) if left else lerpf(2.6, 4.1, out)) + Vector3.UP * (0.0 if left else 1.2), _yaw_to(way, Vector3.ZERO), &"pip_idle", {}, t)
	(_d[0]["pip"] as Node3D).rotate(way, s * 0.35 * out)


func _set_dash_fin() -> void:
	_fins(1)


## A line of crates, with ears going along behind it.
func _fins(n: int) -> void:
	for i in 7:
		_thing("crate" if i % 3 != 1 else "barrel", _at(-6.0 + i * 1.12, -8.0 - 0.1 * (i % 2)), 8.0 * i, 0.95 + 0.05 * (i % 2))
	for i in n:
		_pip()


func _do_dash_fin(t: float) -> void:
	_fin_eye(t)
	_act(_d[0], _at(lerpf(-7.4, 1.2, t / BAR), -9.0, 0.16), PI * 0.5, &"pip_walk", {}, t, 1.6)


func _fin_eye(t: float) -> void:
	_look(_at(-2.4 + 0.15 * t, -3.7, 0.95), _at(-2.6, -8.0, 0.85), 44.0)


## Once each half bar, a different way through the square, and the last right past the lens.
func _set_dash_square() -> void:
	for i in 4:
		_pip()
	_puff(6.75 * BEAT, _at(-6.0, 0.6), 1.0)


func _square_eye(t: float) -> void:
	_look(_on(SQUARE_EYE, 1.6) + Vector3(0.12 * t, 0, -0.09 * t), _on(SQUARE_AIM, 1.9), 60.0)


func _do_dash_square(t: float) -> void:
	_square_eye(t)
	_dash(_d[0], _at(-7.2, -5.2), _at(1.0, 5.4), 0.0, 1.7 * BEAT, t)
	_dash(_d[1], _at(6.0, 3.6), _at(-5.0, -9.0), 2.0 * BEAT, 3.8 * BEAT, t)
	_dash(_d[2], _at(-8.6, -2.2), _at(-2.4, 5.8), 4.0 * BEAT, 5.4 * BEAT, t)
	_dash(_d[3], _at(-5.6, 5.4), _at(-9.4, 0.4), 6.1 * BEAT, 6.8 * BEAT, t)


func _set_nobody() -> void:
	pass


func _do_nobody(t: float) -> void:
	_square_eye(2.0 * BAR)
	film.cam.position += -film.cam.basis.z * 0.35 * smoothstep(0.0, 2.0 * BAR, t)


# --- 1:08 boom ------------------------------------------------------------------------------------------------------

func _set_boom_lens() -> void:
	_pop_lens(0.0, Vector3(0.02, -0.92, -0.82), Vector3(0, -1.5, -0.5), 0.0, &"surprised", 0.0, {&"star": 0.8})["gone"] = 3.55 * BEAT


func _do_boom_lens(t: float) -> void:
	_do_nobody(2.0 * BAR)
	_shake(t, 0.14)
	_rush(0.9 * exp(-t * 2.0), t)
	(_d[0]["face"] as PipFace).mood = &"surprised" if t < 1.6 * BEAT else &"happy"


## As far off as he can be and still be seen, in less time than it takes to blink.
func _set_boom_far() -> void:
	_spot = Vector3(26.2, 9.86, -17.93)   # standing on the smoke from the chimney
	_pop(0.0, _spot, Vector3.DOWN * 1.5, _yaw_to(_spot, _on(SQUARE_EYE)), &"happy", {&"star": 0.6}, 1.25)


func _do_boom_far(t: float) -> void:
	_square_eye(2.0 * BAR)
	var k := smoothstep(1.0 * BEAT, 1.5 * BEAT, t)
	var wide: Vector3 = _on(SQUARE_AIM, 1.9)
	var aim := wide.lerp(_spot + Vector3.UP * 0.4, smoothstep(0.55 * BEAT, 1.3 * BEAT, t))
	_look(film.cam.position, aim, lerpf(60.0, 6.5, k))
	(_d[0]["poses"] as Dictionary)[&"star"] = 0.55 + 0.35 * sin(t * 15.0)
	_shake(t, 0.08)


func _set_boom_top() -> void:
	_pop_lens(0.0, Vector3(0.12, 0.98, -1.25), Vector3(0, 1.4, 0), 180.0, &"happy", 0.0, {&"giggle": 0.0})
	_pop_lens(4.0, Vector3(-0.95, -0.95, -1.6), Vector3(-1.4, 0, 0), -16.0, &"cheeky", 0.3)


func _do_boom_top(t: float) -> void:
	_look(_at(-3.2, 9.0, 1.7), _at(3.0, -4.0, 2.2), 56.0)
	_shake(t, 0.12)
	_shake(t - BAR, 0.06)
	_rush(0.7 * exp(-t * 2.5), t)
	(_pops[0]["poses"] as Dictionary)[&"giggle"] = smoothstep(1.6 * BEAT, 2.0 * BEAT, t)


func _stall_pops(beats: Array) -> void:
	var s := _stall()
	var home := _yaw_to(s[1], Vector3.ZERO)
	var i := 0
	for p: Array in [[-1.15, -0.1, 0.5, Vector3.DOWN, &"happy", {&"star": 0.7}], [1.1, -0.1, 0.5, Vector3.DOWN, &"surprised", {&"star": 0.7}],
			[2.4, 0.3, 0.0, -s[2], &"cheeky", {&"sass": 1.0}], [-2.4, 0.3, 0.0, s[2], &"happy", {&"shrug": 1.0}],
			[-0.75, -0.3, 2.45, Vector3.DOWN, &"happy", {&"hero": 1.0}], [0.75, -0.3, 2.45, Vector3.DOWN, &"cheeky", {&"reach_up": 1.0}]]:
		_pop(beats[i], s[0] + s[2] * p[0] + s[1] * p[1] + Vector3.UP * p[2], (p[3] as Vector3) * 1.3, home, p[4], p[5])
		i += 1


func _set_boom_stall() -> void:
	_stall_pops([0, 0, 1.5, 1.5, 2.5, 2.5])


func _do_boom_stall(t: float) -> void:
	var s := _stall()
	_look(s[3] + Vector3.UP * 1.35 + s[1] * 0.1 * t, s[0] + Vector3.UP * 1.8, 58.0)
	_shake(t, 0.08)


func _roof_pops(beats: Array) -> void:
	var eye := Vector2(ROOFS_EYE.x, ROOFS_EYE.z)
	var n := 0
	for h: Array in [[HOUSE_C, 1], [HOUSE_B, 3], [HOUSE_A, 4]]:
		var house: Vector2 = h[0]
		var among := _tall(house, 8.0)
		for i: int in h[1]:
			var side := Vector2(house.y - eye.y, eye.x - house.x).normalized() * (float(i) - (int(h[1]) - 1) * 0.5) * 1.7
			var p := house + side
			var toward := (eye - p).normalized()
			_pop(beats[n], Vector3(p.x, _roof(p, among) + 0.1, p.y), Vector3.DOWN * 1.5, atan2(toward.x, toward.y), [&"happy", &"cheeky"][i % 2],
					[{&"star": 0.8}, {&"hero": 1.0}, {&"reach_up": 1.0}, {&"shrug": 1.0}][(i + n) % 4], 1.35)
			n += 1


func _set_boom_roofs() -> void:
	_roof_pops([0, 0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 1.75])


func _do_boom_roofs(t: float) -> void:
	_look(ROOFS_EYE + Vector3.UP * 0.35 * t, Vector3(19.4, 6.3, 19.8), 43.0)
	_shake(t, 0.08)


func _lens_ring(first: float, gap: float) -> void:
	var i := 0
	for p: Array in [[Vector3(-0.75, -1.0, -1.75), Vector3(-1.2, 0, 0), -14.0, &"cheeky", 0.25],
			[Vector3(0.8, -1.0, -1.75), Vector3(1.2, 0, 0), 14.0, &"happy", -0.25], [Vector3(0.05, 1.12, -1.8), Vector3(0, 1.2, 0), 180.0, &"surprised", 0.0],
			[Vector3(0.0, -1.28, -1.6), Vector3(0, -1.2, 0), 0.0, &"happy", 0.0], [Vector3(-1.3, 0.75, -2.0), Vector3(-1.0, 0.8, 0), -140.0, &"happy", 0.2],
			[Vector3(1.3, 0.75, -2.0), Vector3(1.0, 0.8, 0), 140.0, &"cheeky", -0.2], [Vector3(-0.42, -1.05, -1.25), Vector3(0, -1.0, 0), 8.0, &"cheeky", 0.0],
			[Vector3(0.1, -0.86, -0.95), Vector3(0, -1.1, 0), 0.0, &"surprised", 0.0]]:
		_pop_lens(first + gap * i, p[0], p[1], p[2], p[3], p[4])
		i += 1


## One a beat until there's no room, and on the last beat they've gone.
func _set_boom_all() -> void:
	_lens_ring(0.0, 0.75)
	for p in _pops:
		p["gone"] = 7.0 * BEAT


func _do_boom_all(t: float) -> void:
	_look(_on(SQUARE_EYE, 1.6) + Vector3(0, 0.3 * t, 0), _on(SQUARE_AIM, 1.9), 60.0)
	_shake(t, 0.1)
	(_pops[7]["face"] as PipFace).mood = &"surprised" if t < 6.0 * BEAT else &"cheeky"


# --- 1:22 a rest ----------------------------------------------------------------------------------------------------

func _set_dusk_lake() -> void:
	pass


func _do_dusk_lake(t: float) -> void:
	_look(_at(399.0, -14.0, 0.7) + Vector3(0.0, 0.10 * t, -0.35 * t), _at(458, -31.0, 7.5), 36.0)


## Two panels: the street lighting up, and a crate that wasn't there before.
func _set_split_a1() -> void:
	pass


func _do_split_a1(t: float) -> void:
	_look(_at(0.8, 80.0, 1.0 + 0.12 * t), _at(0.0, 40.0, 4.2), 30.0)


func _set_split_a2() -> void:
	_set_dash_crate()


func _do_split_a2(t: float) -> void:
	_look(_at(0.6, -4.4, 0.55), _at(0.3, -9.0, 0.75), 40.0)
	_walk_crate(_at(-1.2, -8.6), _at(1.5, -8.0), t, [[2.0, 3.4], [5.0, 6.4], [9.0, 10.4]])


## Three: the stall, the willow, the Organ, and he crosses from each into the next.
func _set_split_b1() -> void:
	_pip(&"cheeky")["mixes"] = true


func _do_split_b1(t: float) -> void:
	var s := _stall()
	_look(s[3] + Vector3.UP * 1.2 + s[1] * 0.06 * t, s[0] + Vector3.UP * 1.3, 48.0)
	_dash(_d[0], s[0] - s[1] * 2.0 - s[2] * 4.0, s[0] - s[1] * 2.0 + s[2] * 4.0, 3.0 * BEAT, 4.3 * BEAT, t)


func _set_split_b2() -> void:
	_pip(&"cheeky")


func _do_split_b2(t: float) -> void:
	_look(_at(268.0, -68.0, 1.0), _at(281.0, -81.0, 3.0), 45.0)
	_cartwheel(_d[0], _at(268.6, -75.4), _at(275.4, -68.6), 5.0 * BEAT, 7.4 * BEAT, 2.0, t)


func _set_split_b3() -> void:
	_pip(&"cheeky")


func _do_split_b3(t: float) -> void:
	_look(_at(-2.0, 212.0, 0.9), _at(-2.0, 180.0, 4.0), 40.0)
	_dash(_d[0], _at(-7.5, 204.5), _at(3.5, 204.5), 8.0 * BEAT, 10.4 * BEAT, t)


func _set_dusk_street() -> void:
	pass


## Lying on the paving under the lanterns, and up to the sky.
func _do_dusk_street(t: float) -> void:
	_look(_at(-0.5, 71.0 - 0.5 * t, 0.35), _at(0.3, 52.0, lerpf(1.4, 7.0, smoothstep(0.6, 5.0, t))), 58.0, -6.0 + 1.6 * t)


# --- 1:42 he thinks we can't see him ----------------------------------------------------------------------------------

func _set_hide_barrel() -> void:
	_thing("barrel", _at(-2.6, -8.6), 10.0, 1.0)
	_thing("crate", _at(-3.75, -8.9), 25.0, 0.95)
	_pip(&"happy")


## From the side: his head is behind the barrel, and the rest of him isn't.
func _do_hide_barrel(t: float) -> void:
	_look(_at(-2.3 + 0.08 * t, -4.9, 0.62), _at(-2.25, -8.6, 0.58), 27.0)
	var b := t / BEAT
	var shut := smoothstep(0.0, 0.9, b)
	var at := _at(lerpf(-0.6, -2.12, shut), -9.3)
	var still := 1.0 - smoothstep(3.6, 3.8, b) * (1.0 - smoothstep(4.8, 5.0, b))   # did somebody see? no
	_act(_d[0], at, -PI * 0.5, &"pip_walk" if b < 0.9 else &"pip_idle", {&"wiggle": shut * (1.0 if still > 0.5 else 0.85)},
			t if still > 0.5 else 3.7 * BEAT)
	(_d[0]["pip"] as Node3D).position += Vector3.UP * 0.02 * absf(sin(t * 17.0)) * smoothstep(1.2, 1.6, b) * still


func _set_hide_post() -> void:
	_d.clear()
	var d := _pip(&"cheeky")
	d["mixes"] = true
	_spot = _at(10.8, 22.3)
	film.mow(Vector2(9.0, 20.0), 5.5)


## A lamp post about a tenth as wide as he is.
func _do_hide_post(t: float) -> void:
	var eye := _at(6.4, 17.4)
	var way := (_spot - eye).normalized()
	_look(eye + Vector3.UP * 0.85 + way * 0.12 * t, _spot + Vector3.UP * 0.72, 24.0)
	var b := t / BEAT
	var laugh := smoothstep(2.6, 3.2, b)
	(_d[0]["face"] as PipFace).mood = &"happy" if laugh > 0.5 else &"cheeky"
	_act(_d[0], _spot + way * 0.55, _yaw_to(way, Vector3.ZERO), &"pip_idle", {&"giggle": laugh, &"crouch": 0.25 * laugh}, t)


# --- 1:49 the rooftop: him, and the sun ---------------------------------------------------------------------------------

func _set_hero() -> void:
	_spot = _peak(HOUSE_A, 3.0)
	_shadow_only(_pip(&"neutral"))


## The sun goes right behind him, seen from the camera, `aside` metres off to one side and `up` above his middle.
func _sun_behind(aside: float, up: float) -> void:
	var at: Vector3 = _spot + Vector3.UP * (0.55 + up) + film.cam.basis.x * aside
	var way: Vector3 = (at - film.cam.position).normalized()
	_sky("dusk", way * 15.0)


func _hero(t: float, yaw: float, poses: Dictionary) -> void:
	poses[&"wind"] = 1.0
	_act(_d[0], _spot, yaw, &"pip_idle", poses, t)


## From down in the square: he rises into the pose.
func _set_hero_low() -> void:
	_set_hero()


func _do_hero_low(t: float) -> void:
	var eye := _at(3.5, 7.0, 1.0)
	_look(eye + Vector3(0.1 * t, 0.12 * t, 0), _spot + Vector3(0, 0.1, 0), 17.0)
	_sun_behind(-0.4, 0.2)
	var up := smoothstep(0.6 * BEAT, 1.5 * BEAT, t)
	_hero(t, _yaw_to(_spot, eye) + 0.35, {&"crouch": 1.0 - up, &"hero": up})


## Level with him, from the side.
func _set_hero_side() -> void:
	_set_hero()


func _do_hero_side(t: float) -> void:
	var out := Vector3(-0.35, 0.02, -1.0).normalized().rotated(Vector3.UP, 0.10 * t)
	var eye := _spot + out * 5.2 + Vector3.UP * 0.35
	_look(eye, _spot + Vector3.UP * 0.62, 25.0)
	_sun_behind(0.5, 0.25)
	_hero(t, _yaw_to(_spot, eye) + 0.95, {&"hero": 1.0})


## Behind him, with the whole village to look after.
func _set_hero_back() -> void:
	_set_hero()


func _do_hero_back(t: float) -> void:
	var town := (Vector3.ZERO - _spot)
	town.y = 0.0
	town = town.normalized()
	var eye := _spot - town * (2.3 - 0.12 * t) + town.cross(Vector3.UP) * 0.75 + Vector3.UP * 0.5
	_look(eye, _spot + town * 8.0 + Vector3.UP * 0.55, 58.0)
	_sun_behind(1.5, 0.9)
	_hero(t, _yaw_to(Vector3.ZERO, town), {&"hero": 1.0})


## Dead centre, with the sun for a halo, and a fist up on the last note.
func _set_hero_sun() -> void:
	_set_hero()


func _do_hero_sun(t: float) -> void:
	var eye := _spot + Vector3(-0.72, -0.12, -0.70).normalized() * 15.0
	_look(eye, _spot + Vector3.UP * 0.62, lerpf(26.0, 13.5, smoothstep(0.0, 4.6, t)))
	_sun_behind(0.0, 0.1)
	var up := smoothstep(6.0 * BEAT, 6.7 * BEAT, t)
	_hero(t, _yaw_to(_spot, eye), {&"hero": 1.0 - up, &"reach_up": up})


# --- 2:05 stealth, by night ----------------------------------------------------------------------------------------------

func _set_night_wall() -> void:
	_pip(&"cheeky")


## Along the front of a house with his back to it: three steps, stop, three steps, stop.
func _do_night_wall(t: float) -> void:
	var b := fposmod(t / BEAT, 4.0)
	var go := floorf(t / BEAT / 4.0) + clampf(b / 2.6, 0.0, 1.0)
	var at := _at(-5.0, 45.0 + 1.9 * go)
	_look(_at(-1.3, 46.2 + 0.35 * t, 0.8), at.lerp(_at(-5.0, 46.8), 0.5) + Vector3.UP * 0.75, 44.0)
	_act(_d[0], at, PI * 0.5, &"pip_creep" if b < 2.6 else &"pip_idle", {&"flat": 1.0}, t)
	(_d[0]["face"] as PipFace).mood = &"cheeky" if b < 2.6 else &"surprised"


func _set_night_crate() -> void:
	_set_dash_crate()


func _do_night_crate(t: float) -> void:
	_look(_at(0.0, -4.0, 0.4), _at(0.1, -8.6, 0.75), 46.0)
	_walk_crate(_at(1.8, -8.0), _at(-1.4, -8.4), t, [[0.0, 1.6], [2.0, 3.6], [4.0, 7.0]])


func _set_night_fins() -> void:
	_fins(4)


func _do_night_fins(t: float) -> void:
	_fin_eye(t)
	for i in 4:
		_act(_d[i], _at(-7.6 - i * 1.15 + 2.6 * t, -9.0, 0.14 + 0.05 * sin(t * 15.0 + i * 1.5)), PI * 0.5, &"pip_walk", {}, t, 1.6)


## Over the rooftops, across the moon, and then two more of him.
func _set_night_leap() -> void:
	_set_dash_roofs()
	_shadow_only(_d[0], 0.03)
	for i in 2:
		_shadow_only(_pip(), 0.03)


func _do_night_leap(t: float) -> void:
	var a := _things[0].position
	var b := _things[1].position
	var mid := (a + b) * 0.5
	_look(Vector3(7.0, 2.4, 9.5), mid + Vector3.UP * 1.7, 24.0)
	_sky("bluehour", ((mid + Vector3.UP * 2.5) - film.cam.position).normalized() * 15.0)
	for i in 3:
		var from := (0.6 + 2.0 * i) * BEAT
		_leap(_d[i], a, b, from, from + 2.0 * BEAT, 2.1, 1.0 + i % 2, t)
		if t > from + 2.0 * BEAT:   # off the chimney and away
			_leap(_d[i], b, _beyond(a, b), from + 2.0 * BEAT, from + 3.8 * BEAT, 1.6, 1.0, t)
		if t < from:   # up out of it first
			(_d[i]["pip"] as Node3D).position.y -= 1.4 * (1.0 - smoothstep(from - 0.5 * BEAT, from, t))
		(_d[i]["pip"] as Node3D).visible = t > from - 0.5 * BEAT and t < from + 3.8 * BEAT


## Statues: every beat he's nearer, and he hasn't moved.
func _set_night_shadow() -> void:
	_pip(&"neutral")


func _do_night_shadow(t: float) -> void:
	_look(_at(-9.0, 5.6, 0.9), _at(0.0, -5.0, 1.0), 44.0)
	var n := int(t / BEAT)
	var poses: Array[StringName] = [&"star", &"sass", &"bow", &"hero", &"flat", &"point", &"reach_up", &"shrug"]
	var far := _at(0.6, -5.6)
	var near := _at(-7.35, 3.35)
	var k := pow((n + smoothstep(0.80, 1.0, fposmod(t / BEAT, 1.0))) / 7.0, 0.8)
	var at := far.lerp(near, minf(k, 1.0)) + Vector3(0.6, 0, 0.8) * (0.7 * (1.0 - minf(k, 1.0)) * (1.0 if n % 2 == 0 else -1.0))
	_act(_d[0], at, _yaw_to(at, film.cam.position), &"pip_idle", {poses[mini(n, 7)]: 1.0}, t)


## Round a corner: a head, and another over it, and another.
func _set_night_corner() -> void:
	for i in 5:
		_pip([&"cheeky", &"happy", &"surprised", &"happy", &"cheeky"][i])
	_spot = _at(-6.25, 63.65)


func _do_night_corner(t: float) -> void:
	_look(_at(-1.7, 66.8, 1.5), _at(-4.5, 62.0, 1.5), 44.0)
	for i in 5:
		var since := t - (0.5 + i) * BEAT
		var k := _spring(since) if since > 0.0 else 0.0
		if t > 7.2 * BEAT:
			k *= 1.0 - smoothstep(7.2 * BEAT, 7.45 * BEAT, t)
		var d := _d[i]
		_act(d, _spot, 0.0, &"pip_idle", {}, t)
		# he leans out sideways, his feet out of sight behind the wall
		var tilt := Basis(Vector3.BACK, -0.85) * Basis(Vector3.UP, 0.35)
		(d["pip"] as Node3D).transform = Transform3D(tilt.scaled(Vector3.ONE * FilmPip.SCALE),
				_spot + Vector3(-1.35 + 0.95 * k, -0.35 + 0.52 * i, -0.45 - 0.05 * i))
		(d["pip"] as Node3D).visible = k > 0.02


## Four barrels, and what comes up out of them.
func _set_night_barrels() -> void:
	for i in 4:
		var at := _at(-4.4 + i * 1.5, -8.4 - 0.15 * (i % 2))
		_thing("barrel", at, 40.0 * i, 1.0)
		var d := _pop(i * 1.5, at + Vector3(0, 0.38, -0.55), Vector3.DOWN * 0.8, 0.0, [&"cheeky", &"surprised", &"happy", &"cheeky"][i], {}, 1.0)
		d["gone"] = 7.0 * BEAT


func _do_night_barrels(t: float) -> void:
	_look(_at(-2.2 + 0.12 * t, -4.0, 0.95), _at(-2.15, -8.4, 0.95), 46.0)


## The statue on the fountain wasn't there this morning.
func _set_night_statue() -> void:
	var d := _pip(&"neutral")
	d["mixes"] = true
	for mi: MeshInstance3D in (d["pip"] as Node3D).find_children("*", "MeshInstance3D", true, false):
		for i in mi.get_surface_override_material_count():
			var mat := mi.get_surface_override_material(i) as ShaderMaterial
			if mat == null:
				continue
			mat.set_shader_parameter("tex_sat", 0.0)
			mat.set_shader_parameter("base_colour", (mat.get_shader_parameter("base_colour") if mat.get_shader_parameter("base_colour") != null
					else Color.WHITE) * Color(0.72, 0.95, 0.85))


func _do_night_statue(t: float) -> void:
	var b := t / BEAT
	_look(_at(-2.6 + 0.1 * t, 5.2, 1.7), _at(0, 0, 4.1), 27.0)
	var d := _d[0]
	var shown := smoothstep(4.0, 4.3, b)
	(d["face"] as PipFace).mood = &"cheeky" if shown > 0.5 else &"neutral"
	(d["face"] as PipFace).own_blink = false
	_act(d, _at(0, 0, 3.72), lerpf(0.5, _yaw_to(Vector3.ZERO, film.cam.position), shown), &"pip_idle",
			{&"hero": 1.0, &"wink": smoothstep(5.3, 5.5, b) * (1.0 - smoothstep(6.4, 6.6, b))}, t)


func _set_night_dash1() -> void:
	for i in 2:
		_pip()


func _do_night_dash1(t: float) -> void:
	_look(_at(-1.5, 9.6, 0.9), _at(-0.6, 0, 1.2), 46.0)
	_cartwheel(_d[0], _at(-6.0, 5.6), _at(4.5, 5.6), 0.0, 1.9 * BEAT, 2.0, t)
	_dash(_d[1], _at(5.5, 5.0), _at(-7.0, 5.0), 2.0 * BEAT, 3.7 * BEAT, t)


func _set_night_dash2() -> void:
	for i in 3:
		_pip()


func _do_night_dash2(t: float) -> void:
	_street_eye()
	for i in 3:
		var z: float = [69.9, 60.9, 69.9][i]
		var s := 1.0 if i % 2 == 0 else -1.0
		_dash(_d[i], _at(-6.5 * s, z), _at(6.5 * s, z), i * 0.9 * BEAT, (i * 0.9 + 1.9) * BEAT, t)


func _set_night_dash3() -> void:
	for i in 3:
		_pip(&"cheeky")["mixes"] = true


func _do_night_dash3(t: float) -> void:
	var s := _stall()
	_look(s[3] + Vector3.UP * 1.2, s[0] + Vector3.UP * 1.4, 52.0)
	for i in 3:
		var w := 1.0 if i % 2 == 0 else -1.0
		var off: Vector3 = s[1] * [-1.9, 1.4, -2.3][i]
		var wide := 6.4 if i == 1 else 4.4   # out of the picture at both ends
		_dash(_d[i], s[0] + off - s[2] * wide * w + Vector3.UP * (0.3 if i == 1 else 0.0), s[0] + off + s[2] * wide * w + Vector3.UP * (0.3 if i == 1 else 0.0),
				i * BEAT, (i + 1.4) * BEAT, t)


func _set_night_dash4() -> void:
	for i in 6:
		_pip()


func _do_night_dash4(t: float) -> void:
	_look(_at(0.4, 71.0, 1.1), _at(0.0, 55.0, 1.1), 46.0)
	for i in 6:
		var w := 1.0 if i % 2 == 0 else -1.0
		var z := 63.5 - 1.6 * i
		if i % 3 == 1:
			_cartwheel(_d[i], _at(-9.0 * w, z), _at(9.0 * w, z), (i * 0.45 - 0.475) * BEAT, (i * 0.45 + 2.375) * BEAT, 4.5, t)
		else:
			_dash(_d[i], _at(-6.0 * w, z), _at(6.0 * w, z), i * 0.45 * BEAT, (i * 0.45 + 1.6) * BEAT, t)


func _set_night_dash5() -> void:
	for i in 8:
		_pip()


## All of them at once, past us on both sides.
func _do_night_dash5(t: float) -> void:
	_look(_on(SQUARE_EYE, 0.9), _on(SQUARE_AIM, 1.3), 62.0)
	var way := (_on(SQUARE_AIM) - _on(SQUARE_EYE)).normalized()
	var side := way.cross(Vector3.UP)
	for i in 8:
		var off := side * ((0.75 + 0.55 * (i / 2)) * (1.0 if i % 2 == 0 else -1.0))
		_dash(_d[i], _on(SQUARE_EYE) + way * 13.0 + off * 1.5, _on(SQUARE_EYE) - way * 1.0 + off, i * 0.32 * BEAT, (i * 0.32 + 1.75) * BEAT, t)


## Lights out. Eyes, twice as many each half bar.
func _set_night_eyes() -> void:
	tint = Color(1.25, 1.2, 1.0)
	var wall := MeshInstance3D.new()
	wall.mesh = QuadMesh.new()
	(wall.mesh as QuadMesh).size = Vector2(60, 40)
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0.012, 0.012, 0.03)
	wall.material_override = black
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(wall)
	_things.append(wall)
	for i in 30:
		var d := _pip(&"surprised" if i % 3 == 0 else &"neutral")
		(d["face"] as PipFace).own_blink = false
		for mi: MeshInstance3D in (d["pip"] as Node3D).find_children("*", "MeshInstance3D", true, false):
			for s in mi.get_surface_override_material_count():
				var mat := mi.get_surface_override_material(s) as ShaderMaterial
				if mat != null and mat.get_shader_parameter("flat_tone") != true:
					mat.set_shader_parameter("tex_bright", 0.0)
					mat.next_pass = null


func _do_night_eyes(t: float) -> void:
	film.cam.position = Vector3(0, 40, 0)
	film.cam.rotation = Vector3.ZERO
	film.cam.fov = lerpf(24.0, 38.0, minf(t / (6.0 * BEAT), 1.0))
	_things[0].position = Vector3(0, 40, -16)
	var n := mini(int(pow(2.0, floorf(t / (BEAT * 1.5)) + 0.0)), 30)
	if t > 7.0 * BEAT:
		n = 0
	for i in 30:
		var ring := sqrt(minf(i / 17.0, 1.7)) * 0.85
		var at := Vector3(cos(i * 2.4) * ring * 5.0, 38.6 + sin(i * 2.4) * ring * 2.4, -8.0 - 0.10 * i)
		if i == 0:
			at = Vector3(0, 38.5, -7.2)
		_act(_d[i], at, 0.12 * sin(i * 5.0), &"pip_idle", {}, t)
		(_d[i]["pip"] as Node3D).scale *= 1.9
		(_d[i]["pip"] as Node3D).visible = i < n


# --- 2:44 boom, boom, boom -------------------------------------------------------------------------------------------------

func _set_bang_lens() -> void:
	_pop_lens(0.0, Vector3(0.0, -0.90, -0.78), Vector3(0, -1.5, -0.5), 0.0, &"happy", 0.0, {&"star": 0.9})
	_pop_lens(1.0, Vector3(-1.05, -0.8, -1.7), Vector3(-1.4, 0, 0), -12.0, &"surprised", 0.3)
	_pop_lens(1.0, Vector3(1.05, -0.8, -1.7), Vector3(1.4, 0, 0), 12.0, &"surprised", -0.3)


func _do_bang_lens(t: float) -> void:
	_look(_on(SQUARE_EYE, 1.6), _on(SQUARE_AIM, 1.9), 60.0)
	_shake(t, 0.18)
	_rush(1.0 * exp(-t * 1.6), t)


func _set_bang_far() -> void:
	_set_boom_far()


func _do_bang_far(t: float) -> void:
	_do_boom_far(t)


func _set_bang_fountain() -> void:
	for i in 9:
		var a := PI * 0.06 + PI * 0.88 * i / 8.0
		var at := _at(cos(a) * 1.8, sin(a) * 1.8, 0.42)
		_pop(0.0 if i % 2 == 0 else 0.5, at, Vector3.DOWN * 1.5, atan2(cos(a) * 0.5, 1.0), [&"happy", &"surprised", &"cheeky"][i % 3],
				[{&"star": 0.9}, {&"reach_up": 1.0}, {&"shrug": 1.0}][i % 3])
		if i % 2 == 0:
			_puff(0.0, at + Vector3.UP * 0.2, 0.6)
	_pop(1.5, _at(0, 0, 3.7), Vector3.DOWN * 1.6, 0.0, &"happy", {&"hero": 1.0}, 1.2)


func _do_bang_fountain(t: float) -> void:
	_look(_at(-0.7 + 0.5 * t, 6.6, 1.9), _at(0, 0.6, 1.9), 52.0)
	_shake(t, 0.12)


func _set_bang_stall() -> void:
	_stall_pops([0, 0, 0.5, 0.5, 1.0, 1.0])
	_pop_lens(2.0, Vector3(0.1, -1.0, -1.3), Vector3(0, -1.4, 0), 5.0, &"cheeky")


func _do_bang_stall(t: float) -> void:
	_do_boom_stall(t)
	_shake(t - 2.0 * BEAT, 0.1)


func _set_bang_roofs() -> void:
	_roof_pops([0, 0, 0, 0, 1, 1, 1, 1])


func _do_bang_roofs(t: float) -> void:
	_do_boom_roofs(t)
	_shake(t - BEAT, 0.08)


func _set_bang_top() -> void:
	_lens_ring(0.0, 0.25)


func _do_bang_top(t: float) -> void:
	_look(_on(SQUARE_EYE, 1.6), _on(SQUARE_AIM, 1.9), 60.0, 0.0)
	_shake(t, 0.16)
	_rush(0.8 * exp(-t * 1.6), t)


const PACK := 256

func _set_bang_pack() -> void:
	_pip(&"happy")
	_flock = FilmFlock.new()
	_own(_flock)
	_flock.setup(await FilmPip.flock_meshes(film, sun, &"anime/run", 0.12), 64)


## Twice as many every half bar, up the road at us.
func _do_bang_pack(t: float) -> void:
	var z := 32.0 + 6.3 * t   # stops short of the next gate, whose sign fills the lens
	var at := _at(ROAD.x, z)
	_act(_d[0], at, 0.0, &"anime/run", {}, t, 1.15)
	var half := t / (BAR * 0.5)
	_flock.begin(t * 6.4 * 0.5 * 1.15)
	for i in range(1, PACK):
		var since := (half - floorf(log(i) / log(2.0)) - fposmod(i * 0.618, 1.0) * 0.6) * BAR * 0.5
		if since < 0.0:
			continue
		var row := ceilf((sqrt(8.0 * i + 1.0) - 1.0) / 2.0)
		var first := row * (row + 1.0) / 2.0 - row
		var x := (i - first - (row + 1.0) * 0.5) * 0.95 + 0.25 * sin(i * 3.3)
		var p := _at(ROAD.x + clampf(x, -5.0, 5.0), z - row * 0.85 - 0.25 * sin(i * 5.1))
		p.y -= (1.0 - _spring(since)) * 1.3
		_flock.put(i, p, Basis.from_scale(Vector3.ONE * FilmPip.SCALE * (0.94 + 0.1 * fposmod(i * 0.37, 1.0))))
	_flock.done()
	var k := smoothstep(1.0, 7.0, half)
	_look(at + Vector3(0.7 * sin(t * 0.8), lerpf(0.6, 4.6, k), lerpf(2.7, 6.5, k)), at + Vector3(0, 0.7, -5.0 * k), lerpf(56.0, 60.0, k))
	_rush(0.35, t)
	for b in 4:
		_shake(t - b * BAR, 0.1)


const CROWD := 700

func _set_bang_crowd() -> void:
	_flock = FilmFlock.new()
	_own(_flock)
	_flock.setup(await FilmPip.flock_meshes(film, sun, &"pip_idle", 0.07), 200)


## The whole square, jumping, a wave going out from the fountain every beat.
func _do_bang_crowd(t: float) -> void:
	_look(_at(-12.0 + 1.2 * t, 15.0, 5.0 + 1.4 * t), _at(0, 0, 0.6), 58.0)
	_flock.begin(0.0)
	for i in CROWD:
		var r := 3.4 + 15.5 * sqrt(float(i) / CROWD)
		var a := i * 2.39996
		var p := Vector2(cos(a), sin(a)) * r
		var since := t - (r - 3.4) * 0.035
		if since < 0.0:
			continue
		var hop := absf(sin(PI * (since / BEAT)))
		var at := _at(p.x, p.y, hop * 0.6 - (1.0 - _spring(since)) * 1.4)
		_flock.put(i, at, Basis(Vector3.UP, _yaw_to(at, film.cam.position)) * Basis.from_scale(Vector3(1.0 - 0.1 * hop, 0.9 + 0.2 * hop, 1.0 - 0.1 * hop) * FilmPip.SCALE))
	_flock.done()
	_shake(t, 0.12)


## And they all stop, and look at us.
func _set_bang_stop() -> void:
	for i in 22:
		_pip(&"surprised")


func _do_bang_stop(t: float) -> void:
	_look(_on(SQUARE_EYE, 1.35), _on(SQUARE_AIM, 1.5), 50.0)
	var way := (_on(SQUARE_AIM) - _on(SQUARE_EYE)).normalized()
	var side := way.cross(Vector3.UP)
	for i in 22:
		var row := 0 if i < 4 else (1 if i < 9 else (2 if i < 15 else 3))
		var first: int = [0, 4, 9, 15][row]
		var many: int = [4, 5, 6, 7][row]
		var at := _on(SQUARE_EYE) + way * (3.1 + row * 1.15) + side * ((i - first) - (many - 1) * 0.5) * 0.95
		var tilt := smoothstep(2.0 * BEAT, 2.4 * BEAT, t) * (0.22 if i % 2 == 0 else -0.2)
		_act(_d[i], at, _yaw_to(at, film.cam.position), &"pip_idle", {}, t)
		(_d[i]["pip"] as Node3D).rotate(way, tilt)


# --- 3:06 the game is up -----------------------------------------------------------------------------------------------------

func _set_caught() -> void:
	_pip(&"surprised")
	for i in 7:
		var way := (_on(SQUARE_AIM) - _on(SQUARE_EYE)).normalized()
		_puff(0.0, _on(SQUARE_EYE) + way * (3.2 + 0.7 * (i % 3)) + way.cross(Vector3.UP) * (i - 3) * 0.9, 1.0)


func _do_caught(t: float) -> void:
	_look(_on(SQUARE_EYE, 1.35).lerp(_on(SQUARE_EYE, 1.0), smoothstep(0.0, 3.0, t)), _on(SQUARE_AIM, 1.2), lerpf(50.0, 36.0, smoothstep(1.0, 3.0, t)))
	var way := (_on(SQUARE_AIM) - _on(SQUARE_EYE)).normalized()
	var at := _on(SQUARE_EYE) + way * 3.3
	var b := t / BEAT
	var glance := smoothstep(1.0, 1.3, b) * (1.0 - smoothstep(2.0, 2.3, b)) - smoothstep(2.4, 2.7, b) * (1.0 - smoothstep(3.6, 3.9, b))
	(_d[0]["face"] as PipFace).mood = &"surprised" if b < 4.2 else &"cheeky"
	var give := smoothstep(4.4, 4.9, b)
	_act(_d[0], at, _yaw_to(at, film.cam.position) + 0.7 * glance, &"pip_idle", {&"shrug": give * (1.0 - smoothstep(6.4, 6.8, b)), &"sass": smoothstep(6.4, 6.9, b)}, t)


func _strut(d: Dictionary, at: Vector3, yaw: float, t: float, more := {}) -> void:
	more[&"strut"] = 1.0
	_act(d, at, yaw, &"pip_walk", more, t, 0.65)


func _set_strut_front() -> void:
	_pip(&"cheeky")


func _do_strut_front(t: float) -> void:
	var at := _at(0.0, 52.0 + 1.15 * t)
	_strut(_d[0], at, 0.0, t)
	_look(at + Vector3(0.25 * sin(t * 0.8), 0.42, 2.7 - 0.16 * t), at + Vector3(0, 0.66, 0), 44.0)


func _set_sass() -> void:
	_pip(&"cheeky")


func _do_sass(t: float) -> void:
	var b := t / BEAT
	var at := _at(-4.0, 3.2)
	_look(at + Vector3(-1.5, 0.72, 1.55), at + Vector3(0, 0.74, 0), 40.0, 4.0)
	var turn := smoothstep(3.8, 4.2, b)
	_act(_d[0], at, _yaw_to(at, film.cam.position) + 0.25, &"pip_idle",
			{&"sass": 1.0 - turn, &"hero": turn, &"wink": smoothstep(5.0, 5.15, b) * (1.0 - smoothstep(5.8, 6.0, b))}, t)
	(_d[0]["pip"] as Node3D).position.y += 0.03 * absf(sin(PI * b)) * (1.0 - turn)


func _set_strut_side() -> void:
	_pip(&"happy")


func _do_strut_side(t: float) -> void:
	var at := _at(-5.0 + 1.3 * t, 4.6)
	_strut(_d[0], at, PI * 0.5, t)
	_look(at + Vector3(1.9 - 0.25 * t, 0.62, 2.4), at + Vector3(0.05, 0.62, 0), 42.0)


func _set_shrug() -> void:
	_pip(&"cheeky")


func _do_shrug(t: float) -> void:
	var b := t / BEAT
	var at := _at(-6.0, 3.0)
	_look(at + Vector3(-1.9, 0.62, 1.4), at + Vector3(0, 0.68, 0), 42.0)
	var p := smoothstep(3.9, 4.15, b)
	(_d[0]["face"] as PipFace).mood = &"cheeky" if p < 0.5 else &"happy"
	_act(_d[0], at, _yaw_to(at, film.cam.position), &"pip_idle", {&"shrug": smoothstep(0.0, 0.4, b) * (1.0 - p), &"point": p}, t)


func _set_wiggle() -> void:
	_pip(&"cheeky")


func _do_wiggle(t: float) -> void:
	var at := _at(-4.0, 3.2)
	_look(at + Vector3(-1.8, 0.5, 1.7), at + Vector3(0, 0.6, 0), 40.0)
	_act(_d[0], at, _yaw_to(at, film.cam.position) - 2.2, &"pip_idle", {&"wiggle": 0.75, &"over_shoulder": 1.0}, t)


func _set_kiss() -> void:
	_pip(&"happy")
	_spot = _at(4.1, 73.0)


## Leaning on the lamp post he thought he was hiding behind.
func _do_kiss(t: float) -> void:
	var b := t / BEAT
	var at := _at(-5.2, 2.6)
	_look(at + Vector3(-1.25, 0.8, 1.2), at + Vector3(0, 0.78, 0), 38.0, -3.0)
	var k := smoothstep(0.6, 1.2, b) * (1.0 - smoothstep(3.0, 3.6, b))
	var wave := smoothstep(4.2, 4.6, b)
	_act(_d[0], at, _yaw_to(at, film.cam.position), &"pip_idle", {&"kiss": k, &"reach_up": wave * (0.72 + 0.12 * sin(t * 16.0)),
			&"wink": smoothstep(2.4, 2.6, b) * (1.0 - smoothstep(3.4, 3.6, b))}, t)


func _set_strut_away() -> void:
	_pip(&"happy")


## Off up the road into the sunset, with one look back.
func _do_strut_away(t: float) -> void:
	var b := t / BEAT
	var at := _at(0.0, 60.0 - 1.35 * t)
	_look(_at(0.35, 63.4 - 0.75 * t, 0.62), at + Vector3(0, 0.95, 0), 40.0)
	_sky("dusk", Vector3(0.6, 3.4, -15.0))
	var back := smoothstep(9.0, 9.6, b) * (1.0 - smoothstep(12.4, 13.0, b))
	_strut(_d[0], at, PI, t, {&"over_shoulder": back})
	(_d[0]["face"] as PipFace).mood = &"cheeky"
