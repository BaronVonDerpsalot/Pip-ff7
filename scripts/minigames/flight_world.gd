class_name FlightWorld
extends Node3D
## Fart flight's marsh in 3D (LPR-29): water, banks with trees and stilt houses, hills, and clouds at every depth, going by
## for ever. The camera stands still and everything else slides past and comes round again, so near things pass quicker than
## far ones by themselves. The game itself is flat, in pixels of a 1920 x 1080 screen: 100 of them are a metre on the
## plane Pip flies in, and `spot` turns one into the other.

const SIZE := Vector2(1920, 1080)
const PIXELS := 100.0
const FOV := 40.0
const WATER_Y := 1010.0      ## the water's height on the screen, where Pip is
const HOUSES := "res://assets/houses/wickwater/%s.glb"
const NATURE := "res://assets/fancy_world/models/%s.glb"
const SKY_TOP := Color(0.27, 0.56, 0.88)
const SKY_LOW := Color(1.0, 0.93, 0.8)

var _away := SIZE.y / PIXELS / 2.0 / tan(deg_to_rad(FOV / 2.0))   # the camera's distance from Pip's plane
var _going: Array[Dictionary] = []   # {node, x, span, drift}: what slides past
var _swaying: Array[Array] = []      # [node, how far, when]
var _water: ShaderMaterial
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 29
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = SKY_LOW
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.74, 0.8, 0.92)
	env.ambient_light_energy = 0.75
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.86, 0.92, 0.95)
	env.fog_density = 0.75
	env.fog_depth_begin = 24.0
	env.fog_depth_end = 150.0
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 34.0, 0.0)
	sun.light_color = Color(1.0, 0.95, 0.84)
	sun.light_energy = 1.1
	add_child(sun)
	var camera := Camera3D.new()
	camera.fov = FOV
	camera.near = 0.5
	camera.far = 260.0
	camera.position.z = _away
	camera.current = true
	add_child(camera)
	_sky()
	_lake()
	_land()
	_clouds()


## Where a pixel of the game is, on the plane Pip flies in.
static func spot(pixel: Vector2) -> Vector3:
	return Vector3(pixel.x - SIZE.x / 2.0, SIZE.y / 2.0 - pixel.y, 0.0) / PIXELS


## Puts everything where it is after `scroll` pixels of flight. `pairs` and `herons` are the game's own lists.
func show_flight(scroll: float, time: float, pairs: Array[Dictionary], herons: Array[Dictionary]) -> void:
	var gone := scroll / PIXELS
	for g in _going:
		var span: float = g["span"]
		(g["node"] as Node3D).position.x = fposmod(float(g["x"]) - gone - time * float(g["drift"]) + span / 2.0, span) - span / 2.0
	_water.set_shader_parameter("gone", gone)
	for p in pairs:
		(p["node"] as Node3D).position.x = spot(Vector2(p["x"], 0.0)).x
	for h in herons:
		var node := h["node"] as Node3D
		node.position = spot(h["pos"])
		var beat := sin(float(h["flap"]))
		(node.get_node("WingL") as Node3D).rotation.x = beat * 0.75
		(node.get_node("WingR") as Node3D).rotation.x = -beat * 0.75
	_swaying = _swaying.filter(func(s: Array) -> bool: return is_instance_valid(s[0]))
	for s in _swaying:
		(s[0] as Node3D).rotation.z = sin(time * 1.7 + float(s[2])) * float(s[1])


## A clump of bulrushes up to `low` and a willow's curtain down to `high` (pixels down the screen).
func clump(high: float, low: float) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.position.x = 20.0
	var foot := spot(Vector2(0.0, SIZE.y + 60.0)).y
	var top := spot(Vector2(0.0, low)).y
	for i in 9:
		var tall := top - foot - (0.0 if i % 2 == 0 else _rng.randf_range(0.15, 0.6))
		var stem := KitForms.bulrush(tall, i % 2 == 0)
		stem.position = Vector3(-0.46 + i * 0.115, foot, 0.32 * sin(i * 2.3))
		root.add_child(stem)
		_swaying.append([stem, 0.012, i * 0.9])
	for i in 5:   # broad blades leaning out round the foot
		var blade := KitForms.tube(root, 0.12, 0.0, _rng.randf_range(1.6, 2.6), KitForms.paint(Color(0.44, 0.66, 0.28), 0.03),
				Vector3(-0.4 + i * 0.2, foot, 0.4), Vector3(0.0, 0.0, (2 - i) * 0.16))
		blade.scale.z = 0.35
	# the willow: a bough across the top with its fronds hanging
	var ceiling := spot(Vector2(0.0, -40.0)).y
	var end := spot(Vector2(0.0, high)).y
	KitForms.tube(root, 0.2, 0.15, 2.0, KitForms.paint(Color(0.42, 0.3, 0.2), 0.04), Vector3(1.0, ceiling + 0.16, 0.0), Vector3(0.0, 0.0, PI / 2.0))
	for i in 8:
		var long := ceiling - end - (0.0 if i % 2 == 0 else _rng.randf_range(0.1, 0.45))
		var frond := Node3D.new()
		frond.position = Vector3(-0.47 + i * 0.134, ceiling, 0.3 * sin(i * 1.9))
		root.add_child(frond)
		_swaying.append([frond, 0.016, 2.0 + i * 0.6])
		var leaf := KitForms.paint(Color(0.58, 0.76, 0.34) if i % 2 == 0 else Color(0.46, 0.68, 0.3), 0.03)
		KitForms.tube(frond, 0.03, 0.045, long, leaf, Vector3(0.0, -long, 0.0), Vector3.ZERO, 8)
		var n := maxi(int(long / 0.42), 1)
		var leaves := MultiMesh.new()
		leaves.transform_format = MultiMesh.TRANSFORM_3D
		var one := SphereMesh.new()
		one.radius = 0.09
		one.height = 0.42
		one.radial_segments = 8
		one.rings = 5
		leaves.mesh = one
		leaves.instance_count = n * 2
		for k in n * 2:
			var side := 1.0 if k % 2 == 0 else -1.0
			var y := -long + 0.2 + (k / 2) * 0.42 + (0.12 if side > 0.0 else 0.0)
			leaves.set_instance_transform(k, Transform3D(Basis(Vector3.BACK, side * 0.5), Vector3(side * 0.1, y, 0.0)))
		var many := MultiMeshInstance3D.new()
		many.multimesh = leaves
		many.material_override = leaf
		many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		frond.add_child(many)
	return root


func heron() -> Node3D:
	var bird := KitForms.heron()
	bird.position.x = 20.0
	add_child(bird)
	return bird


# --- The world ----------------------------------------------------------------------------------------------------

## Adds something that slides past at depth `z`, coming round again well out of sight.
func _pass_by(node: Node3D, x: float, y: float, z: float, drift := 0.0, wide := 8.0) -> void:
	node.position = Vector3(x, y, z)
	add_child(node)
	_going.append({"node": node, "x": x, "span": _span(z, wide), "drift": drift})


func _span(z: float, wide := 8.0) -> float:
	return (_away - z) * tan(deg_to_rad(FOV / 2.0)) * SIZE.x / SIZE.y * 2.0 + wide * 2.0


func _sky() -> void:
	var colours := Gradient.new()
	colours.set_color(0, SKY_TOP)
	colours.set_color(1, SKY_LOW)
	var painted := GradientTexture2D.new()
	painted.gradient = colours
	painted.width = 4
	painted.height = 256
	painted.fill_from = Vector2(0.0, 0.05)
	painted.fill_to = Vector2(0.0, 0.52)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.disable_fog = true
	mat.albedo_texture = painted
	var quad := QuadMesh.new()
	quad.size = Vector2(330.0, 180.0)
	KitForms.add(self, quad, mat, Vector3(0.0, 0.0, -200.0))


func _lake() -> void:
	_water = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded;
uniform float gone = 0.0;
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float x = at.x + gone;
	float wave = sin(x * 0.7 + sin(at.z * 1.3 + TIME * 0.5) * 1.6) * sin(at.z * 2.6 - TIME * 0.7 + x * 0.12);
	float far = smoothstep(5.0, -70.0, at.z);
	vec3 deep = mix(vec3(0.13, 0.36, 0.42), vec3(0.42, 0.62, 0.72), far);
	ALBEDO = mix(deep, vec3(0.78, 0.9, 0.9), smoothstep(0.62, 0.7, wave) * 0.5);
}
"""
	_water.shader = shader
	var plane := PlaneMesh.new()
	plane.size = Vector2(320.0, 170.0)
	KitForms.add(self, plane, _water, Vector3(0.0, spot(Vector2(0.0, WATER_Y)).y, -78.0))


func _land() -> void:
	var water := spot(Vector2(0.0, WATER_Y)).y
	# hills along the far shore
	for i in 9:
		var hill := Node3D.new()
		KitForms.ball(hill, 1.0, KitForms.paint(Color(0.38, 0.58, 0.44).lerp(Color(0.5, 0.66, 0.42), fmod(i * 0.37, 1.0)), 0.0),
				Vector3.ZERO, Vector3(_rng.randf_range(16.0, 26.0), _rng.randf_range(5.0, 11.0), 9.0))
		var z := -105.0 - (i % 3) * 7.0
		_pass_by(hill, i * _span(z, 24.0) / 9.0, water - 0.5, z, 0.0, 24.0)
	# banks with trees, and now and then a house on stilts
	var trees := ["tree_oak", "tree_detailed", "tree_fat", "tree_default", "tree_thin"]
	for row: Array in [[-20.0, 5], [-34.0, 8], [-52.0, 11]]:
		var z: float = row[0]
		var n: int = row[1]
		var span := _span(z, 10.0)
		for i in n:
			var bank := Node3D.new()
			var wide := _rng.randf_range(3.5, 6.0)
			KitForms.ball(bank, 1.0, KitForms.paint(Color(0.46, 0.63, 0.31), 0.0), Vector3.ZERO, Vector3(wide, 0.5, 2.2))
			if i % 4 == 1:
				var house := KitForms.model(HOUSES % (["stilt", "single", "stilt"][i % 3]), _rng.randf_range(4.8, 6.0))
				house.rotation.y = _rng.randf_range(-0.5, 0.5)
				house.position.y = 0.3
				bank.add_child(house)
			else:
				for k in 2:
					var tree := KitForms.model(NATURE % trees[_rng.randi() % trees.size()], _rng.randf_range(3.6, 5.6))
					tree.position = Vector3((k - 0.5) * wide * 0.9, 0.35, _rng.randf_range(-0.8, 0.4))
					tree.rotation.y = _rng.randf() * TAU
					bank.add_child(tree)
			for k in 4:
				var rush := KitForms.bulrush(_rng.randf_range(1.0, 1.8), k % 2 == 0, 0.0)
				rush.position = Vector3(_rng.randf_range(-1.0, 1.0) * wide, 0.0, 1.8)
				bank.add_child(rush)
			_pass_by(bank, (i + _rng.randf_range(-0.2, 0.2)) * span / n, water, z + _rng.randf_range(-2.0, 2.0), 0.0, 10.0)
	# lily pads and mushrooms close by
	for i in 7:
		var pad := KitForms.model(NATURE % "lily_large", 0.35)
		pad.scale = Vector3.ONE * _rng.randf_range(1.0, 1.7)
		pad.rotation.y = _rng.randf() * TAU
		var z := _rng.randf_range(-9.0, -3.0)
		_pass_by(pad, i * _span(z, 3.0) / 7.0, water + 0.02, z, 0.0, 3.0)


## Clouds from right overhead to a bank of them along the horizon: he is as much in the sky as over the marsh.
func _clouds() -> void:
	for row: Array in [[-14.0, 3, 2.6, 5.5, 1.6, 2.6], [-32.0, 6, 1.5, 11.0, 2.8, 5.0], [-58.0, 9, 1.0, 19.0, 5.0, 8.5], [-92.0, 14, -2.0, 5.0, 10.0, 15.0]]:
		var z: float = row[0]
		var n: int = row[1]
		var span := _span(z, 14.0)
		for i in n:
			var cloud := KitForms.cloud(int(absf(z)) * 31 + i)
			cloud.scale = Vector3.ONE * _rng.randf_range(row[4], row[5])
			cloud.rotation.y = _rng.randf_range(-0.4, 0.4)
			_pass_by(cloud, (i + _rng.randf_range(-0.3, 0.3)) * span / n, _rng.randf_range(row[2], row[3]), z + _rng.randf_range(-3.0, 3.0), _rng.randf_range(0.05, 0.3), 14.0)
