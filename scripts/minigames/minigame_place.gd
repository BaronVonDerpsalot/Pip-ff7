class_name MinigamePlace
extends Node3D
## The in-place host for a Minigame3D (docs/plans/minigames-3d.md, THE-234): the game runs in the live district with no
## load. Pip walks to the anchor, the district's camera glides to the game's `camera_mark` and stays on it until the
## player holds Esc/B (MinigameLink) or the game emits `finished`. The district holds Pip, talks and prompts meanwhile.
## A spot with a `stage` (data/minigames/spots.json) also gets the space to itself: the villagers standing there are out
## of sight while it lasts, the light may change, and afterwards Pip is back where he was.

const WALK_SECONDS := 0.9
## Pip's pace to a stage, in metres a second, and the longest he may take.
const STAGE_PACE := 7.0
const STAGE_WALK_MAX := 1.8

var game: Minigame3D
var _world: Node3D   # the district (scripts/district_3d.gd)
var _t := 0.0
var _glide_len := 1.0
var _from := Transform3D.IDENTITY
var _fov_from := 46.0
var _walk := 0.0           # seconds until Pip is in his place
var _back := Transform3D.IDENTITY  # where he goes back to
## True for a spot with a `stage`.
var staged := false
var _light := ""           # the light to put back
var _hidden: Array[Node3D] = []


## `at`: where Pip stands, -z the way he faces; the game's own space is this transform. `stage` is the spot's own, if any:
## `clear` (metres round the anchor the villagers leave free), `light` (a name in LIGHTS) and `strings` (false: take down the
## bunting) are read here.
func start(world: Node3D, game_id: String, at: Transform3D, water: ShaderMaterial, stage := {}) -> void:
	_world = world
	global_transform = at
	staged = not stage.is_empty()
	var pip: Node3D = world.pip_node()
	_back = pip.global_transform
	game = (load(MinigameSpots.minigames()[game_id]["script"]) as GDScript).new() as Minigame3D
	game.place_pip = pip
	game.place_water = water
	add_child(game)
	game.enter(self, at)
	game.finished.connect(func(_result: Dictionary) -> void: MinigameLink.leave())
	_glide_len = maxf(float(game.camera_mark().get("glide", 1.0)), 0.01)
	var cam: Camera3D = world.hold_camera(true)
	_from = cam.global_transform
	_fov_from = cam.fov
	_walk = WALK_SECONDS
	if staged:
		_walk = clampf(pip.global_position.distance_to(at.origin) / STAGE_PACE, 0.3, STAGE_WALK_MAX)
		_clear_stage(float(stage.get("clear", 16.0)), stage.get("strings", true))
		if String(stage.get("light", "")) != "":
			_light = world.swap_light(stage["light"])
	if game.brings_pip():
		_walk = 0.0
		game.pip_arrived()
	else:
		world.walk_pip_to(at.origin, -at.basis.z, _walk)
		_walk += 0.3  # and turns
	MinigameLink.start_here(get_tree(), game_id, _leave)


## The ground's height, for games that stand things on it.
func ground_y(x: float, z: float) -> float:
	return _world.stage_ground(x, z)


## Whether somebody could stand there: not in a wall, a pond or a stall.
func ground_free(at: Vector3) -> bool:
	return _world._free(Vector2(at.x, at.z))


func _clear_stage(radius: float, strings: bool) -> void:
	var away: Array[Node3D] = _world.stage_bodies(global_position, radius)
	if not strings:
		away.append_array(_world.stage_strings(global_position, 6.0))
	for body in away:
		if body.visible:
			body.visible = false
			_hidden.append(body)


func _process(delta: float) -> void:
	if game == null:
		return
	if _walk > 0.0:
		_walk -= delta
		if _walk <= 0.0:
			game.pip_arrived()
	_t = minf(_t + delta, _glide_len)
	var k := smoothstep(0.0, 1.0, _t / _glide_len)
	var mark := game.camera_mark()
	var to := Transform3D(Basis.IDENTITY, to_global(mark["position"])).looking_at(to_global(mark["look_at"]), Vector3.UP)
	var cam: Camera3D = _world.hold_camera(true)
	cam.global_transform = _from.interpolate_with(to, k)
	cam.fov = lerpf(_fov_from, float(mark["fov"]), k)


## True once the camera is at the mark.
func glided() -> bool:
	return _t >= _glide_len


func _leave() -> void:
	game.exit()
	game = null
	if staged:
		_world.pip_node().global_transform = _back
	for body in _hidden:
		if is_instance_valid(body):
			body.visible = true
	if _light != "":
		_world.swap_light(_light)
	_world.hold_camera(false)
	_world.place_game_over()
	queue_free()


## The district went away mid-game (the debug menu, say): don't leave the link behind.
func _exit_tree() -> void:
	if game != null:
		game = null
		MinigameLink.drop()
