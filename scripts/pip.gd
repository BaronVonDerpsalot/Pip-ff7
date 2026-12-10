class_name Pip
extends Node2D
## Pip on a painted screen. His position is where his feet touch the ground.
## Size comes from the screen's depth numbers; movement stays inside its walk area.

## Pip's height in a sprite frame, in pixels (frames are 320x320; feet on pixel row 276,
## so the Sprite's offset of -117 puts this node's origin at y=277, just under them).
const FRAME_HEIGHT := 245.0
## Directions with rendered sheets. The left-hand ones are these, mirrored.
const SECTORS := ["right", "downright", "down", "downright", "right", "upright", "up", "upright"]

## Walking speed, in Pip-heights per second, so he covers ground at the same pace near and far.
@export var speed := 1.5
## Running speed (toggled with run_toggle: L3 or Shift). Running stops when Pip stands still.
@export var run_speed := 3.0
## Top creeping speed (a gentle push of the stick, or holding creep: C).
@export var creep_speed := 0.6
## A push on the stick below this creeps; above it walks.
@export var creep_below := 0.5
## Up and down the screen is foreshortened, so vertical movement is slowed by this much.
@export var vertical_factor := 0.6
## How far Pip takes on the screen's light where he stands (0 = never, 1 = fully).
@export_range(0.0, 1.0) var light_strength := 0.5
## How much that light changes from his feet to his head (0 = one tint for all of him).
@export_range(0.0, 1.0) var light_spread := 0.35
## How long a fart holds him still, in seconds, when pip_live.glb has no pip_fart action to time it by.
@export var fart_time := 1.1
## How far into pip_fart the fart comes out, in seconds: its frame 8 at 24 fps (RELEASE in tools/pip_fart_gen.py).
## The cloud, the sound and the villagers' cue wait for it; the squash stand-in releases at once.
@export var fart_release_at := 8.0 / 24.0
## Where the fart's puff comes from, above his feet, in Pip-heights (his hips).
@export var fart_puff_at := Vector2(0.0, -0.35)

## Escalating idles (live 3D Pip only): left alone this long, in seconds, he sits, then lies back, then sinks into
## the marsh (not where the screen's ground is hard). Any move, fart or talk gets him straight back up. 0 skips a stage.
## Sinking is off (0) by default: Mike found it creepy (9 Dec), so he stops at lying down.
@export var sit_after := 8.0
@export var lie_after := 16.0
@export var sink_after := 0.0
## Asleep instead (Later: Look and polish, a trial): left alone this long, once he's lying down, his eyes close
## and he snores, a Z floating off his head with each snore. Off (0) by default; F2 turns it on at
## SNORE_TRIAL seconds and off again.
@export var snore_after := 0.0
## How Pip is drawn: 1 = live 3D with the outline (the look, DECISIONS 2026-11-30); 0 = his old rendered
## sprites; 2 = live 3D with edge lines; 3 = both lines. debug_live3d (F3, or the pad's Back button) steps through them.
@export_range(0, 3) var live_3d := 1:
	set(value):
		live_3d = value
		if is_node_ready():
			_apply_live_3d()

## The light map: the painting shrunk to this size (a wider painting gets more columns, so each one still
## covers 60 screen pixels), then blurred this many times.
const LIGHT_MAP_SIZE := Vector2i(32, 18)
const LIGHT_MAP_BLURS := 3
## Light-map pixels are kept within this range of the screen's average brightness, so
## a bright sky or black shadow never washes Pip out.
const LIGHT_MAP_MIN := 0.45
const LIGHT_MAP_MAX := 1.6

## How fast a stand-in walk loop plays for a gait that has no sheets of its own yet.
const PLACEHOLDER_ANIM_SPEED := {"run": 1.8, "creep": 0.55}
## Colour Pip flashes when he changes gait while it's played by a stand-in walk loop.
const PLACEHOLDER_FLASH := {"walk": Color(1.6, 1.6, 1.6), "run": Color(1.8, 1.25, 0.6), "creep": Color(0.6, 0.9, 1.7)}

## Pip farted: from fart (pad X, key Q). Villagers in range listen for it (Villager). At is his feet, in screen space.
signal farted(at: Vector2)

const FART_SOUND := "res://assets/pip/fart.wav"
## One snore, as long as PipLive3D.SNORE_PERIOD (tools/snore_placeholder.py), and how loud it plays.
const SNORE_SOUND := "res://assets/pip/snore.wav"
const SNORE_VOLUME_DB := -6.0
## snore_after when F2 turns the snoring trial on: a few seconds after he's lain down (lie_after is 16).
const SNORE_TRIAL := 22.0
const SNORE_TOGGLE := &"debug_look_snore"
## How hard a fart rumbles the pad (0 = no rumble), on top of the Rumble setting. The buzz itself is Feel's
## "fart" profile: a low thump, then a flutter that tails off.
@export_range(0.0, 1.0) var fart_rumble := 1.0
## How hard a fart shakes the screen (0..1), and how long it holds the moment, in seconds. Both follow the
## Screen shake and Hit-stop settings (Options).
@export_range(0.0, 1.0) var fart_shake := 0.35
@export var fart_hold := 0.06

var facing := "down"
## "idle", "creep", "walk" or "run".
var gait := "idle"
var running := false
## True while a conversation is open: Pip stands still and ignores movement.
var talking := false
## True while he farts: he stands still for it.
var farting := false
var screen: Screen
var _flash: Tween
var _gait_is_placeholder := false
var _light: ShaderMaterial
## The way he's facing on the ground, smoothly (live 3D turns to it); sprites snap to `facing`.
var heading := Vector2(0, 1)
var _live: PipLive3D
var _sprite_frames: SpriteFrames
## Seconds he's been left alone (standing idle, not talking or farting).
var _idle_for := 0.0
## Squash, stretch, dust and footfalls on his walk and run (the Juicy walk and run setting).
var _juice: PipJuice
var _zzz: PipZzz
var _snore_player: AudioStreamPlayer2D

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	screen = _find_screen()
	_apply_depth_scale()
	_setup_light()
	_sprite_frames = sprite.sprite_frames
	sprite.play("idle_down")
	_apply_live_3d()
	GameSettings.ensure()
	_juice = PipJuice.new()
	_juice.name = "Juice"
	_juice.pip = self
	add_child(_juice)
	LookTrial.add_key(SNORE_TOGGLE, KEY_F2)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("run_toggle") and not talking:
		running = not running
	# The fart action is added in the editor (M6 card); until then the game just has no fart.
	if InputMap.has_action("fart") and event.is_action_pressed("fart") and not event.is_echo() \
			and not talking and not farting and not ScreenChanger.busy:
		get_viewport().set_input_as_handled()
		fart()
	# On a bulk screen Esc goes back to the screen index (Screen), so there only the pad's Menu button opens Options.
	var bulk_esc: bool = event is InputEventKey and screen != null and screen.get_meta("bulk", false)
	if event.is_action_pressed(GameSettings.OPTIONS_ACTION) and not event.is_echo() and not ScreenChanger.busy and not bulk_esc:
		get_viewport().set_input_as_handled()
		OptionsMenu.open(get_tree())
	if event.is_action_pressed(SNORE_TOGGLE) and not event.is_echo():
		snore_after = 0.0 if snore_after > 0.0 else SNORE_TRIAL
		LookTrial.announce(self, "Snoring: " + ("on, after %d s alone" % snore_after if snore_after > 0.0 else "off"))
	if event.is_action_pressed("debug_live3d"):
		live_3d = (live_3d + 1) % 4
		print("Pip: ", ["sprites", "live 3D, hull lines", "live 3D, edge lines", "live 3D, both lines"][live_3d])


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if talking or farting:
		input = Vector2.ZERO
	var push := minf(input.length(), 1.0)
	var moving := push > 0.1
	if not moving:
		running = false

	var new_gait := _gait_for(push, moving)
	if moving:
		_face(input)
		var height := screen.height_at(position.y) if screen else FRAME_HEIGHT
		var direction := input.normalized()
		var step := Vector2(direction.x, direction.y * vertical_factor) * height * _speed_for(new_gait, push) * delta
		_move(step)
	_set_gait(new_gait, push)
	if moving or talking or farting or ScreenChanger.busy:
		_idle_for = 0.0
		if is_instance_valid(_snore_player):
			_snore_player.queue_free()  # woken mid-snore
	else:
		_idle_for += delta
	if _live and live_3d > 0:
		sprite.flip_h = false
		_live.rest = _rest_for(_idle_for)
		_live.step(heading, "fart" if farting else gait, sprite.speed_scale, delta)
	_juice.step(gait, heading, farting or talking or ScreenChanger.busy, delta)
	_apply_depth_scale()
	if _light:
		_light.set_shader_parameter("feet", global_position)


## Which escalating idle he should be in after this long alone.
func _rest_for(alone: float) -> PipLive3D.Rest:
	if sink_after > 0.0 and alone >= sink_after and (screen == null or screen.soft_ground):
		return PipLive3D.Rest.SINK
	if snore_after > 0.0 and alone >= snore_after:
		return PipLive3D.Rest.SLEEP
	if lie_after > 0.0 and alone >= lie_after:
		return PipLive3D.Rest.LIE
	if sit_after > 0.0 and alone >= sit_after:
		return PipLive3D.Rest.SIT
	return PipLive3D.Rest.STAND


func _gait_for(push: float, moving: bool) -> String:
	if not moving:
		return "idle"
	if running:
		return "run"
	if Input.is_action_pressed("creep") or push < creep_below:
		return "creep"
	return "walk"


## Pip-heights per second for a gait. Walking and creeping follow how far the stick is pushed.
func _speed_for(g: String, push: float) -> float:
	match g:
		"run":
			return run_speed
		"creep":
			if Input.is_action_pressed("creep"):
				return creep_speed
			return creep_speed * clampf(push / creep_below, 0.3, 1.0)
		"walk":
			return speed * push
	return 0.0


## Plays <gait>_<facing>. A gait without its own sheets yet (run, creep) plays the
## walk loop faster or slower instead, and Pip flashes a colour when he changes into it.
func _set_gait(new_gait: String, push: float) -> void:
	var kind := new_gait
	var placeholder := false
	if not sprite.sprite_frames.has_animation(kind + "_" + facing):
		kind = "walk"
		placeholder = true
	var anim := kind + "_" + facing
	if sprite.animation != anim:
		sprite.play(anim)

	if new_gait == "walk":
		sprite.speed_scale = clampf(push, 0.5, 1.0)
	elif placeholder:
		sprite.speed_scale = PLACEHOLDER_ANIM_SPEED.get(new_gait, 1.0)
	else:
		sprite.speed_scale = 1.0

	if new_gait != gait:
		# Flash into a stand-in gait, and back out of one into a walk.
		if new_gait != "idle" and (placeholder or _gait_is_placeholder):
			_flash_colour(PLACEHOLDER_FLASH.get(new_gait, Color.WHITE))
		gait = new_gait
		_gait_is_placeholder = placeholder


## Pip farts: he stops and plays his fart (the pip_fart action in pip_live.glb, or a squash with his sprites).
## At its release the cloud puffs out, the sound plays, and `farted` tells any villager in range.
## Returns when he can move again.
func fart() -> void:
	farting = true
	running = false
	var length := fart_time
	var release := 0.0
	if _live and live_3d > 0 and _live.has_clip(PipLive3D.FART_CLIP):
		_live.restart()
		length = _live.clip_length(PipLive3D.FART_CLIP)
		release = clampf(fart_release_at, 0.0, length)
	else:
		_squash()
	if release > 0.0:
		await get_tree().create_timer(release).timeout
	_puff()
	_play_fart_sound()
	Feel.hit_stop(fart_hold)
	Feel.shake(fart_shake)
	farted.emit(global_position)
	await get_tree().create_timer(length - release).timeout
	farting = false


## Stand-in for the fart action: a squash and stretch of his sprite, which scales about his feet.
func _squash() -> void:
	var tween := create_tween()
	tween.tween_property(sprite, "scale", Vector2(1.12, 0.86), 0.12).set_trans(Tween.TRANS_SINE)
	tween.tween_property(sprite, "scale", Vector2(0.94, 1.1), 0.1).set_trans(Tween.TRANS_SINE)
	tween.tween_property(sprite, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## A greenish cloud billowing out from his rear. When he faces the camera it starts behind him and is drawn
## under his sprite, so his body hides the middle and it spills out either side. Placeholder look.
func _puff() -> void:
	var puff := CPUParticles2D.new()
	puff.one_shot = true
	puff.emitting = false
	puff.amount = 40
	puff.lifetime = 1.8
	puff.explosiveness = 0.9
	puff.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	puff.emission_sphere_radius = 18.0
	# Out sideways and up, so it shows on both sides of him; drifts away from where he faces.
	puff.direction = Vector2(-heading.x, -0.6).normalized()
	puff.spread = 85.0
	puff.initial_velocity_min = 60.0
	puff.initial_velocity_max = 150.0
	puff.gravity = Vector2(0, -25)
	puff.damping_min = 45.0
	puff.damping_max = 70.0
	puff.scale_amount_min = 1.2
	puff.scale_amount_max = 2.6
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.5))
	grow.add_point(Vector2(1.0, 1.0))
	puff.scale_amount_curve = grow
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
	puff.texture = soft
	var fade := Gradient.new()
	fade.set_color(0, Color(0.72, 0.78, 0.45, 0.6))
	fade.set_color(1, Color(0.62, 0.66, 0.42, 0.0))
	puff.color_ramp = fade
	# From his rear: opposite the way he faces, at hip height (his own space, so it scales with him).
	puff.position = Vector2(-heading.x * 45.0, FRAME_HEIGHT * fart_puff_at.y - heading.y * 25.0)
	add_child(puff)
	# Facing the camera (or sideways-towards it), his rear is away from us: draw the cloud before his sprite.
	if heading.y > -0.2:
		move_child(puff, sprite.get_index())
	puff.emitting = true
	puff.finished.connect(puff.queue_free)


## The fart's sound and the pad's rumble. Sounds are allowed in the slice (DECISIONS 2026-12-08).
## The pitch wanders so no two are alike.
func _play_fart_sound() -> void:
	_rumble()
	if not ResourceLoader.exists(FART_SOUND):
		return
	var player := AudioStreamPlayer2D.new()
	player.stream = load(FART_SOUND)
	player.pitch_scale = randf_range(0.88, 1.15)
	player.bus = GameSettings.bus("Effects")
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)


## One snore (PipLive3D.snored): its sound, and a Z floating up off the top of his head.
func _snore() -> void:
	if _zzz == null:
		_zzz = PipZzz.new()
		add_child(_zzz)
	# The viewport's frame is centred on the sprite, which sits at its offset above his feet.
	_zzz.puff(sprite.position + sprite.offset + _live.head_in_frame() - Vector2(PipLive3D.FRAME, PipLive3D.FRAME) * 0.5)
	if not ResourceLoader.exists(SNORE_SOUND):
		return
	var player := AudioStreamPlayer2D.new()
	player.stream = load(SNORE_SOUND)
	player.volume_db = SNORE_VOLUME_DB
	player.bus = GameSettings.bus("Effects")
	player.pitch_scale = randf_range(0.96, 1.04)
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)
	_snore_player = player


## The fart's buzz on every pad (Feel's "fart" profile, scaled by the Rumble setting and fart_rumble).
func _rumble() -> void:
	if fart_rumble > 0.0:
		Feel.rumble(&"fart", fart_rumble)


## Puts Pip at a point (in his parent's space), standing and facing a direction.
## Used when he arrives on a screen through an exit.
func arrive_at(point: Vector2, look: Vector2) -> void:
	position = point
	running = false
	_idle_for = 0.0
	_face(look)
	gait = "idle"
	sprite.play("idle_" + facing)
	_apply_depth_scale()
	if _light:
		_light.set_shader_parameter("feet", global_position)


## Turns Pip to face a point (in his parent's space), e.g. whoever he's talking to.
## The screen offset is stretched back by vertical_factor, as his movement is squashed by it.
func face_point(point: Vector2) -> void:
	var to := point - position
	to.y /= vertical_factor
	if to.length() > 1.0:
		_face(to)
		sprite.play(gait + "_" + facing if sprite.sprite_frames.has_animation(gait + "_" + facing) else "idle_" + facing)


func _flash_colour(colour: Color) -> void:
	if _flash:
		_flash.kill()
	sprite.modulate = GameSettings.flash_colour(colour)
	_flash = create_tween()
	_flash.tween_property(sprite, "modulate", Color.WHITE, 0.3)


func _face(input: Vector2) -> void:
	heading = input.normalized()
	var sector := wrapi(roundi(input.angle() / (PI / 4.0)), 0, 8)
	facing = SECTORS[sector]
	# Sectors 2..5 run through the left side: down-left, left, up-left.
	sprite.flip_h = sector >= 3 and sector <= 5


## Swaps his sprite between the rendered sheets and the live 3D viewport (made on first use).
func _apply_live_3d() -> void:
	if live_3d > 0:
		if _live == null:
			_live = PipLive3D.new()
			_live.name = "Live3D"
			if screen:
				_live.elevation = screen.camera_elevation
			add_child(_live)
			_live.make_frames(_sprite_frames)
			_live.snored.connect(_snore)
		_live.lines = (live_3d - 1) as PipLive3D.Lines
		var anim := sprite.animation
		sprite.sprite_frames = _live.frames
		sprite.play(anim)
		sprite.flip_h = false
	elif _sprite_frames and sprite.sprite_frames != _sprite_frames:
		var anim := sprite.animation
		sprite.sprite_frames = _sprite_frames
		sprite.play(anim)
		_face(heading)


## Angles, in degrees either side of the step, that Pip tries when the walk area's edge blocks him. Each turned
## step is shortened by the cosine of its angle, roughly the step's share along an edge that slants that much,
## so he glides along a slanted edge (such as the boardwalk's way into its far exit) instead of catching on it,
## and still stops dead against an edge he walks straight into.
const SLIDE_ANGLES: Array[float] = [30.0, 45.0, 60.0, 75.0]


func _move(step: Vector2) -> void:
	if screen == null:
		position += step
		return
	# Try the full step, then slide along the edge on one axis.
	var candidates: Array[Vector2] = [position + step]
	if step.x != 0.0:
		candidates.append(position + Vector2(step.x, 0))
	if step.y != 0.0:
		candidates.append(position + Vector2(0, step.y))
	# Then turn the step a little either way, so a slanted edge doesn't stop him. A turned step is kept to about
	# two pixels (at most twice the step), because the walk area is looked up per pixel, and a shorter one stalls
	# on the corners of its staircase edge.
	for degrees in SLIDE_ANGLES:
		var turn := deg_to_rad(degrees)
		var length := maxf(step.length() * cos(turn), minf(step.length() * 2.0, 2.0))
		candidates.append(position + step.normalized().rotated(turn) * length)
		candidates.append(position + step.normalized().rotated(-turn) * length)
	for candidate in candidates:
		if screen.is_walkable(candidate):
			position = candidate
			return


func _apply_depth_scale() -> void:
	if screen == null:
		return
	var s := screen.height_at(position.y) / FRAME_HEIGHT
	scale = Vector2(s, s)


## Gives Pip's sprite the light shader, with a light map made from the screen's painting.
## Every screen gets one this way, with no per-screen step; Background stays loaded even
## where shader motion hides it.
func _setup_light() -> void:
	_light = light_material(screen, light_strength, light_spread)
	if _light == null:
		return
	_light.set_shader_parameter("feet", global_position)
	sprite.material = _light


## The light shader with a light map made from a screen's painting (null if it has none). Villagers use it too.
static func light_material(on: Screen, strength: float, spread: float) -> ShaderMaterial:
	if on == null:
		return null
	var background := on.get_node_or_null("Background") as Sprite2D
	if background == null or background.texture == null:
		return null
	var image := background.texture.get_image()
	if image == null:
		return null
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/pip_light.gdshader")
	mat.set_shader_parameter("light_map", ImageTexture.create_from_image(make_light_map(image)))
	mat.set_shader_parameter("map_origin", background.global_position)
	mat.set_shader_parameter("map_size", background.texture.get_size() * background.global_scale)
	mat.set_shader_parameter("strength", strength)
	mat.set_shader_parameter("spread", spread)
	return mat


## A tiny, heavily blurred copy of a painting, divided by its average brightness so 1.0
## is the screen's average light. Halving step by step averages every pixel in.
static func make_light_map(painting: Image) -> Image:
	var image := painting.duplicate() as Image
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBF)
	var aspect := float(image.get_width()) / image.get_height() / (16.0 / 9.0)
	var size := Vector2i(maxi(roundi(LIGHT_MAP_SIZE.x * aspect), 1), LIGHT_MAP_SIZE.y)
	while image.get_width() > size.x * 2:
		image.resize(maxi(image.get_width() >> 1, size.x), maxi(image.get_height() >> 1, size.y), Image.INTERPOLATE_BILINEAR)
	image.resize(size.x, size.y, Image.INTERPOLATE_BILINEAR)
	for i in LIGHT_MAP_BLURS:
		image = _box_blur(image)
	var total := 0.0
	for y in image.get_height():
		for x in image.get_width():
			total += image.get_pixel(x, y).get_luminance()
	var mean := maxf(total / (image.get_width() * image.get_height()), 0.01)
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y) / mean
			var lum := maxf(c.get_luminance(), 0.001)
			c *= clampf(lum, LIGHT_MAP_MIN, LIGHT_MAP_MAX) / lum
			c.a = 1.0
			image.set_pixel(x, y, c)
	image.convert(Image.FORMAT_RGBH)
	return image


static func _box_blur(image: Image) -> Image:
	var w := image.get_width()
	var h := image.get_height()
	var out := Image.create_empty(w, h, false, image.get_format())
	for y in h:
		for x in w:
			var sum := Color(0, 0, 0, 0)
			var n := 0
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var sx := clampi(x + dx, 0, w - 1)
					var sy := clampi(y + dy, 0, h - 1)
					sum += image.get_pixel(sx, sy)
					n += 1
			out.set_pixel(x, y, sum / n)
	return out


func _find_screen() -> Screen:
	var node := get_parent()
	while node:
		if node is Screen:
			return node
		node = node.get_parent()
	return null
