class_name LiveSet
extends Node3D
## A living 3D place behind a flat minigame (LPR-29, 30, 31): one of the platformer's settings (PlatformerBackdrop) with its
## sky, light, water, trees, houses and clouds, drawn by the scene's own 3D world under everything on the canvas. The
## camera drifts a little, so the depth shows. Add it, then `build`.

const FOV := 40.0

var camera := Camera3D.new()
var env := Environment.new()
var sun := DirectionalLight3D.new()
var backdrop := PlatformerBackdrop.new()
var _time := 0.0
var _home := Vector3.ZERO
var _look := Vector3.ZERO
## How far the camera drifts, in metres, and how long there and back takes.
var drift := Vector2(0.5, 0.12)
var drift_seconds := 23.0


## `setting` is one of PlatformerBackdrop.SETTINGS. `eye` is where the camera stands, `look` what it looks at.
func build(setting: String, eye := Vector3(20.0, 3.4, 9.0), look := Vector3(20.0, 3.0, -12.0)) -> void:
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.76, 0.86)
	env.ambient_light_energy = 0.75
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	sun.rotation_degrees = Vector3(-46.0, 32.0, 0.0)
	sun.light_energy = 1.1
	add_child(sun)
	camera.fov = FOV
	camera.near = 0.3
	camera.far = 220.0
	camera.current = true
	add_child(camera)
	_home = eye
	_look = look
	add_child(backdrop)
	backdrop.build(setting, 40.0, eye.y, env, sun)
	_process(0.0)


func _process(delta: float) -> void:
	_time += delta
	var k := TAU * _time / drift_seconds
	camera.position = _home + Vector3(sin(k) * drift.x, sin(k * 1.7) * drift.y, 0.0)
	camera.look_at(_look, Vector3.UP)
	backdrop.follow(camera, delta)
