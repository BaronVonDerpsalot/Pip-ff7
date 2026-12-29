class_name Feel
extends Node
## Game feel in one place: screen shake, hit-stop and the pad's rumble profiles. Each follows its setting
## (GameSettings), so the Options menu can turn it down or off. Call the static functions from anywhere:
##   Feel.shake(0.4)          a jolt of the screen (0..1, how hard)
##   Feel.hit_stop(0.07)      freezes the action for a moment on a hit
##   Feel.rumble(&"hit")      plays a named rumble profile on every pad
##   Feel.vibrate(w, s, t)    a one-off buzz, for scripts with their own (minigames)
##
## Shake moves the view, not the scene: a screen's Camera2D gets an offset, and a screen that fits the view
## (no camera) has its canvas moved. UI on CanvasLayers stays still. One Feel node under the tree's root
## does the shaking; it's made on first use and keeps running while the game is paused, so the Options menu
## can preview a shake.

## The pad's rumble profiles, step by step: [weak motor, strong motor, seconds]. The weak motor is the fast,
## buzzy one; the strong one the deep rumble.
const RUMBLES := {
	## A low thump, then a flutter that tails off (was pip.gd's FART_RUMBLE).
	&"fart": [[0.7, 1.0, 0.14], [0.9, 0.0, 0.07], [0.5, 0.45, 0.08], [0.8, 0.0, 0.07], [0.35, 0.2, 0.09], [0.45, 0.0, 0.2]],
	## Pip lands a blow: short and crisp.
	&"hit": [[0.6, 0.35, 0.06], [0.2, 0.1, 0.05]],
	## Pip is hit: a deep shove that fades.
	&"hurt": [[0.5, 1.0, 0.12], [0.2, 0.6, 0.12], [0.0, 0.25, 0.1]],
	## A finishing blow or a big moment.
	&"heavy": [[0.9, 1.0, 0.18], [0.4, 0.8, 0.15], [0.1, 0.4, 0.2]],
	## Pip pushes off into a run.
	&"run_start": [[0.25, 0.0, 0.05]],
	## Each running footfall: barely there, felt more than noticed.
	&"footstep": [[0.08, 0.0, 0.03]],
	## Skidding to a stop or turning hard on a run.
	&"skid": [[0.3, 0.05, 0.08], [0.12, 0.0, 0.06]],
	## A tick in a menu, when changing a setting.
	&"tick": [[0.15, 0.0, 0.03]],
}

## Most pixels (at 1920x1080) a full shake moves the view.
const SHAKE_PIXELS := 26.0
## The view zooms in this much (times the shake's reach) while it shakes, so the painting's edge never shows.
const SHAKE_COVER := 2.3
## How fast shake trauma drains away, per second.
const SHAKE_DECAY := 2.4

## How slow time runs during a hit-stop (0 would stall tweens that wait on it).
const HIT_STOP_SCALE := 0.03

static var _node: Feel
## How fast time ran when this frame's delta was measured: a hit in the middle of a frame changes Engine.time_scale under it.
static var _frame_scale := 1.0

var _trauma := 0.0
var _noise := FastNoiseLite.new()
var _t := 0.0
var _moved_canvas := false
var _camera: Camera2D
var _stop_left := 0.0      ## seconds of a hit-stop to go, in real time
var _slow_left := 0.0      ## seconds of slow (or fast) motion to go, in real time
var _slow_scale := 1.0
var _slow_ease := 0.0      ## and how long it takes to get there from `_slow_from`
var _slow_from := 1.0
var _slow_gone := 0.0
var _rumble_id := 0


static func _instance() -> Feel:
	if is_instance_valid(_node):
		return _node
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	_node = Feel.new()
	_node.name = "Feel"
	tree.root.add_child.call_deferred(_node)
	return _node


## This frame's `delta` in real seconds, whatever slow motion or hit-stop is on.
static func real(delta: float) -> float:
	return delta / maxf(_frame_scale, 0.0001)


## Shakes the screen. `amount` 0..1 adds to whatever shake is going (it builds up and drains away), and is
## scaled by the Screen shake setting.
static func shake(amount: float) -> void:
	var strength := GameSettings.shake_strength()
	if strength <= 0.0:
		return
	var feel := _instance()
	if feel:
		feel._trauma = minf(feel._trauma + amount * strength, 1.0)


## Freezes the action for `seconds` of real time (time slows nearly to a stop), so a hit lands. Off with the
## Hit-stop setting. A second hit-stop during one stretches it rather than stacking.
static func hit_stop(seconds := 0.07) -> void:
	GameSettings.ensure()
	if not GameSettings.hit_stop or seconds <= 0.0:
		return
	var feel := _instance()
	if feel == null:
		return
	if seconds <= feel._stop_left:
		return
	feel._stop_left = seconds
	Engine.time_scale = HIT_STOP_SCALE


## Slow motion: everything runs at `scale` of its speed for `seconds` of real time. Off with the Hit-stop setting, like the
## stop itself, and a hit-stop in the middle of one gives way to it again. `ease`: seconds it takes to get there. Over 1 it is
## fast motion, and a second one takes over from the first: slow for the wait, then fast for the blow.
static func slow(scale: float, seconds: float, ease := 0.0) -> void:
	GameSettings.ensure()
	var feel := _instance()
	if not GameSettings.hit_stop or feel == null:
		return
	feel._slow_from = Engine.time_scale if feel._stop_left <= 0.0 else 1.0
	feel._slow_left = seconds
	feel._slow_scale = scale
	feel._slow_ease = ease
	feel._slow_gone = 0.0
	if feel._stop_left <= 0.0 and ease <= 0.0:
		Engine.time_scale = scale


## How fast things should be going just now.
func _slow_now() -> float:
	if _slow_left <= 0.0:
		return 1.0
	return _slow_scale if _slow_gone >= _slow_ease else lerpf(_slow_from, _slow_scale, _slow_gone / _slow_ease)


## Plays a rumble profile from RUMBLES on every pad, scaled by the Rumble setting and by `scale`.
## A new profile replaces one still playing.
static func rumble(profile: StringName, scale := 1.0) -> void:
	if not RUMBLES.has(profile):
		push_warning("Feel: no rumble profile %s" % profile)
		return
	var strength := GameSettings.rumble_strength() * scale
	if strength <= 0.0 or Input.get_connected_joypads().is_empty():
		return
	var feel := _instance()
	if feel:
		feel._play_rumble(RUMBLES[profile], strength)


## A one-off buzz on every pad, scaled by the Rumble setting: for scripts with their own buzzes.
static func vibrate(weak: float, strong: float, seconds: float) -> void:
	var strength := GameSettings.rumble_strength()
	if strength <= 0.0:
		return
	for pad in Input.get_connected_joypads():
		Input.start_joy_vibration(pad, clampf(weak * strength, 0.0, 1.0), clampf(strong * strength, 0.0, 1.0), seconds)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 1.0
	_noise.seed = randi()
	_frame_scale = Engine.time_scale
	get_tree().process_frame.connect(func() -> void: _frame_scale = Engine.time_scale)


func _process(delta: float) -> void:
	# Real time, so a hit-stop doesn't freeze the shake or its own ending.
	var gone := real(delta)
	if _slow_left > 0.0:
		_slow_left -= gone
		_slow_gone += gone
		if _stop_left <= 0.0:
			Engine.time_scale = _slow_now()
	if _stop_left > 0.0:
		_stop_left -= gone
		if _stop_left <= 0.0:
			Engine.time_scale = _slow_now()
	_t += gone
	_apply_shake()
	_trauma = maxf(_trauma - SHAKE_DECAY * gone, 0.0)


## What the shake last added to the 2D camera, and what it left the camera at.
var _on_camera := false
var _put_zoom := 1.0
var _put_offset := Vector2.ZERO
var _left_zoom := Vector2.ONE
var _left_offset := Vector2.ZERO


func _apply_shake() -> void:
	var viewport := get_viewport()
	var camera := viewport.get_camera_2d()
	if camera != _camera:
		if is_instance_valid(_camera) and _on_camera:
			_camera.offset -= _put_offset
			_camera.zoom /= _put_zoom
		_camera = camera
		_on_camera = false
	# Squared, so small shakes stay small and big ones kick.
	var power := _trauma * _trauma
	var reach := SHAKE_PIXELS * power
	var wobble := Vector2(_noise.get_noise_2d(_t * 28.0, 0.0), _noise.get_noise_2d(0.0, _t * 28.0)) * reach
	var view := viewport.get_visible_rect().size
	# Zoomed in just enough that moving by `reach` never shows past the painting.
	var cover := 1.0 + SHAKE_COVER * reach / maxf(view.y * 0.5, 1.0)
	if camera:
		# On top of the zoom and offset a cutscene has given the camera, never in place of them: anything it has set
		# since the last frame is its own, and what was left alone still has the last frame's shake to take off.
		if _on_camera:
			if camera.zoom.is_equal_approx(_left_zoom):
				camera.zoom /= _put_zoom
			if camera.offset.is_equal_approx(_left_offset):
				camera.offset -= _put_offset
		_on_camera = power > 0.0
		if _on_camera:
			_put_zoom = cover
			_put_offset = wobble
			camera.zoom *= cover
			camera.offset += wobble
			_left_zoom = camera.zoom
			_left_offset = camera.offset
		_moved_canvas = false
		return
	if power > 0.0:
		var centre := view * 0.5
		viewport.canvas_transform = Transform2D(0.0, Vector2(cover, cover), 0.0, centre * (1.0 - cover) + wobble)
		_moved_canvas = true
	elif _moved_canvas:
		viewport.canvas_transform = Transform2D.IDENTITY
		_moved_canvas = false


func _play_rumble(steps: Array, strength: float) -> void:
	_rumble_id += 1
	var id := _rumble_id
	for step: Array in steps:
		if id != _rumble_id:
			return
		var seconds: float = step[2]
		for pad in Input.get_connected_joypads():
			# A little longer than the step, so the motors don't drop out between steps.
			Input.start_joy_vibration(pad, clampf(step[0] * strength, 0.0, 1.0), clampf(step[1] * strength, 0.0, 1.0), seconds + 0.05)
		# The main loop's tree, not get_tree(): on first use this node isn't in the tree yet (it's added deferred),
		# and get_tree() there was null, which broke the fart that called it.
		var tree := Engine.get_main_loop() as SceneTree
		if tree == null:
			return
		await tree.create_timer(seconds, true, false, true).timeout
	if id == _rumble_id:
		for pad in Input.get_connected_joypads():
			Input.stop_joy_vibration(pad)
