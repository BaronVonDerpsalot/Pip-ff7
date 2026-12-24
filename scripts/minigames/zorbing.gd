extends Minigame3D
## Pip goes zorbing (THE-288): spread-eagled in a frosted ball, down a hill with streams, sheep, bumper mushrooms and
## open edges. The course is ZorbCourse, the scenery ZorbSet. The ball is moved by hand rather than by the physics
## engine, so its feel is the few numbers below.
## Controls: move_* leans (stick or a tilting cartridge: left and right steer, up is faster, down brakes); talk
## starts, and in the run spends beans' gas on a fart puff that pushes and hops; ui_cancel leaves from the cards.

const BALL_SHADER := preload("res://scripts/minigames/zorb_ball.gdshader")
const FART := preload("res://assets/pip/fart.wav")
const SPLASH := preload("res://assets/audio/skim/plop.ogg")
const RADIUS := 1.25
const BEST_FLAG := "zorb_best"  # seconds, lower is better
const DONE_FLAG := "zorb_done"
## Gravity along the slope, and in the air.
const SLOPE_PULL := 15.0
const FALL := 19.0
const RAMP_SPEED := 10.5
const PUFF_COST := 0.34
const SHEEP_REACH := 1.0
const MUSHROOM_REACH := 0.9
## Seconds added to the clock for going off the hill.
const FALL_PENALTY := 3.0
## Times that earn a medal, in seconds.
const GOLD := 42.0
const SILVER := 52.0
## Seconds past silver that the badger still calls close.
const NEARLY := 10.0
## Seconds the finish card ignores the button: a puff on the line isn't an answer to it.
const CARD_GUARD := 0.8
## The line across the top that shows how far down the hill he is.
const TRACK := Rect2(610, 84, 700, 14)

## Drag that sets the top speed (bigger is slower).
@export var drag := 0.0068
## Sideways push from a full lean.
@export var steer_accel := 19.0
## Share of a bend that throws the ball outward.
@export var bend_pull := 0.62

var state := "title"  # title, count, run, done
var s := 2.0
var u := 0.0
var y := 0.0
var vs := 0.0
var vu := 0.0
var vy := 0.0
var grounded := true
var gas := 1.0
var time := 0.0
var got := 0
var falls := 0
## A probe's hands: steers for itself.
var autopilot := false

var _fallen := -1.0
var _done_for := 0.0
var _kick := 0.0         # 1 as a puff goes off: the view widens and settles
var _count := 0.0
var _spin := 0.0
var _squash := 0.0
var _shock := 0.0
var _t := 0.0
var _best := 0
var _pad := false
var _beans: Array[Node3D] = []
var _ball: Node3D
var _shell: MeshInstance3D
var _rider: Node3D
var _pip: ZorbPip
var _shadow: MeshInstance3D
var _puffs: CPUParticles3D
var _cam := Vector3.ZERO
var _look := Vector3.ZERO
var _lean := 0.0
var _rumble_player: AudioStreamPlayer

var _card: Control
var _card_title: Label
var _card_sponsor: Label
var _card_body: Label
var _card_prompt: Label
var _big: Label
var _hud: Control
var _hud_time: Label
var _hud_beans: Label
var _gas_fill: ColorRect
var _gas_name: Label
var _track_dot: Panel


func enter(p_host: Node, p_anchor: Transform3D) -> void:
	super(p_host, p_anchor)
	add_child(CartridgeTilt.new())  # this game is steered by tipping the cartridge
	_best = int(GameState.get_flag(BEST_FLAG, 0))
	_beans = ZorbSet.build(self)
	if host is MinigameArena:
		ZorbSet.air((host as MinigameArena).environment)
	_build_ball()
	_build_hud()
	_build_sounds()
	MinigameAssist.apply(self)
	_reset()
	_title_card()


func exit() -> Dictionary:
	return {"best": _best} if _best > 0 else {}


func camera_mark() -> Dictionary:
	if state == "title":
		# Close up on the ball, for the portrait.
		var ball := _ball.position
		return {"position": ball + Vector3(0.0, 0.5, 5.0), "look_at": ball + Vector3(0.0, -0.1, 0.0), "fov": 56.0, "glide": 1.4}
	# The faster he goes the wider it is, and a puff widens it more.
	return {"position": _cam, "look_at": _look, "fov": 60.0 + clampf((vs - 8.0) / 16.0, 0.0, 1.0) * 9.0 + _kick * 7.0, "glide": 1.4}


func _build_ball() -> void:
	_ball = Node3D.new()
	add_child(_ball)
	_rider = Node3D.new()
	_ball.add_child(_rider)
	_pip = ZorbPip.new()
	_pip.scale = Vector3.ONE * 0.44
	_rider.add_child(_pip)
	var sphere := SphereMesh.new()
	sphere.radius = RADIUS
	sphere.height = RADIUS * 2.0
	sphere.radial_segments = 48
	sphere.rings = 24
	var mat := ShaderMaterial.new()
	mat.shader = BALL_SHADER
	_shell = ZorbSet.mesh_node(_ball, sphere, mat, Vector3.ZERO)

	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.02
	var shade := StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.albedo_color = Color(0.05, 0.1, 0.02, 0.35)
	_shadow = ZorbSet.mesh_node(self, disc, shade, Vector3.ZERO)

	_puffs = CPUParticles3D.new()
	_puffs.emitting = false
	_puffs.one_shot = true
	_puffs.amount = 18
	_puffs.lifetime = 1.1
	_puffs.explosiveness = 0.85
	_puffs.local_coords = false
	var cloud := SphereMesh.new()
	cloud.radius = 0.25
	cloud.height = 0.5
	cloud.radial_segments = 8
	cloud.rings = 5
	var green := StandardMaterial3D.new()
	green.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	green.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	green.albedo_color = Color(0.62, 0.80, 0.25, 0.35)
	cloud.material = green
	_puffs.mesh = cloud
	_puffs.direction = Vector3(0, 0.3, 1)
	_puffs.spread = 35.0
	_puffs.initial_velocity_min = 3.0
	_puffs.initial_velocity_max = 8.0
	_puffs.gravity = Vector3(0, 1.0, 0)
	_puffs.scale_amount_min = 0.5
	_puffs.scale_amount_max = 1.4
	add_child(_puffs)


func _reset() -> void:
	s = 2.0
	u = 0.0
	y = ZorbCourse.ground(s)
	vs = 0.0
	vu = 0.0
	vy = 0.0
	grounded = true
	gas = 1.0
	time = 0.0
	got = 0
	falls = 0
	_fallen = -1.0
	_lean = 0.0
	for bean in _beans:
		bean.visible = true
	_ball.basis = Basis.IDENTITY
	_shell.basis = Basis.IDENTITY
	_place(0.0)
	_follow(1.0)


func start_run() -> void:
	_reset()
	state = "count"
	_count = 3.0
	_card.visible = false
	_hud.visible = true
	(get_node("Start") as Node3D).visible = true
	(get_node("Finish") as Node3D).visible = true


func _title_card() -> void:
	state = "title"
	(get_node("Start") as Node3D).visible = false
	_hud.visible = false
	_big.text = ""
	_card.visible = true
	_card_title.text = "PIP GOES ZORBING"
	_card_sponsor.text = "sponsored by Red Letter Days"
	var best := "  ·  Best %d s" % _best if _best > 0 else ""
	_card_body.text = "Lean to steer (stick, keys or tip the cartridge). Lean back to brake.\nGrab beans, then blow to puff and hop. Mind the streams.%s" % best
	_prompt()


func _finish() -> void:
	state = "done"
	_done_for = 0.0
	(get_node("Finish") as Node3D).visible = false
	var secs := int(ceil(time))
	var medal := "Gold" if time <= GOLD else ("Silver" if time <= SILVER else "Participation")
	MinigameLink.went("great" if time <= GOLD else "won" if time <= SILVER else "close" if time <= SILVER + NEARLY else "low", secs)
	var beat := _best == 0 or secs < _best
	if beat:
		_best = secs
		GameState.set_flag(BEST_FLAG, _best)
	GameState.set_flag(DONE_FLAG)
	WinFlourish.throw(self)
	_card.visible = true
	_hud.visible = false
	_card_title.text = "%s: %d seconds" % [medal, secs]
	_card_sponsor.text = "A new best." if beat else "Best: %d seconds" % _best
	if time > GOLD:
		_card_sponsor.text += "  Gold is %d." % int(GOLD) if time <= SILVER else "  Silver is %d." % int(SILVER)
	var lost := "Never left the hill." if falls == 0 else ("Left the hill once." if falls == 1 else "Left the hill %d times." % falls)
	_card_body.text = "%d of %d beans. %s" % [got, _beans.size(), lost]
	_prompt()
	finished.emit({"best": _best, "time": secs, "beans": got})


func _prompt() -> void:
	var go := _puff_button()
	var again := "roll" if state == "title" else "go again"
	var leave := GameSettings.pad_button_name(JOY_BUTTON_B) if _pad else "Esc"
	_card_prompt.text = "%s to %s      %s to leave" % [go, again, leave]


## The button that rolls and puffs, as the player has it set. Space is the easiest of talk's keys to find.
func _puff_button() -> String:
	var names := GameSettings.binding_name(&"talk", _pad).split(" / ")
	return "Space" if names.has("Space") else names[0]


func _input(event: InputEvent) -> void:
	var pad := event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4)
	if pad != _pad and (pad or event is InputEventKey):
		_pad = pad
		if state == "title" or state == "done":
			_prompt()


func _unhandled_input(event: InputEvent) -> void:
	if state != "title" and state != "done":
		return
	if state == "done" and _done_for < CARD_GUARD:
		return
	if event.is_action_pressed("talk"):
		get_viewport().set_input_as_handled()
		start_run()
	elif event.is_action_pressed("ui_cancel") and MinigameLink.active():
		get_viewport().set_input_as_handled()
		MinigameLink.leave()


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_t += delta
	_done_for += delta
	_kick = move_toward(_kick, 0.0, delta * 1.6)
	match state:
		"count":
			_count -= delta
			_big.text = str(int(ceil(_count))) if _count > 0.0 else ""
			if _count <= 0.0:
				state = "run"
				vs = 6.0
				_big.text = "GO!"
				get_tree().create_tween().bind_node(self).tween_callback(func() -> void: _big.text = "").set_delay(0.7)
		"run":
			time += delta
			var lean := Input.get_vector("move_left", "move_right", "move_up", "move_down")
			if autopilot:
				lean = _steer_self()
			if Input.is_action_just_pressed("talk"):
				puff()
			step(delta, lean)
			if s >= ZorbCourse.LENGTH:
				_finish()
		"done":
			# Rolls on to a stop past the line.
			step(delta, Vector2(clampf(-u * 0.2 - vu * 0.3, -1.0, 1.0), 1.0))
	_place(delta)
	_follow(1.0 - exp(-delta * 7.0))
	_show_hud()
	for i in _beans.size():
		_beans[i].rotation.y = sin(_t * 2.5 + i) * 0.8  # rocks, so the painted face stays to the fore
	if host is MinigameArena:
		(host as MinigameArena).camera.rotate_object_local(Vector3.FORWARD, _lean * 0.07)
	_rumble_player.volume_db = linear_to_db(clampf(vs / 22.0, 0.0, 1.0) * 0.5 + 0.001) if grounded and state != "title" else -60.0
	_rumble_player.pitch_scale = 0.6 + vs * 0.04


## One step of the ball. `lean` is x right, y back (brake), as Input.get_vector gives it.
func step(delta: float, lean: Vector2) -> void:
	if _fallen >= 0.0:
		_fallen += delta
		vy -= FALL * delta
		y += vy * delta
		s += vs * delta * 0.4
		u += vu * delta * 0.6
		if _fallen > 1.3:
			_put_back()
		return
	_lean = lerpf(_lean, lean.x, 1.0 - exp(-delta * 6.0))
	var was_s := s
	var was_u := u
	var accel := SLOPE_PULL * ZorbCourse.slope(s) - drag * vs * vs
	if lean.y < 0.0:
		accel += -lean.y * 3.0
	else:
		accel -= lean.y * 9.0
	if not grounded:
		accel = 0.0
	var low := 0.0 if state == "done" else 4.0
	vs = maxf(vs + accel * delta, low)
	# The brakes give up on the run-in to a stream, so nobody crawls off the lip.
	if grounded and ZorbCourse.on_ramp(s):
		vs = maxf(vs, RAMP_SPEED)
	if state == "done":
		vs = maxf(vs - 9.0 * delta, 0.0)
	var grip := 1.0 if grounded else 0.45
	vu += (lean.x * steer_accel * grip - ZorbCourse.bend(s) * vs * vs * bend_pull * (1.0 if grounded else 0.0)) * delta
	vu -= vu * 1.9 * grip * delta
	s = minf(s + vs * delta, ZorbCourse.END - 3.0)
	u += vu * delta
	_height(delta, was_s)
	if _fallen >= 0.0:
		return
	_edges()
	_bumps()
	_collect(was_s)
	gas = minf(gas + 0.025 * delta, 1.0)
	_shell.global_rotate(Vector3.RIGHT, -(s - was_s) / RADIUS)
	_shell.global_rotate(Vector3.BACK, -(u - was_u) / RADIUS)


func _height(delta: float, was_s: float) -> void:
	var floor_y := ZorbCourse.ground(s)
	var over_gap := ZorbCourse.in_gap(s)
	if grounded:
		var rise := (floor_y - ZorbCourse.ground(was_s)) / delta
		# Off a lip or over a crest: the ground drops away faster than the ball can fall.
		if over_gap or floor_y < y + vy * delta - FALL * delta * delta - 0.03:
			grounded = false
		else:
			y = floor_y
			vy = rise
	if not grounded:
		vy -= FALL * delta
		y += vy * delta
		if not over_gap and y <= floor_y:
			if y < floor_y - 1.4:
				_fall()  # came up short, into the far bank
				return
			y = floor_y
			var hit := (floor_y - ZorbCourse.ground(s - 0.5)) * 2.0 * vs - vy
			if hit > 4.5:
				vy = hit * 0.42
				_bonk(clampf(hit / 14.0, 0.2, 1.0))
			else:
				grounded = true
				vy = 0.0
		elif over_gap and y < ZorbCourse.base_height(s) - 2.6:
			_sound(SPLASH, 2.0, 0.6)
			_fall()


func _edges() -> void:
	var w := ZorbCourse.half_width(s)
	if ZorbCourse.railed(s) or MinigameAssist.easy() or state == "done":
		var room := w - RADIUS * 0.45
		if absf(u) > room:
			u = clampf(u, -room, room)
			if absf(vu) > 3.0:
				_bonk(clampf(absf(vu) / 12.0, 0.15, 0.7))
			vu = -vu * 0.55
	elif absf(u) > w + 0.35 and y < ZorbCourse.ground(s) + 1.0:
		_fall()


func _bumps() -> void:
	if y > ZorbCourse.ground(s) + 1.7:
		return  # hopped it
	for p: Array in ZorbCourse.SHEEP:
		_bounce(p[0], p[1], SHEEP_REACH, 0.75, 0.55)
	for p: Array in ZorbCourse.MUSHROOMS:
		_bounce(p[0], p[1], MUSHROOM_REACH, 1.0, 0.8)


## Bounces off a thing at (at_s, at_u): `spring` sends the ball away faster or slower than it came, `keeps` is the
## share of its downhill speed left after a square hit.
func _bounce(at_s: float, at_u: float, reach: float, spring: float, keeps: float) -> void:
	var off := Vector2(u - at_u, s - at_s)
	var near := reach + RADIUS * 0.7
	if off.length_squared() >= near * near:
		return
	var out := off.normalized() if off.length() > 0.01 else Vector2(1, 0)
	var v := Vector2(vu, vs)
	var toward := v.dot(out)
	if toward < 0.0:
		var square := absf(out.y)
		v -= out * toward * (1.0 + spring)
		v.x += out.x * 5.0 * spring
		vu = v.x
		vs = maxf(vs * lerpf(1.0, keeps, absf(out.y)), 5.0)
		vy = 5.0 * spring
		grounded = false
		_bonk(0.8)
	u = at_u + out.x * near
	if out.y > 0.0:
		s = maxf(s, at_s + out.y * near)


func _collect(was_s: float) -> void:
	var at := ZorbCourse.world(s, u, y + RADIUS)
	for i in _beans.size():
		var bean := _beans[i]
		if not bean.visible:
			continue
		var bs := -bean.position.z
		if bs < was_s - 1.6 or bs > s + 1.6:
			continue
		if absf(bean.position.x - at.x) < RADIUS + 0.45 and absf(bean.position.y - at.y) < RADIUS + 0.6:
			bean.visible = false
			got += 1
			gas = minf(gas + 0.14, 1.0)
			_pop(_hud_beans)
			_sound(_tone(740.0 + (got % 8) * 60.0, 0.12, 0.0), -10.0, 1.0)


## A fart: a shove downhill and a hop. It works in mid-air too, which is how streams get rescued.
func puff() -> bool:
	if gas < PUFF_COST or _fallen >= 0.0:
		_sound(FART, -16.0, 2.4)  # a sad little one
		return false
	gas -= PUFF_COST
	vs += 6.5
	_kick = 1.0
	vy = maxf(vy, 0.0) + (7.0 if grounded else 4.0)
	grounded = false
	_shock = 1.0
	_puffs.position = ZorbCourse.world(s - 1.3, u, y + RADIUS)
	_puffs.restart()
	_sound(FART, 0.0, randf_range(0.85, 1.15))
	Feel.rumble(&"fart")
	return true


func _fall() -> void:
	if _fallen >= 0.0:
		return
	_fallen = 0.0
	falls += 1
	var lost := FALL_PENALTY if not MinigameAssist.easy() else 1.0
	time += lost
	_pop(_hud_time)
	grounded = false
	_shock = 1.0
	Feel.rumble(&"hurt")
	_big.text = "OH NO\n+%d s" % int(lost)


func _put_back() -> void:
	s = ZorbCourse.checkpoint_before(s - 1.0) + 2.0
	u = 0.0
	y = ZorbCourse.ground(s) + 4.0
	vs = 9.0
	vu = 0.0
	vy = 0.0
	gas = maxf(gas, PUFF_COST)
	grounded = false
	_fallen = -1.0
	_big.text = ""
	_follow(1.0)


func _bonk(strength: float) -> void:
	_squash = maxf(_squash, strength)
	_shock = maxf(_shock, strength)
	_sound(_tone(150.0, 0.25, 130.0), -6.0 + strength * 4.0, 1.3 - strength * 0.4)
	Feel.rumble(&"hit", strength)


func _place(delta: float) -> void:
	_ball.position = ZorbCourse.world(s, u, y + RADIUS)
	_squash = move_toward(_squash, 0.0, delta * 3.0)
	var wobble := _squash * 0.22 * cos(_t * 30.0)
	_shell.scale = Vector3(1.0 + wobble, 1.0 - wobble, 1.0 + wobble)
	# He cartwheels as the ball goes, faster with speed, the other way when it drifts left.
	var turn := 0.0
	if state == "run" or state == "done":
		turn = clampf(vs * 0.2, 0.0, 4.6) * (1.0 if vu >= -1.5 else -1.0)
	_spin = wrapf(_spin + turn * delta, -PI, PI)
	if state == "done" and vs < 1.0:
		_spin = lerp_angle(_spin, PI, 1.0 - exp(-delta * 4.0))  # comes to rest on his head
	if state == "title":
		_spin = sin(_t * 0.9) * 0.09
	_rider.rotation = Vector3(sin(_t * 5.0) * 0.12 * clampf(vs / 20.0, 0.0, 1.0), 0.0, _spin)
	_shock = move_toward(_shock, 0.0, delta * 0.8)
	_pip.shock = maxf(_shock, clampf((vs - 17.0) / 6.0, 0.0, 0.7))
	_pip.wind = clampf(vs / 22.0, 0.0, 1.0)
	_pip.pose(delta)
	var under := ZorbCourse.ground(s)
	_shadow.visible = _fallen < 0.0 and not ZorbCourse.in_gap(s)
	_shadow.position = ZorbCourse.world(s, u, under + 0.06)
	_shadow.rotation.x = -atan(ZorbCourse.slope(s))
	_shadow.scale = Vector3.ONE * clampf(1.1 - (y - under) * 0.12, 0.4, 1.1)


func _follow(k: float) -> void:
	var eye := Vector3(lerpf(ZorbCourse.centre(s - 8.0), ZorbCourse.centre(s) + u, 0.72), 0.0, -(s - 8.2))
	eye.y = maxf(ZorbCourse.base_height(s - 8.2), ZorbCourse.base_height(s)) + 4.6
	var at := Vector3(lerpf(ZorbCourse.centre(s + 7.0), ZorbCourse.centre(s) + u, 0.6), ZorbCourse.base_height(s + 5.0) + 1.4, -(s + 5.0))
	if _fallen >= 0.0:
		at = _ball.position  # watches him go
		eye = _cam
	_cam = _cam.lerp(eye, k)
	_look = _look.lerp(at, k)


func _steer_self() -> Vector2:
	var want := 0.0
	# Round whatever is coming, and after beans otherwise.
	var clear := true
	for list: Array in [ZorbCourse.SHEEP, ZorbCourse.MUSHROOMS]:
		for p: Array in list:
			if p[0] > s and p[0] < s + 16.0:
				want = -2.8 if float(p[1]) >= 0.0 else 2.8
				clear = false
	if clear:
		for bean in _beans:
			var bs := -bean.position.z
			if bean.visible and bs > s + 2.0 and bs < s + 18.0:
				want = bean.position.x - ZorbCourse.centre(bs)
				break
	var x := (want - u) * 0.35 - vu * 0.22 + ZorbCourse.bend(s + 4.0) * vs * vs * bend_pull / steer_accel
	return Vector2(clampf(x, -1.0, 1.0), -0.3)


func _show_hud() -> void:
	if not _hud.visible:
		return
	_hud_time.text = "%.1f s" % time
	_hud_beans.text = "Beans %d" % got
	_gas_fill.size.x = 396.0 * gas
	var ready := gas >= PUFF_COST
	_gas_fill.color = Color(0.62, 0.85, 0.25) if ready else Color(0.6, 0.6, 0.55)
	_gas_name.text = "%s: puff and hop" % _puff_button() if ready else "Out of puff: find beans"
	_track_dot.position.x = TRACK.position.x + TRACK.size.x * clampf(s / ZorbCourse.LENGTH, 0.0, 1.0) - _track_dot.size.x * 0.5


## A word on the HUD jumps when what it counts changes.
func _pop(label: Label) -> void:
	HudPop.pop(label, 1.3)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.size = Vector2(1920, 1080)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	_hud = Control.new()
	root.add_child(_hud)
	_hud_time = _label(_hud, 60, Rect2(100, 60, 500, 80), HORIZONTAL_ALIGNMENT_LEFT)
	_hud_beans = _label(_hud, 60, Rect2(1320, 60, 500, 80), HORIZONTAL_ALIGNMENT_RIGHT)
	var gas_back := ColorRect.new()
	gas_back.color = Color(0, 0, 0, 0.45)
	gas_back.position = Vector2(760, 970)
	gas_back.size = Vector2(400, 34)
	_hud.add_child(gas_back)
	_gas_fill = ColorRect.new()
	_gas_fill.position = Vector2(762, 972)
	_gas_fill.size = Vector2(396, 30)
	_hud.add_child(_gas_fill)
	# How much each puff costs, marked on the bar.
	for i in [1, 2]:
		var mark := ColorRect.new()
		mark.color = Color(0, 0, 0, 0.55)
		mark.position = Vector2(762 + 396.0 * PUFF_COST * i, 972)
		mark.size = Vector2(4, 30)
		_hud.add_child(mark)
	_gas_name = _label(_hud, 36, Rect2(560, 912, 800, 50))
	_build_track()

	_big = _label(root, 150, Rect2(0, 220, 1920, 400))
	_card = Control.new()
	root.add_child(_card)
	var panel := ColorRect.new()
	panel.color = Color(0.03, 0.05, 0.1, 0.62)
	panel.position = Vector2(360, 820)
	panel.size = Vector2(1200, 230)
	_card.add_child(panel)
	_card_title = _label(root, 96, Rect2(0, 50, 1920, 130))
	_card_title.reparent(_card)
	_card_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.4))
	_card_sponsor = _label(_card, 44, Rect2(0, 172, 1920, 60))
	_card_sponsor.add_theme_color_override("font_color", Color(1.0, 0.55, 0.55))
	_card_body = _label(_card, 36, Rect2(360, 832, 1200, 140))
	_card_prompt = _label(_card, 44, Rect2(360, 975, 1200, 60))


func _build_track() -> void:
	var line := Panel.new()
	line.position = TRACK.position
	line.size = TRACK.size
	line.add_theme_stylebox_override("panel", _round(Color(0.08, 0.06, 0.05, 0.55), 7))
	_hud.add_child(line)
	for c: float in ZorbCourse.CHECKPOINTS.slice(1):
		var post := Panel.new()
		post.size = Vector2(6, 22)
		post.position = Vector2(TRACK.position.x + TRACK.size.x * c / ZorbCourse.LENGTH - 3.0, TRACK.position.y - 4.0)
		post.add_theme_stylebox_override("panel", _round(Color(1.0, 0.97, 0.9, 0.8), 3))
		_hud.add_child(post)
	_track_dot = Panel.new()
	_track_dot.size = Vector2(34, 34)
	_track_dot.position = TRACK.position + Vector2(0, TRACK.size.y * 0.5 - 17.0)
	var ball := _round(Color(1.0, 0.72, 0.6), 17)
	ball.set_border_width_all(5)
	ball.border_color = Color(1.0, 1.0, 1.0, 0.95)
	_track_dot.add_theme_stylebox_override("panel", ball)
	_hud.add_child(_track_dot)


func _round(colour: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(radius)
	return box


func _label(parent: Control, font_size: int, rect: Rect2, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color(1.0, 0.97, 0.9))
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.05, 0.9))
	l.add_theme_constant_override("outline_size", maxi(10, font_size / 6))
	parent.add_child(l)
	return l


func _build_sounds() -> void:
	# The ball on the grass: a looped second of soft noise, louder and higher the faster it goes.
	var data := PackedByteArray()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var last := 0.0
	for i in 22050:
		last = lerpf(last, rng.randf_range(-1.0, 1.0), 0.06)
		var v := int(clampf(last * 2.2, -1.0, 1.0) * 9000.0)
		data.append(v & 0xff)
		data.append((v >> 8) & 0xff)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = 22050
	wav.data = data
	_rumble_player = AudioStreamPlayer.new()
	_rumble_player.stream = wav
	_rumble_player.bus = GameSettings.bus("Effects")
	_rumble_player.volume_db = -60.0
	add_child(_rumble_player)
	_rumble_player.play()


## A short plucked note that slides down by `drop` Hz: beans and boings.
func _tone(hz: float, seconds: float, drop: float) -> AudioStreamWAV:
	var n := int(22050 * seconds)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		var k := float(i) / n
		phase += TAU * (hz - drop * k) / 22050.0
		data.encode_s16(i * 2, int(sin(phase) * (1.0 - k) * (1.0 - k) * 14000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	wav.data = data
	return wav


func _sound(stream: AudioStream, volume_db: float, pitch: float) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.bus = GameSettings.bus("Effects")
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
