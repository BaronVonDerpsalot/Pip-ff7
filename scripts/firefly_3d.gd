class_name Firefly3D
extends Node3D
## Firefly as a real body in the 3D places of the Prologue (THE-279): the small orange beetle with a lit belly, in
## Pip's toon fill and ink line, with a warm halo, a trail of sparks and a light of her own. She turns her face to the
## camera, so she can always be told from the marsh's ordinary fireflies. Whoever owns her sets `position` and `glow`.

const MODEL := preload("res://assets/creatures/firefly_real/firefly_real_live.glb")
const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const ORANGE := Color(1.0, 0.58, 0.16)
## How tall she is, in metres (Pip is 1.5).
const TALL := 0.8

## Her light, on FireflyFollower's scale: GLOW_DIM nearly out, GLOW_REST as usual, GLOW_FLARE right after a fart.
var glow := FireflyFollower.GLOW_REST

var _body := Node3D.new()
var _halo: Sprite3D
var _core: Sprite3D
var _light := OmniLight3D.new()
var _sparks := CPUParticles3D.new()
var _fills: Array[ShaderMaterial] = []
var _t := 0.0
var _was := Vector3.INF
var _lean := 0.0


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
	var k := TALL / maxf(box.size.y, 0.01)
	model.scale = Vector3.ONE * k
	model.position = -box.get_center() * k
	hull.set_shader_parameter("thickness", 0.012 / k)
	_halo = _glow_card(3.0)
	_core = _glow_card(1.7)
	_light.light_color = Color(1.0, 0.70, 0.32)
	_light.omni_range = 7.0
	add_child(_light)
	_build_sparks()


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


func _process(delta: float) -> void:
	_t += delta
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var to := cam.global_position - global_position
		_body.rotation.y = atan2(to.x, to.z) + 0.35 + sin(_t * 0.9) * 0.18
		var back := Vector3(to.x, 0.0, to.z).normalized() * -0.12
		_halo.position = back
		_core.position = back
	# She banks into the way she is flying, and never hangs quite still.
	if _was != Vector3.INF and delta > 0.0:
		_lean = lerpf(_lean, clampf((global_position.x - _was.x) / delta * 0.12, -0.45, 0.45), minf(1.0, delta * 6.0))
	_was = global_position
	_body.rotation.z = -_lean + sin(_t * 31.0) * 0.035
	_body.position.y = sin(_t * 26.0) * 0.012
	var lit := clampf(glow / FireflyFollower.GLOW_REST, 0.0, 1.0)
	var flare := clampf((glow - FireflyFollower.GLOW_REST) / (FireflyFollower.GLOW_FLARE - FireflyFollower.GLOW_REST), 0.0, 1.0)
	var pulse := 1.0 + sin(_t * 3.4) * 0.06
	_halo.modulate = Color(ORANGE, 0.95 * lit)
	_halo.scale = Vector3.ONE * (lerpf(0.4, 1.0, lit) + flare * 0.9) * pulse
	_core.modulate = Color(1.0, 0.66, 0.20, lit)
	_core.scale = Vector3.ONE * (lerpf(0.5, 1.0, lit) + flare * 0.5) * pulse
	_light.light_energy = glow * 1.5
	_sparks.emitting = lit > 0.5
	# Nearly out, her colours go down with her light.
	var tone := Color(0.50, 0.46, 0.50).lerp(Color(1.45, 1.15, 0.95), lit)
	for fill in _fills:
		fill.set_shader_parameter("base_colour", tone)
		fill.set_shader_parameter("glow", 0.42 * lit + 0.2 * flare)
