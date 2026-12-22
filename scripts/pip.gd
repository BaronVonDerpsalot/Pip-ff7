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
## Sinking is off (0) by default: the user found it creepy (9 Dec), so he stops at lying down.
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
## A fart with the fart system on (FartPower): where, and how strong (0..1.6). The world reacts to it
## (FartReactions). The plain fart, with the system off, sends only `farted`.
signal fart_blast(at: Vector2, power: float)

const FART_SOUND := "res://assets/pip/fart.wav"
## One snore, as long as PipLive3D.SNORE_PERIOD (tools/snore_placeholder.py), and how loud it plays.
const SNORE_SOUND := "res://assets/pip/snore.wav"
const SNORE_VOLUME_DB := -6.0
## snore_after when F2 turns the snoring trial on: a few seconds after he's lain down (lie_after is 16).
const SNORE_TRIAL := 22.0
const SNORE_TOGGLE := &"debug_look_snore"
## The pad's buzz for a fart, step by step: [weak motor, strong motor, seconds]. A low thump, then a flutter
## that tails off. The weak motor is the fast, buzzy one; the strong one is the deep rumble.
const FART_RUMBLE := [[0.7, 1.0, 0.14], [0.9, 0.0, 0.07], [0.5, 0.45, 0.08], [0.8, 0.0, 0.07], [0.35, 0.2, 0.09], [0.45, 0.0, 0.2]]
## How hard a fart rumbles the pad (0 = no rumble).
@export_range(0.0, 1.0) var fart_rumble := 1.0
## How hard a fart shakes the screen (0..1), and how long it holds the moment, in seconds. Both follow the
## Screen shake and Hit-stop settings (Options).
@export_range(0.0, 1.0) var fart_shake := 0.35
@export var fart_hold := 0.06
## The fart system (FartPower: gas, charged farts, combos, the world reacting): on when the screen loads.
## On by default since 11 Dec (DECISIONS); G still turns it on and off in debug builds.
@export var fart_system := true

## Walk anywhere, through the walk area's edges (the debug menu's Pip page). Kept across screens.
static var noclip := false

var facing := "down"
## "idle", "creep", "walk" or "run".
var gait := "idle"
var running := false
## True while a conversation is open: Pip stands still and ignores movement.
var talking := false
## True while he farts: he stands still for it.
var farting := false
## True while a scene waits for his fart (Cutscene's `fart player`): he can't walk off, but the fart button is his.
var rooted := false
## True while a cutscene drives him (Cutscene): the stick is ignored and scripted_input moves him instead.
var scripted := false
## The push a cutscene gives him in place of the stick, as Input.get_vector would (length 1 walks).
var scripted_input := Vector2.ZERO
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
## Gas, charging and combos (scripts/fart/fart_power.gd). Made in _ready; does nothing until it's enabled.
var fart_power: FartPower
var _zzz: PipZzz
var _snore_player: AudioStreamPlayer2D

@onready var sprite: AnimatedSprite2D = $Sprite


## Squash, stretch, dust and footfalls on his walk and run (the Juicy walk and run setting).
var _juice: PipJuice


func _ready() -> void:
	GameSettings.ensure()
	screen = _find_screen()
	_apply_depth_scale()
	_setup_light()
	_sprite_frames = sprite.sprite_frames
	sprite.play("idle_down")
	_apply_live_3d()
	fart_power = FartPower.new()
	fart_power.name = "FartPower"
	fart_power.enabled = fart_system
	add_child(fart_power)
	LookTrial.add_key(SNORE_TOGGLE, KEY_F2)
	_juice = PipJuice.new()
	_juice.name = "Juice"
	_juice.pip = self
	add_child(_juice)


func _unhandled_input(event: InputEvent) -> void:
	if scripted:
		return
	if event.is_action_pressed(GameSettings.OPTIONS_ACTION) and not event.is_echo() and not ScreenChanger.busy:
		get_viewport().set_input_as_handled()
		OptionsMenu.open(get_tree())
		return
	if event.is_action_pressed("run_toggle") and not talking:
		running = not running
	# The fart action is added in the editor (M6 card); until then the game just has no fart.
	if InputMap.has_action("fart") and fart_power != null and fart_power.enabled:
		# The fart system: hold to charge, let go to fart (it waits for a fart still going to finish).
		if event.is_action_pressed("fart") and not event.is_echo() and not talking and not ScreenChanger.busy:
			get_viewport().set_input_as_handled()
			fart_power.press()
		elif event.is_action_released("fart"):
			get_viewport().set_input_as_handled()
			fart_power.release()
	elif InputMap.has_action("fart") and event.is_action_pressed("fart") and not event.is_echo() \
			and not talking and not farting and not ScreenChanger.busy:
		get_viewport().set_input_as_handled()
		Inventory.spend_wind_on(FartMoves.Level.TOOT)  # a plain fart is a toot: 1 wind, free with none left
		fart()
	if event.is_action_pressed(SNORE_TOGGLE) and not event.is_echo():
		snore_after = 0.0 if snore_after > 0.0 else SNORE_TRIAL
		LookTrial.announce(self, "Snoring: " + ("on, after %d s alone" % snore_after if snore_after > 0.0 else "off"))
	if event.is_action_pressed("debug_live3d"):
		live_3d = (live_3d + 1) % 4
		print("Pip: ", ["sprites", "live 3D, hull lines", "live 3D, edge lines", "live 3D, both lines"][live_3d])


func _physics_process(delta: float) -> void:
	var input := scripted_input if scripted else Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if talking or farting or rooted:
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
	if moving or talking or scripted or farting or ScreenChanger.busy:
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
	if (Input.is_action_pressed("creep") and not scripted) or push < creep_below or (fart_power != null and fart_power.charging):
		return "creep"
	return "walk"


## Pip-heights per second for a gait. Walking and creeping follow how far the stick is pushed.
func _speed_for(g: String, push: float) -> float:
	match g:
		"run":
			return run_speed
		"creep":
			if (Input.is_action_pressed("creep") and not scripted) or (fart_power != null and fart_power.charging):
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
## Returns when he can move again. `power` comes from the fart system (FartPower), 0.35 for a toot up to 1.6
## for a big combo: it sizes the cloud, the sound and the rumble, sends `fart_blast` too, and a weak one lets
## him move again sooner. Left out (-1), it's the plain fart, exactly as before the fart system.
func fart(power := -1.0) -> void:
	var charged := power >= 0.0
	farting = true
	running = false
	var length := fart_time
	var release := 0.0
	if _live and live_3d > 0 and _live.has_clip(PipLive3D.FART_CLIP):
		_live.restart()
		length = _live.clip_length(PipLive3D.FART_CLIP)
		release = clampf(fart_release_at, 0.0, length)
	else:
		_squash(power if charged else 0.5)
	if charged:
		# A toot holds him only a moment, so farts can chain; a mega holds him for the whole clip.
		length = maxf(release + 0.12, lerpf(0.45, length, clampf((power - 0.35) / 0.65, 0.0, 1.0)))
	if release > 0.0:
		await get_tree().create_timer(release).timeout
	_puff(power if charged else -1.0)
	_play_fart_sound(power if charged else -1.0)
	Feel.hit_stop(fart_hold)
	Feel.shake(fart_shake)
	farted.emit(global_position)
	if charged:
		fart_blast.emit(global_position, power)
	await get_tree().create_timer(length - release).timeout
	farting = false


## Out of gas: a sad little squeak and a wobble, with no cloud. Nobody nearby notices.
func dud() -> void:
	farting = true
	running = false
	var tween := create_tween()
	tween.tween_property(sprite, "scale", Vector2(1.04, 0.95), 0.08)
	tween.tween_property(sprite, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if ResourceLoader.exists(FART_SOUND):
		var player := AudioStreamPlayer2D.new()
		player.stream = load(FART_SOUND)
		player.pitch_scale = 2.1
		player.volume_db = -16.0
		add_child(player)
		player.play()
		get_tree().create_timer(0.18).timeout.connect(player.queue_free)
	_rumble(0.2)
	await get_tree().create_timer(0.35).timeout
	farting = false


## He wipes his feet where he stands: `strokes` scrapes, two to a foot (the cutscene step `wipe`).
func wipe_feet(strokes := 8) -> void:
	var pose := _live._rest_pose if _live != null else null
	if pose == null:
		return
	var tween := create_tween()
	tween.tween_property(pose, "wipe", 1.0, 0.2)
	for i in strokes:
		tween.tween_callback(_scuff.bind(i))
		tween.tween_property(pose, "wipe_stroke", i + 1.0, 0.36).from(float(i))
	tween.tween_property(pose, "wipe", 0.0, 0.2)
	await tween.finished
	pose.wipe_stroke = 0.0


## One stroke of a foot on the mat: his own footstep, slowed down.
func _scuff(i: int) -> void:
	var sound := AudioStreamPlayer.new()
	sound.stream = load("res://assets/audio/pip/step_%d.ogg" % (i % 4 + 1))
	sound.bus = GameSettings.bus("Effects")
	sound.pitch_scale = 0.7
	sound.finished.connect(sound.queue_free)
	add_child(sound)
	sound.play()


## His hand goes out and down to his hip, as something goes into his pocket (the cutscene step `prop <name> pocket`).
func pocket(seconds := 0.9) -> void:
	var pose := _live._rest_pose if _live != null else null
	if pose == null:
		return
	var tween := create_tween()
	tween.tween_property(pose, "pocket", 1.0, seconds).from(0.0)
	await tween.finished
	pose.pocket = 0.0


## Moves him by `step` (screen pixels), staying in the walk area, as walking does. For pushes such as a jet dash.
func shove(step: Vector2) -> void:
	_move(step)


## Seconds he's been left alone (standing idle, sitting or lying).
func idle_time() -> float:
	return _idle_for


## Stand-in for the fart action: a squash and stretch of his sprite, which scales about his feet.
## `power` 0.5 is the plain fart's squash; more squashes harder.
func _squash(power := 0.5) -> void:
	var k := power / 0.5
	var tween := create_tween()
	tween.tween_property(sprite, "scale", Vector2(1.0 + 0.12 * k, 1.0 - 0.14 * k), 0.12).set_trans(Tween.TRANS_SINE)
	tween.tween_property(sprite, "scale", Vector2(1.0 - 0.06 * k, 1.0 + 0.1 * k), 0.1).set_trans(Tween.TRANS_SINE)
	tween.tween_property(sprite, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## A greenish cloud billowing out from his rear. When he faces the camera it starts behind him and is drawn
## under his sprite, so his body hides the middle and it spills out either side. Placeholder look.
## `power` (the fart system) grows it: a toot is a wisp, a mega a great billow. -1 is the plain fart's cloud.
func _puff(power := -1.0) -> void:
	var k := 1.0 if power < 0.0 else 0.4 + power * 1.5
	var puff := CPUParticles2D.new()
	puff.one_shot = true
	puff.emitting = false
	puff.amount = int(40 * clampf(k, 0.5, 2.2))
	puff.lifetime = 1.8
	puff.explosiveness = 0.9
	puff.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	puff.emission_sphere_radius = 18.0
	# Out sideways and up, so it shows on both sides of him; drifts away from where he faces.
	puff.direction = Vector2(-heading.x, -0.6).normalized()
	puff.spread = 85.0
	puff.initial_velocity_min = 60.0 * k
	puff.initial_velocity_max = 150.0 * k
	puff.gravity = Vector2(0, -25)
	puff.damping_min = 45.0
	puff.damping_max = 70.0
	puff.scale_amount_min = 1.2 * pow(k, 0.8)
	puff.scale_amount_max = 2.6 * pow(k, 0.8)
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
## The pitch wanders so no two are alike. A fart-system `power` makes a toot higher and quieter, a mega deeper,
## louder and longer in the rumble; -1 is the plain fart.
func _play_fart_sound(power := -1.0) -> void:
	_rumble(1.0 if power < 0.0 else clampf(0.35 + power * 0.65, 0.3, 1.0), 1.0 if power < 0.0 else clampf(0.5 + power, 0.6, 1.8))
	if not ResourceLoader.exists(FART_SOUND):
		return
	var player := AudioStreamPlayer2D.new()
	player.stream = load(FART_SOUND)
	player.pitch_scale = randf_range(0.88, 1.15)
	if power >= 0.0:
		player.pitch_scale *= lerpf(1.45, 0.72, clampf(power / 1.3, 0.0, 1.0))
		player.volume_db = lerpf(-7.0, 3.0, clampf(power / 1.3, 0.0, 1.0))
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
	player.pitch_scale = randf_range(0.96, 1.04)
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)
	_snore_player = player


## Rumbles every connected pad through FART_RUMBLE. Runs on by itself: nothing waits for it.
## `strength` scales the motors and `stretch` the length of each step (the fart system's toots and megas).
func _rumble(strength := 1.0, stretch := 1.0) -> void:
	if fart_rumble <= 0.0:
		return
	var level := fart_rumble * strength * GameSettings.rumble_strength()
	if level <= 0.0:
		return
	for step: Array in FART_RUMBLE:
		var seconds: float = step[2] * stretch
		for pad in Input.get_connected_joypads():
			# A little longer than the step, so the motors don't drop out between steps.
			Input.start_joy_vibration(pad, minf(step[0] * level, 1.0), minf(step[1] * level, 1.0), seconds + 0.05)
		await get_tree().create_timer(seconds).timeout
	for pad in Input.get_connected_joypads():
		Input.stop_joy_vibration(pad)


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


## How far through his stride Pip's live 3D loop is, in steps (a foot lands on each whole number), or -1 when no
## moving loop of his own plays (his old sprites, standing, farting). PipJuice times its squash and dust by it.
func stride() -> float:
	return _live.stride() if _live and live_3d > 0 else -1.0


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
	if screen == null or noclip:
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
	# A villager has walked onto him (or a save put him there): let him walk out rather than stand stuck for good.
	if screen.in_walk_area(position) and not screen.is_walkable(position) and screen.in_walk_area(position + step):
		position += step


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
