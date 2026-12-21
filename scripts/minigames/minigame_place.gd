class_name MinigamePlace
extends Node3D
## The in-place host for a Minigame3D (docs/plans/minigames-3d.md, THE-234): the game runs in the live district with no
## load. Pip walks to the anchor, the district's camera glides to the game's `camera_mark` and is held there until the
## player holds Esc/B (MinigameLink) or the game emits `finished`. The district holds Pip, talks and prompts meanwhile.

const WALK_SECONDS := 0.9

var game: Minigame3D
var _world: Node3D   # the district (scripts/district_3d.gd)
var _t := 0.0
var _glide_len := 1.0
var _from := Transform3D.IDENTITY
var _to := Transform3D.IDENTITY
var _fov_from := 46.0
var _fov_to := 46.0


## `at`: where Pip stands, -z the way he faces; the game's own space is this transform.
func start(world: Node3D, game_id: String, at: Transform3D, water: ShaderMaterial) -> void:
	_world = world
	global_transform = at
	game = (load(MinigameSpots.minigames()[game_id]["script"]) as GDScript).new() as Minigame3D
	game.place_pip = world.pip_node()
	game.place_water = water
	add_child(game)
	game.enter(self, at)
	game.finished.connect(func(_result: Dictionary) -> void: MinigameLink.leave())
	var mark := game.camera_mark()
	_to = Transform3D(Basis.IDENTITY, at * (mark["position"] as Vector3)).looking_at(at * (mark["look_at"] as Vector3), Vector3.UP)
	_fov_to = float(mark["fov"])
	_glide_len = maxf(float(mark.get("glide", 1.0)), 0.01)
	var cam: Camera3D = world.hold_camera(true)
	_from = cam.global_transform
	_fov_from = cam.fov
	world.walk_pip_to(at.origin, -at.basis.z, WALK_SECONDS)
	MinigameLink.start_here(get_tree(), game_id, _leave)


func _process(delta: float) -> void:
	if game == null:
		return
	_t = minf(_t + delta, _glide_len)
	var k := smoothstep(0.0, 1.0, _t / _glide_len)
	var cam: Camera3D = _world.hold_camera(true)
	cam.global_transform = _from.interpolate_with(_to, k)
	cam.fov = lerpf(_fov_from, _fov_to, k)


## True once the camera is at the mark.
func glided() -> bool:
	return _t >= _glide_len


func _leave() -> void:
	game.exit()
	game = null
	_world.hold_camera(false)
	_world.place_game_over()
	queue_free()


## The district went away mid-game (the debug menu, say): don't leave the link behind.
func _exit_tree() -> void:
	if game != null:
		game = null
		MinigameLink.drop()
