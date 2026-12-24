class_name TaleSky
extends Node3D
## Where the moth is now, as the player told Nanny Thrupp's story (docs/recipes/her-canon.md). It was sorry: it's the hill behind the
## market, grown over, and it breathes. Or it's asleep and a fourth night is due: after dark something enormous crosses the
## stars, every minute or so, and nobody mentions it.
## And Tidesend, the first place down the far road, as the player imagined it: a proper town, or one on the back of a giant crab.

const HILL := "res://assets/new_models/moth_hill.glb"
const HILL_AT := Vector2(-150, -135)   ## north-west of the market, past the last houses of the Awning Maze
const HILL_TALL := 74.0
const HILL_ROUND := 46.0     ## Pip can't walk into its face
const BREATH := 5.6          ## seconds for one breath
const SEA_AT := Vector2(399, 531)   ## Tidesend, down the far road and well past where Pip can walk
const SEA_TALL := 38.0
const STROLL := 30.0         ## metres the crab goes along the shore and back
const EVERY := 75.0          ## seconds of dark between crossings
const FIRST := 14.0
const CROSSING := 24.0       ## seconds it takes
const AWAY := 190.0          ## metres off, always, so it can't be walked up to
const LOW := 0.2             ## how high over the skyline, as a share of AWAY
const WIDE := 1.15           ## radians either side of straight ahead
const TALL := 62.0

var _host: Node3D
var _hill: Node3D
var _moth: Node3D
var _mat: ShaderMaterial
var _clock := 0.0
var _wait := FIRST
var _t := -1.0               # how far across it is, 0 to 1; below 0 it isn't there
var _ahead := 0.0
var _blocker := {}
var _sea: Node3D
var _sea_is := ""


static func attach(host: Node3D) -> TaleSky:
	var s := TaleSky.new()
	s._host = host
	s.name = "TaleSky"
	host.add_child(s)
	return s


## It crosses now, in front of the camera: a scene that has the sky in it can ask.
func cross() -> void:
	if GameState.get_flag("tale_moth_due") != true:
		return
	if _moth == null:
		_moth = TaleSet.winged("story_moth", TALL, 0.11)
		_mat = _moth.get_meta("mat")
		_mat.set_shader_parameter("lit", 0.3)
		add_child(_moth)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var f := -cam.global_basis.z
	_ahead = atan2(f.x, f.z)
	_t = 0.0
	_moth.show()


func _process(delta: float) -> void:
	_clock += delta
	_be_hill()
	_be_sea()
	if _t >= 0.0:
		_fly(delta)
		return
	var dark: bool = NightLook.DARK.has(_host.light_now()) and _host.light_now() != "murk"
	if not dark or _elsewhere() or GameState.get_flag("tale_moth_due") != true:
		_wait = FIRST
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = EVERY
		cross()


func _elsewhere() -> bool:
	return is_instance_valid(_host._story.cinema.get("room")) or is_instance_valid(_host._story.cinema.get("dream")) \
			or is_instance_valid(_host._story.cinema.get("lair"))


func _be_hill() -> void:
	var want: bool = GameState.get_flag("tale_moth_hill") == true
	if want and _hill == null:
		_hill = KitForms.model(HILL, HILL_TALL)
		_hill.position = Vector3(HILL_AT.x, _host._ground_y(HILL_AT.x, HILL_AT.y) - 3.0, HILL_AT.y)
		_hill.rotation.y = atan2(-HILL_AT.x, -HILL_AT.y)   # its face to the market
		add_child(_hill)
		_blocker = {"c": HILL_AT, "r": HILL_ROUND}
		_host.standing_blockers.append(_blocker)
		_host.call_deferred("_refresh_active")
	elif not want and _hill != null:
		_hill.queue_free()
		_hill = null
		_host.standing_blockers.erase(_blocker)
		_host.call_deferred("_refresh_active")
	if _hill != null:
		_hill.scale = Vector3(1.0, 1.0 + 0.02 * sin(_clock * TAU / BREATH), 1.0)


func _fly(delta: float) -> void:
	_t += delta / CROSSING
	var cam := get_viewport().get_camera_3d()
	if _t >= 1.0 or cam == null or _elsewhere():
		_t = -1.0
		_moth.hide()
		return
	var a := _ahead + lerpf(WIDE, -WIDE, _t)
	var up := AWAY * (LOW + 0.05 * sin(_t * PI)) + 3.0 * sin(_clock * 1.6)
	_moth.global_position = cam.global_position + Vector3(sin(a) * AWAY, up - TALL * 0.5, cos(a) * AWAY)
	_moth.rotation = Vector3(0.0, a + PI + 0.35, -0.12)
	_mat.set_shader_parameter("fold", 0.35 + 0.55 * sin(_clock * 1.6))


func _be_sea() -> void:
	var want := sea_answer()
	if want != _sea_is:
		_sea_is = want
		if _sea != null:
			_sea.queue_free()
			_sea = null
		if want != "":
			_sea = tidesend(SEA_TALL)
			add_child(_sea)
			_sea.rotation.y = atan2(340.0 - SEA_AT.x, 415.0 - SEA_AT.y)
			_clock = 0.0   # the crab sits still at first
	if _sea == null:
		return
	var on := stroll(_clock) if want == "tale_tidesend_crab" else Vector2.ZERO
	_sea.position = Vector3(SEA_AT.x, _host._ground_y(SEA_AT.x, SEA_AT.y) - 1.0 + on.y, SEA_AT.y) + _sea.basis.x * on.x


static func sea_answer() -> String:
	for flag: String in ["tale_tidesend_town", "tale_tidesend_crab"]:
		if GameState.get_flag(flag) == true:
			return flag
	return ""


## The town as she had it, lamps and all, `tall` metres high with its front to +z.
static func tidesend(tall: float) -> Node3D:
	var crab := sea_answer() == "tale_tidesend_crab"
	var hold := KitForms.model("res://assets/new_models/%s.glb" % ("tidesend_crab" if crab else "tidesend_town"), tall)
	KitForms.tube(hold, tall * 1.7, tall * 1.7, 0.2, KitForms.paint(Color("3f6f9c"), 0.0), Vector3(0, tall * 0.03, -tall * 0.5), Vector3.ZERO, 40)   # the sea
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 22:
		var lamp := TaleSet.glow(tall * rng.randf_range(0.07, 0.13), Color(1.0, 0.72, 0.36))
		var x := rng.randf_range(-0.3, 0.3)
		lamp.position = Vector3(x, rng.randf_range(0.42 if crab else 0.12, 0.78 - absf(x)), 0.44) * tall
		hold.add_child(lamp)
	for x: float in [-0.35, 0.35]:   # the lamps light the houses too
		var warm := OmniLight3D.new()
		warm.position = Vector3(x, 0.55, 0.8) * tall
		warm.omni_range = tall * 1.3
		warm.light_color = Color(1.0, 0.74, 0.45)
		warm.light_energy = 6.0
		hold.add_child(warm)
	return hold


## How far along the shore the crab is after `secs`, and how high its step: it sits for a bit, goes along, sits, and comes back.
static func stroll(secs: float) -> Vector2:
	var k := fposmod(secs - 5.0, 44.0) if secs > 5.0 else 0.0
	var going := k < 10.0 or (k > 22.0 and k < 32.0)
	var along := smoothstep(0.0, 10.0, k) - smoothstep(22.0, 32.0, k)
	return Vector2(along * STROLL, absf(sin(k * 3.4)) * 1.6 if going else 0.0)
