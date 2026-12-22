class_name EndingCrowd
extends TextureRect
## The festival crowd in the ending's village (scripts/ending.gd): the kit's own creatures, live in 3D, stood round the
## bandstand in the painting, with a stool saved for Pip. They are drawn into one see-through viewport laid over the
## painting. Everybody is placed by where their feet are on the painting, and the camera matches its horizon, so they
## come out the right size by themselves.

const VIEW := Vector2(1920, 1080)
const FOV := 40.0
const HORIZON := 195.0  ## the painting's horizon, in pixels down
## How high the camera stands, in Pips: at 1.5, somebody a Pip tall reaches two thirds of the way from feet to horizon.
const EYE := 1.5
## The painting's long evening shadow: everything nearer than this line is in it. Colours for standing in and out of it.
const SHADOW_EDGE: Array[Vector2] = [Vector2(0, 660), Vector2(1111, 594), Vector2(1415, 518), Vector2(1920, 455)]
const SHADE := Color(0.74, 0.60, 0.74)
const SUNSET := Color(1.0, 0.88, 0.80)
const FLOOR := Vector2(945, 520)  ## the spot on the painting the crowd faces: the open ground before the bandstand
const STOOL := "res://assets/props_cc0/polyhaven/painted_wooden_stool/painted_wooden_stool.gltf"

## Feet on the painting, creature, skin, height in Pips, clip, how much they bounce to the beat, raised off the ground.
const CAST := [
	[Vector2(930, 402), "fennick", "", 0.95, "cast", 0.0, 0.0],
	[Vector2(765, 455), "squirrel", "pellicott", 0.85, "talk", 0.03, 0.0],
	[Vector2(1165, 450), "squirrel", "nutley", 0.9, "talk", 0.0, 0.0],
	[Vector2(560, 505), "frog", "", 0.8, "idle", 0.10, 0.0],
	[Vector2(1300, 510), "squirrel", "twitch", 0.85, "chat", 0.06, 0.0],
	[Vector2(415, 580), "frog", "bulratha", 1.0, "idle_2", 0.05, 0.0],
	[Vector2(1450, 585), "mistle", "", 0.6, "idle", 0.05, 0.45],
	[Vector2(600, 660), "frog", "toad_grump", 1.0, "stomp", 0.0, 0.0],
	[Vector2(1640, 690), "teeterlow", "", 1.45, "idle", 0.03, 0.0],
]

var _stage: SubViewport
var _camera: Camera3D
var _dancers: Array[Dictionary] = []
var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	size = VIEW
	self_modulate = SUNSET
	_stage = SubViewport.new()
	_stage.size = Vector2i(VIEW)
	_stage.own_world_3d = true
	_stage.transparent_bg = true
	_stage.msaa_3d = Viewport.MSAA_4X
	add_child(_stage)
	_camera = Camera3D.new()
	_camera.fov = FOV
	var focal := VIEW.y * 0.5 / tan(deg_to_rad(FOV * 0.5))
	_camera.position = Vector3(0, EYE, 0)
	_camera.rotation.x = -atan((VIEW.y * 0.5 - HORIZON) / focal)
	_stage.add_child(_camera)
	var sun := DirectionalLight3D.new()  # for the stool: the creatures light themselves
	sun.rotation_degrees = Vector3(-28, 60, 0)
	sun.light_color = Color(0.8, 0.6, 0.55)
	_stage.add_child(sun)
	var room := Environment.new()
	room.background_mode = Environment.BG_CLEAR_COLOR
	room.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	room.ambient_light_color = Color(0.5, 0.42, 0.55)
	var world := WorldEnvironment.new()
	world.environment = room
	_stage.add_child(world)

	var middle := ground_at(FLOOR)
	for i in CAST.size():
		var c: Array = CAST[i]
		var who := KitCreature.new()
		who.creature = c[1]
		who.skin = c[2]
		who.height = c[3]
		who.action = c[4]
		who.lift = c[6]
		who.walking = true
		if in_shade(c[0]):
			who.tint = SHADE
		who.position = ground_at(c[0])
		var to := middle - who.position
		# Everybody faces the middle; Fennick, up by the bandstand, faces the crowd.
		who.rotation.y = 0.0 if c[1] == "fennick" else atan2(to.x, to.z)
		_stage.add_child(who)
		_loop(who)
		_shadow(who.position, 0.42 * float(c[3]))
		_dancers.append({"node": who, "bounce": float(c[5]), "at": i * 0.37})
	texture = _stage.get_texture()


## Where on the ground (world space) a spot on the painting is.
func ground_at(pixel: Vector2) -> Vector3:
	var focal := VIEW.y * 0.5 / tan(deg_to_rad(FOV * 0.5))
	var ray := _camera.basis * Vector3(pixel.x - VIEW.x * 0.5, VIEW.y * 0.5 - pixel.y, -focal)
	return _camera.position + ray * (-EYE / ray.y)


## Is this spot on the painting in the long shadow?
static func in_shade(pixel: Vector2) -> bool:
	for i in range(1, SHADOW_EDGE.size()):
		var a := SHADOW_EDGE[i - 1]
		var b := SHADOW_EDGE[i]
		if pixel.x <= b.x:
			return pixel.y > remap(pixel.x, a.x, b.x, a.y, b.y)
	return false


## How many pixels tall somebody one Pip high is, standing at this height on the painting.
static func pip_pixels(y: float) -> float:
	return (y - HORIZON) / EYE


## The stool they saved, at this spot on the painting.
func save_a_seat(pixel: Vector2) -> void:
	var stool := (load(STOOL) as PackedScene).instantiate() as Node3D
	stool.position = ground_at(pixel)
	stool.scale = Vector3.ONE * 0.8
	stool.rotation.y = 0.4
	_stage.add_child(stool)
	_shadow(stool.position, 0.24)


## Everybody turns to Pip, at this spot on the painting, and waves.
func greet(pixel: Vector2) -> void:
	var pip := ground_at(pixel)
	for d in _dancers:
		var who: KitCreature = d.node
		var to := pip - who.position
		var turn := create_tween()
		turn.tween_interval(float(d.at) * 0.35)
		turn.tween_property(who, "rotation:y", who.rotation.y + angle_difference(who.rotation.y, atan2(to.x, to.z)), 0.5)
		if who.skin != "toad_grump":  # he is stamping, and has not noticed anybody
			turn.tween_callback(_wave.bind(who))


func _wave(who: KitCreature) -> void:
	who.action = "wave"
	await get_tree().process_frame  # it rebuilds itself on the next frame
	if is_instance_valid(who) and is_inside_tree():
		_loop(who)


## Keeps a one-shot clip going round.
func _loop(who: KitCreature) -> void:
	for player: AnimationPlayer in who.find_children("*", "AnimationPlayer", true, false):
		if player.current_animation != "":
			player.get_animation(player.current_animation).loop_mode = Animation.LOOP_LINEAR


func _shadow(at: Vector3, radius: float) -> void:
	var grad := Gradient.new()
	grad.set_color(0, Color(0.12, 0.04, 0.14, 0.6))
	grad.set_color(1, Color(0.12, 0.04, 0.14, 0.0))
	grad.set_offset(0, 0.35)
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_texture = gt
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE * radius * 2.0
	flat.material = paint
	var blob := MeshInstance3D.new()
	blob.mesh = flat
	blob.position = at + Vector3(0, 0.005, 0)
	_stage.add_child(blob)


func _process(delta: float) -> void:
	_time += delta
	for d in _dancers:
		if d.bounce > 0.0:
			# Two bounces a second or so, everybody a touch off everybody else. It's a village band.
			(d.node as Node3D).position.y = absf(sin((_time + float(d.at) * 0.3) * 4.2)) * float(d.bounce)
