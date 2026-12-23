class_name MenuPip
extends TextureRect
## Pip himself in the pause menu, live: he stands and breathes, looks about, and farts when you press fart, which rocks the
## window he is in. Firefly hovers at his shoulder once she has joined. Both are in a small 3D world of their own, so it
## looks the same over a painted screen, the marsh and the village. Freed with the page it is on.

## Where Firefly hovers, in the picture's own metres: at his side, clear of the gauges above.
const SHOULDER := Vector3(-0.6, 0.86, 0.0)
const PICTURE := Vector2i(1040, 760)

var _view: SubViewport
var _pip: Node3D
var _anim: AnimationPlayer
var _face: PipFace
var _firefly: Firefly3D
var _t := 0.0
var _farting := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(PICTURE)
	size = Vector2(PICTURE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_view = SubViewport.new()
	_view.size = PICTURE
	_view.transparent_bg = true
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	add_child(_view)
	texture = _view.get_texture()
	var cam := Camera3D.new()
	cam.fov = 26.0
	_view.add_child(cam)
	cam.look_at_from_position(Vector3(-0.52, 1.05, 4.0), Vector3(-0.52, 0.82, 0.0))
	_pip = StageGame3D.PIP.instantiate() as Node3D
	_pip.scale = Vector3.ONE * StageGame3D.PIP_SCALE
	_pip.rotation.y = -0.3
	StageGame3D._dress_pip(_pip)
	_view.add_child(_pip)
	_anim = _pip.get_node("AnimationPlayer") as AnimationPlayer
	_face = PipFace.wake(_pip)
	if _face != null:
		_face.flash(&"happy", 1.4)
	_stand()
	if GameState.get_flag(FireflyFollower.FLAG):
		_firefly = Firefly3D.new()
		_firefly.follow_story = false
		_firefly.embodied = true
		_firefly.form = 1.0
		_firefly.scale = Vector3.ONE * 0.5
		_firefly.position = SHOULDER
		_view.add_child(_firefly)


func _stand() -> void:
	_anim.get_animation("pip_idle").loop_mode = Animation.LOOP_LINEAR
	_anim.play("pip_idle", 0.15)
	_anim.speed_scale = PipLoops.beat("pip_idle")


## He lets one go. `shaken` is what it rocks.
func fart(shaken: Control) -> void:
	_farting = _anim.get_animation("pip_fart").length
	_anim.stop()
	_anim.speed_scale = 1.0
	_anim.play("pip_fart")
	if _face != null:
		_face.flash(&"happy", 1.6)
	if _firefly != null:
		_firefly.glow = FireflyFollower.GLOW_FLARE
	_puff()
	var p := AudioStreamPlayer.new()
	p.stream = PipSounds.fart_stream()
	p.pitch_scale = randf_range(0.85, 1.15)
	p.bus = GameSettings.bus("Effects")
	add_child(p)
	p.play()
	Feel.rumble(&"tick")
	if GameSettings.shake_strength() <= 0.0:
		return
	var rock := shaken.create_tween()
	for turn: float in [0.006, -0.005, 0.003, 0.0]:
		rock.tween_property(shaken, "rotation", turn, 0.07).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	_t += delta
	if _farting > 0.0:
		_farting -= delta
		if _farting <= 0.0:
			_stand()
	if _firefly != null:
		_firefly.glow = move_toward(_firefly.glow, FireflyFollower.GLOW_REST, delta * 0.6)
		_firefly.position = SHOULDER + Vector3(sin(_t * 1.7), sin(_t * 2.6), 0.0) * 0.05


func _puff() -> void:
	var fade := Gradient.new()
	fade.set_color(0, Color(0.72, 0.8, 0.42, 0.7))
	fade.set_color(1, Color(0.62, 0.66, 0.42, 0.0))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	var ball := SphereMesh.new()
	ball.radius = 0.1
	ball.height = 0.2
	ball.material = mat
	var puff := CPUParticles3D.new()
	puff.mesh = ball
	puff.color_ramp = fade
	puff.one_shot = true
	puff.amount = 26
	puff.lifetime = 1.2
	puff.explosiveness = 0.85
	puff.scale_amount_min = 0.6
	puff.scale_amount_max = 1.6
	puff.direction = Vector3(1.0, 0.25, -0.3)
	puff.spread = 35.0
	puff.initial_velocity_min = 0.4
	puff.initial_velocity_max = 1.2
	puff.gravity = Vector3(0.0, 0.25, 0.0)
	puff.damping_min = 0.5
	puff.damping_max = 1.0
	puff.position = Vector3(0.12, 0.38, -0.25)
	_view.add_child(puff)
	puff.emitting = true
	puff.finished.connect(puff.queue_free)
