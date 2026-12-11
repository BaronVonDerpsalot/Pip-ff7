class_name PipJuice
extends Node
## Makes Pip's walk and run feel alive (the Juicy walk and run setting, GameSettings.juicy_moves):
## - anticipation: a quick squash before he sets off, and a bigger one as he pushes off into a run;
## - squash and stretch with each stride, more on a run than a walk, landing with his feet when his live 3D loop plays;
## - dust: a puff as he sets off, a little at each running footfall, and a skid when he stops or turns hard
##   on a run, coloured from the painting under his feet so it reads as that ground's dirt;
## - a light buzz of the pad on push-off, footfalls and skids (Feel's rumble profiles).
## Pip owns one and calls `step` every physics frame. Everything here is on his sprite's scale and in puffs
## parented to him, so his hide-Pip shapes cover them as they cover him. Off, he plays exactly as before.

## Steps per second at full walk and on a run (squash beats and footfall dust follow these).
@export var walk_steps := 2.2
@export var run_steps := 3.4
## How much each stride squashes him (a fraction of his height).
@export var walk_bob := 0.018
@export var run_bob := 0.05
## Below this dot product between his old and new heading on a run, it's a hard turn: he skids.
@export var skid_turn := 0.1

var pip: Pip
var _pulse := Vector2.ONE
var _pulse_tween: Tween
var _was := "idle"
var _phase := 0.0
## His live loop's stride last frame (Pip.stride), or -1 when he wasn't on one.
var _stride := -1.0
var _last_heading := Vector2(0, 1)
var _active := false
var _painting: Image
var _painting_from: Sprite2D
var _turn_wait := 0.0
var _shaping := false


## Called by Pip every physics frame with his gait ("idle", "creep", "walk", "run") and heading.
func step(gait: String, heading: Vector2, busy: bool, delta: float) -> void:
	if not GameSettings.juicy_moves or busy:
		if _active:
			_stop()
		_was = "idle" if busy else gait
		_last_heading = heading
		return
	_active = true
	_turn_wait = maxf(_turn_wait - delta, 0.0)
	if gait != _was:
		_changed(_was, gait, heading)
		_was = gait
		_stride = -1.0  # a new loop starts from its own beginning: not a footfall
	elif gait == "run" and heading.dot(_last_heading) < skid_turn and _turn_wait <= 0.0:
		# A hard turn on a run: dig in.
		_turn_wait = 0.25
		_kick(Vector2(1.1, 0.9), 0.05, 0.18)
		_dust(_last_heading, 7, 1.1)
		Feel.rumble(&"skid", 0.6)
	_last_heading = heading

	var bob := 0.0
	if gait == "walk" or gait == "run" or gait == "creep":
		var amount := run_bob if gait == "run" else walk_bob * (0.5 if gait == "creep" else 1.0)
		var landed := false
		var stride := pip.stride()
		if stride >= 0.0:
			# His own loop (live 3D) says where his feet are: a foot lands on each whole step. Squash as it lands,
			# stretch between, and kick up the footfall dust right then.
			landed = _stride >= 0.0 and floorf(stride) != floorf(_stride)
			_stride = stride
			bob = amount * -cos(stride * TAU)
		else:
			_stride = -1.0
			var rate := run_steps if gait == "run" else walk_steps * pip.sprite.speed_scale
			var before := _phase
			_phase += rate * delta
			# One squash per step: down as a foot lands, up between.
			bob = amount * sin(_phase * TAU)
			landed = floori(_phase) != floori(before)
		if gait == "run" and landed:
			_dust(heading, 3, 0.6)
			Feel.rumble(&"footstep")
	else:
		_phase = 0.0
		_stride = -1.0
	# Only while there's something to show, so other scripts' tweens of his scale (the combat spike's bonk)
	# aren't overwritten while he stands still.
	var shape := _pulse * Vector2(1.0 - bob * 0.6, 1.0 + bob)
	if shape != Vector2.ONE or _shaping:
		pip.sprite.scale = shape
	_shaping = shape != Vector2.ONE


func _changed(from: String, to: String, heading: Vector2) -> void:
	match to:
		"run":
			# Push off: crouch, spring up, kick up dirt.
			_kick(Vector2(1.16, 0.84), 0.07, 0.22)
			_dust(heading, 10, 1.2)
			Feel.rumble(&"run_start")
		"walk":
			if from == "idle":
				_kick(Vector2(1.08, 0.92), 0.06, 0.16)
				_dust(heading, 4, 0.7)
		"creep":
			if from == "idle":
				_kick(Vector2(1.05, 0.95), 0.08, 0.2)
		"idle":
			if from == "run":
				# Skid to a stop: lean into it, dust spraying ahead of his feet.
				_kick(Vector2(1.14, 0.86), 0.05, 0.3)
				_dust(-_last_heading, 9, 1.1)
				Feel.rumble(&"skid")
			elif from == "walk":
				_kick(Vector2(1.04, 0.96), 0.05, 0.18)


## A squash to `squash` in `down` seconds, then a little overshoot back to normal over `back` seconds.
func _kick(squash: Vector2, down: float, back: float) -> void:
	if _pulse_tween:
		_pulse_tween.kill()
	var stretch := Vector2(2.0 - squash.x, 2.0 - squash.y).lerp(Vector2.ONE, 0.6)
	_pulse_tween = create_tween()
	_pulse_tween.tween_property(self, "_pulse", squash, down).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_pulse_tween.tween_property(self, "_pulse", stretch, back * 0.4).set_trans(Tween.TRANS_QUAD)
	_pulse_tween.tween_property(self, "_pulse", Vector2.ONE, back * 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _stop() -> void:
	_active = false
	if _pulse_tween:
		_pulse_tween.kill()
	_pulse = Vector2.ONE
	_phase = 0.0
	_stride = -1.0
	if not pip.farting:
		pip.sprite.scale = Vector2.ONE


## A puff of dirt at his feet, thrown back against `heading`. `amount` puffs, `size` times the usual.
func _dust(heading: Vector2, amount: int, size: float) -> void:
	var dust := CPUParticles2D.new()
	dust.one_shot = true
	dust.emitting = false
	dust.local_coords = false
	dust.amount = amount
	dust.lifetime = 0.7
	dust.explosiveness = 0.95
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(22, 4)
	var back := Vector2(-heading.x, -heading.y * 0.4 - 0.6).normalized()
	dust.direction = back
	dust.spread = 40.0
	dust.initial_velocity_min = 40.0 * size
	dust.initial_velocity_max = 110.0 * size
	dust.gravity = Vector2(0, 60)
	dust.damping_min = 80.0
	dust.damping_max = 120.0
	dust.scale_amount_min = 0.8 * size
	dust.scale_amount_max = 1.6 * size
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.6))
	grow.add_point(Vector2(1.0, 1.0))
	dust.scale_amount_curve = grow
	var blob := Gradient.new()
	blob.set_color(0, Color.WHITE)
	blob.set_color(1, Color(1, 1, 1, 0))
	var soft := GradientTexture2D.new()
	soft.gradient = blob
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 48
	soft.height = 48
	dust.texture = soft
	var dirt := _ground_colour()
	var fade := Gradient.new()
	fade.set_color(0, Color(dirt, 0.7))
	fade.set_color(1, Color(dirt, 0.0))
	dust.color_ramp = fade
	# Just behind his feet, in his own space, so it scales with him.
	dust.position = Vector2(-heading.x * 18.0, -4.0)
	pip.add_child(dust)
	# Walking away from us, the dust is nearer the camera than he is: draw it over him. Otherwise under.
	if heading.y > -0.2:
		pip.move_child(dust, pip.sprite.get_index())
	dust.emitting = true
	dust.finished.connect(dust.queue_free)


## The painting's colour under his feet, greyed and lightened well past it, like dry dirt kicked into the air
## (dust the ground's own colour vanishes against it).
func _ground_colour() -> Color:
	var fallback := Color(0.72, 0.64, 0.52)
	var bg := pip.screen.get_node_or_null("Background") as Sprite2D if pip.screen else null
	if bg == null or bg.texture == null:
		return fallback
	if _painting_from != bg:
		_painting_from = bg
		_painting = bg.texture.get_image()
		if _painting and _painting.is_compressed():
			_painting.decompress()
	if _painting == null:
		return fallback
	var at := bg.to_local(pip.global_position + Vector2(0, -6))
	if bg.centered:
		at += bg.texture.get_size() * 0.5
	var px := Vector2i(clampi(int(at.x), 0, _painting.get_width() - 1), clampi(int(at.y), 0, _painting.get_height() - 1))
	var c := _painting.get_pixelv(px)
	var grey := c.get_luminance()
	return c.lerp(Color(grey, grey, grey), 0.3).lerp(Color(0.97, 0.93, 0.86), 0.6)
