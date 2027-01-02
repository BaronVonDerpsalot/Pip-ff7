class_name WoodFinale
extends WoodScene
## The old one's two scenes (THE-444). `meet`: his lamp comes up out of the mist like a moon, with him under it, the first time Pip comes into
## his clearing (wood_old). `end`: his jar hits the ground, everybody's stolen light goes home and the day comes in (wood_old_gone), and he
## gives Pip the jar. Both use the real Pip and the real old one: the wood (swamp_wood.gd) does the black at each end.
## The old one is the wood's child and this stands at the clearing's middle, so the two count from different places.
## `reels` is for the rounds in between: three seconds, straight out of play and back. Pictures: scratch/swamp_wood/finale_shot.tscn.

const TALL := 6.5                       ## metres, full of everybody's lights,
const SMALL := 2.3                      ## and without them
const PIP_AT := Vector2(0, 2)           ## from the middle of the clearing, as is everything here: he comes in from +z
const OLD_AT := Vector2(0, -5)
const SPOT := Vector2(1.2, -2.0)        ## where the jar lands
const HELD := Vector3(TALL * 0.2, TALL * 0.36, TALL * 0.34)   ## his jar, in his own metres
const UP_HIGH := Vector3(TALL * 0.26, TALL * 0.62, TALL * 0.2)    ## and as he reels
const RING := 14                        ## lamplighters round the clearing
const LIT_FROM := 6.1                   ## seconds into the ending at which the first of them has his light back,
const LIT_EACH := 0.24
const DAY_FROM := 7.4                   ## and at which the day starts to come in
const NOTES := [1.0, 1.125, 1.25, 1.5, 1.6667, 2.0, 2.25, 2.5, 3.0, 3.3333]   ## a scale with no wrong notes in it

var _ring: Array[LampCarrier] = []
var _ring_lit: Array[float] = []        ## when each of their lamps comes on
var _his := OmniLight3D.new()           ## the light of his jar
var _swarm: LightSwarm
var _day := 0.0                         ## how much of it has come in
var _t := 0.0
var _chimes := AudioStreamPlayer.new()
var _smash := AudioStreamPlayer.new()
var _hush := 0.0
var _had := 1.0                         ## what Firefly had left, before a scene made hers the small light


func _init(in_wood: SwampWood) -> void:
	wood = in_wood


func _ready() -> void:
	_his.light_color = Color(1.0, 0.86, 0.6)
	_his.visible = false
	add_child(_his)
	_chimes.stream = load("res://assets/audio/pokes/ting.ogg")
	_chimes.max_polyphony = 8
	_chimes.volume_db = -12.0
	add_child(_chimes)
	_smash.volume_db = -3.0
	add_child(_smash)


func _process(delta: float) -> void:
	if not playing:
		return
	_t += delta
	wood.scene_dark = 1.0 - _day
	var air := _cam.environment
	var live := wood._air()
	for what: String in ["ambient_light_color", "ambient_light_energy", "fog_light_color", "fog_density"]:
		air.set(what, live.get(what))
	air.background_color = Color(0.03, 0.05, 0.08).lerp(Color(0.72, 0.84, 0.86), smoothstep(0.0, 0.8, _day))
	if _hush < 0.0 and Music.current() != null:
		Music.current().hush(_hush)
	wood.old_one.reach(delta)
	for i in _ring.size():
		var c := _ring[i]
		c._lamp.visible = _t > _ring_lit[i]
		c.pose(delta, false)


## `hurt` rounds down: over Pip's shoulder, from in front of him, as it happens behind his back.
func reels(hurt: int) -> void:
	_t = 0.0
	_day = 1.0 - wood._dark
	_hush = 0.0
	_roll()
	_cam.fov = 58.0
	_had = wood.strength
	wood.strength = 0.35   # the one he has just fed her would fill it with orange
	wood.her_lamp.flare = 0.0
	var old := wood.old_one
	old.hot = 0.0
	old.clears(false)
	var pip := wood._pip()
	var to_him := (old.at - pip).normalized()
	if old.at.distance_to(pip) < 3.4:   # knocked back a step, or he is on top of Pip
		old.at = pip + to_him * 3.4
		old.position = wood.ground_at(old.at)
	old.rotation.y = atan2(-to_him.x, -to_him.y)
	wood.host._gait = "pip_idle"
	wood.host._anim.speed_scale = 1.0
	wood.host._anim.play("pip_idle")
	wood.host.pip.look.rotation.y = atan2(-to_him.x, -to_him.y)
	var her: Firefly3D = wood.host.firefly
	if her != null:
		her.stay = true
		her_at = wood.ground_at(pip + to_him.orthogonal() * 2.4) + Vector3.UP * 1.5
	var eye := pip
	for turn: float in [0.5, -0.5, 0.9, -0.9, 1.4, -1.4]:   # wherever there are no trees
		eye = pip - to_him.rotated(turn) * 4.2
		if wood.open_by(eye) > 0.6:
			break
	var here := Vector2(position.x, position.z)
	_shot(_on_ground(eye - here) + Vector3.UP * 0.7, _on_ground((pip + to_him * 1.6) - here) + Vector3.UP * 2.9, 0.0)
	old.crack(hurt)
	_his.visible = true
	_his.omni_range = 16.0
	_his.position = old.transform * Vector3(TALL * 0.26, TALL * 0.5, TALL * 0.45) - position
	_burst(hurt)
	Feel.rumble(&"fart", 1.0)
	while _t < 2.9 and not skipped:
		if _t < 1.5:   # he rears back with the jar held up and the lights going out of it
			var back := smoothstep(0.0, 0.25, _t)
			old._body.rotation.x = -0.35 * back + 0.06 * sin(_t * 17.0)
			old._lamp.position = HELD.lerp(UP_HIGH, back)
		else:
			old.down = 7.0
			old.pose(get_process_delta_time(), false)
			old._lamp.position.x = -TALL * 0.3   # not behind Pip
		_his.light_energy = 9.0 * (1.0 - smoothstep(1.6, 2.9, _t))
		await get_tree().process_frame
		if not is_inside_tree():
			return
	_cut()
	_his.visible = false
	wood.strength = _had
	wood.her_lamp.ate()
	old.clears(true)
	wood.scene_dark = -1.0


## Lights out of the jar and up into the dark.
func _burst(hurt: int) -> void:
	var spot := wood.old_one.transform * UP_HIGH - position
	var ways: Array = []
	for i in 45 * hurt:
		ways.append([spot, _away(spot), randf() * 1.2, 2.4 + randf() * 1.6, randf() * 7.0])
	_fly(ways)
	_sound("res://assets/audio/pokes/slam.ogg", 1.3)
	_scale_up(4 + hurt * 2, 0.16)


# --- The way in ---------------------------------------------------------------------------------------------------------

func meet() -> void:
	_set_out()
	_hush = -14.0
	var old := wood.old_one
	var home := to_wild(OLD_AT).y
	old._lamp.position = Vector3(TALL * 0.1, TALL * 1.22, TALL * 0.1)   # as high as he can hold it
	old.position.y = home - TALL * 1.3
	_cam.fov = 50.0
	_shot(_on_ground(Vector2(1.5, 6.2)) + Vector3.UP * 0.8, _on_ground(OLD_AT) + Vector3.UP * 2.0, 0.0)
	_his.light_energy = 2.0
	for i in RING:   # dark till they are all lit at once
		_ring_lit[i] = INF
	await wood._blink(true)
	var up := _moving()
	up.tween_property(old, "position:y", home - TALL * 0.92, 3.4).set_trans(Tween.TRANS_SINE)
	await _quiet(2.6, 0.03)
	await _say("wood_old", func(text: String) -> void:
		if text.begins_with("Somebody"):
			_moving().tween_property(old, "position:y", home - TALL * 0.68, 2.2).set_trans(Tween.TRANS_SINE)
		elif text.begins_with("That jar"):
			_shot(_on_ground(OLD_AT) + Vector3(2.4, TALL * 0.5, 5.4), _on_ground(OLD_AT) + Vector3(0.8, TALL * 0.55, 0), 0.16)
		elif text.begins_with("Big ones"):
			_on_pip()
	, {"There's LOADS": _rises})
	await _quiet(0.9, 0.02)
	await _leave()


func _rises() -> void:
	var old := wood.old_one
	var home := to_wild(OLD_AT).y
	var up := _moving()
	up.tween_property(old, "position:y", home, 3.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	up.parallel().tween_property(old._lamp, "position", HELD, 3.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	up.parallel().tween_property(_his, "light_energy", 6.0, 3.6)
	Feel.rumble(&"fart", 0.5)
	_sound("res://assets/audio/rooms/creak.ogg", 0.5)
	await _quiet(3.8, 0.0)
	for i in RING:
		_ring_lit[i] = _t + 0.05 * ((i * 5) % RING)
	_shot(_on_ground(Vector2(2.2, 9.5)) + Vector3.UP * 2.4, _on_ground(OLD_AT) + Vector3.UP * 3.0, 0.05)
	_sound("res://assets/audio/rooms/whoomph.ogg", 0.8)
	await _quiet(2.0, 0.04)


# --- The end ------------------------------------------------------------------------------------------------------------

func end() -> void:
	_set_out()
	_hush = -24.0
	var old := wood.old_one
	var base := _on_ground(OLD_AT)
	var spot := _on_ground(SPOT) + Vector3.UP * 0.5
	old.freed = false
	old.down = 0.0
	old.crack(SwampWood.OLD_NEEDS)
	for i in RING:
		_ring_lit[i] = LIT_FROM + LIT_EACH * ((i * 5) % RING)
	_cam.fov = 50.0
	_follows(0.0)
	_t = 0.0
	await wood._blink(true)
	_t = 0.0
	var landed := false
	var shrunk := false
	var rung := 0
	while _t < 11.5 and not skipped:
		old.pose(get_process_delta_time(), false)
		old._body.rotation.x = 0.1 + 0.12 * sin(_t * 2.6)   # he sways, and the jar goes up, and comes down
		var fall := clampf((_t - 0.9) / 0.5, 0.0, 1.0)
		var held := Vector3(TALL * 0.15, TALL * (0.55 + 0.07 * smoothstep(0.0, 0.9, _t)), TALL * 0.21)
		old._lamp.position = held.lerp((spot - base) / old.scale.x, fall * fall)
		old.holds(roundi(14.0 * (1.0 - smoothstep(3.0, 6.0, _t))))
		old._halo.modulate.a = 0.8 * (1.0 - smoothstep(6.0, 8.0, _t))
		if fall >= 1.0 and not landed:
			landed = true
			_fly(_homeward(spot))
			_sound("res://assets/audio/pokes/slam.ogg", 0.8)
			Feel.rumble(&"fart", 1.0)
		if _t > 8.0 and not shrunk:
			shrunk = true
			old._lamp.visible = false
			_sound("res://assets/audio/pokes/deflate.ogg", 1.0)
		old.scale = Vector3.ONE * lerpf(1.0, SMALL / TALL, smoothstep(8.0, 9.6, _t))
		while rung < RING and _t > LIT_FROM + LIT_EACH * rung:
			_chimes.pitch_scale = NOTES[rung % NOTES.size()] * (0.5 if rung < NOTES.size() else 1.0)
			_chimes.play()
			_freed(_ring[(rung * 3) % RING])   # (i * 5) % 14 turned round
			rung += 1
		_day = 0.9 * smoothstep(DAY_FROM, 11.2, _t)
		if _t > 4.0:
			_hush = minf(0.0, _hush + get_process_delta_time() * 6.0)
		_his.position = old.position - position + old._lamp.position * old.scale.x + Vector3(0.0, 0.6, 1.6)
		_his.light_energy = (5.0 + 9.0 * smoothstep(2.5, 4.5, _t)) * (1.0 - smoothstep(6.5, 8.5, _t))
		_his.omni_range = 14.0 + 12.0 * smoothstep(2.5, 4.5, _t)
		_follows(smoothstep(2.6, 8.0, _t))
		await get_tree().process_frame
		if not is_inside_tree():
			return
	await _hands_over()
	await _leave()


## One long move, back and up.
func _follows(k: float) -> void:
	var eye := _on_ground(Vector2(lerpf(1.3, 3.0, k), lerpf(5.6, 14.5, k))) + Vector3.UP * lerpf(0.7, 4.0, k)
	_shot(eye, _on_ground(OLD_AT) + Vector3.UP * lerpf(2.9, 4.8, k), 0.0)


## Nine each for those standing there, and the rest over the trees to whoever they belong to. One goes first, by itself.
func _homeward(spot: Vector3) -> Array:
	var ways: Array = [[spot, spot + Vector3(-1.0, 5.0, 2.0), 0.0, 2.6, 0.5]]
	for i in RING:
		for k in 9:
			ways.append([spot, _ring[i].position + Vector3.UP * 1.5, _ring_lit[i] - 3.5 + randf() * 0.5, 1.6 + randf() * 0.4, 5.0 + randf() * 5.0])
	for i in 420:
		ways.append([spot, _away(spot), 1.5 + 4.0 * pow(randf(), 0.8), 2.2 + randf() * 1.6, randf() * 7.0])
	return ways


func _hands_over() -> void:
	if skipped:
		return
	var old := wood.old_one
	_day = 0.9
	old.freed = true
	old.position = to_wild(PIP_AT + Vector2(0.1, -1.9))
	old.rotation.y = 1.9   # anywhere but at him
	old._body.rotation.x = 0.0
	old._lamp.visible = true
	old.crack(0)
	old.holds(1)
	var jar := _on_ground(PIP_AT + Vector2(0.25, -0.95)) + Vector3.UP * 0.95   # held out to one side
	old._lamp.global_position = to_global(jar)
	old._halo.modulate.a = 0.3
	wood.her_lamp.ate()
	for c in _ring:
		c.rotation.y += PI * 0.9   # so is everybody
	_cam.fov = 42.0
	_both(5.5)
	await _quiet(1.4, 0.03)
	await _say("wood_old_gone", func(text: String) -> void:
		if text.begins_with("There's one left"):
			_shot(jar + Vector3(1.1, 0.35, -0.75), jar + Vector3(-0.1, 0.0, 0.25), 0.12)
		elif text.begins_with("He says"):
			_both(4.9)
	, {"I look like": _takes_it})
	await _quiet(1.6, 0.02)


## The two of them from the side, with the jar between them.
func _both(far: float) -> void:
	var mid := _on_ground(PIP_AT + Vector2(0.0, -0.85)) + Vector3.UP * 1.25
	_shot(mid + Vector3(far, 0.35, 0.5), mid)


func _takes_it() -> void:
	wood.old_one._lamp.visible = false
	wood.take_jar()
	wood.host.pip.look.rotation.y = 0.0   # off, the way he came
	_shot(_on_ground(PIP_AT + Vector2(2.9, 2.9)) + Vector3.UP * 1.3, _on_ground(PIP_AT + Vector2(0.3, 0.0)) + Vector3.UP * 1.2)
	await _quiet(1.3, 0.02)


# --- Both of them -------------------------------------------------------------------------------------------------------

func _set_out() -> void:
	_t = 0.0
	_day = 0.0
	wood.scene_dark = 1.0
	_had = wood.strength
	wood.strength = 0.42   # hers is the small one, for now
	var host := wood.host
	host.place_pip(to_wild(PIP_AT), PI)
	host._gait = "pip_idle"
	host._anim.speed_scale = 1.0
	host._anim.play("pip_idle")
	var old := wood.old_one
	old.clears(false)
	old.at = Vector2(position.x, position.z) + OLD_AT
	old.position = wood.ground_at(old.at)
	old.rotation = Vector3.ZERO
	old.down = 0.0
	old.hot = 0.0
	old.pose(1.0, false)
	for r: Dictionary in wood._roamers:
		(r["c"] as Node3D).visible = false
	_ring_lit.clear()
	for i in RING:
		var a := lerpf(-2.2, 2.2, i / float(RING - 1))
		var c := LampCarrier.new(2.1 + 0.25 * (i % 3))
		c.at = OLD_AT + Vector2(0, 3) + Vector2(sin(a), -cos(a)) * (9.5 + 2.5 * fposmod(i * 0.62, 1.0))
		c.position = _on_ground(c.at)
		c.rotation.y = atan2(-c.at.x, 1.0 - c.at.y)
		c._lamp.visible = false
		add_child(c)
		_ring.append(c)
		_ring_lit.append(INF)
	var her: Firefly3D = host.firefly
	if her != null:
		her.stay = true
		her_at = to_wild(PIP_AT + Vector2(-1.8, -0.1)) + Vector3.UP * 1.3
		her.jump_to(wood.to_global(her_at))
		her.settle()
		her.watches = old.global_position + Vector3.UP * 3.0
	_his.visible = true
	_his.omni_range = 16.0
	_his.position = old.position - position + Vector3(TALL * 0.2, TALL * 0.55, TALL * 0.5)
	_roll()


## Into the black, and everything back where it belongs.
func _leave() -> void:
	if not is_inside_tree():
		return
	await wood._blink()
	_cut()
	_hush = 0.0
	wood.old_one.clears(true)
	wood.scene_dark = -1.0
	wood.strength = _had
	_his.visible = false
	for c in _ring:
		c.queue_free()
	_ring.clear()
	if _swarm != null:
		_swarm.queue_free()
		_swarm = null
	for r: Dictionary in wood._roamers:
		(r["c"] as Node3D).visible = true


## A spot on the ground, in the wood's metres.
func to_wild(p: Vector2) -> Vector3:
	return wood.ground_at(Vector2(position.x, position.z) + p)


func _on_pip() -> void:
	var at := _on_ground(PIP_AT) + Vector3.UP * 0.95
	_shot(at + Vector3(0.9, -0.1, -2.1), at)


func _freed(c: LampCarrier) -> void:
	c.freed = true


func _away(spot: Vector3) -> Vector3:
	var a := randf() * TAU
	return spot + Vector3(cos(a) * 24.0, 10.0 + randf() * 16.0, sin(a) * 24.0)


func _fly(ways: Array) -> void:
	if _swarm != null:
		_swarm.queue_free()
	_swarm = LightSwarm.new()
	add_child(_swarm)
	_swarm.fly(ways, 0.34)


func _sound(path: String, pitch: float) -> void:
	_smash.stream = load(path)
	_smash.pitch_scale = pitch
	_smash.play()


func _scale_up(notes: int, apart: float) -> void:
	for i in notes:
		_chimes.pitch_scale = NOTES[i % NOTES.size()]
		_chimes.play()
		await get_tree().create_timer(apart).timeout
		if not is_inside_tree():
			return
