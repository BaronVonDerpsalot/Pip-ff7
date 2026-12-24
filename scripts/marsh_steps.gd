class_name MarshSteps
extends Node3D
## Pip's own footprints and splashes in the Prologue's 3D marsh and on the walk to Wickwater (THE-40, THE-41): each step on
## the path or near water leaves a print that fades, and each step in the shallows a ring, a few drops and a wet footfall.
## Two draws in all, and none on Low. The land is any PrologueOverworld (the marsh's four screens are one each).

const SHADER := preload("res://scripts/marsh_steps.gdshader")
const STEP_M := 0.62          ## metres from one foot to the next at a walk
const RUN_M := 0.95
const FEET_APART := 0.15      ## metres either side of the way he is going
const PRINT := 0.44
const RING := 1.9
const MANY := 28              ## the oldest makes way for the next
const PRINT_LASTS := 14.0
const RING_LASTS := 1.1
const PATH := 2.2             ## metres from the middle of the path that count as bare earth
const WADE := 0.06            ## he splashes where the ground is less than this above the water

var land: PrologueOverworld
var pip_at: Callable          ## -> Vector3
var prints := 0               ## how many so far, for the tests
var splashes := 0
var _marks: MultiMesh
var _mmi: MultiMeshInstance3D
var _ages: Array[Vector3] = []   ## age in seconds, how plain, 1 for a ring
var _next := 0
var _was := Vector2.INF
var _left := false
var _before := Vector2.ZERO    ## a frame ago, and how fast that makes him
var _pace := 0.0
var _drops: CPUParticles3D
var _sound := AudioStreamPlayer.new()


static func give(to: Node, on: PrologueOverworld, pip: Callable) -> MarshSteps:
	var s := MarshSteps.new()
	s.name = "MarshSteps"
	s.land = on
	s.pip_at = pip
	to.add_child(s)
	return s


func _ready() -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	quad.material = mat
	_marks = MultiMesh.new()
	_marks.transform_format = MultiMesh.TRANSFORM_3D
	_marks.use_custom_data = true
	_marks.mesh = quad
	_marks.instance_count = MANY
	for i in MANY:
		_ages.append(Vector3(1e6, 0.0, 0.0))
		_marks.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.DOWN * 50.0))
		_marks.set_instance_custom_data(i, Color(1.0, 0.0, 0.0))
	_mmi = MultiMeshInstance3D.new()
	_mmi.multimesh = _marks
	_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mmi.custom_aabb = AABB(Vector3(-200, -60, -200), Vector3(400, 120, 400))
	_mmi.sorting_offset = -1.0   # under everybody's shade
	add_child(_mmi)
	_build_drops()
	_sound.bus = GameSettings.bus("Effects")
	_sound.volume_db = -8.0
	add_child(_sound)


func _process(delta: float) -> void:
	if Quality.current() == Quality.Tier.LOW:
		_mmi.visible = false
		_was = Vector2.INF
		return
	_mmi.visible = true
	for i in MANY:
		var a := _ages[i]
		if a.y <= 0.0:
			continue
		var lasts := RING_LASTS if a.z > 0.5 else PRINT_LASTS
		a.x += delta
		if a.x >= lasts:
			a.y = 0.0
		_ages[i] = a
		_marks.set_instance_custom_data(i, Color(minf(a.x / lasts, 1.0), a.y, a.z))
	var at3: Vector3 = pip_at.call()
	var at := Vector2(at3.x, at3.z)
	if _was == Vector2.INF or at.distance_to(_was) > 3.0:   # just come in, or put somewhere by a scene
		_was = at
		_before = at
		return
	var far := at.distance_to(_was)
	_pace = lerpf(_pace, at.distance_to(_before) / maxf(delta, 0.001), 0.2)
	_before = at
	if far >= (RUN_M if _pace > 6.5 else STEP_M):
		_step(at, (at - _was).normalized())
		_was = at


func _step(at: Vector2, way: Vector2) -> void:
	_left = not _left
	var foot := at + way.orthogonal() * (FEET_APART if _left else -FEET_APART)
	var ground := land.drawn_height(foot.x, foot.y)
	if ground < PrologueOverworld.WATER_Y + WADE:
		var top := maxf(ground, PrologueOverworld.WATER_Y) + 0.02
		splashes += 1
		_mark(Transform3D(Basis.from_scale(Vector3(RING, 1.0, RING)), Vector3(foot.x, top, foot.y)), 1.0, 1.0)
		_drops.position = Vector3(foot.x, top, foot.y)
		_drops.restart()
		_sound.stream = load("res://assets/audio/pip/step_water_%d.ogg" % randi_range(1, 4))
		_sound.pitch_scale = randf_range(0.92, 1.1)
		_sound.play()
		return
	# grass closes over a print; bare or wet earth keeps it
	var plain := maxf(1.0 - smoothstep(PATH * 0.7, PATH, land.road_off(foot.x, foot.y)), land._wet(foot.x, foot.y))
	if plain < 0.15:
		return
	prints += 1
	const REACH := 0.2
	var up := Vector3(land.drawn_height(foot.x - REACH, foot.y) - land.drawn_height(foot.x + REACH, foot.y), REACH * 2.0,
			land.drawn_height(foot.x, foot.y - REACH) - land.drawn_height(foot.x, foot.y + REACH)).normalized()
	var right := Vector3(way.x, 0.0, way.y).cross(up).normalized()
	var lie := Basis(right * PRINT, up, right.cross(up) * PRINT)
	_mark(Transform3D(lie, Vector3(foot.x, ground, foot.y) + up * 0.015), plain, 0.0)


func _mark(where: Transform3D, plain: float, ring: float) -> void:
	_marks.set_instance_transform(_next, where)
	_ages[_next] = Vector3(0.0, plain, ring)
	_marks.set_instance_custom_data(_next, Color(0.0, plain, ring))
	_next = (_next + 1) % MANY


func _build_drops() -> void:
	_drops = CPUParticles3D.new()
	_drops.one_shot = true
	_drops.emitting = false
	_drops.amount = 16
	_drops.lifetime = 0.5
	_drops.explosiveness = 0.95
	_drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_drops.emission_sphere_radius = 0.1
	_drops.direction = Vector3.UP
	_drops.spread = 42.0
	_drops.initial_velocity_min = 1.2
	_drops.initial_velocity_max = 2.4
	_drops.gravity = Vector3(0.0, -8.0, 0.0)
	_drops.scale_amount_min = 0.5
	_drops.scale_amount_max = 1.3
	var dot := SphereMesh.new()
	dot.radius = 0.035
	dot.height = 0.08
	dot.radial_segments = 6
	dot.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.82, 0.93, 0.97)
	dot.material = mat
	_drops.mesh = dot
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_drops)
