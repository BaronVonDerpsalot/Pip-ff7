class_name FairyLights
extends Node
## Christmas fairy lights for the 3D districts, shown only at night (prototype, behind district_3d.gd's `fairy_lights`).
##
## Made for the Compatibility renderer on a GTX 1050, so almost nothing here is a real light:
## - Bulbs are one MultiMesh per string, unshaded and bright enough to bloom when glow is on. Their colours chase:
##   each of the five colours swells in turn, so the street's mood drifts red, gold, green, blue, pink.
## - Pip is unshaded (pip_toon.gdshader), so real lights can't reach him. Every frame the 8 brightest bulbs and lamps
##   near him are handed to his shader as point lights (point_pos, point_col), at the same chase brightness as the bulbs.
## - The ground under a string gets soft coloured pools: additive discs, no lighting at all.
## - Optionally a few real OmniLight3Ds (no shadows), one per span, which light walls and ground properly. These cost
##   the most, and Compatibility draws at most 8 omni lights on any one mesh, so they are off unless asked for.
## Numbers and the light budget: docs/research/night-lighting.md.

## The string's colours: red, gold, green, blue, pink.
const COLOURS: Array[Color] = [Color("ff3b30"), Color("ffc531"), Color("3dde6a"), Color("3f8cff"), Color("ff5ccf")]
const BULB_GAP := 0.42
const SAG := 0.7
## Bulbs start this far along the wire from each lamp post.
const LAMP_CLEAR := 0.9

## Night is on: strings, pools and Pip's tint show.
var night := false
## How strongly the lights tint Pip (0 = not at all).
var pip_tint := 1.0
## Reach of a bulb's light on Pip, in metres (the strings hang about 2.6 m up; Pip is 1.15 m tall).
var bulb_range := 4.5
## Bulb light energy on Pip, before the chase.
var bulb_energy := 2.0
## How strongly the colours chase (0 = steady, 1 = each colour fades out when it isn't its turn).
var chase := 0.85
## Seconds for the chase to go round all five colours.
var chase_period := 6.0
## Coloured pools on the ground under the strings.
var pools := true
## Real OmniLight3Ds, one per span (the costly part; see the budget).
var real_lights := false
## Pip's night darkening: his colour is multiplied by this at night (he is unshaded, so the sky can't do it).
var pip_night_tint := Color(0.46, 0.5, 0.78)
## The scene's Environment: at night glow is switched on (bright parts only) so the bulbs bloom, and put back by day,
## unless the graphics tier keeps glow off.
var env: Environment
var _glow_was := {}
## The lamps (OmniLight3Ds) whose warm light also reaches Pip at night.
var lamp_lights: Array[OmniLight3D] = []

var _strings: Array[Dictionary] = []  # {"node": Node3D, "bulbs": PackedVector3Array, "ci": PackedInt32Array, "lights": Array, "pools": Array, "box": AABB}
var _pip_mats: Array[ShaderMaterial] = []
var _pip: Node3D
var _bulb_mat: ShaderMaterial
var _pool_mats: Array[ShaderMaterial] = []
var _t := 0.0


func _init() -> void:
	name = "FairyLights"
	_bulb_mat = ShaderMaterial.new()
	_bulb_mat.shader = preload("res://scripts/fairy_bulb.gdshader")
	for c in COLOURS:
		var pm := ShaderMaterial.new()
		pm.shader = preload("res://scripts/fairy_pool.gdshader")
		pm.set_shader_parameter("colour", c)
		_pool_mats.append(pm)


## Pip's model: his toon materials get the nearby lights.
func set_pip(pip: Node3D) -> void:
	_pip = pip
	_pip_mats.clear()
	for mi: MeshInstance3D in pip.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i)
			if m is ShaderMaterial and not _pip_mats.has(m):
				_pip_mats.append(m as ShaderMaterial)


## Hangs a string along pts (closed joins the last back to the first). Spans longer than max_span are skipped.
## ground_y gives the ground's height for the pools. The string goes under parent (a district chunk), so it is freed
## with it.
func add_string(parent: Node3D, pts: Array[Vector3], height: float, closed: bool, ground_y: Callable, max_span := 26.0) -> Node3D:
	var root := Node3D.new()
	root.name = "FairyString"
	parent.add_child(root)
	var bulbs := PackedVector3Array()
	var ci := PackedInt32Array()
	var wire := SurfaceTool.new()
	wire.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lights: Array = []
	var pool_nodes: Array = []
	var n := pts.size()
	for i in (n if closed else n - 1):
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % n]
		# hung from the ground the lamps stand on: on the hilltop the strings used to be 12 m under it
		a.y += height + float(ground_y.call(a.x, a.z))
		b.y += height + float(ground_y.call(b.x, b.z))
		var span := a.distance_to(b)
		if span > max_span or span < 1.0:
			continue
		var steps := maxi(int(span / BULB_GAP), 2)
		var prev := a
		for s in range(1, steps + 1):
			var t := float(s) / steps
			var p := a.lerp(b, t)
			p.y -= SAG * (span / 10.0) * 4.0 * t * (1.0 - t)
			_wire(wire, prev, p)
			# no bulbs in the last LAMP_CLEAR metres at each end, so the strings don't crowd the lamp heads
			var along := t * span
			if s < steps and along > LAMP_CLEAR and along < span - LAMP_CLEAR:
				bulbs.append(p + Vector3(0, -0.07, 0))
				ci.append((bulbs.size() + i) % COLOURS.size())
			prev = p
		# pools: two along the span, under its lower part
		for k in [0.33, 0.67]:
			var q := a.lerp(b, k)
			var gy := float(ground_y.call(q.x, q.z))
			var pool := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(4.2, 4.2)
			pool.mesh = pm
			var col_i := (i * 2 + int(k * 3.0)) % COLOURS.size()
			pool.material_override = _pool_mats[col_i]
			pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pool.position = Vector3(q.x, gy + 0.05, q.z)
			pool.set_meta("ci", col_i)
			root.add_child(pool)
			pool_nodes.append(pool)
		# one real light in the middle of the span (only shown when real_lights is on)
		var om := OmniLight3D.new()
		var mid := a.lerp(b, 0.5) + Vector3(0, -SAG * (span / 10.0) - 0.2, 0)
		om.position = mid
		om.omni_range = 5.0
		om.omni_attenuation = 1.4
		om.light_energy = 1.6
		om.shadow_enabled = false
		om.light_specular = 0.0
		om.set_meta("ci", i % COLOURS.size())
		root.add_child(om)
		lights.append(om)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var sphere := SphereMesh.new()
	sphere.radius = 0.07
	sphere.height = 0.15
	sphere.radial_segments = 8
	sphere.rings = 4
	mm.mesh = sphere
	mm.instance_count = bulbs.size()
	for j in bulbs.size():
		mm.set_instance_transform(j, Transform3D(Basis(), bulbs[j]))
		mm.set_instance_color(j, COLOURS[ci[j]])
		mm.set_instance_custom_data(j, Color(float(ci[j]), 0, 0, 0))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _bulb_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.add_to_group(&"strings")
	root.add_child(mmi)
	var wm := MeshInstance3D.new()
	wm.mesh = wire.commit()
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color("1c2a1c")
	wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	near_fade(wmat)
	wm.material_override = wmat
	wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wm.add_to_group(&"strings")
	root.add_child(wm)
	var box := AABB(bulbs[0] if not bulbs.is_empty() else Vector3.ZERO, Vector3.ZERO)
	for p in bulbs:
		box = box.expand(p)
	_strings.append({"node": root, "bulbs": bulbs, "ci": ci, "lights": lights, "pools": pool_nodes, "box": box})
	_show(_strings[-1])
	return root


## A cord or a flag right in front of the camera would lie across the whole picture, so it thins out over the last metres.
static func near_fade(m: StandardMaterial3D) -> void:
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	m.distance_fade_min_distance = 5.5
	m.distance_fade_max_distance = 9.0


func set_night(on: bool) -> void:
	# the Low and Medium graphics tiers keep glow off (scripts/feel/quality.gd); the bulbs then just shine without bloom
	var glow_ok: bool = Quality.TIERS[Quality.tier]["glow"] != false
	if env != null and on != night:
		if on and glow_ok:
			_glow_was = {"on": env.glow_enabled, "th": env.glow_hdr_threshold, "i": env.glow_intensity, "b": env.glow_bloom}
			env.glow_enabled = true
			env.glow_hdr_threshold = 1.0
			env.glow_intensity = 1.0
			env.glow_bloom = 0.0
		elif not on and not _glow_was.is_empty():
			env.glow_enabled = _glow_was["on"]
			env.glow_hdr_threshold = _glow_was["th"]
			env.glow_intensity = _glow_was["i"]
			env.glow_bloom = _glow_was["b"]
			_glow_was = {}
	night = on
	for s in _live():
		_show(s)
	for m in _pip_mats:
		m.set_shader_parameter("ambient_tint", pip_night_tint)
		m.set_shader_parameter("ambient_mix", 1.0 if on else 0.0)
		if not on:
			m.set_shader_parameter("point_count", 0)


func set_real_lights(on: bool) -> void:
	real_lights = on
	for s in _live():
		_show(s)


func set_pools(on: bool) -> void:
	pools = on
	for s in _live():
		_show(s)


## How many strings, bulbs and real lights are built now.
func stats() -> Dictionary:
	var b := 0
	var l := 0
	var live := _live()
	for s in live:
		b += (s["bulbs"] as PackedVector3Array).size()
		l += (s["lights"] as Array).size()
	return {"strings": live.size(), "bulbs": b, "real_lights": l if real_lights else 0}


func _show(s: Dictionary) -> void:
	(s["node"] as Node3D).visible = night
	for om: OmniLight3D in s["lights"]:
		om.visible = night and real_lights
	for p: MeshInstance3D in s["pools"]:
		p.visible = night and pools


func _live() -> Array[Dictionary]:
	_strings.assign(_strings.filter(func(s: Dictionary) -> bool: return is_instance_valid(s["node"])))
	return _strings


## The chase brightness of colour ci at time t (1 - chase to 1), the same sum the bulb shader does. The cube keeps
## one colour in front at a time, so Pip turns red, then gold, then green rather than a mixed white.
func level(ci: int, t: float) -> float:
	var ph := TAU * (t / chase_period - float(ci) / COLOURS.size())
	return 1.0 - chase + chase * pow(0.5 + 0.5 * cos(ph), 3.0)


func _process(delta: float) -> void:
	_t += delta
	_bulb_mat.set_shader_parameter("t", _t)
	_bulb_mat.set_shader_parameter("chase", chase)
	_bulb_mat.set_shader_parameter("period", chase_period)
	if not night:
		return
	for c in COLOURS.size():
		_pool_mats[c].set_shader_parameter("level", level(c, _t))
	var live := _live()
	if real_lights:
		for s in live:
			for om: OmniLight3D in s["lights"]:
				var c := int(om.get_meta("ci"))
				om.light_color = COLOURS[c]
				om.light_energy = 1.6 * level(c, _t)
	if _pip == null or _pip_mats.is_empty() or pip_tint <= 0.0:
		return
	_feed_pip(live)


## The 8 lights that reach Pip's middle most strongly go to his shader.
func _feed_pip(live: Array[Dictionary]) -> void:
	var centre := _pip.global_position + Vector3(0, 0.6, 0)
	var cand: Array = []  # [dist, pos, colour*energy, range]
	for s in live:
		var bulbs: PackedVector3Array = s["bulbs"]
		var cis: PackedInt32Array = s["ci"]
		var root := s["node"] as Node3D
		var off := root.global_position
		if not (s["box"] as AABB).grow(bulb_range).has_point(centre - off):
			continue   # the whole string is out of his reach
		for j in bulbs.size():
			var p := bulbs[j] + off
			var d := p.distance_to(centre)
			if d < bulb_range:
				var c := cis[j]
				var lv := level(c, _t)
				var fall := 1.0 - d / bulb_range
				cand.append([lv * fall * fall, p, COLOURS[c] * bulb_energy * lv * pip_tint, bulb_range])
	lamp_lights.assign(lamp_lights.filter(func(om: Variant) -> bool: return is_instance_valid(om)))
	for om in lamp_lights:
		if not om.visible:
			continue
		var d2 := om.global_position.distance_to(centre)
		if d2 < 6.0:
			var f2 := 1.0 - d2 / 6.0
			cand.append([f2 * f2 * 0.6, om.global_position, om.light_color * 0.55 * pip_tint, 6.0])
	# the 8 that light him most, not the 8 nearest: the colour whose turn it is wins over dim neighbours
	cand.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	var k := mini(cand.size(), 8)
	var pos := PackedVector4Array()
	var col := PackedVector4Array()
	pos.resize(8)
	col.resize(8)
	for i in k:
		var p: Vector3 = cand[i][1]
		var c: Color = cand[i][2]
		pos[i] = Vector4(p.x, p.y, p.z, float(cand[i][3]))
		col[i] = Vector4(c.r, c.g, c.b, 1.0)
	for m in _pip_mats:
		m.set_shader_parameter("point_count", k)
		m.set_shader_parameter("point_pos", pos)
		m.set_shader_parameter("point_col", col)


func _wire(st: SurfaceTool, a: Vector3, b: Vector3) -> void:
	var w := 0.018
	for off: Vector3 in [Vector3(0, w, 0), Vector3(w, 0, w).normalized() * w]:
		st.add_vertex(a - off)
		st.add_vertex(b - off)
		st.add_vertex(b + off)
		st.add_vertex(a - off)
		st.add_vertex(b + off)
		st.add_vertex(a + off)
