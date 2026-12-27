extends Node3D
## A town from the map tool in plain grey, to walk round before anything is dressed (THE-349). Debug only: F1, Fights and
## minigames, "The Divide, plain grey". Nothing in the story leads here and nothing is saved.
##   Talk by the winch house or either end of the gate: free it, or jam it again. Talk at the ferry: ride across.
##   Talk anywhere else: turn the tide.
##   godot --headless --path . res://scenes/grey/the_divide.tscn -- --check       walks every road at every tide, PASS or FAIL
##   ... -- --shot=<dir>                                                          pictures (needs a display)

const MAP := "divide"
const RUN := 6.9             ## as in Wickwater
const WALK := 3.45
const PITCH := 18.0
const TIDES: Array[String] = ["low", "mid", "high"]
const TIDE_WORDS := {"low": "Low tide", "mid": "Middle tide", "high": "High tide"}
const TIDE_TIME := 4.0       ## seconds for the water to move from one tide to the next
const REACH := 5.0

var ground: TownGround
var pip: Node3D
var cam: Camera3D
var _anim: AnimationPlayer
var _gait := ""
var _water: MeshInstance3D
var _way_nodes := {}
var _gate: Node3D
var _boat: MeshInstance3D
var _yaw := 0.0
var _pitch := deg_to_rad(PITCH)
var _dist := 17.0
var _focus := Vector3.INF
var _run := true
var _riding := false
var _going := 1              ## which way the tide is turning
var _auto := false
var _hint: Label
var _said: Label
var _said_t := 0.0


func _ready() -> void:
	ground = TownGround.read(MAP)
	_light()
	_build()
	_build_pip()
	_build_words()
	var args := OS.get_cmdline_user_args()
	if args.has("--check"):
		_auto = true
		_check.call_deferred()
	for a in args:
		if a.begins_with("--shot="):
			_auto = true
			_shots.call_deferred(a.trim_prefix("--shot="))


func _light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -38, 0)
	sun.light_energy = 0.9
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 140.0
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.80, 0.84, 0.84)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.82, 0.88)
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.80, 0.84, 0.84)
	env.fog_density = 0.0022
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


## Plain colour, with faint lines every 2 m on anything flat: without them a bare square gives no sense of speed or size.
func _plain() -> ShaderMaterial:
	if _grey == null:
		_grey = ShaderMaterial.new()
		_grey.shader = Shader.new()
		_grey.shader.code = """shader_type spatial;
render_mode cull_disabled, specular_disabled;
varying vec3 world;
varying float up;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL.y;
}
void fragment() {
	vec2 g = abs(fract(world.xz * 0.5) - 0.5);
	vec2 w = fwidth(world.xz * 0.5);
	vec2 l = smoothstep(0.5 - w * 1.2 - 0.008, vec2(0.5), g);
	float line = max(l.x, l.y) * clamp(1.0 - max(w.x, w.y) * 5.0, 0.0, 1.0) * step(0.8, abs(up));
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * (1.0 - 0.28 * line);
	ROUGHNESS = 1.0;
}
"""
	return _grey


var _grey: ShaderMaterial


func _show_mesh(mesh: Mesh, at: Node = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _plain()
	at.add_child(mi)
	return mi


func _build() -> void:
	_show_mesh(ground.ground_mesh())
	_show_mesh(ground.houses_mesh())
	for s in ground.spaces:
		_show_mesh(ground.space_mesh(s, Color(0.69, 0.67, 0.62)))
	for w in ground.ways:
		if w["kind"] == "ferry":
			_boat = _box(Vector3(5.0, 0.5, 3.2), Color(0.58, 0.40, 0.35), self)
			continue
		_way_nodes[w["id"]] = _show_mesh(ground.way_mesh(w, _way_colour(w)))
	_water = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1600, 1600)
	_water.mesh = plane
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.36, 0.44, 0.42, 0.88)
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.roughness = 0.25
	_water.material_override = wet
	_water.position = Vector3(ground.size.x * 0.5, ground.level, ground.size.y * 0.5)
	add_child(_water)
	_build_gate()
	# the tide bell stands past the Bell Quay road: something tall to steer by from the first step
	var quay := ground.pin("xQuay")
	var foot := ground.height(quay + Vector2(26, -6))
	var tower := _box(Vector3(8, 46, 8), Color(0.58, 0.40, 0.35), self)
	tower.position = Vector3(quay.x + 26, foot + 21, quay.y - 6)
	var cap := _box(Vector3(11, 5, 11), Color(0.5, 0.28, 0.22), self)
	cap.position = tower.position + Vector3(0, 25, 0)
	for p in ground.pins:
		if p["kind"] == "exit" and p["id"] != ground.data["start"]:   # the way in would hang in front of his first view
			_sign("To " + String(p["name"]), Vector2(p["x"], p["y"]), 4.6)
		elif p["kind"] == "building":
			_sign(String(p["name"]), Vector2(p["x"], p["y"]), 9.5)
	for s in ground.spaces:
		var mid := Vector2.ZERO
		for q: Vector2 in s["line"]:
			mid += q
		_sign(String(s["name"]), mid / (s["line"] as PackedVector2Array).size(), 6.0)
	_after_tide()


func _way_colour(w: Dictionary) -> Color:
	match String(w["kind"]):
		"mud path": return Color(0.50, 0.44, 0.37)
		"planks", "bridge": return Color(0.62, 0.56, 0.48)
	return Color(0.68, 0.66, 0.61)


func _box(dims: Vector3, colour: Color, at: Node) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = dims
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = 1.0
	mi.material_override = m
	at.add_child(mi)
	return mi


func _sign(text: String, at: Vector2, up: float) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = UIStyle.menu_font()
	l.font_size = 64
	l.outline_size = 18
	l.pixel_size = 0.014
	l.modulate = Color(0.16, 0.12, 0.08)
	l.outline_modulate = Color(1.0, 0.97, 0.88)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = Vector3(at.x, maxf(ground.height(at), TownGround.LAND) + up, at.y)
	add_child(l)


## Two great leaves across the harbour mouth. Jammed, they stand half shut and bar the way; freed, they lie down into a bridge.
func _build_gate() -> void:
	_gate = Node3D.new()
	add_child(_gate)
	var w := _freed_way()
	if w.is_empty():
		return
	var line: PackedVector2Array = w["line"]
	for i in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		var mid := (a + b) * 0.5
		if ground.water_at(mid) < 0.0 or ground.space_at(mid) >= 0:
			continue
		var leaf := _box(Vector3(a.distance_to(b) - 0.25, 6.0 + sin(float(i) * 2.1) * 0.7, 0.8), Color(0.52, 0.34, 0.29), _gate)
		leaf.position = Vector3(mid.x, 0.4, mid.y)
		leaf.rotation = Vector3(sin(float(i) * 1.7) * 0.09, -(b - a).angle(), sin(float(i) * 2.9) * 0.05)


func _freed_way() -> Dictionary:
	for w in ground.ways:
		if w["open"] == "freed":
			return w
	return {}


func _build_pip() -> void:
	pip = Node3D.new()
	add_child(pip)
	pip.scale = Vector3.ONE * KartPip.SIZE
	var model := PipLive3D.MODEL.instantiate() as Node3D
	pip.add_child(model)
	model.position.y = -0.12   # his soles are that far over his model's own floor
	var dresser := PipLive3D.new()
	dresser._dress(model)
	dresser.free()
	_anim = model.get_node("AnimationPlayer") as AnimationPlayer
	PipLoops.learn(_anim)
	_anim.play("pip_idle")
	put_pip(_first_step())
	cam = Camera3D.new()
	cam.fov = 46.0
	cam.far = 900.0
	add_child(cam)
	cam.make_current()
	_dist = ViewPrefs.camera_distance()
	_follow(1.0, true)


## A few steps in from the overworld, facing the town.
func _first_step() -> Vector2:
	var from := ground.pin(ground.data["start"])
	for w in ground.ways:
		var line: PackedVector2Array = w["line"]
		if line.size() > 4 and line[1].distance_to(from) < 4.0:   # line[0] is past the map's edge
			var dir := line[4] - line[2]
			pip.rotation.y = atan2(dir.x, dir.y)
			_yaw = pip.rotation.y + PI
			return line[2]
	return from + (ground.size * 0.5 - from).normalized() * 4.0


func put_pip(at: Vector2) -> void:
	pip.position = Vector3(at.x, ground.stand(at), at.y)
	_focus = Vector3.INF


func _build_words() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_hint = _words(layer, 34, Rect2(40, 990, 1840, 60))
	_said = _words(layer, 44, Rect2(260, 60, 1400, 120))


func _words(at: Node, font_size: int, rect: Rect2) -> Label:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color(1.0, 0.97, 0.9))
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.10, 0.08))
	l.add_theme_constant_override("outline_size", 12)
	at.add_child(l)
	return l


func say(text: String) -> void:
	_said.text = text
	_said_t = 4.0


# --- Playing it --------------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_tide_tick(delta)
	if _auto or _riding:
		return
	if Input.is_action_just_pressed("run_toggle"):
		_run = not _run
	var stick := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	step(stick.rotated(-_yaw), delta)
	if Input.is_action_just_pressed("talk"):
		_use()


func _process(delta: float) -> void:
	_said_t -= delta
	if _said_t <= 0.0:
		_said.text = ""
	_hint.text = "%s    ·    Talk: %s" % [TIDE_WORDS[ground.tide], {"gate": "jam the gate" if ground.freed else "free the gate", "ferry": "ride the ferry", "tide": "turn the tide"}[_near()]]
	if not _auto:
		_follow(delta)


## One step the way `dir` points (x, z), sliding along whatever is in the way.
func step(dir: Vector2, delta: float) -> void:
	var moving := dir.length() > 0.15
	var at := Vector2(pip.position.x, pip.position.z)
	var speed := 0.0
	if moving:
		speed = RUN if _run else WALK
		var move := dir.normalized() * speed * delta
		if _may(at, at + move):
			at += move
		else:
			for turn: float in [0.5, -0.5, 1.0, -1.0, 1.35, -1.35]:
				var slide := move.rotated(turn) * cos(turn)
				if _may(at, at + slide):
					at += slide
					break
		pip.rotation.y = lerp_angle(pip.rotation.y, atan2(dir.x, dir.y), minf(1.0, delta * 12.0))
	pip.position = Vector3(at.x, lerpf(pip.position.y, ground.stand(at), minf(1.0, delta * 14.0)), at.y)
	var gait: Array = PipLoops.gait(speed / KartPip.SIZE, _run) if moving else ["pip_idle", 1.0]
	if gait[0] != _gait:
		_gait = gait[0]
		_anim.play(_gait)
	_anim.speed_scale = gait[1]
	for p in ground.pins:
		if p["kind"] == "exit" and moving and at.distance_to(Vector2(p["x"], p["y"])) < 2.5:
			say("The way out." if p["id"] == ground.data["start"] else "%s isn't built yet." % p["name"])


## A step he may take: onto open ground, and not up or down a wall.
func _may(from: Vector2, to: Vector2) -> bool:
	return ground.can_walk(to) and absf(ground.stand(to) - ground.stand(from)) < 0.35 + from.distance_to(to) * 1.6


func _near() -> String:
	var at := Vector2(pip.position.x, pip.position.z)
	var gate := _freed_way()
	if not gate.is_empty():
		var line: PackedVector2Array = gate["line"]
		if at.distance_to(line[0]) < REACH or at.distance_to(line[-1]) < REACH:
			return "gate"
	var ferry := ground.way("ferry")
	if not ferry.is_empty() and (at.distance_to(ferry["line"][0]) < REACH or at.distance_to(ferry["line"][-1]) < REACH):
		return "ferry"
	return "tide"


func _use() -> void:
	match _near():
		"gate": free_gate(not ground.freed)
		"ferry": _ride()
		_: turn_tide()


func turn_tide() -> void:
	var i := TIDES.find(ground.tide)
	if i + _going < 0 or i + _going >= TIDES.size():
		_going = -_going
	set_tide(TIDES[i + _going])


func set_tide(to: String, at_once := false) -> void:
	ground.tide = to
	say({"low": "The tide goes out. The Mud Cut is firm enough to walk.", "mid": "Middle tide. The Halfway Path floats level.", "high": "The tide comes in."}[to])
	if at_once:
		ground.level = TownGround.LEVELS[to]
		_after_tide()


func _tide_tick(delta: float) -> void:
	var want: float = TownGround.LEVELS[ground.tide]
	if is_equal_approx(ground.level, want):
		return
	ground.level = move_toward(ground.level, want, 0.9 / TIDE_TIME * delta)
	_after_tide()


## The water has moved: so have the floating paths, and anyone left standing on one that has shut.
func _after_tide() -> void:
	_water.position.y = ground.level
	ground.refit()
	for w in ground.ways:
		var node: MeshInstance3D = _way_nodes.get(w["id"])
		if node == null:
			continue
		if w["kind"] == "planks":
			node.mesh = ground.way_mesh(w, _way_colour(w))
		node.visible = ground.is_open(w) or w["kind"] == "planks"
	if _gate != null:
		_gate.visible = not ground.freed
	if _boat != null and not _riding:
		_moor(0.0)
	_ashore()


func _ashore() -> void:
	if pip == null or _riding:
		return
	var at := Vector2(pip.position.x, pip.position.z)
	if ground.can_walk(at):
		return
	for r in range(1, 160):   # the nearest firm spot
		for k in 24:
			var p := at + Vector2.from_angle(TAU * k / 24.0) * r * 0.5
			if ground.can_walk(p) and ground.water_at(p) < 0.0:
				put_pip(p)
				say("Pip hops ashore.")
				return


func free_gate(on: bool) -> void:
	ground.freed = on
	say("The gate groans down flat. That's the short way round." if on else "The gate jams itself half shut again.")
	_after_tide()


func _moor(t: float) -> void:
	var w := ground.way("ferry")
	var a: Vector2 = w["line"][0]
	var b: Vector2 = w["line"][-1]
	# it stops short of the walls at each end
	var p := (a.lerp(b, 0.12)).lerp(a.lerp(b, 0.88), t)
	_boat.position = Vector3(p.x, ground.level + 0.15, p.y)
	_boat.rotation.y = -(b - a).angle()


func _ride() -> void:
	var w := ground.way("ferry")
	var a: Vector2 = w["line"][0]
	var b: Vector2 = w["line"][-1]
	var at := Vector2(pip.position.x, pip.position.z)
	var back := at.distance_to(b) < at.distance_to(a)
	_riding = true
	_anim.play("pip_idle")
	_gait = "pip_idle"
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		_moor(1.0 - t if back else t)
		pip.position = _boat.position + Vector3(0, 0.25, 0), 0.0, 1.0, a.distance_to(b) / 7.0)
	await tw.finished
	if not is_inside_tree():
		return
	_riding = false
	var end := a if back else b
	for r in range(0, 30):   # step off onto the nearest firm spot
		for k in 16:
			var p := end + Vector2.from_angle(TAU * k / 16.0) * r * 0.5
			if ground.can_walk(p):
				put_pip(p)
				return


func _follow(delta: float, now := false) -> void:
	var stick := Vector2.ZERO if _auto else Input.get_vector("camera_left", "camera_right", "camera_up", "camera_down")
	_yaw = wrapf(_yaw - stick.x * 2.2 * delta, -PI, PI)
	_pitch = clampf(_pitch + stick.y * 0.9 * delta, deg_to_rad(12.0), deg_to_rad(65.0))
	var want := pip.position + Vector3(0, 1.0, 0)
	_focus = want if _focus == Vector3.INF or now else _focus.lerp(want, minf(1.0, delta * 7.0))
	var unit := Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch))
	var far := ViewPrefs.camera_distance()
	var t := 1.0
	while t < far:   # never inside a house or a bank
		var q := _focus + unit * t
		var h := ground.house_at(Vector2(q.x, q.z), 0.5)
		if (h >= 0 and q.y < float(ground.houses[h]["y"]) + float(ground.houses[h]["h"]) + 2.0) or q.y < ground.height(Vector2(q.x, q.z)) + 0.4:
			far = maxf(t - 0.5, 1.6)
			break
		t += 0.5
	_dist = far if now else lerpf(_dist, far, minf(1.0, delta * 8.0))
	cam.position = _focus + unit * _dist
	cam.position.y = maxf(cam.position.y, maxf(ground.height(Vector2(cam.position.x, cam.position.z)), ground.level) + 0.6)
	cam.look_at(_focus, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_RIGHT:
		var mm := event as InputEventMouseMotion
		_yaw = wrapf(_yaw - mm.relative.x * 0.006, -PI, PI)
		_pitch = clampf(_pitch + mm.relative.y * 0.004, deg_to_rad(12.0), deg_to_rad(65.0))


# --- Checking it --------------------------------------------------------------------------------------------------------------

var _bad := 0


func _ok(good: bool, what: String) -> void:
	print(("PASS " if good else "FAIL ") + what)
	if not good:
		_bad += 1


## Metres from `from` to everywhere, over what `_may` allows on a 1 m grid, and the spot each was reached from.
func _flood(from: Vector2) -> Dictionary:
	var start := Vector2i(from.round())
	var dist := {start: 0.0}
	var back := {}
	var buckets: Array = [[start]]
	var b := 0
	while b < buckets.size():
		var k := 0
		while buckets[b] != null and k < (buckets[b] as Array).size():
			var c: Vector2i = buckets[b][k]
			k += 1
			if int(float(dist[c]) * 2.0) < b:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
				var n := c + d
				var nd := float(dist[c]) + Vector2(d).length()
				if nd >= float(dist.get(n, INF)) or not _reaches(Vector2(c), Vector2(n)):
					continue
				dist[n] = nd
				back[n] = c
				var i := int(nd * 2.0)
				while buckets.size() <= i:
					buckets.append([])
				(buckets[i] as Array).append(n)
		b += 1
	return {"dist": dist, "back": back}


## As `_may`, in the short steps he really takes.
func _reaches(a: Vector2, b: Vector2) -> bool:
	for i in 6:
		if not _may(a.lerp(b, i / 6.0), a.lerp(b, (i + 1) / 6.0)):
			return false
	return true


func _close_to(f: Dictionary, p: Vector2) -> Vector2i:
	var best := Vector2i(-1, -1)
	for x in range(-3, 4):
		for z in range(-3, 4):
			var c := Vector2i(p.round()) + Vector2i(x, z)
			if (f["dist"] as Dictionary).has(c) and (best.x < 0 or Vector2(c).distance_to(p) < Vector2(best).distance_to(p)):
				best = c
	return best


func _check() -> void:
	var from := _first_step()
	for state: Array in [["low", "low", false], ["mid", "mid", false], ["high", "high", false], ["freed", "high", true]]:
		ground.freed = state[2]
		set_tide(state[1], true)
		var f := _flood(from)
		var want: Dictionary = ground.data["walks"][state[0]]
		var line := PackedStringArray()
		var all := true
		for id: String in want:
			var c := _close_to(f, ground.pin(id))
			var got: float = f["dist"].get(c, -1.0)
			all = all and got > 0.0 and got < float(want[id]) * 1.1 + 6.0
			line.append("%s %d s (map %d s)" % [id.trim_prefix("x"), roundi(got / RUN), roundi(float(want[id]) / RUN)])
		_ok(all, "%s: every road is reached, no slower than on the map: %s" % [state[0], ", ".join(line)])
		if state[0] == "high":
			var harbour := 0
			for c: Vector2i in f["dist"]:
				if ground.water_at(Vector2(c)) > 2.0 and ground.space_at(Vector2(c)) < 0:
					var on := false
					for w in ground.ways:
						on = on or (ground.is_open(w) and ground.deck(w, Vector2(c)) > -INF)
					harbour += 0 if on else 1
			_ok(harbour == 0, "nobody walks on water: %d spots" % harbour)
		# then really walk the one to the Strand, step by step
		var path: Array[Vector2] = []
		var at := _close_to(f, ground.pin("xStrand"))
		while f["back"].has(at):
			path.push_front(Vector2(at))
			at = f["back"][at]
		put_pip(from)
		var i := 0
		var t := 0.0
		while i < path.size() and t < 200.0:
			var here := Vector2(pip.position.x, pip.position.z)
			while i < path.size() and here.distance_to(path[i]) < 0.6:
				i += 1
			if i < path.size():
				step((path[mini(i, path.size() - 1)] - here).normalized(), 1.0 / 60.0)
			t += 1.0 / 60.0
		_ok(i >= path.size() and path.size() > 0, "%s: Pip walks to the Strand in %.0f s%s" % [state[0], t, "" if i >= path.size() else ", stuck at %.1f, %.1f before %s" % [pip.position.x, pip.position.z, path[i]]])
	# caught out on the Halfway Path when the tide turns
	ground.freed = false
	set_tide("mid", true)
	var half := ground.way("Halfway Path")
	put_pip(half["line"][(half["line"] as PackedVector2Array).size() / 3])
	set_tide("high", true)
	var end := Vector2(pip.position.x, pip.position.z)
	_ok(ground.can_walk(end) and ground.water_at(end) < 0.0, "a turning tide puts him ashore, not in the water")
	var ferry: PackedVector2Array = ground.way("ferry")["line"]
	put_pip(ferry[0])
	await _ride()
	var over := Vector2(pip.position.x, pip.position.z)
	_ok(ground.can_walk(over) and over.distance_to(ferry[-1]) < 8.0, "the ferry lands him on the far side")
	put_pip(_freed_way()["line"][0])
	_use()
	_ok(ground.freed, "talking by the gate frees it")
	var t0 := Time.get_ticks_usec()
	for i in 20:
		_after_tide()
	print("a moving tide costs %.1f ms a frame" % ((Time.get_ticks_usec() - t0) / 20000.0))
	print("PASS all" if _bad == 0 else "FAIL %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)


func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var landing := Vector2(74, 192)
	var views := [["arrive", _first_step(), INF, "mid", false], ["landing_low", landing, -0.45, "low", false], ["landing_mid", landing, -0.45, "mid", false],
			["landing_high", landing, -0.45, "high", false], ["gate_shut", Vector2(82, 203), -1.6, "mid", false], ["gate_freed", Vector2(82, 203), -1.6, "mid", true],
			["halfway", Vector2(58, 136), -1.5, "mid", false], ["bluff", Vector2(150, 46), 2.4, "mid", false], ["street", Vector2(37, 125), 0.25, "mid", false]]
	for v: Array in views:
		ground.freed = v[4]
		set_tide(v[3], true)
		_said.text = ""
		put_pip(v[1])
		if v[2] != INF:
			_yaw = v[2]
			pip.rotation.y = _yaw + PI
		_follow(1.0, true)
		await _snap(dir, v[0])
		_hint.visible = false   # on the first one only
	cam.get_world_3d().environment.fog_enabled = false
	for tide in TIDES:
		ground.freed = false
		set_tide(tide, true)
		_said.text = ""
		cam.position = Vector3(ground.size.x * 0.5, 175, ground.size.y + 70)
		cam.look_at(Vector3(ground.size.x * 0.5, 0, ground.size.y * 0.5), Vector3.UP)
		await _snap(dir, "above_" + tide)
	get_tree().quit()


func _snap(dir: String, named: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dir.path_join(named + ".jpg"), 0.9)
