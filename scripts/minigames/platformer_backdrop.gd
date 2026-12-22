class_name PlatformerBackdrop
extends Node3D
## The world behind a platformer level (THE-261): real models from the game standing on a meadow, water or snow at
## several depths, so the perspective camera gives the parallax by itself. Everything is far enough back, and hazy
## enough, that it can't be taken for something to stand on.
## `build` makes the setting for a level's id (SETTINGS), `follow` keeps it in view as the camera climbs.
## Repeated models are MultiMeshes and nothing casts a shadow, so a setting is a few dozen draw calls.

const NATURE := "res://assets/fancy_world/models/"
const TOWN := "res://assets/fancy_world/town/"
const HOUSES := "res://assets/houses/"
const CLOUD := "res://assets/minigames/platformer/kenney/cloud.glb"

## The ground's height when the camera is at its lowest, and how much of the camera's climb it follows.
const GROUND_Y := -1.5
const FOLLOW := 0.82
## Kenney's mint leaves, turned toward the greens of the rest of the game.
const LEAF_HUE := 0.3
## How far the world goes on past the level at each side, at the back.
const MARGIN := 60.0

## A setting: sky (top, bottom), ground, hills and light colours, water or not, and what stands near, in the middle
## and far back. Models are [file, height in cells], and houses are [file, height].
const SETTINGS := {
	"pond": {
		"sky": [Color(0.35, 0.62, 0.85), Color(1.0, 0.9, 0.7)], "ground": Color(0.42, 0.62, 0.3), "hills": Color(0.36, 0.56, 0.42),
		"sun": Color(1.0, 0.94, 0.8), "water": Color(0.3, 0.58, 0.68),
		"near": [["models/plant_bushDetailed", 1.5], ["models/grass_large", 1.1], ["models/mushroom_redGroup", 1.0], ["models/stump_old", 1.1]],
		"trees": [["models/tree_oak", 8.0], ["models/tree_detailed", 8.5], ["models/tree_fat", 7.0]],
		"houses": [["wickwater/stilt", 7.5], ["wickwater/single", 7.0]],
	},
	"village": {
		"sky": [Color(0.3, 0.6, 0.9), Color(0.86, 0.95, 1.0)], "ground": Color(0.5, 0.68, 0.34), "hills": Color(0.4, 0.62, 0.46),
		"sun": Color(1.0, 0.97, 0.88),
		"near": [["town/hedge", 1.1], ["town/lantern", 3.4], ["models/plant_bushDetailed", 1.4], ["models/flower_redA", 0.8]],
		"trees": [["town/tree-high-round", 8.5], ["models/tree_default", 8.0]],
		"houses": [["wickwater/inn", 8.0], ["wickwater/shop", 7.0], ["wickwater/single", 7.5]], "many_houses": true,
	},
	"sea": {
		"sky": [Color(0.2, 0.55, 0.85), Color(0.85, 0.97, 1.0)], "ground": Color(0.86, 0.78, 0.55), "hills": Color(0.4, 0.62, 0.6),
		"sun": Color(1.0, 0.98, 0.92), "water": Color(0.2, 0.6, 0.75), "wide_water": true,
		"near": [["models/rock_largeA", 0.9], ["models/grass_large", 1.0], ["models/log", 0.7]],
		"trees": [["models/tree_plateau", 7.5], ["models/rock_tallA", 5.0]],
		"houses": [["stilt_village/fisher_hut", 6.5], ["stilt_village/boathouse", 6.5], ["stilt_village/net_shed", 6.0]],
	},
	"night": {
		"sky": [Color(0.09, 0.07, 0.24), Color(0.5, 0.32, 0.55)], "ground": Color(0.24, 0.27, 0.36), "hills": Color(0.2, 0.18, 0.36),
		"sun": Color(0.62, 0.66, 1.0), "moon": true, "tint": Color(0.7, 0.7, 0.95),
		"near": [["models/statue_obelisk", 3.0], ["models/stump_old", 1.2], ["town/lantern", 3.6], ["models/rock_largeC", 0.9]],
		"trees": [["models/tree_thin", 8.0], ["models/tree_pineTallA", 10.0], ["models/rock_tallC", 7.0]],
		"houses": [["garden_village/terrace_house", 13.0], ["lowmere/waterlogged_house", 6.0]],
	},
	"meadow": {
		"sky": [Color(0.36, 0.66, 0.94), Color(0.96, 0.98, 0.9)], "ground": Color(0.56, 0.74, 0.32), "hills": Color(0.46, 0.66, 0.36),
		"sun": Color(1.0, 0.97, 0.85),
		"near": [["models/flower_yellowA", 0.9], ["models/flower_purpleA", 0.9], ["town/hedge", 1.1], ["models/grass_large", 1.0]],
		"trees": [["models/tree_oak", 8.0], ["models/tree_simple", 8.0], ["models/tree_fat", 6.5]],
		"houses": [["garden_village/round_cottage", 5.5], ["garden_village/potting_shed", 5.0]],
	},
	"dusk": {
		"sky": [Color(0.36, 0.34, 0.66), Color(1.0, 0.68, 0.45)], "ground": Color(0.42, 0.46, 0.34), "hills": Color(0.42, 0.36, 0.5),
		"sun": Color(1.0, 0.76, 0.55), "water": Color(0.62, 0.5, 0.6), "wide_water": true,
		"near": [["models/grass_large", 1.1], ["models/log_stack", 1.2], ["town/lantern", 3.4]],
		"trees": [["models/tree_detailed", 8.5], ["models/tree_pineRoundA", 9.0]],
		"houses": [["stilt_village/inn", 8.0], ["stilt_village/boardwalk_shop", 7.0], ["wickwater/stilt", 7.5]],
	},
	"snow": {
		"sky": [Color(0.5, 0.7, 0.88), Color(0.95, 0.97, 1.0)], "ground": Color(0.9, 0.94, 1.0), "hills": Color(0.72, 0.82, 0.94),
		"sun": Color(0.95, 0.97, 1.0), "tint": Color(0.86, 0.96, 1.1),
		"near": [["models/rock_largeA", 0.9], ["models/log_stack", 1.2], ["models/stump_round", 0.9]],
		"trees": [["models/tree_pineTallA", 10.0], ["models/tree_pineRoundA", 9.0], ["town/tree", 8.0], ["models/rock_tallA", 6.0]],
		"houses": [["lowmere/waterlogged_house", 6.0], ["wickwater/single", 7.0]],
	},
	"mono": {
		"sky": [Color(0.42, 0.45, 0.5), Color(0.9, 0.9, 0.88)], "ground": Color(0.55, 0.57, 0.55), "hills": Color(0.5, 0.52, 0.55),
		"sun": Color(1.0, 1.0, 1.0), "grey": true,
		"near": [["models/rock_largeC", 0.9], ["models/plant_bushDetailed", 1.4], ["models/statue_obelisk", 3.0]],
		"trees": [["models/tree_default", 8.0], ["models/tree_thin", 8.0], ["models/rock_tallC", 6.5]],
		"houses": [],
	},
	"autumn": {
		"sky": [Color(0.45, 0.65, 0.82), Color(1.0, 0.9, 0.74)], "ground": Color(0.7, 0.58, 0.3), "hills": Color(0.66, 0.46, 0.32),
		"sun": Color(1.0, 0.9, 0.74),
		"near": [["models/log_stack", 1.3], ["models/mushroom_tanGroup", 1.1], ["models/stump_round", 0.9], ["models/campfire_logs", 0.7]],
		"trees": [["models/tree_default_fall", 8.5], ["models/tree_oak_fall", 8.0], ["town/tree-crooked", 9.0]],
		"houses": [["garden_village/potting_shed", 5.5], ["wickwater/inn", 8.0]],
	},
	"garden": {
		"sky": [Color(0.5, 0.62, 0.9), Color(1.0, 0.9, 0.95)], "ground": Color(0.48, 0.7, 0.42), "hills": Color(0.5, 0.6, 0.66),
		"sun": Color(1.0, 0.95, 0.92),
		"near": [["models/flower_purpleB", 0.9], ["models/flower_redA", 0.9], ["town/hedge", 1.2], ["models/plant_bushLarge", 1.2]],
		"trees": [["town/tree-high-round", 8.5], ["models/tree_simple", 8.0]],
		"houses": [["garden_village/terrace_house", 12.0], ["garden_village/round_cottage", 5.5], ["garden_village/greenhouse_shop", 6.0]], "many_houses": true,
	},
	"desert": {
		"sky": [Color(0.28, 0.6, 0.86), Color(1.0, 0.87, 0.66)], "ground": Color(0.9, 0.7, 0.42), "hills": Color(0.82, 0.5, 0.34),
		"sun": Color(1.0, 0.92, 0.75),
		"near": [["models/rock_largeA", 0.9], ["models/rock_largeC", 1.0], ["models/plant_bushLarge", 1.0], ["models/campfire_stones", 0.5]],
		"trees": [["models/rock_tallA", 7.0], ["models/rock_tallC", 9.0], ["models/tree_plateau", 7.5]],
		"houses": [],
	},
}
## Level id -> setting. A level that isn't here gets the pond.
const FOR_LEVEL := {
	"pip-level-01": "pond", "cschaefer-tux-strikes-back-tsb-level01": "village", "cschaefer-tux-strikes-back-tsb-level03": "sea",
	"cschaefer-tux-strikes-back-tsb-level05": "night", "lmh-matties-world-l-fields": "meadow", "wolf-levels-bridge": "dusk",
	"treskalle-island-of-moob-mount-iceshrub": "snow", "attnw1-20-monochrome-valley": "mono", "lolkat-levels-1": "autumn",
	"industrial-island-csecret1": "garden", "attnw1-07-brazil-to-mexico": "desert",
}

var _set: Dictionary
var _sky: MeshInstance3D
var _clouds: Array[Node3D] = []
var _rng := RandomNumberGenerator.new()
var _from := 0.0
var _to := 0.0
var _floor_cam := 0.0


## Makes the setting for a level `width` cells long. `floor_cam` is the camera's lowest height in it.
func build(level_id: String, width: float, floor_cam: float, env: Environment, sun: DirectionalLight3D) -> void:
	_set = SETTINGS[FOR_LEVEL.get(level_id, "pond")]
	_rng.seed = hash(level_id)
	_from = 0.0
	_to = width
	_floor_cam = floor_cam
	var haze: Color = _set["sky"][1]
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = haze
	env.fog_light_energy = 1.0
	env.fog_density = 0.8
	env.fog_depth_begin = 24.0
	env.fog_depth_end = 150.0
	env.background_color = haze
	sun.light_color = _set["sun"]
	_make_sky()
	_make_ground()
	_make_hills()
	_make_clouds()
	# Nearest first. Each row: depth, how far apart, how much that varies.
	_row(_set["near"], -7.0, 5.5, 2.0)
	_row(_set["near"], -11.0, 7.0, 2.5)
	if not _set.get("wide_water", false):
		_row(_set["trees"], -16.0, 13.0, 4.0)
	_row(_set["trees"], -34.0, 9.0, 4.0)
	_row(_set["trees"], -48.0, 6.0, 5.0)
	var houses: Array = _set["houses"]
	if not houses.is_empty():
		_row(houses, -23.0, 17.0 if _set.get("many_houses", false) else 34.0, 4.0, 25.0)
		if _set.get("many_houses", false):
			_row(houses, -41.0, 15.0, 3.0, 25.0)


## Call after the camera has moved.
func follow(camera: Camera3D, delta: float) -> void:
	position.y = GROUND_Y + (camera.position.y - _floor_cam) * FOLLOW
	_sky.global_position = Vector3(camera.position.x, camera.position.y - 6.0, -130.0)
	for cloud in _clouds:
		cloud.position.x += delta * 0.35
		if cloud.position.x > _to + MARGIN:
			cloud.position.x = _from - MARGIN


## A strip of models at one depth, along the whole level.
func _row(kinds: Array, z: float, apart: float, vary: float, turn := 180.0) -> void:
	var spots: Array = []
	for kind in kinds:
		spots.append([] as Array[Transform3D])
	# What the camera sees past the ends grows with depth.
	var past := 12.0 + absf(z) * 0.55
	var x := _from - past + _rng.randf() * apart
	var last := -1
	while x < _to + past:
		var k := _rng.randi() % kinds.size()
		if k == last:
			k = (k + 1) % kinds.size()
		last = k
		var yaw := _rng.randf_range(-turn, turn)
		if str(kinds[k][0]).ends_with("hedge"):
			yaw = 90.0 + yaw * 0.05   # long ones lie along the level
		var basis := Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * _rng.randf_range(0.85, 1.15))
		spots[k].append(Transform3D(basis, Vector3(x, 0.0, z + _rng.randf_range(-1.5, 1.5))))
		x += apart + _rng.randf_range(-vary, vary)
	for k in kinds.size():
		_scatter(kinds[k][0], kinds[k][1], spots[k])


## One MultiMeshInstance3D per mesh in the model, stood on the ground at `tall` cells high.
func _scatter(file: String, tall: float, spots: Array[Transform3D]) -> void:
	if spots.is_empty():
		return
	var path := (HOUSES + file if FileAccess.file_exists(HOUSES + file + ".glb.import") or ResourceLoader.exists(HOUSES + file + ".glb") else "res://assets/fancy_world/" + file) + ".glb"
	var model := (load(path) as PackedScene).instantiate() as Node3D
	var parts: Array = []
	var box := AABB()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D.IDENTITY
		var node: Node = mesh
		while node != null and node is Node3D:
			xf = (node as Node3D).transform * xf
			node = node.get_parent()
		var bounds := xf * mesh.get_aabb()
		box = bounds if parts.is_empty() else box.merge(bounds)
		parts.append([_painted(mesh.mesh), xf])
	model.free()
	var k := tall / box.size.y
	var middle := box.get_center()
	var stand := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * k), Vector3(-middle.x, -box.position.y, -middle.z) * k)
	for part: Array in parts:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = part[0]
		multi.instance_count = spots.size()
		for i in spots.size():
			multi.set_instance_transform(i, spots[i] * stand * (part[1] as Transform3D))
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = multi
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(instance)


## A copy of a mesh in matt cel colours, tinted for the setting.
func _painted(source: Mesh) -> Mesh:
	var mesh := source.duplicate() as Mesh
	for i in mesh.get_surface_count():
		var mat := mesh.surface_get_material(i)
		if mat is BaseMaterial3D:
			var paint := mat.duplicate() as BaseMaterial3D
			paint.metallic = 0.0
			paint.metallic_texture = null
			paint.roughness = 1.0
			paint.metallic_specular = 0.0
			paint.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			if paint.albedo_texture == null:
				var colour := paint.albedo_color
				if colour.h > 0.38 and colour.h < 0.55 and not _set.has("tint"):
					colour = Color.from_hsv(LEAF_HUE + (colour.h - 0.45) * 0.4, colour.s * 0.85, colour.v)
				paint.albedo_color = colour.darkened(0.22)
			paint.albedo_color *= _set.get("tint", Color.WHITE)
			if _set.get("grey", false):
				var light := paint.albedo_color.get_luminance() * 0.6 + 0.25
				paint.albedo_color = Color(light, light, light * 1.03)
				paint.albedo_texture = null
			mesh.surface_set_material(i, paint)
	return mesh


func _flat(colour: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	return mat


func _add(mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _make_sky() -> void:
	var colours := Gradient.new()
	colours.set_color(0, _set["sky"][0])
	colours.set_color(1, _set["sky"][1])
	var painted := GradientTexture2D.new()
	painted.gradient = colours
	painted.width = 4
	painted.height = 256
	painted.fill_from = Vector2(0, 0.1)
	painted.fill_to = Vector2(0, 0.55)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.disable_fog = true
	mat.albedo_texture = painted
	var quad := QuadMesh.new()
	quad.size = Vector2(260, 130)
	_sky = _add(quad, mat, Vector3.ZERO)
	if _set.get("moon", false):
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.disable_fog = true
		glow.albedo_color = Color(1.0, 0.97, 0.85)
		var ball := SphereMesh.new()
		ball.radius = 6.0
		ball.height = 12.0
		var moon := _add(ball, glow, Vector3.ZERO)
		moon.reparent(_sky, false)
		moon.position = Vector3(16.0, 27.0, 8.0)


func _make_ground() -> void:
	var length := _to - _from + 2.0 * MARGIN
	var plane := PlaneMesh.new()
	plane.size = Vector2(length, 126.0)
	_add(plane, _flat(_set["ground"]), Vector3((_from + _to) * 0.5, 0.0, -65.0))
	# Its near edge, down past the bottom of the screen.
	var edge := QuadMesh.new()
	edge.size = Vector2(length, 40.0)
	_add(edge, _flat((_set["ground"] as Color).darkened(0.18)), Vector3((_from + _to) * 0.5, -20.0, -2.0))
	if not _set.has("water"):
		return
	var mat := ShaderMaterial.new()
	mat.shader = _water_shader()
	mat.set_shader_parameter("colour", _set["water"])
	mat.set_shader_parameter("sky", _set["sky"][1])
	var pond := PlaneMesh.new()
	pond.size = Vector2(length, 17.0 if _set.get("wide_water", false) else 9.0)
	_add(pond, mat, Vector3((_from + _to) * 0.5, 0.06, -21.0 if _set.get("wide_water", false) else -26.0))


func _make_hills() -> void:
	var mat := _flat(_set["hills"])
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 32
	ball.rings = 12
	for depth: Array in [[-68.0, 15.0, 8.0], [-95.0, 24.0, 15.0]]:
		var x := _from - MARGIN
		while x < _to + MARGIN:
			var hill := _add(ball, mat, Vector3(x, -1.0, depth[0]))
			hill.scale = Vector3(depth[1] * _rng.randf_range(0.8, 1.3), depth[2] * _rng.randf_range(0.6, 1.3), 10.0)
			x += depth[1] * _rng.randf_range(0.9, 1.5)


func _make_clouds() -> void:
	var x := _from - MARGIN
	while x < _to + MARGIN:
		var cloud := (load(CLOUD) as PackedScene).instantiate() as Node3D
		cloud.scale = Vector3.ONE * _rng.randf_range(3.0, 6.0)
		cloud.position = Vector3(x, _rng.randf_range(15.0, 30.0), _rng.randf_range(-75.0, -45.0))
		for mesh: MeshInstance3D in cloud.find_children("*", "MeshInstance3D", true, false):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cloud)
		_clouds.append(cloud)
		x += _rng.randf_range(12.0, 24.0)


## Flat water with slow bands of light on it.
func _water_shader() -> Shader:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded;
uniform vec3 colour : source_color;
uniform vec3 sky : source_color;
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float wave = sin(at.x * 0.7 + sin(at.z * 1.3 + TIME * 0.5) * 1.6) * sin(at.z * 2.6 - TIME * 0.7 + at.x * 0.12);
	ALBEDO = mix(colour, sky, smoothstep(0.62, 0.7, wave) * 0.55 + 0.1);
}
"""
	return shader
