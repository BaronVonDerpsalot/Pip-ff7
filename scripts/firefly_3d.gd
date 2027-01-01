class_name Firefly3D
extends Node3D
## Firefly in every 3D place (THE-279). In a scene, or a talk she has a line in, she is the small orange beetle with a
## lit belly, in Pip's toon fill and ink line. The rest of the time she is just a bright light at Pip's side. Between the
## two she flares, spins and bursts into sparks (`form`). She has a warm halo, a trail of sparks and a light of her own,
## and turns her face to the camera. Whoever owns her sets `position` and `glow`.

const MODEL := preload("res://assets/creatures/firefly_real/firefly_real_live.glb")
const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const ORANGE := Color(1.0, 0.58, 0.16)
## How tall she is, in metres (Pip is 1.5).
const TALL := 0.8

## Her light, on FireflyFollower's scale: GLOW_DIM nearly out, GLOW_REST as usual, GLOW_FLARE right after a fart.
var glow := FireflyFollower.GLOW_REST
## 0 cold to 1 hot while Pip is hunting for something (TownGuide): her light goes blue to red and beats faster. Under 0: her own orange.
var heat := -1.0
## How much of her own small light she gives off: 0 where something else lights the place for her (FireflyLight).
var lamp := 1.0
var _warmth := 0.0            ## `heat` as shown, which slides where `heat` jumps

## 1 is the beetle, 0 is only her light. `wanted` picks which; set `follow_story` false to choose by `embodied`.
var form := 0.0
var follow_story := true
var embodied := false
## Keeps her body out with nobody talking (she is waiting to be spoken to).
var stay := false
## Seconds the change takes, and how long she stays out after her last line, so a talk in two boxes is one visit.
const CHANGE := 0.55
const LINGER := 0.7

var _flash := 0.0
var _alone := LINGER
var _spark: Sprite3D
var _burst := CPUParticles3D.new()
var _body := Node3D.new()
var _halo: Sprite3D
var _core: Sprite3D
var _light := OmniLight3D.new()
var _sparks := CPUParticles3D.new()
var _fills: Array[ShaderMaterial] = []
var _wings: Array[ShaderMaterial] = []
var _t := 0.0
var _beat := 0.0
var _was := Vector3.INF
var _drift := Vector3.ZERO
var _vel := Vector3.ZERO


func _ready() -> void:
	add_child(_body)
	var model := MODEL.instantiate() as Node3D
	_body.add_child(model)
	var box := AABB()
	var hull := ShaderMaterial.new()
	hull.shader = HULL
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		box = mi.transform * mi.get_aabb() if box.size == Vector3.ZERO else box.merge(mi.transform * mi.get_aabb())
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mi.mesh.get_surface_count():
			var fill := ShaderMaterial.new()
			fill.shader = TOON
			var src := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if src != null and src.albedo_texture != null:
				fill.set_shader_parameter("base_tex", src.albedo_texture)
			else:
				fill.set_shader_parameter("use_texture", false)
			fill.set_shader_parameter("glow_colour", Color(0.95, 0.40, 0.06))
			fill.next_pass = hull
			mi.set_surface_override_material(i, fill)
			_fills.append(fill)
		var skin := mi.mesh.surface_get_material(0) as BaseMaterial3D
		if skin != null:
			# Her wings are the pale parts behind her (her belly and eyes are pale too, but in front).
			_wings.append_array(BuzzWings.give(mi, skin.albedo_texture, is_wing,
					{"root": Vector3(0.07, 0.0, -0.14), "sweep": 0.5, "rate": 9.0}))
	var k := TALL / maxf(box.size.y, 0.01)
	model.scale = Vector3.ONE * k
	model.position = -box.get_center() * k
	hull.set_shader_parameter("thickness", 0.012 / k)
	_halo = _glow_card(3.0)
	_core = _glow_card(1.7)
	_spark = _glow_card(1.05)
	_spark.texture = bright()
	_spark.pixel_size = 1.05 / _spark.texture.get_width()
	_spark.render_priority = 1
	_light.light_color = Color(1.0, 0.70, 0.32)
	_light.omni_range = 7.0
	add_child(_light)
	_build_sparks()


## The pale, veined parts behind her, with their dark rims.
static func is_wing(at: Vector3, colour: Color) -> bool:
	if at.z > -0.04 or absf(at.x) < 0.06 or at.y < -0.16:
		return false
	return (absf(at.x) > 0.22 and at.y < 0.32) or (colour.b > 0.34 and colour.g > 0.5)


## Her light with no body: white hot in the middle, so it reads as a light in full sun too.
static func bright() -> GradientTexture2D:
	var tex := FireflyFollower.glow_texture()
	tex.gradient.colors = PackedColorArray([Color(1.0, 1.0, 0.94), Color(1.0, 0.98, 0.76), Color(1.0, 0.74, 0.25, 0.75), Color(1.0, 0.5, 0.1, 0.0)])
	tex.gradient.offsets = PackedFloat32Array([0.0, 0.3, 0.52, 1.0])
	return tex


func _glow_card(width: float) -> Sprite3D:
	var card := Sprite3D.new()
	card.texture = FireflyFollower.glow_texture()
	card.pixel_size = width / card.texture.get_width()
	card.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	card.shaded = false
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.render_priority = -1  # behind her body, so the glow never washes her out
	card.position.z = -0.12
	add_child(card)
	return card


## Sparks that stay where she dropped them, so a flight leaves a trail.
func _build_sparks() -> void:
	_sparks.amount = 26
	_sparks.lifetime = 1.3
	_sparks.local_coords = false
	_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_sparks.emission_sphere_radius = 0.2
	_sparks.direction = Vector3.DOWN
	_sparks.spread = 50.0
	_sparks.initial_velocity_min = 0.1
	_sparks.initial_velocity_max = 0.45
	_sparks.gravity = Vector3(0.0, -0.35, 0.0)
	_sparks.scale_amount_min = 0.5
	_sparks.scale_amount_max = 1.2
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.72, 0.28, 0.95))
	fade.set_color(1, Color(1.0, 0.45, 0.10, 0.0))
	_sparks.color_ramp = fade
	var dot := QuadMesh.new()
	dot.size = Vector2(0.13, 0.13)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = FireflyFollower.glow_texture()
	dot.material = mat
	_sparks.mesh = dot
	_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sparks)
	_burst.mesh = dot
	_burst.color_ramp = fade
	_burst.amount = 34
	_burst.lifetime = 0.8
	_burst.one_shot = true
	_burst.explosiveness = 0.95
	_burst.emitting = false
	_burst.local_coords = false
	_burst.spread = 180.0
	_burst.initial_velocity_min = 1.2
	_burst.initial_velocity_max = 2.6
	_burst.damping_min = 2.0
	_burst.damping_max = 3.0
	_burst.gravity = Vector3(0.0, -0.8, 0.0)
	_burst.scale_amount_min = 0.7
	_burst.scale_amount_max = 1.7
	_burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_burst)


## Whether the story has her on stage: a painted or marsh cutscene, or a talk she has a line in.
static func on_stage(tree: SceneTree) -> bool:
	if Cutscene.running or tree.get_first_node_in_group(&"firefly_speaks") != null:
		return true
	for box in tree.get_nodes_in_group(&"dialogue_box"):
		if not box.is_queued_for_deletion() and (box as DialogueBox).has_speaker(FireflyFollower.NAME):
			return true
	return false


## Shows her as she should be right now, with no change to watch (a place has just opened).
func settle() -> void:
	if follow_story:
		embodied = stay or on_stage(get_tree())
		_alone = 0.0 if embodied else LINGER
	form = 1.0 if embodied else 0.0
	_flash = 0.0


var watches := Vector3.INF       ## what a scene has her look at. INF: whoever is watching

## Flies her towards `target` (in the world) without a jerk: she speeds up and slows down as something with weight does,
## however unevenly the target moves. `quick` is how closely she keeps to it.
func fly_to(target: Vector3, delta: float, quick := 6.0) -> void:
	var off := global_position - target
	var push := (_vel + off * quick) * delta
	var k := exp(-quick * delta)
	_vel = (_vel - push * quick) * k
	global_position = target + (off + push) * k


## Puts her straight there: a cut, or a place that has just opened.
func jump_to(target: Vector3) -> void:
	global_position = target
	_vel = Vector3.ZERO
	_was = Vector3.INF
	_drift = Vector3.ZERO


func _change(delta: float) -> void:
	if follow_story:
		_alone = 0.0 if stay or on_stage(get_tree()) else _alone + delta
		var out := _alone < LINGER
		if out != embodied:
			embodied = out
			_flash = 1.0
			_burst.restart()
	form = move_toward(form, 1.0 if embodied else 0.0, delta / CHANGE)
	_flash = move_toward(_flash, 0.0, delta / (CHANGE * 1.3))


## Blue while she is cold, gold when she is warm, red when she is all but on it. It holds at each end, so that a middle mix of blue and gold
## isn't mistaken for her own orange.
func _by_warmth(cold: Color, warm: Color, hot: Color) -> Color:
	if _warmth < 0.55:
		return cold.lerp(warm, smoothstep(0.22, 0.55, _warmth))
	return warm.lerp(hot, smoothstep(0.55, 0.85, _warmth))


func _process(delta: float) -> void:
	_t += delta
	_change(delta)
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var to := cam.global_position - global_position
		var way := watches - global_position if watches != Vector3.INF else to
		_body.rotation.y = atan2(way.x, way.z) + (0.35 if watches == Vector3.INF else 0.0) + sin(_t * 0.9) * 0.18
		var back := Vector3(to.x, 0.0, to.z).normalized() * -0.12
		_halo.position = back
		_spark.position = -back
		_core.position = back
	# She banks into the way she is flying, slowly: her wings do the hurrying (BuzzWings), her body hangs from them.
	if _was != Vector3.INF and delta > 0.0:
		_drift = _drift.lerp((global_position - _was) / delta, 1.0 - exp(-delta * 3.0))
	_was = global_position
	var side := cam.global_basis.x if cam != null else Vector3.RIGHT
	_body.rotation.z = -clampf(_drift.dot(side) * 0.10, -0.38, 0.38) + sin(_t * 1.7) * 0.05
	_body.position.y = sin(_t * 2.4) * 0.03
	# Out of the light: she grows a little past her size and settles, with one turn on the way.
	_body.visible = form > 0.02
	_body.scale = Vector3.ONE * maxf(form + sin(form * PI) * 0.35, 0.02)
	_body.rotation.y += (1.0 - smoothstep(0.0, 1.0, form)) * TAU
	var lit := clampf(glow / FireflyFollower.GLOW_REST, 0.0, 1.0)
	var flare := clampf((glow - FireflyFollower.GLOW_REST) / (FireflyFollower.GLOW_FLARE - FireflyFollower.GLOW_REST), 0.0, 1.0)
	var pulse := 1.0 + sin(_t * 3.4) * 0.06
	var tint := ORANGE
	var core := Color(1.0, 0.66, 0.20)
	var swell := 1.0
	if heat >= 0.0:
		_warmth = move_toward(_warmth, heat, delta * 1.5)
		tint = _by_warmth(Color(0.15, 0.45, 1.0), Color(1.0, 0.85, 0.15), Color(1.0, 0.08, 0.02))
		core = _by_warmth(Color(0.55, 0.78, 1.0), Color(1.0, 0.95, 0.55), Color(1.0, 0.80, 0.65))
		_beat += delta * lerpf(1.5, 22.0, _warmth * _warmth)
		pulse = 1.0 + sin(_beat) * lerpf(0.05, 0.42, _warmth)
		swell = lerpf(0.55, 2.1, _warmth * _warmth)
	else:
		_warmth = 0.0
	_light.light_color = tint.lerp(Color(1.0, 0.70, 0.32), 0.15) if heat >= 0.0 else Color(1.0, 0.70, 0.32)
	_light.omni_range = 7.0 * lerpf(1.0, swell, 0.7)
	_halo.modulate = Color(tint, 0.95 * lit * lerpf(0.3, 1.0, lamp))
	_halo.scale = Vector3.ONE * (lerpf(0.4, 1.0, lit) + flare * 0.9 + _flash * 0.9) * lerpf(0.7, 1.0, form) * pulse * swell
	_core.modulate = Color(core, lit)
	_core.scale = Vector3.ONE * (lerpf(0.5, 1.0, lit) + flare * 0.5 + _flash * 0.8) * lerpf(0.75, 1.0, form) * pulse * lerpf(1.0, swell, 0.5)
	_spark.visible = form < 0.98
	_spark.modulate = Color.WHITE if heat < 0.0 else tint.lerp(Color.WHITE, 0.3)
	_spark.scale = Vector3.ONE * (lerpf(0.55, 1.0, lit) + flare * 0.4 + _flash * 1.4) * (1.0 - form) * (1.0 + sin(_t * 9.0) * 0.08)
	_light.light_energy = glow * (1.5 + _flash * 2.0) * swell * lamp
	_light.visible = lamp > 0.01
	_sparks.emitting = lit > 0.5
	# Nearly out, her colours go down with her light.
	var tone := Color(0.50, 0.46, 0.50).lerp(Color(1.45, 1.15, 0.95), lit)
	for wing in _wings:
		wing.set_shader_parameter("tint", Color(tone.r, tone.g, tone.b).lerp(Color(1.0, 0.93, 0.78), 0.4))
	for fill in _fills:
		fill.set_shader_parameter("base_colour", tone)
		fill.set_shader_parameter("glow", 0.42 * lit + 0.2 * flare)
