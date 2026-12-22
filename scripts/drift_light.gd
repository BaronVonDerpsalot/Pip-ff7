class_name DriftLight
extends Node3D
## The one small light that leads Pip to the bluebells (THE-245). It never hangs still: it loops lazily about its spot and
## leaves a few motes behind. NpcTurns flies it on ahead along the streets (`here:` and `runs_to:` in lines/story_3d.txt),
## waiting when Pip falls behind, so there is only ever one. This node is its place on the ground; the light is above it.

const HEIGHT := 1.5
const COLOUR := Color(1.0, 0.98, 0.90)
const HALO := Color(0.30, 0.34, 1.0)   ## the bluebells' own blue, so nobody takes it for Firefly

var _light: Node3D
var _t := randf() * TAU


func _ready() -> void:
	set_meta(&"flies", true)   # no shadow, and nothing on the ground is in its way (NpcTurns)
	_light = get_node_or_null("Light")
	if _light != null:
		return   # a copy made for the flight: its parts came with it
	_light = Node3D.new()
	_light.name = "Light"
	_light.position.y = HEIGHT
	add_child(_light)
	# by day an added light vanishes against pale streets: its blue halo is laid over them instead
	_light.add_child(glow(3.4, HALO, false))
	_light.add_child(glow(1.3, COLOUR, false, 1))
	_light.add_child(glow(1.7, Color(COLOUR, 0.7), true, 2))
	var motes := CPUParticles3D.new()
	motes.amount = 26
	motes.lifetime = 1.7
	motes.local_coords = false
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = 0.12
	motes.direction = Vector3.UP
	motes.spread = 180.0
	motes.gravity = Vector3(0.0, -0.25, 0.0)
	motes.initial_velocity_min = 0.05
	motes.initial_velocity_max = 0.3
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	motes.scale_amount_curve = shrink
	var mote := glow(0.3, HALO.lightened(0.35), false)
	motes.mesh = mote.mesh
	motes.material_override = mote.material_override
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mote.free()
	_light.add_child(motes)


## A soft round light that always faces the camera.
static func glow(size: float, colour: Color, add := true, on_top := 0) -> MeshInstance3D:
	var tex := GradientTexture2D.new()
	tex.gradient = Gradient.new()
	tex.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0)])
	tex.gradient.offsets = PackedFloat32Array([0.0, 0.2, 0.5, 1.0])
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.albedo_color = colour
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	mat.render_priority = on_top
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _process(delta: float) -> void:
	_t += delta
	_light.position = Vector3(sin(_t * 0.9) * 0.9, HEIGHT + sin(_t * 1.7) * 0.28 + sin(_t * 0.6) * 0.15, sin(_t * 1.8) * 0.45)
	_light.scale = Vector3.ONE * (1.0 + 0.12 * sin(_t * 2.3))
