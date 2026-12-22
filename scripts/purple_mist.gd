class_name PurpleMist
extends Node3D
## The murk's purple mist round a swirl-eyed visitor (the user, 22 Dec): soft puffs that hang about their knees and trail behind
## when they walk. `burst` blows it off them when Pip's fart wakes them. Made by VisitorGroups and Cinema3D's march.

const COLOURS := [Color(0.5, 0.24, 0.72), Color(0.66, 0.34, 0.82), Color(0.36, 0.2, 0.62)]

static var _puff: GradientTexture2D

var _haze: CPUParticles3D


## `spread` is how far out it hangs (metres), `amount` how many puffs, `alpha` how thick.
static func make(spread := 1.3, amount := 12, alpha := 0.3) -> PurpleMist:
	var m := PurpleMist.new()
	m._haze = _particles(amount, alpha)
	var p := m._haze
	p.lifetime = 4.5
	p.preprocess = 4.5
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(spread, 0.15, spread)
	p.position.y = 0.55
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.22
	p.scale_amount_min = 1.2
	p.scale_amount_max = 2.3
	m.add_child(p)
	return m


## Blown away: it goes out in a ring and up, and the node frees itself.
func burst() -> void:
	_haze.emitting = false
	var p := _particles(22, 0.5)
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 1.8
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.7
	p.position.y = 0.7
	p.direction = Vector3.UP
	p.spread = 85.0
	p.initial_velocity_min = 2.2
	p.initial_velocity_max = 4.2
	p.damping_min = 1.6
	p.damping_max = 2.4
	p.gravity = Vector3(0, 0.7, 0)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.2
	add_child(p)
	p.emitting = true
	var tw := create_tween()
	tw.tween_interval(5.0)
	tw.tween_callback(queue_free)


## Stops, thins out and goes.
func fade() -> void:
	_haze.emitting = false
	var tw := create_tween()
	tw.tween_interval(4.6)
	tw.tween_callback(queue_free)


static func _particles(amount: int, alpha: float) -> CPUParticles3D:
	if _puff == null:
		_puff = GradientTexture2D.new()
		_puff.width = 64
		_puff.height = 64
		_puff.fill = GradientTexture2D.FILL_RADIAL
		_puff.fill_from = Vector2(0.5, 0.5)
		_puff.fill_to = Vector2(1.0, 0.5)
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
		_puff.gradient = g
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _puff
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	var q := QuadMesh.new()
	q.material = mat
	var p := CPUParticles3D.new()
	p.amount = amount
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.gravity = Vector3.ZERO
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -14.0
	p.angular_velocity_max = 14.0
	var pick := Gradient.new()
	pick.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_LINEAR
	pick.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	pick.colors = PackedColorArray(COLOURS)
	p.color_initial_ramp = pick
	var life := Gradient.new()
	life.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	life.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, alpha), Color(1, 1, 1, alpha), Color(1, 1, 1, 0)])
	p.color_ramp = life
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.55))
	grow.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = grow
	return p
