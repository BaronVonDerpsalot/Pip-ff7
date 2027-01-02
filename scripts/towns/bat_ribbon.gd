class_name BatRibbon
extends Node3D
## The bats go out at dusk (docs/plans/quay-story.md, "The visual surprises"): six hundred of Hesper's family in one line, each with a speck of light,
## round the bell tower and past whoever is sitting on its ledge. The graphics card flies them (bat_ribbon.gdshader), so all it costs is one number a frame.

const LOOK := preload("res://scripts/towns/bat_ribbon.gdshader")
const MANY := 640
const LASTS := 46.0

var t := -1.0                ## seconds since they set off; under 0 they're in
var _paints: Array[ShaderMaterial] = []


func _init(belfry: Vector3, away: Vector3) -> void:
	name = "BatRibbon"
	visible = false
	var wing := SurfaceTool.new()
	wing.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]:   # two bent wings with a scalloped edge, and a body with ears between them
		for tri: Array in [[Vector3(0.05, 0, 0.1), Vector3(0.24, 0.03, 0.17), Vector3(0.05, 0, -0.1)], [Vector3(0.24, 0.03, 0.17), Vector3(0.25, 0, -0.03), Vector3(0.05, 0, -0.1)], [Vector3(0.24, 0.03, 0.17), Vector3(0.46, 0, -0.08), Vector3(0.25, 0, -0.03)]]:
			for v: Vector3 in tri:
				wing.add_vertex(v * Vector3(s, 1, 1))
		for v: Vector3 in [Vector3(0, 0.07, 0.02), Vector3(0.07 * s, 0, 0), Vector3(0, 0, 0.19), Vector3(0, 0.07, 0.02), Vector3(0.07 * s, 0, 0), Vector3(0, 0, -0.16), Vector3(0.01 * s, 0.05, 0.14), Vector3(0.06 * s, 0.03, 0.12), Vector3(0.06 * s, 0.14, 0.13)]:
			wing.add_vertex(v)
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var places: Array[Color] = []
	for i in MANY:
		places.append(Color((i + rng.randf()) / MANY, rng.randfn(0.0, 0.42), rng.randfn(0.0, 0.34), rng.randf()))
	for speck: bool in [false, true]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = quad if speck else wing.commit()
		mm.instance_count = MANY
		for i in MANY:
			mm.set_instance_transform(i, Transform3D.IDENTITY)
			mm.set_instance_custom_data(i, places[i])
		var paint := ShaderMaterial.new()
		if speck:
			var light := Shader.new()
			light.code = LOOK.code.replace("shader_type spatial;", "shader_type spatial;\n#define SPECK").replace("render_mode unshaded,", "render_mode unshaded, blend_add, depth_draw_never, fog_disabled,")
			paint.shader = light
		else:
			paint.shader = LOOK
		paint.set_shader_parameter("tower", belfry)
		paint.set_shader_parameter("away", away)
		paint.set_shader_parameter("lasts", LASTS)
		_paints.append(paint)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = paint
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(belfry - Vector3(200, 30, 200), Vector3(400, 80, 400))
		add_child(mi)


func go() -> void:
	if t < 0.0:
		t = 0.0
		visible = true


func _process(delta: float) -> void:
	if t < 0.0:
		return
	t += delta
	for p in _paints:
		p.set_shader_parameter("t", t)
	if t > LASTS:
		t = -1.0
		visible = false
