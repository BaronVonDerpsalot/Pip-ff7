extends "res://scripts/towns/tidesend_town.gd"
## The Divide, Tidesend's first district (docs/plans/divide-story.md): the Tidesend look, with the Leaning Fifteen on the Archduke's bank, the
## longhouse and the warren on the Duchess's, and the Jammed Gate across the harbour mouth.

const LAP: Array[String] = ["West Front", "Under the Bluff", "Quay Steps", "Ledge Lane", "The Jammed Gate"]   ## as tools/town_map/lap.py finds it
const WEST := Rect2(0, 60, 84, 150)
const EAST := Rect2(112, 40, 118, 180)
const STUCK := [0.86, 0.72]          ## radians each half of the gate stands at while it is jammed
const LEAF := 25.0                   ## metres, hinge to tip, as the model is made
const POST_OUT := 7.2                ## from the middle of the gate to its posts
const FALL := 2.4                    ## seconds it takes to come down

var _down := 0.0                     ## 0 jammed, 1 lying flat
var _hinges: Array[Dictionary] = []  ## {foot, dir, swing, arm, ropes, big}
var _wheel: Node3D
var _jars: Array[Node3D] = []
var _murk: Node3D
var _unlit: ShaderMaterial
var race: KartTown                   ## the kart race, its starter and the winner's flags (THE-357)


func _ready() -> void:
	super()
	race = KartTown.new()
	race.town = self
	add_child(race)


func _near() -> String:
	return "race" if race != null and race.near(Vector2(pip.position.x, pip.position.z)) else super()


func _offer(near: String) -> String:
	return "the kart race" if near == "race" else super(near)


func _use() -> void:
	if _near() == "race":
		race.ask()
	else:
		super()


func _earth() -> Array[String]:
	return ["Drain Head"]


func _house_rules() -> Dictionary:
	return {"homes": {"tenement": WEST, "longhouse": EAST, "warren": EAST}, "blocks": 3}


func _dressing_rules() -> Dictionary:
	var keep: Array[Vector3] = []
	for h in _find_hinges():
		for q: Vector2 in [h["post"], h["foot"]]:
			keep.append(Vector3(q.x, q.y, 13.0))   # nothing grows in front of the landmark
	var ferry: PackedVector2Array = ground.way("ferry")["line"]
	for e: Vector2 in [ferry[0], ferry[-1]]:
		keep.append(Vector3(e.x, e.y, 5.0))
	return {"lap": LAP, "keep": keep, "broad": ["w14"]}   # the Mud Cut: a race may want it wider (THE-357)


func _stand_houses() -> PlankHouses:
	var kit := super()
	for h in _hinges:
		ground._add_house(h["post"], 1.9, 1.9, 0.0, 9.0, "")
	return kit


## Where the gate's two halves are hinged: the last dry spot on each side of the harbour mouth.
func _find_hinges() -> Array[Dictionary]:
	if not _hinges.is_empty():
		return _hinges
	var w := _freed_way()
	var ways: PlankWays = PlankWays.new(ground, {})
	var long: float = w["at"][-1]
	var wet := PackedFloat32Array()
	var s := 0.0
	while s < long:
		if ground.water_at(ways._along(w, s)["p"]) > 0.0:
			wet.append(s)
		s += 0.25
	var ends := [wet[0] - 0.6, wet[-1] + 0.6]
	var mid: Vector2 = ways._along(w, (float(ends[0]) + float(ends[1])) * 0.5)["p"]
	for i in 2:
		var here: Dictionary = ways._along(w, ends[i])
		var foot: Vector2 = here["p"]
		var dir := (mid - foot).normalized()
		var sea := Vector2(0, 1)   # the posts stand on the open-water side, clear of the winch house
		sea = (sea - dir * sea.dot(dir)).normalized()
		_hinges.append({"foot": foot, "dir": dir, "sea": sea, "post": foot - dir * 1.2 + sea * POST_OUT, "y": float(here["y"]), "big": foot.distance_to(mid) / LEAF, "at": ends[i]})
	return _hinges


# --- The Jammed Gate ----------------------------------------------------------------------------------------------------------------------------

func _dress_way(mi: MeshInstance3D, w: Dictionary) -> void:
	super(mi, w)
	if w["open"] == "freed":   # what he walks on is there once it is down; what he sees is the gate itself
		mi.mesh = ArrayMesh.new()


func _build_gate() -> void:
	_gate = Node3D.new()
	add_child(_gate)
	var w := _freed_way()
	_unlit = _houses.paint("grey").duplicate()
	_unlit.set_shader_parameter("wash", Vector3(0.30, 0.42, 0.50))
	for i in 2:
		var h := _hinges[i]
		_wood(_gate, _boards.boards(w, 0.0, h["at"]) if i == 0 else _boards.boards(w, h["at"]))
		var dir: Vector2 = h["dir"]
		var foot := Node3D.new()
		foot.position = Vector3(h["foot"].x, float(h["y"]) + TownGround.LIFT, h["foot"].y)
		foot.rotation.y = -dir.angle()
		_gate.add_child(foot)
		var swing := Node3D.new()
		foot.add_child(swing)
		h["swing"] = swing
		var leaf := _houses.stand("gate_leaf", "grey", Vector3.ZERO)
		leaf.reparent(swing, false)
		leaf.scale = Vector3(h["big"], 1, 1)
		_hang_jars(swing, h["big"])
		var post: Vector2 = h["post"]
		var sea: Vector2 = h["sea"]
		var stood := _houses.stand("gate_post", "grey", Vector3(post.x, ground.height(post), post.y), sea.angle() * -1.0 + PI, 1.15)
		h["arm"] = stood.transform * Vector3(4.2, 18.0, 0)
		var ropes: Array[MeshInstance3D] = []
		for k in 2:
			var rope := MeshInstance3D.new()
			rope.mesh = BoxMesh.new()
			(rope.mesh as BoxMesh).size = Vector3(0.12, 0.12, 1.0)
			var m := StandardMaterial3D.new()
			m.albedo_color = Color("a8854f")
			m.roughness = 1.0
			rope.material_override = m
			_gate.add_child(rope)
			ropes.append(rope)
		h["ropes"] = ropes
		if i == 0:   # the great wheel hangs on the Landing's post, facing the town
			var at := post - sea * 1.6
			_wheel = _houses.stand("gate_wheel", "grey", Vector3(at.x, ground.height(post) + 6.4, at.y), -dir.angle() + (0.0 if dir.angle() < PI * 0.5 else PI), 1.0)
	var s := float(_hinges[0]["at"]) + 3.4
	while s < float(_hinges[1]["at"]) - 2.0:
		var here: Dictionary = _boards._along(w, s)
		_houses.stand("weir", "grey", Vector3(here["p"].x, 0.0, here["p"].y), -(here["dir"] as Vector2).angle())
		s += 6.0
	_build_murk()
	_set_gate(1.0 if ground.freed else 0.0)


## Jars along both rails, dull until it is down, and then a string of lights over the water.
func _hang_jars(swing: Node3D, big: float) -> void:
	var glow := QuadMesh.new()
	glow.size = Vector2(2.2, 2.2)
	var halo := StandardMaterial3D.new()
	halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo.disable_fog = true
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color(0.55, 0.36, 0.12))
	soft.gradient.set_color(1, Color.BLACK)
	halo.albedo_texture = soft
	glow.material = halo
	for part in 2:   # the jars, then their light
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _houses.mesh("jar_lamp") if part == 0 else glow
		mm.instance_count = 12
		for i in 12:
			var x := (1.6 + (i / 2) * (LEAF - 3.0) / 5.0) * big
			var at := Vector3(x, 1.72 + 0.7 * sin(minf(x / LEAF / big, 1.0) * PI * 0.5), (5.05 if i % 2 == 0 else -5.05))
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * (1.9 if part == 0 else 1.0)), at + Vector3.DOWN * 0.45 * part))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if part == 0:
			mmi.material_override = _unlit
		swing.add_child(mmi)
		_jars.append(mmi)


## What has jammed it: murk, grown over both hinges. The quest farts it off; here it goes when the gate does.
func _build_murk() -> void:
	_murk = Node3D.new()
	_gate.add_child(_murk)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = """shader_type spatial;
render_mode specular_disabled;
varying float deep;
void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	VERTEX *= 1.0 + 0.10 * sin(TIME * 1.3 + at.x * 3.0 + VERTEX.y * 4.0);
	deep = NORMAL.y;
}
void fragment() {
	ALBEDO = mix(vec3(0.045, 0.012, 0.075), vec3(0.24, 0.07, 0.36), smoothstep(-0.2, 0.9, deep));
	EMISSION = vec3(0.10, 0.02, 0.18) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
}
"""
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for h in _hinges:
		for i in 16:
			var side := rng.randf_range(-4.6, 4.6)
			var r := rng.randf_range(0.35, 0.95)
			var p: Vector2 = h["foot"] + (h["sea"] as Vector2) * side + (h["dir"] as Vector2) * rng.randf_range(0.0, 1.6)
			var ball := MeshInstance3D.new()
			ball.mesh = SphereMesh.new()
			(ball.mesh as SphereMesh).radius = r
			(ball.mesh as SphereMesh).height = r * 1.7
			(ball.mesh as SphereMesh).radial_segments = 10
			(ball.mesh as SphereMesh).rings = 6
			ball.material_override = m
			ball.position = Vector3(p.x, float(h["y"]) + rng.randf_range(-0.3, 0.7), p.y)
			_murk.add_child(ball)


func _show_gate() -> void:
	if _wheel == null:
		return
	var want := 1.0 if ground.freed else 0.0
	if is_equal_approx(_down, want) or _riding:
		return
	if _auto:
		_set_gate(want)
		return
	_riding = true   # he stands and watches it go
	_anim.play("pip_idle")
	_gait = "pip_idle"
	var t := create_tween()
	t.tween_method(_set_gate, _down, want, FALL).set_trans(Tween.TRANS_BOUNCE if want > 0.5 else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void: _riding = false)


## The gate, from jammed (0) to flat (1), with its ropes, its wheel and its lights.
func _set_gate(t: float) -> void:
	_down = t
	for i in 2:
		var h := _hinges[i]
		var swing: Node3D = h["swing"]
		swing.rotation = Vector3((0.035 if i == 0 else -0.05) * (1.0 - t), 0, float(STUCK[i]) * (1.0 - t))
		for k in 2:
			var tip := swing.global_transform * Vector3((LEAF - 0.6) * float(h["big"]), 1.2, 4.6 * (1.0 if k == 0 else -1.0))
			var arm: Vector3 = h["arm"]
			var rope: MeshInstance3D = h["ropes"][k]
			rope.global_transform = Transform3D(Basis.looking_at(tip - arm, Vector3.UP).scaled_local(Vector3(1, 1, arm.distance_to(tip))), (arm + tip) * 0.5)
	_wheel.rotation.z = -t * 5.0
	var lit := t > 0.97
	for i in _jars.size():
		if i % 2 == 0:
			(_jars[i] as MultiMeshInstance3D).material_override = _houses.paint("grey") if lit else _unlit
		else:
			_jars[i].visible = lit
	_murk.visible = t < 0.05
