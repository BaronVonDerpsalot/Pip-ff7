class_name NightLilies
extends MultiMeshInstance3D
## Lilies on still water that are shut tight all day, and when it gets dark open one after another with a light in the middle (THE-486). They ride the
## tide, and sit on the mud when it has gone out. The card opens them (night_lilies.gdshader); what this sends it is one number.

const LOOK := preload("res://scripts/towns/night_lilies.gdshader")
const PETALS := 7

var town: Node3D
var _paint := ShaderMaterial.new()
var _beds: PackedFloat32Array = []
var _spots: PackedVector3Array = []
var _level := INF


## `many` at the most, in these colours, kept off every way and house. `deep`: how far from the shore at the least.
func _init(for_town: Node3D, many: int, colours: Array[Color], deep := 1.2, box := Rect2()) -> void:
	town = for_town
	name = "NightLilies"
	var ground: TownGround = town.get("ground")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(ground.data["id"]) + "lilies")
	var clumps := FastNoiseLite.new()
	clumps.frequency = 0.045
	clumps.seed = 4
	var area := box if box.has_area() else Rect2(Vector2.ONE * 3.0, ground.size - Vector2.ONE * 6.0)
	var at: Array[Vector2] = []
	var grid := {}
	for i in many * 40:
		if at.size() >= many:
			break
		var p := area.position + Vector2(rng.randf(), rng.randf()) * area.size
		if ground.water_at(p) < deep or clumps.get_noise_2dv(p) < rng.randf_range(-0.45, 0.2) or ground.house_at(p, 1.0) >= 0:
			continue
		var cell := Vector2i((p / 2.1).floor())
		if grid.has(cell) or ground.ways.any(func(w: Dictionary) -> bool: return (w["box"] as Rect2).grow(1.0).has_point(p) and (w["up"] == 0 or w["up"] == 0.0) and ground.deck(w, p, 0.9) > -INF):
			continue
		grid[cell] = true
		at.append(p)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _flower()
	mm.instance_count = at.size()
	for i in at.size():
		var big := rng.randf_range(0.8, 1.9)
		_spots.append(Vector3(at[i].x, 0, at[i].y))
		_beds.append(ground.height(at[i]))
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * big), _spots[i]))
		mm.set_instance_color(i, colours[rng.randi() % colours.size()])
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), _beds[i], big))
	multimesh = mm
	_paint.shader = LOOK
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 3.0


## Two rings of petals that stand up from the middle, a pad under them, and a light: UV2 says which and which way round, UV is across and along.
static func _flower() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in 2:
		for i in PETALS - ring * 2:
			var a := TAU * (i + 0.5 * ring) / (PETALS - ring * 2)
			var pts: Array[Vector2] = [Vector2(0, 0), Vector2(-0.5, 0.45), Vector2(0.5, 0.45), Vector2(0, 1)]   # across, along
			for t: Array in [[0, 1, 2], [1, 3, 2]]:
				for k: int in t:
					st.set_uv2(Vector2(0.25 + 0.25 * ring, a))
					st.set_uv(pts[k])
					st.add_vertex(Vector3.ZERO)
	for i in 9:   # the pad
		for k: int in [0, 1, 2]:
			var b := TAU * (i + (1 if k == 2 else 0)) / 10.0 + 0.3
			st.set_uv2(Vector2.ZERO)
			st.set_uv(Vector2(0, 0 if k == 0 else 1))
			st.add_vertex(Vector3.ZERO if k == 0 else Vector3(cos(b), 0, sin(b)) * 0.62)
	for k: int in [0, 1, 2, 0, 2, 3]:   # its light
		st.set_uv2(Vector2(1, 0))
		st.set_uv([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)][k])
		st.add_vertex(Vector3.ZERO)
	return st.commit()


func tick(_delta: float) -> void:
	var ground: TownGround = town.get("ground")
	_paint.set_shader_parameter("night", float(town.get("night")))
	_paint.set_shader_parameter("level", ground.level)
