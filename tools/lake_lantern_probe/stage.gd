extends Node3D
## The lanterns on a bare lake, to see their shaders in Forward+ in seconds: the whole town takes over ten minutes there in the cloud.
##   . /opt/lavapipe/use-lavapipe.sh; xvfb-run -a godot --rendering-method forward_plus --resolution 960x540 --path . res://tools/lake_lantern_probe/stage.tscn -- --out=<dir>

const LAKE_LEVEL := -0.55
const SKIES := {"day": [Color("9fc8e8"), 1.0, Color("fff4dc")], "dusk": [Color("5a4660"), 0.45, Color("e09a78")], "night": [Color("16203a"), 0.18, Color("8fa4e0")]}

var lakes: Array[Dictionary] = [{"c": Vector2(60, 0), "r": 62, "shore": Vector2(0, 0)}]
var standing_npcs: Array[Dictionary] = []
var standing_blockers: Array[Dictionary] = []
var _pip := Node3D.new()
var _light := "day"


func pip_node() -> Node3D:
	return _pip


func light_now() -> String:
	return _light


func _ground_y(x: float, z: float) -> float:
	return clampf((Vector2(x, z).distance_to(lakes[0]["c"]) - 62.0) * 0.15, -2.0, 0.6) + LAKE_LEVEL


func _ready() -> void:
	add_child(_pip)
	var out := ""
	for a in OS.get_cmdline_user_args():
		out = a.trim_prefix("--out=") if a.begins_with("--out=") else out
	DirAccess.make_dir_recursive_absolute(out)
	var water := MeshInstance3D.new()
	var disc := PlaneMesh.new()
	disc.size = Vector2(160, 160)
	water.mesh = disc
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/lake_water.gdshader")
	water.material_override = mat
	water.position = Vector3(60, LAKE_LEVEL, 0)
	add_child(water)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment.glow_enabled = true
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	add_child(sun)
	GameState.set_flag(LakeLanterns.FLAG, 12)
	GameState.set_flag(LakeLanterns.FEST_FROM)
	var l := LakeLanterns.attach(self)
	_pip.position = Vector3(l.stand.x, 0, l.stand.y)
	var way := (l.launch - l.stand).normalized()
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(l.stand.x - way.x * 5.0, 2.6, l.stand.y - way.y * 5.0)
	cam.look_at(Vector3(l.stand.x + way.x * 14.0, LAKE_LEVEL, l.stand.y + way.y * 14.0))
	for name_: String in SKIES:
		_light = name_
		env.environment.background_color = SKIES[name_][0]
		env.environment.ambient_light_color = SKIES[name_][0].lightened(0.3)
		env.environment.ambient_light_energy = SKIES[name_][1]
		sun.light_energy = SKIES[name_][1]
		sun.light_color = SKIES[name_][2]
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/stage_%s.jpg" % [out, name_], 0.9)
	get_tree().quit()
