class_name WoodCamp
extends WoodScene
## A camp in the Swamp Wood (THE-444): a fire in a ring of stones with a log beside it, and what happens when Pip stops there for Firefly to rest.
## The first rest tells what a camp is for (lines/wood.txt, wood_camp1), the last one before the old one has the horse in it (wood_camp2), and any
## other is a few seconds with no words. Cancel or Menu skips any of them, and Talk a wordless one.
## The wood (swamp_wood.gd) does the black at each end and the resting itself: `rest` only plays.
## Pip is a stand-in with a face of his own, as in TadBedtime. He never sleeps: he rests his eyes, leaf up.
## Pictures: scratch/swamp_wood/camp_shot.tscn.

const WARM := Color(1.0, 0.62, 0.3)
const NIGHT := Color(0.42, 0.47, 0.66)        ## over Pip, who is painted without light
const PIP_AT := Vector2(0.0, 1.75)            ## across the fire from the camera: x along, y towards the trees behind him
const HORSE_AT := Vector2(0.0, 1.45)          ## and where he stands to do the horse
const LOG_AT := Vector2(-1.45, 1.55)
const HER_SEAT := 0.82                        ## metres over the ground, sat on the log
const MIST_AT := 8.0                          ## where the mist hangs that his shadow falls on
const LAMPS := 7
const FAR := 14.0                             ## how far off the lamps stand at first,
const NEAR := 9.6                             ## and how near they come. No nearer: it's a fire
const LOW := 0.16                             ## her light, once she has put it down
const LOG_SOUND := "res://assets/audio/rooms/fire.ogg"

var back := Vector2(0, 1)     ## from the fire towards the trees he sits with his back to: no way in or out on that side
var glow := 1.0               ## how much of her light she has up
var pip: Node3D               ## the stand-in, while it plays
var lamps: Array[LampCarrier] = []
var _flames: Array[MeshInstance3D] = []
var _fire := OmniLight3D.new()
var _halo: Sprite3D
var _mist: MeshInstance3D
var _steed: ShadowHorse
var _anim: AnimationPlayer
var _face: PipFace
var _rest: PipRester
var _puppet: PipTalkPose
var _mats: Array[ShaderMaterial] = []
var _crackle := AudioStreamPlayer3D.new()
var _sound := AudioStreamPlayer.new()
var _lamps_to := FAR
var _lamps_pace := 0.0
var _t := 0.0


func _init(in_wood: SwampWood, behind: Vector2) -> void:
	wood = in_wood
	back = behind.normalized()


func _ready() -> void:
	rotation.y = atan2(back.x, back.y)   # so that its own +z is `back`
	var stone := wood._flat(Color(0.5, 0.5, 0.48))
	for i in 9:
		var a := TAU * i / 9.0
		wood._part(self, wood._rod(0.2 + 0.05 * (i % 3), 0.3, 5), stone, Vector3(cos(a) * 0.78, 0.1, sin(a) * 0.78), Vector3(0, a * 2.0, 0))
	var bark := wood._flat(Color(0.3, 0.21, 0.15))
	for i in 4:   # leaning in on each other
		var a := TAU * i / 4.0 + 0.4
		wood._part(self, wood._rod(0.085, 0.95, 6), bark, Vector3(cos(a) * 0.24, 0.27, sin(a) * 0.24), Vector3(0, -a, 0) + Vector3(0, 0, 0.75))
	wood._part(self, wood._rod(0.42, 0.08, 8), wood._flat(Color(0.95, 0.3, 0.08), true), Vector3(0, 0.05, 0))
	for i in 5:   # tongues of it, the tall one in the middle
		var tongue := CylinderMesh.new()
		tongue.top_radius = 0.0
		tongue.bottom_radius = 0.24 if i == 0 else 0.15
		tongue.height = 1.0
		tongue.radial_segments = 5
		tongue.rings = 0
		var a := TAU * i / 4.0
		var at := Vector3.ZERO if i == 0 else Vector3(cos(a) * 0.2, 0.0, sin(a) * 0.2)
		var mi := wood._part(self, tongue, wood._flat(Color(1.0, 0.8, 0.32) if i == 0 else Color(1.0, 0.47, 0.12), true), at)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flames.append(mi)
	_halo = LampCarrier.glow(Color(1.0, 0.6, 0.25), 4.0)
	_halo.position.y = 0.6
	add_child(_halo)
	_fire.position.y = 0.75
	_fire.light_color = WARM
	_fire.omni_range = 11.0
	_fire.light_energy = 1.6
	_fire.omni_shadow_mode = OmniLight3D.SHADOW_CUBE
	_fire.shadow_blur = 1.5
	add_child(_fire)
	# the log, lying round the fire
	wood._part(self, wood._rod(0.27, 1.9, 8), bark, _on_ground(LOG_AT) + Vector3.UP * 0.22, Vector3(0, 0.55, PI / 2.0))
	_crackle.stream = load(LOG_SOUND)
	_crackle.unit_size = 4.0
	_crackle.max_distance = 22.0
	_crackle.volume_db = -6.0
	_crackle.finished.connect(_crackle.play)
	add_child(_crackle)
	_sound.stream = load("res://assets/audio/rooms/whoomph.ogg")
	_sound.volume_db = -6.0
	add_child(_sound)


func _process(delta: float) -> void:
	var by: float = Vector2(position.x, position.z).distance_to(wood._pip())
	if not wood.inside or by > 45.0:
		_crackle.stop()
		return
	if by < 22.0 and not _crackle.playing:
		_crackle.play()
	_t += delta
	var beat := 1.0 + 0.1 * sin(_t * 9.0) * sin(_t * 5.3) + 0.05 * sin(_t * 17.0)
	for i in _flames.size():
		var tall := (1.0 if i == 0 else 0.62) * (1.0 + 0.24 * sin(_t * (7.0 + i * 1.7) + i * 2.0))
		_flames[i].scale = Vector3(1.0, tall, 1.0)
		_flames[i].position.y = 0.08 + tall * 0.5
		_flames[i].rotation = Vector3(0.1 * sin(_t * 4.1 + i), _t * 0.7 + i, 0.1 * sin(_t * 5.3 + i * 1.3))
	_fire.light_energy = (3.4 if playing else 1.6) * beat
	_halo.scale = Vector3.ONE * beat * (0.42 if playing else 1.0)   # close to, all of it is a fog over the two of them
	if not playing:
		return
	_lamps_tick(delta)
	var her: Firefly3D = wood.host.firefly
	if her != null:
		her.lamp = 1.0
		her.glow = lerpf(0.0, FireflyFollower.GLOW_REST, minf(glow, 1.0)) + maxf(glow - 1.0, 0.0) * (FireflyFollower.GLOW_FLARE - FireflyFollower.GLOW_REST)
	var at := _fire.global_position
	for m in _mats:   # he is painted without light, so the fire is given to his paint
		m.set_shader_parameter("point_count", 1)
		m.set_shader_parameter("point_pos", [Vector4(at.x, at.y, at.z, 7.0)])
		m.set_shader_parameter("point_col", [Vector4(WARM.r, WARM.g, WARM.b, 1.0) * 0.62 * beat])


# --- Playing it ---------------------------------------------------------------------------------------------------------

## Plays `what`: wood_camp1, wood_camp2, or "" for the short one with no words. Called, and left, in the black.
func rest(what: String) -> void:
	_set_out(what)
	await wood._blink(true)
	match what:
		"wood_camp1": await _first()
		"wood_camp2": await _horse()
		_: await _again()
	if is_inside_tree():
		await wood._blink()
		_clear_up()


func _set_out(what: String) -> void:
	_wordless = what == ""
	glow = clampf(wood.strength, 0.6, 1.0)   # enough to see it go down
	pip = Node3D.new()
	pip.scale = Vector3.ONE * KartPip.SIZE
	add_child(pip)
	pip.position = _on_ground(PIP_AT)
	pip.rotation.y = PI   # towards the fire
	var model := PipLive3D.MODEL.instantiate() as Node3D
	pip.add_child(model)
	model.position.y = -0.12
	var dresser := PipLive3D.new()
	dresser._dress(model)
	_mats.append_array(dresser._toon_mats)
	dresser.free()
	for m in _mats:
		m.set_shader_parameter("ambient_tint", NIGHT)
		m.set_shader_parameter("ambient_mix", 1.0)
	_anim = model.get_node("AnimationPlayer") as AnimationPlayer
	_face = PipFace.wake(model)
	_face.fidgets = false
	_rest = PipRester.give(model)
	_rest.pose.sit = 1.0
	_puppet = _face._pose
	_anim.play("pip_idle")
	wood.host.pip.visible = false
	var her: Firefly3D = wood.host.firefly
	if her != null:
		her.stay = true
		her_at = wood.to_local(to_global(Vector3(LOG_AT.x + 0.3, 1.7, LOG_AT.y + 0.1)))
		her.jump_to(wood.to_global(her_at))
		her.settle()
		her.watches = _fire.global_position
	_fire.shadow_enabled = Quality.current() > Quality.Tier.LOW
	_fire.omni_range = 17.0
	for i in (LAMPS if not GameState.get_flag("wood_free") else 0):
		var c := LampCarrier.new(2.1 + 0.25 * (i % 3))
		c.room.x = PI + lerpf(-0.95, 0.95, i / float(LAMPS - 1)) + 0.06 * sin(i * 5.0)   # which way from the fire, and how much further than the rest
		c.room.y = 1.1 * fposmod(i * 0.62, 1.0)
		add_child(c)
		lamps.append(c)
	_lamps_to = FAR
	_lamps_pace = 1000.0
	_lamps_tick(1.0)
	_roll()
	_wide()


func _clear_up() -> void:
	_cut()
	wood.host.pip.visible = true
	pip.queue_free()
	pip = null
	_mats.clear()
	for c in lamps:
		c.queue_free()
	lamps.clear()
	if _mist != null:
		_mist.queue_free()
		_mist = null
		_steed.queue_free()
		_steed = null
	_fire.shadow_enabled = false
	_fire.position.y = 0.75
	_only_his_shadow(false)
	_fire.omni_range = 11.0


## The first rest: what a camp is for, and who is keeping watch.
func _first() -> void:
	await _quiet(1.2, 0.05)
	_sits_down()
	await _quiet(1.5, 0.05)
	await _say("wood_camp1", func(text: String) -> void:
		if text.begins_with("It's tired"):
			_on_her()
		elif text.begins_with("They won't"):
			_wide()
		elif text.begins_with("I'll keep watch"):
			_on_pip()
		elif text.begins_with("Your eyes"):
			_low_wide()
	, {"They're all": _they_come, "Your eyes": _keeps_watch})
	_low_wide()
	await _comes_back(4.6)


## The last rest before the old one. There are more of them, and he shows her a horse.
func _horse() -> void:
	_lamps_to = NEAR + 1.0
	_lamps_pace = 1000.0
	glow = LOW
	her_at = _her_seat()
	if wood.host.firefly != null:
		wood.host.firefly.jump_to(wood.to_global(her_at))
	_at_lamps()
	await _quiet(2.0, 0.08)
	await _say("wood_camp2", func(text: String) -> void:
		if text.begins_with("Seven"):
			_on_her()
		elif text.begins_with("Are you"):
			_on_pip()
		elif text.begins_with("A bit"):
			_on_her()
		elif text.begins_with("Do you want"):
			_on_pip()
		elif text.begins_with("They don't like"):
			_on_pip()
		elif text.begins_with("I've never"):
			_shadow_shot()
	, {"They don't like": _makes_a_horse})
	if _steed == null:
		_wide()
	if _steed != null:   # and off it goes, back into the ground
		_moving().tween_property(_steed, "up", 0.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN).set_delay(0.9)
		_moving().tween_property(_puppet, "puppet", 0.0, 0.5).set_delay(0.9)
	await _comes_back(3.0)


## Any other: down, a breath, and up again.
func _again() -> void:
	_sits_down()
	_low_wide()
	_moving().tween_property(_rest.pose, "lie", 1.0, 0.8)
	_moving().tween_property(_rest.pose, "doze", 1.0, 0.6).set_delay(0.5)
	await _quiet(1.3, 0.05)
	if not skipped:
		_rest.leaf.on = true
		await _comes_back(3.4)


## She comes down on to the log and lets her light go low.
func _sits_down() -> void:
	her_at = _her_seat()
	_moving().tween_property(self, "glow", LOW, 1.6).set_trans(Tween.TRANS_SINE)


## Her light comes up again, past where it was, and the lamps go back from it.
func _comes_back(secs: float) -> void:
	if skipped:
		return
	_lamps_to = FAR + 3.0
	_lamps_pace = 1.1
	var t := _moving()
	t.tween_interval(secs * 0.25)
	t.tween_property(self, "glow", 1.6, secs * 0.5).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(self, "her_at", _her_seat() + Vector3.UP * 0.75, secs * 0.5).set_trans(Tween.TRANS_SINE)
	t.tween_property(self, "glow", 1.1, secs * 0.25)
	await _quiet(secs, 0.1)


## Nobody speaks. They were among the trees, and now they are at the edge of them.
func _they_come() -> void:
	_lamps_pace = 1000.0
	_lamps_to = NEAR + 2.4
	_at_lamps()
	await _quiet(1.6, 0.05)
	_lamps_to = NEAR
	_lamps_pace = 0.8
	await _quiet(1.8, 0.05)


## Down he goes, to do it properly. Leaf up.
func _keeps_watch() -> void:
	_face.mood = &"neutral"
	_low_wide()
	var t := _moving()
	t.tween_property(_rest.pose, "lie", 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	t.tween_property(_rest.pose, "doze", 1.0, 0.7)
	await _quiet(1.7, 0.02)
	_rest.leaf.on = true
	await _quiet(2.6, 0.05)


## Up on his feet, arms out. Behind him on the mist is his own shadow, and then it's a horse, as tall as the trees.
func _makes_a_horse() -> void:
	_hang_mist()
	_shadow_shot()
	var up := _moving()
	up.tween_property(_rest.pose, "sit", 0.0, 0.5)
	up.parallel().tween_property(pip, "position", _on_ground(HORSE_AT), 0.5)   # the nearer the fire, the bigger his shadow
	up.parallel().tween_property(_fire, "position:y", 0.5, 0.5)
	_only_his_shadow(true)
	up.parallel().tween_property(_mist.material_override, "albedo_color:a", 0.95, 0.8)
	up.tween_property(_puppet, "puppet", 1.0, 0.5).set_trans(Tween.TRANS_BACK)
	_face.mood = &"happy"
	await _quiet(2.0, 0.02)
	if skipped:
		return
	_fire.shadow_enabled = false   # his own goes, and it's in its place
	_sound.play()
	_moving().tween_property(_steed, "up", 1.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_moving().tween_property(_steed, "trot", 1.0, 0.4).set_delay(0.8)
	await _quiet(2.9, 0.02)
	if skipped:
		return
	var rears := _moving()
	rears.tween_property(_steed, "trot", 0.0, 0.2)
	rears.parallel().tween_property(_steed, "rear", 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Feel.rumble(&"fart", 0.5)
	await _quiet(1.5, 0.0)
	if skipped:
		return
	# what they see, from over his shoulder, and what they make of it
	_at_lamps(true)
	await _quiet(0.9, 0.0)
	_lamps_to = FAR + 5.0
	_lamps_pace = 2.6
	await _quiet(2.4, 0.03)
	_moving().tween_property(_steed, "rear", 0.0, 0.3)


func _lamps_tick(delta: float) -> void:
	for c in lamps:
		var was := c.room.z
		c.room.z = move_toward(was, _lamps_to + c.room.y, _lamps_pace * (1.0 + 0.3 * c.room.y) * delta)
		c.position = _on_ground(Vector2(sin(c.room.x), cos(c.room.x)) * c.room.z)
		c.rotation.y = c.room.x + PI
		c.pose(delta, c.room.z > was)   # going backwards, it keeps its lamp between them


# --- Where things are ---------------------------------------------------------------------------------------------------

func _her_seat() -> Vector3:
	return wood.to_local(to_global(_on_ground(LOG_AT) + Vector3.UP * HER_SEAT))


func _wide() -> void:
	_shot(Vector3(1.6, 1.7, -5.4), Vector3(-0.4, 0.9, 1.4))


## By the ground, over the fire's edge: him lying there, and her over him.
func _low_wide() -> void:
	_shot(Vector3(3.1, 1.1, -1.4), Vector3(-0.5, 0.75, 1.5))


func _on_her() -> void:
	var at := Vector3(LOG_AT.x, HER_SEAT, LOG_AT.y)
	_shot(at + Vector3(1.0, 0.25, -2.5), at + Vector3(0.25, 0, 0))


func _on_pip() -> void:
	var at := Vector3(PIP_AT.x, 0.75 + 0.12 * (1.0 - _rest.pose.sit), PIP_AT.y)
	_shot(at + Vector3(1.1, 0.15, -2.1), at)


## From behind the two of them, out over the fire.
func _at_lamps(standing := false) -> void:
	_shot(Vector3(0.9, 2.3 if standing else 1.9, 5.2), Vector3(-0.2, 1.2, -3.0))


func _shadow_shot() -> void:
	_shot(Vector3(3.0, 0.8, -7.6), Vector3(-0.6, 4.2, 4.0))


## The stones and the sticks are in the way of a fire this low, so they throw none while he does it.
func _only_his_shadow(only: bool) -> void:
	for part in get_children():
		if part is MeshInstance3D and part != _mist and not _flames.has(part):
			(part as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if only else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Mist behind him, thick enough to hold a shadow.
func _hang_mist() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(28, 21)
	var m := StandardMaterial3D.new()
	var round := GradientTexture2D.new()
	round.fill = GradientTexture2D.FILL_RADIAL
	round.fill_from = Vector2(0.5, 0.5)
	round.fill_to = Vector2(0.5, 0.0)
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	fade.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	round.gradient = fade
	m.albedo_texture = round
	m.albedo_color = Color(0.72, 0.78, 0.74, 0.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_mist = MeshInstance3D.new()
	_mist.mesh = quad
	_mist.material_override = m
	_mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mist.position = Vector3(0, 5.5, MIST_AT)
	_mist.rotation.y = PI   # its face to the fire
	add_child(_mist)
	_steed = ShadowHorse.new(2.5, Color(0.78, 0.66, 0.5))
	_steed.position = _on_ground(Vector2(1.2, MIST_AT - 0.15))
	_steed.rotation.y = PI   # facing right, as the camera has it
	add_child(_steed)
