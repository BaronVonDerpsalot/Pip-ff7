class_name MinigameArena
extends Node3D
## The sealed-arena host for a Minigame3D (docs/plans/minigames-3d.md): a small world of its own (sky, sun, a camera)
## that builds the game, calls `enter`, glides the camera from a wide pull-back to the game's `camera_mark`, and
## calls `exit` when the scene goes. A scene in scenes/minigames/ is just this node with `game_script` set, so it
## runs standalone (F6), from the debug menu, and from MinigameLink the same way. The in-place host (the live
## district) will make the same calls.

## The Minigame3D script to run.
@export_file("*.gd") var game_script := ""
## Seconds before the glide starts, and how far (metres, up and back) the camera starts from its mark.
@export var glide_delay := 0.15
@export var glide_from := Vector3(0, 7, 12)

var game: Minigame3D
var camera: Camera3D
## The arena's own sky and light, for a game that wants its own (set it in `enter`).
var environment: Environment
var _glide_t := -1.0
var _from := Transform3D.IDENTITY
var _to := Transform3D.IDENTITY
var _fov_from := 60.0
var _glide_len := 1.0


func _ready() -> void:
	var env := Environment.new()
	environment = env
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.45, 0.68, 0.9)
	sky_mat.sky_horizon_color = Color(0.95, 0.88, 0.74)
	sky_mat.ground_horizon_color = Color(0.95, 0.88, 0.74)
	sky_mat.ground_bottom_color = Color(0.4, 0.5, 0.45)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -28, 0)
	sun.light_energy = 1.0
	sun.shadow_enabled = false
	add_child(sun)
	camera = Camera3D.new()
	camera.far = 400.0
	add_child(camera)
	camera.current = true

	var script := load(game_script) as GDScript
	if script == null:
		push_error("MinigameArena: no game script '%s'" % game_script)
		return
	game = script.new() as Minigame3D
	add_child(game)
	game.enter(self, Transform3D.IDENTITY)
	var mark := game.camera_mark()
	_glide_len = maxf(float(mark.get("glide", 1.0)), 0.01)
	_from = Transform3D(Basis.IDENTITY, (mark["position"] as Vector3) + glide_from).looking_at(mark["look_at"], Vector3.UP)
	_fov_from = float(mark["fov"]) + 14.0
	camera.global_transform = _from
	camera.fov = _fov_from
	_glide_t = -glide_delay


func _process(delta: float) -> void:
	if game == null:
		return
	_glide_t = minf(_glide_t + delta, _glide_len)
	var mark := game.camera_mark()
	_to = Transform3D(Basis.IDENTITY, mark["position"]).looking_at(mark["look_at"], Vector3.UP)
	var k := smoothstep(0.0, 1.0, clampf(_glide_t / _glide_len, 0.0, 1.0))
	camera.global_transform = _from.interpolate_with(_to, k)
	camera.fov = lerpf(_fov_from, float(mark["fov"]), k)


## True once the camera is at the mark and the game is live.
func glided() -> bool:
	return _glide_t >= _glide_len


## The pause menu (GameMenu): only over a game that isn't played from the world and says so, or there is no way out of it.
func opens_menu() -> bool:
	return game != null and game.has_method("opens_menu") and bool(game.call("opens_menu"))


func _exit_tree() -> void:
	if game != null and is_instance_valid(game):
		game.exit()
