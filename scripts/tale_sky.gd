class_name TaleSky
extends Node3D
## Where the moth is now, as the player told Nanny Thrupp's story (docs/recipes/her-canon.md). It was sorry: it's the hill behind the
## market, grown over, and it breathes. Or it's asleep and a fourth night is due: after dark something enormous crosses the
## stars, every minute or so, and nobody mentions it.

const HILL := "res://assets/new_models/moth_hill.glb"
const HILL_AT := Vector2(-150, -135)   ## north-west of the market, past the last houses of the Awning Maze
const HILL_TALL := 74.0
const HILL_ROUND := 46.0     ## Pip can't walk into its face
const BREATH := 5.6          ## seconds for one breath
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
