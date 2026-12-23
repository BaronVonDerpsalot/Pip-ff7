class_name WinFlourish
extends CanvasLayer
## What a won minigame gets: paper thrown up from both bottom corners, and Pip playing himself a fanfare on the only
## instrument he has with him. `WinFlourish.throw(self)` from a game's own `_win`; it clears itself away.
## Games whose music is still going pass false and get the paper alone.

## The fanfare: semitones over Pip's own note, and the beat each comes on.
const TUNE := [[0, 0.0], [4, 1.0], [7, 2.0], [12, 3.0], [7, 4.5], [12, 5.5]]
const BEAT := 0.15
const COLOURS: Array[Color] = [Color(1.0, 0.8, 0.35), Color(1.0, 0.45, 0.4), Color(0.5, 0.8, 1.0), Color(0.65, 0.9, 0.45), Color(1.0, 0.65, 0.85), Color(1.0, 0.98, 0.9)]
const LASTS := 5.0


static func throw(game: Node, fanfare := true) -> WinFlourish:
	var f := WinFlourish.new()
	f.layer = 40
	game.add_child(f)
	for side: float in [0.0, 1.0]:
		f._paper(side)
	if fanfare:
		f._fanfare()
	f.create_tween().tween_callback(f.queue_free).set_delay(LASTS)
	return f


func _paper(side: float) -> void:
	var size := get_viewport().get_visible_rect().size
	var bits := CPUParticles2D.new()
	bits.position = Vector2(size.x * side, size.y * 0.98)
	bits.amount = 80
	bits.lifetime = LASTS - 0.6
	bits.one_shot = true
	bits.explosiveness = 0.92
	bits.direction = Vector2(0.55 - 1.1 * side, -1.0)
	bits.spread = 24.0
	bits.initial_velocity_min = size.y * 0.7
	bits.initial_velocity_max = size.y * 1.75
	bits.gravity = Vector2(0, size.y * 0.62)
	bits.damping_min = size.y * 0.35
	bits.damping_max = size.y * 0.5
	bits.angle_max = 360.0
	bits.angular_velocity_min = -420.0
	bits.angular_velocity_max = 420.0
	bits.scale_amount_min = 1.0
	bits.scale_amount_max = 2.2
	var scrap := Image.create_empty(16, 10, false, Image.FORMAT_RGBA8)
	scrap.fill(Color.WHITE)
	bits.texture = ImageTexture.create_from_image(scrap)
	var mix := Gradient.new()
	mix.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	mix.colors = PackedColorArray(COLOURS)
	var steps := PackedFloat32Array()
	for i in COLOURS.size():
		steps.append(float(i) / COLOURS.size())
	mix.offsets = steps
	bits.color_initial_ramp = mix
	add_child(bits)
	bits.emitting = true


func _fanfare() -> void:
	var note := PipSounds.tuned_fart()
	if note[0] == null:
		return
	for step: Array in TUNE:
		var p := AudioStreamPlayer.new()
		p.stream = note[0]
		p.pitch_scale = float(note[1]) * pow(2.0, float(step[0]) / 12.0)
		p.volume_db = -3.0
		p.bus = GameSettings.bus("Effects")
		add_child(p)
		create_tween().tween_callback(p.play).set_delay(0.25 + float(step[1]) * BEAT)
