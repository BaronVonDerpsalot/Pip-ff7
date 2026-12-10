class_name PipMoves
extends Node2D
## Pip's extra moves, as a trial (Later: Creatures and world): jump, sneak, and push and pull. Off on every
## screen until M turns it on; the moves test scene (scenes/moves_test.tscn) turns it on itself.
##
## Pip's own script is left alone: this node sits under him (scenes/pip.tscn) and runs after his
## _physics_process, nudging his position and his sprite. There are no clips for these moves yet, so the
## motion is code-driven. Clips Mike would need from the rig: pip_jump (crouch, air, land), pip_sneak (a
## crouched creep), pip_push and pip_pull (leaning into, and heaving back on, something held), pip_fall_in
## (a plop into water).
##
## - Jump (Z, pad B): a hop, carried forward by how fast he was going. Walking hops about 0.8 of his height
##   along the ground, running about 1.6. Low props (ditches, logs: MoveProp.low) don't stop him in the air.
##   Landing in water plops him back where he took off.
## - Sneak: his creep (C, or a gentle push of the stick) crouches him and keeps him quiet. Every gait makes
##   noise (noise_radius) that sleepers hear (Sleeper).
## - Push and pull (hold X, pad Y, next to a crate): he holds it and it moves with him, along one axis only,
##   slowly. Let go to stop.

## Jump and grab are added as input actions at run time (as the combat spike's buttons are), because input
## actions are only changed in the editor. If the moves are kept, add them there.
const ACTIONS := [
	[&"jump", JOY_BUTTON_B, KEY_Z],
	[&"grab", JOY_BUTTON_Y, KEY_X],
]
const TOGGLE := &"debug_moves"

## On when the screen loads. Off by default: M turns it on and off.
@export var enabled := false
## Seconds in the air.
@export var air_time := 0.55
## How high he hops at the top, in Pip-heights.
@export var jump_height := 0.42
## How far a standing hop drifts, in Pip-heights per second (so a hop in place still moves a little if pushed).
@export var hop_speed := 0.6
## How much slower he moves holding a crate (times its own drag).
@export var grab_slow := 0.55
## How close (Pip-heights, ground distance from his feet to the crate's edge) he must be to grab one.
@export var grab_reach := 0.45
## How much he crouches while sneaking (0 = not at all).
@export var sneak_crouch := 0.12

## How far each gait is heard, in Pip-heights along the ground.
const NOISE := {"idle": 0.0, "creep": 0.55, "walk": 2.0, "run": 3.6}
## A landing is heard this far, for a moment.
const LANDING_NOISE := 3.0
const LANDING_NOISE_TIME := 0.35

## True while he's off the ground.
var airborne := false
## The crate he's holding (null when not).
var held: Crate = null

signal landed(at: Vector2)
signal fell_in(at: Vector2)

var pip: Pip
var _t := 0.0
var _from := Vector2.ZERO
var _velocity := Vector2.ZERO
var _landing_noise := 0.0
var _crouch := 0.0
var _last := Vector2.ZERO
var _axis := Vector2.ZERO
var _to_crate := Vector2.ZERO
var _falling := false
var _rings: Array = []  # [centre (local), age, colour, size] puffs of dust and splashes at his feet


func _ready() -> void:
	pip = get_parent() as Pip
	process_physics_priority = 10  # after Pip's own _physics_process
	z_index = -1  # dust and splashes behind him
	ensure_actions()
	LookTrial.add_key(TOGGLE, KEY_M)


static func ensure_actions() -> void:
	for a: Array in ACTIONS:
		var action: StringName = a[0]
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.5)
		var pad := InputEventJoypadButton.new()
		pad.button_index = a[1]
		InputMap.action_add_event(action, pad)
		var key := InputEventKey.new()
		key.physical_keycode = a[2]
		InputMap.action_add_event(action, key)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(TOGGLE) and not event.is_echo():
		set_enabled(not enabled)
		LookTrial.announce(self, "Moves (jump Z, push/pull X, sneak C): " + ("on" if enabled else "off"))
		return
	if not enabled or pip == null:
		return
	if event.is_action_pressed(&"jump") and not event.is_echo():
		if jump():
			get_viewport().set_input_as_handled()


func set_enabled(on: bool) -> void:
	enabled = on
	if not on:
		release()
		_crouch = 0.0
		if pip:
			pip.sprite.scale = Vector2.ONE


## Pip's height in screen pixels where he stands.
func height() -> float:
	return pip.screen.height_at(pip.position.y) if pip.screen else Pip.FRAME_HEIGHT


## Starts a jump. False if he can't right now (talking, farting, already up, holding something).
func jump() -> bool:
	if airborne or _falling or held != null or pip.talking or pip.farting or ScreenChanger.busy:
		return false
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var per_second := 0.0
	if input.length() > 0.1:
		match pip.gait:
			"run":
				per_second = pip.run_speed
			"walk":
				per_second = pip.speed
			"creep":
				per_second = pip.creep_speed
			_:
				per_second = hop_speed
	var dir := input.normalized() if input.length() > 0.1 else Vector2.ZERO
	# Ground speed in Pip-heights per second, squashed up and down the screen as walking is.
	_velocity = Vector2(dir.x, dir.y * pip.vertical_factor) * per_second
	airborne = true
	_t = 0.0
	_from = pip.position
	_squash(Vector2(1.12, 0.86), Vector2(0.92, 1.1), 0.07)
	return true


## How far away he can be heard right now, in Pip-heights along the ground.
func noise_radius() -> float:
	if not enabled:
		return NOISE.get(pip.gait, 0.0) if pip else 0.0
	if airborne:
		return 0.3
	return maxf(NOISE.get(pip.gait, 0.0), _landing_noise)


## Ground distance between two screen points, in Pip-heights at the first one.
func ground_distance(a: Vector2, b: Vector2) -> float:
	var d := b - a
	d.y /= pip.vertical_factor
	var h := pip.screen.height_at(a.y) if pip.screen else Pip.FRAME_HEIGHT
	return d.length() / h


func _physics_process(delta: float) -> void:
	_age_rings(delta)
	if pip == null or not enabled:
		return
	_landing_noise = maxf(_landing_noise - delta * LANDING_NOISE / LANDING_NOISE_TIME, 0.0)
	if _falling:
		return
	if airborne:
		_fly(delta)
	else:
		_grab_step(delta)
	_sneak_pose(delta)
	_last = pip.position


func _fly(delta: float) -> void:
	_t += delta
	# His own walking this frame is undone: the jump carries him, and nothing steers him in the air.
	pip.position = _last
	var step := _velocity * height() * delta
	var next := pip.position + step
	if step.length() > 0.0:
		if _walkable(next):
			pip.position = next
		else:
			_velocity = Vector2.ZERO  # bumped into something tall: drop straight down
	var k := clampf(_t / air_time, 0.0, 1.0)
	pip.sprite.position.y = -sin(k * PI) * Pip.FRAME_HEIGHT * jump_height
	if k >= 1.0:
		_land()


func _land() -> void:
	airborne = false
	pip.sprite.position.y = 0.0
	if not _walkable(pip.position):
		_fall_in()
		return
	_landing_noise = LANDING_NOISE
	_squash(Vector2(1.18, 0.8), Vector2.ONE, 0.09)
	_puff(Color(0.55, 0.47, 0.36, 0.55), 0.55)
	landed.emit(pip.global_position)


## Drops him in the water where he stands, and puts him back at `back_to` (a bridge rising under him).
func plop(back_to: Vector2) -> void:
	if _falling:
		return
	release()
	airborne = false
	pip.sprite.position.y = 0.0
	_from = back_to
	_fall_in()


## Landed somewhere he can't stand (a ditch, open water): he plops in, sinks, and pops back up where he jumped from.
func _fall_in() -> void:
	_falling = true
	pip.talking = true  # holds him still
	_puff(Color(0.75, 0.88, 0.95, 0.8), 0.8)
	fell_in.emit(pip.global_position)
	var tween := create_tween()
	tween.tween_property(pip.sprite, "position:y", Pip.FRAME_HEIGHT * 0.55, 0.35).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(pip.sprite, "modulate:a", 0.0, 0.35)
	tween.tween_interval(0.25)
	tween.tween_callback(func() -> void:
		pip.position = _from
		_last = _from
		pip.sprite.position.y = 0.0)
	tween.tween_property(pip.sprite, "modulate:a", 1.0, 0.25)
	await tween.finished
	pip.talking = false
	_falling = false


## Walkable for Pip right now: the screen's walk area and anything standing in it (in the air, low props let him over).
func _walkable(point: Vector2) -> bool:
	return pip.screen == null or pip.screen.is_walkable(point)


## Grabbing: hold to take the nearest crate in front of him, and move it as he moves, along one axis.
func _grab_step(_delta: float) -> void:
	var holding := Input.is_action_pressed(&"grab") and not pip.talking and not pip.farting
	if not holding:
		release()
		return
	if held == null:
		_try_grab()
		if held == null:
			return
	# Where his own walking took him this frame, kept to the crate's axis and slowed by its weight.
	var moved := pip.position - _last
	var along := moved.dot(_axis)
	var step := _axis * along * grab_slow * held.drag
	pip.position = _last
	if absf(along) > 0.001:
		if held.try_move(step):
			pip.position = _last + step
	# He keeps facing the crate, pushing or pulling.
	_face(_to_crate)


func _try_grab() -> void:
	var best: Crate = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group(&"move_props"):
		var crate := node as Crate
		if crate == null or not crate.grabbable:
			continue
		var d := crate.ground_gap(pip.global_position)
		if d < grab_reach and d < best_d:
			best = crate
			best_d = d
	if best == null:
		return
	held = best
	held.held = true
	# The axis is whichever way (across or up/down the screen) the crate mostly lies from him.
	var to := best.global_position - pip.global_position
	to.y /= pip.vertical_factor
	_axis = Vector2(signf(to.x), 0) if absf(to.x) >= absf(to.y) else Vector2(0, signf(to.y))
	_to_crate = _axis
	_axis = _axis.abs()
	_last = pip.position


func release() -> void:
	if held != null:
		held.held = false
		held = null


## Turns him to face a direction after his own turn this frame, live 3D included (no clip for pulling yet,
## so without this he'd turn round and walk away from the crate while pulling it).
func _face(dir: Vector2) -> void:
	if dir == Vector2.ZERO:
		return
	pip.call(&"_face", dir)
	var live: Node = pip.get_node_or_null(^"Live3D")
	if live != null and "_yaw" in live:
		live.set(&"_yaw", atan2(dir.x, dir.y))
		var model: Node3D = live.get(&"_model")
		if model:
			model.rotation.y = live.get(&"_yaw")


## Sneaking: a crouch while he creeps (squashed down a little, wider), eased in and out.
func _sneak_pose(delta: float) -> void:
	var want := sneak_crouch if pip.gait == "creep" and held == null else 0.0
	_crouch = move_toward(_crouch, want, delta * 0.6)
	if airborne or _squashing:
		return
	pip.sprite.scale = Vector2(1.0 + _crouch * 0.4, 1.0 - _crouch)


var _squashing := false


func _squash(first: Vector2, then: Vector2, time: float) -> void:
	_squashing = true
	var tween := create_tween()
	tween.tween_property(pip.sprite, "scale", first, time)
	tween.tween_property(pip.sprite, "scale", then, time * 2.0)
	if then != Vector2.ONE:
		tween.tween_property(pip.sprite, "scale", Vector2.ONE, air_time * 0.6)
	else:
		tween.tween_property(pip.sprite, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.finished.connect(func() -> void: _squashing = false)


## A ring of dust or a splash, spreading out from his feet (drawn in his own space, so it scales with him).
func _puff(colour: Color, size: float) -> void:
	_rings.append([Vector2.ZERO, 0.0, colour, size])
	queue_redraw()


func _age_rings(delta: float) -> void:
	if _rings.is_empty():
		return
	for r: Array in _rings:
		r[1] += delta
	_rings = _rings.filter(func(r: Array) -> bool: return r[1] < 0.6)
	queue_redraw()


func _draw() -> void:
	for r: Array in _rings:
		var k: float = r[1] / 0.6
		var c: Color = r[2]
		c.a *= 1.0 - k
		var radius: float = Pip.FRAME_HEIGHT * (r[3] as float) * (0.3 + k * 0.7)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.35))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, c, 10.0 * (1.0 - k) + 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
