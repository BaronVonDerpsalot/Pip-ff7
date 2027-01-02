class_name LampCarrier
extends Node3D
## One of the things with a jar lamp in the Swamp Wood (THE-444): how it looks, ducking behind its lamp when somebody is looking, and
## leaning in when nobody is. SwampWood decides where it goes. Its front is its own +z.

const MODEL := preload("res://assets/creatures/murk_wraith/murk_wraith_live.glb")
const RIG := preload("res://assets/creatures/murk_wraith/murk_wraith_rig.glb")   ## the same with bones, and no paint of its own
const MOVES_TO := 26.0        ## metres from the camera past which its arms aren't worth moving
const FLAME := Color(1.0, 0.84, 0.42)
const HOT := Color(1.0, 0.25, 0.1)
const LAMPLIGHTER := Color(1.0, 0.93, 0.72)
const GLASS := preload("res://scripts/towns/jar_glass.gdshader")
const FULL := 46              ## lights in the old one's jar

var at := Vector2.ZERO        ## on the ground, in the wild's metres
var home := Vector2.ZERO
var room := Vector3.ZERO      ## the clearing it keeps to: x, z, radius
var tall := 2.2
var big := false              ## the old one at the far end
var down := 0.0               ## seconds it is still out of it
var hidden := 0.0             ## 0 coming, 1 ducked behind its lamp
var hot := 0.0                ## the old one after Pip: 0 his own yellow, 1 red and as good as on him
var freed := false            ## the murk is off it for good
var flame_at: Node3D
var near := 0.0               ## 0 to 1: how close it is to getting him
var arms: WraithArms
var _s := 1.0                 ## metres to one of the model's own units,
var _foot := Vector3.ZERO     ## and where the model stands in _body
var _body := Node3D.new()     ## what ducks and leans
var _lamp := Node3D.new()
var _halo := Sprite3D.new()
var _t := 0.0
var _armed := false           ## has been posed at least once
var _cracked: MeshInstance3D
var _own: Array[BaseMaterial3D] = []
var _stolen: MultiMesh        ## the lights in the old one's jar


func _init(height := 2.2, old := false) -> void:
	tall = height
	big = old
	add_child(_body)
	var still := MODEL.instantiate() as Node3D
	var model := RIG.instantiate() as Node3D
	var skin := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	skin.set_surface_override_material(0, (still.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).get_active_material(0))
	skin.extra_cull_margin = 0.6   # its arms go further than it does
	_body.add_child(model)
	var box := _bounds(still, Transform3D.IDENTITY)
	still.free()
	var s := tall / maxf(box.size.y, 0.001)
	model.scale = Vector3.ONE * s
	model.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * s
	_s = s
	_foot = model.position
	arms = WraithArms.new(model, randf() * 20.0)
	if big:
		_see_past(model)
	add_child(_lamp)
	var glass := ShaderMaterial.new()
	glass.shader = GLASS
	var jar := CylinderMesh.new()
	jar.top_radius = tall * 0.09
	jar.bottom_radius = tall * 0.09
	jar.height = tall * 0.2
	jar.radial_segments = 20 if big else 10
	var flame := SphereMesh.new()
	flame.radius = tall * 0.055
	flame.height = tall * 0.14
	var lit := StandardMaterial3D.new()
	lit.albedo_color = FLAME
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for part: Array in [[flame, lit], [jar, glass]]:
		var mi := MeshInstance3D.new()
		mi.mesh = part[0]
		mi.material_override = part[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_lamp.add_child(mi)
	if big:
		_fill_jar(lit)
	flame_at = _lamp
	_halo = glow(FLAME, tall * 0.75)
	_lamp.add_child(_halo)


## A soft round glow that always faces the camera: the cheap half of a lamp.
static func glow(colour: Color, across: float) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = FireflyFollower.glow_texture()
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.transparent = true
	s.pixel_size = across / 128.0
	s.modulate = Color(colour, 0.75)
	return s


## The old one comes up behind Pip, which is where the camera is, and is as tall: what is right in front of it thins out (`clears`).
func _see_past(model: Node3D) -> void:
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var was := mi.get_active_material(i) as BaseMaterial3D
			if was != null:
				var own := was.duplicate() as BaseMaterial3D
				mi.set_surface_override_material(i, own)
				_own.append(own)


func clears(on: bool) -> void:
	for m in _own:
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER if on else BaseMaterial3D.DISTANCE_FADE_DISABLED
		m.distance_fade_min_distance = 4.0
		m.distance_fade_max_distance = 9.0


## His jar holds everybody's lights, and has a brass lid and foot, as it will on Pip's back (PipWear._jar_lamp).
func _fill_jar(lit: Material) -> void:
	(_lamp.get_child(0) as Node3D).visible = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var dot := SphereMesh.new()
	dot.radius = tall * 0.0095
	dot.height = tall * 0.019
	dot.radial_segments = 8
	dot.rings = 4
	_stolen = MultiMesh.new()
	_stolen.transform_format = MultiMesh.TRANSFORM_3D
	_stolen.mesh = dot
	_stolen.instance_count = FULL
	for i in FULL:   # the first is at the bottom, and is the one left there
		var a := rng.randf() * TAU
		var out := sqrt(rng.randf()) * tall * 0.07
		var at_y := tall * (-0.075 if i == 0 else rng.randf_range(-0.08, 0.075))
		_stolen.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (1.5 if i == 0 else rng.randf_range(0.6, 1.3))),
				Vector3(cos(a) * out, at_y, sin(a) * out) if i > 0 else Vector3(0, at_y, 0)))
	var lights := MultiMeshInstance3D.new()
	lights.multimesh = _stolen
	lights.material_override = lit
	lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamp.add_child(lights)
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.5, 0.36, 0.16)
	brass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for part: Array in [[0.075, 0.03, 0.113], [0.095, 0.018, -0.105]]:   # across, high, how far up
		var mesh := CylinderMesh.new()
		mesh.top_radius = tall * float(part[0])
		mesh.bottom_radius = mesh.top_radius
		mesh.height = tall * float(part[1])
		mesh.radial_segments = 20
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = brass
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position.y = tall * float(part[2])
		_lamp.add_child(mi)


## How many of them are still in it.
func holds(lights: int) -> void:
	_stolen.visible_instance_count = clampi(lights, 0, FULL)


## The old one's jar after `hurt` rounds: each has starred the glass somewhere, and let some of the lights out.
func crack(hurt: int) -> void:
	holds(roundi(FULL * (1.0 - 0.3 * hurt)))
	_halo.scale = Vector3.ONE * (1.0 - 0.18 * hurt)
	if _cracked != null:
		_cracked.queue_free()
		_cracked = null
	if hurt <= 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in hurt:
		var from := Vector2(0.5 - 1.1 * i, tall * (0.02 - 0.03 * (i % 2)))   # round the glass (0 is his front) and up it
		for ray in 7:
			var a := TAU * ray / 7.0 + rng.randf_range(-0.35, 0.35)
			var p := from
			var wide := tall * 0.0022
			for k in 3:   # thinner as it goes, and never straight
				var long := tall * rng.randf_range(0.012, 0.03)
				var q := p + Vector2(cos(a) * long / (tall * 0.0915), sin(a) * long)
				q.y = clampf(q.y, -tall * 0.094, tall * 0.094)
				var side := Vector2(-sin(a) / (tall * 0.0915), cos(a))
				var next := wide * 0.6 if k < 2 else 0.0
				for v: Vector2 in [p + side * wide, q + side * next, p - side * wide, p - side * wide, q + side * next, q - side * next]:
					st.add_vertex(Vector3(sin(v.x) * tall * 0.0915, v.y, cos(v.x) * tall * 0.0915))
				p = q
				wide = next
				a += rng.randf_range(-0.6, 0.6)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(1.0, 0.98, 0.9, 0.85)
	white.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.cull_mode = BaseMaterial3D.CULL_DISABLED
	white.render_priority = 1
	_cracked = MeshInstance3D.new()
	_cracked.mesh = st.commit()
	_cracked.material_override = white
	_cracked.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamp.add_child(_cracked)


static func _bounds(node: Node, to: Transform3D) -> AABB:
	var out := AABB()
	var here := to * (node as Node3D).transform if node is Node3D else to
	if node is MeshInstance3D:
		out = here * (node as MeshInstance3D).get_aabb()
	for child in node.get_children():
		var inner := _bounds(child, here)
		if inner.size != Vector3.ZERO:
			out = inner if out.size == Vector3.ZERO else out.merge(inner)
	return out


## Poses it for `delta` seconds on. `seen`: somebody is holding it still.
func pose(delta: float, seen: bool) -> void:
	_pose_body(delta, seen)
	reach(delta)


## Its arms, after whoever has moved its body or its lamp.
func reach(delta: float) -> void:
	if not visible or (_sees() > MOVES_TO and _armed):
		return
	_armed = true
	var holds := Vector3.INF
	if down <= 0.0:   # the jar hangs from the charm, and is held up in front of it when it hides
		var top := _lamp.position + Vector3(0.0, tall * lerpf(0.33, 0.14, hidden), 0.0)
		holds = (_body.transform.affine_inverse() * top - _foot) / _s
	arms.move(delta, hidden, near, down > 0.0, freed, holds)


## Metres to the camera: big ones count as nearer.
func _sees() -> float:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	return 0.0 if cam == null else cam.global_position.distance_to(global_position) * 2.2 / maxf(tall, 2.2)


func _pose_body(delta: float, seen: bool) -> void:
	_t += delta
	hidden = move_toward(hidden, 1.0 if seen else 0.0, delta * (9.0 if seen else 2.5))
	var h := hidden
	var bob := (1.0 - h) * sin(_t * 4.0 + at.x) * 0.05
	if down > 0.0:   # flat out, lamp guttering
		_body.rotation.x = lerpf(_body.rotation.x, -1.45, minf(1.0, delta * 6.0))
		_body.position.y = 0.18
		_lamp.position = Vector3(0.2, 0.1, 0.14) * tall
		_halo.modulate.a = 0.25 + 0.1 * sin(_t * 9.0)
		return
	_halo.modulate = Color(LAMPLIGHTER if freed else FLAME.lerp(HOT, hot), 0.75)
	if freed:
		_body.rotation.x = 0.0
		_body.position.y = bob
		_lamp.position = Vector3(0.0, tall * lerpf(0.5, 0.78, h), tall * 0.28)
		return
	_body.rotation.x = lerpf(0.28, -0.06, h)
	_body.position.y = bob - h * tall * 0.1
	_lamp.position = Vector3(lerpf(tall * 0.2, 0.0, h), tall * lerpf(0.34, 0.72, h), tall * lerpf(0.36, 0.3, h))
