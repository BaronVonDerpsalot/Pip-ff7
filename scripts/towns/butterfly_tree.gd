class_name ButterflyTree
extends MultiMeshInstance3D
## A tree in pale blossom beside the road. It isn't blossom. When Pip comes near, every butterfly on it goes up at once and wheels round over the lane, and
## when he has gone they come down and are leaves again (THE-486). After dark they give off light. The card flies them all (butterfly_tree.gdshader).

const LOOK := preload("res://scripts/towns/butterfly_tree.gdshader")
const NEAR := 16.0          ## metres off at which they go,
const CLEAR := 24.0         ## and how far he must go before they will settle
const UP := 1.1             ## seconds for all of them to be off it,
const DOWN := 5.0           ## and to be back
const STAY := 11.0          ## they get used to him after this long, and come down with him standing there

var town: Node3D
var fly := 0.0
var _mid: Vector3
var _paint := ShaderMaterial.new()
var _out := 0.0             ## seconds they have been up
var _wary := true           ## ready to go
var _clock := 0.0


## `ends`: the ends of the tree's boughs, which they sit thick round. `mid`: the trunk, as high as those.
func _init(for_town: Node3D, mid: Vector3, ends: Array[Vector3], many: int, colours: Array[Color]) -> void:
	town = for_town
	name = "ButterflyTree"
	_mid = mid
	var rng := RandomNumberGenerator.new()
	rng.seed = 486
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _butterfly()
	mm.instance_count = many
	for i in many:
		var end := ends[i % ends.size()]
		var out := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		var p := end + out * Vector3(3.3, 1.35, 3.3) * pow(rng.randf(), 0.3)
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.9, 0.9)) * Basis(Vector3.BACK, rng.randf_range(-1.4, 1.4))
		mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * rng.randf_range(0.38, 0.66)), p))
		mm.set_instance_color(i, colours[rng.randi() % colours.size()].lerp(Color.WHITE, rng.randf() * 0.12))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	multimesh = mm
	_paint.shader = LOOK
	_paint.set_shader_parameter("mid", mid)
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(mid - Vector3(20, 12, 20), Vector3(40, 26, 40))


## Four wings, a broad pair in front and a round pair behind, flat: the shader folds them. UV2.y: 0 a front wing, 1 a hind one.
static func _butterfly() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rims: Array = [[Vector2(0.95, 0.42), Vector2(1.12, 0.80), Vector2(0.95, 1.08), Vector2(0.35, 0.88)],   # across, along
			[Vector2(0.30, -0.08), Vector2(0.66, -0.12), Vector2(0.86, 0.14), Vector2(0.78, 0.44)]]
	for s: float in [-1.0, 1.0]:
		for w in 2:
			for i in 3:
				for uv: Vector2 in [Vector2(0, 0.45), rims[w][i], rims[w][i + 1]]:
					st.set_uv2(Vector2(s, w))
					st.set_uv(uv)
					st.add_vertex(Vector3(s * uv.x, 0, uv.y - 0.5))
	return st.commit()


func tick(delta: float) -> void:
	_clock += delta
	var off := Vector2(_mid.x, _mid.z).distance_to(Vector2((town.get("pip") as Node3D).position.x, (town.get("pip") as Node3D).position.z))
	if off > CLEAR:
		_wary = true
	var up := (_wary and off < NEAR) or (_out > 0.0 and _out < STAY and off < CLEAR)
	if up:
		_wary = false
		_out += delta
	else:
		_out = 0.0
	fly = move_toward(fly, 1.0 if up else 0.0, delta / (UP if up else DOWN))
	_paint.set_shader_parameter("fly", fly)
	_paint.set_shader_parameter("clock", _clock)
	_paint.set_shader_parameter("night", float(town.get("night")))
